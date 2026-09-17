#!/usr/bin/env node
// One-off maintenance: shrink photos stored before resize-on-upload (2026-09-15)
// to the same 1600 px cap, in place. Platform team, 2026-09-17 (CTO-approved,
// STATUS 1.7).
//
// WHAT IT DOES
//   Lists `store-images`, `product-images` and `post-media` (images only; videos
//   are ignored). Every JPEG or PNG whose longest edge is over 1600 px is
//   resized and uploaded back to the SAME object path with upsert, so every URL
//   already stored in the database keeps working.
//
//   Sizing follows lib/helpers/image_resize_rules.dart (`uploadResizeTarget`,
//   ported verbatim below): the longest displayed edge becomes 1600, the other
//   keeps the aspect ratio (integer round-half-up, at least 1), never upscaled,
//   EXIF orientation applied to the pixels (and the tag dropped, so it is not
//   applied twice), JPEG quality 82, PNG transparency kept.
//   One deliberate difference: the app re-encodes an opaque PNG as JPEG and
//   renames it `.jpg`. Here the path cannot change, and Storage serves the
//   content type the key's extension implies, so JPEG stays JPEG and PNG stays
//   PNG, always. Do not "fix" this to match the Dart.
//
//   Skipped and logged: GIF, WebP, HEIC/HEIF/AVIF, anything that fails to
//   decode, and any file whose bytes are a different format from its
//   extension (re-encoding would break its content type or its key).
//
// RUN STEPS (lead or CTO; Node 22)
//   0. Run tool/sweep_orphaned_post_media.mjs --delete FIRST. A resize replaces
//      the file and moves its updated_at, so the sweep's 24-hour grace period
//      would hide every resized orphan for a day.
//   1. Install the resize library once, into the gitignored build folder (not
//      the repo root, and not pubspec.yaml). From the repo root, Git Bash:
//        mkdir -p build/maintenance/node && cd build/maintenance/node \
//          && npm init -y && npm install sharp@0.34.5 && cd -
//      sharp ships a prebuilt win32-x64 binary; npm may warn that its install
//      script was not run, which is fine (checked 2026-09-17: it loads).
//      To keep it elsewhere, set MAINTENANCE_NODE_DIR to the folder that holds
//      its node_modules. The dry run does not need sharp.
//   2. Set the keys (never commit them):
//        export SUPABASE_URL='https://<project>.supabase.co'
//        export SUPABASE_SERVICE_ROLE_KEY='<service role key>'
//      PowerShell:  $env:SUPABASE_URL = '...'; $env:SUPABASE_SERVICE_ROLE_KEY = '...'
//   3. Dry run (the default; changes nothing):
//        node tool/resize_existing_photos.mjs
//      Reads each image's header (the first 64 KB, the whole file if needed),
//      prints every candidate with its size and bytes, logs skips, and writes
//      build/maintenance/resize_plan.json.
//   4. Try a few first, then check them in the app:
//        node tool/resize_existing_photos.mjs --apply --limit 3
//   5. Everything in the plan:
//        node tool/resize_existing_photos.mjs --apply
//      For each candidate: download, back up the original to
//      build/maintenance/originals/<bucket>/<path> (an existing backup is never
//      overwritten, so it stays the true original), re-check its size from the
//      bytes, resize, check the result's size, upload with upsert. Prints bytes
//      saved and writes build/maintenance/resize_applied.json.
//      Undo one file: upload its backup to the same path with upsert.
//   Note: a CDN or a phone's image cache may show the old file until its cache
//   expires (the object's cache-control is kept, normally max-age=3600).
//
// FLAGS
//   (none)            dry run
//   --apply           resize and upload the candidates in resize_plan.json
//   --limit <n>       with --apply: only the first n candidates
//   --bucket <name>   only this bucket (dry run and apply)
//   --self-check      offline checks on real generated images and a fake
//                     storage API (needs sharp; no network, no keys)
//   --help            print this header
//
// Refuses to run (other than --self-check/--help) without SUPABASE_URL and
// SUPABASE_SERVICE_ROLE_KEY. The key is only sent as request headers to
// SUPABASE_URL; it is never printed or written to a file.

import { readFileSync, writeFileSync, mkdirSync, existsSync, statSync, rmSync, mkdtempSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import assert from 'node:assert/strict';
import { listAllObjects, formatBytes, encodeKey } from './sweep_orphaned_post_media.mjs';

export const BUCKETS = ['store-images', 'product-images', 'post-media'];
export const MAX_EDGE = 1600; // kUploadMaxEdge
export const JPEG_QUALITY = 82; // kUploadJpegQualityPercent
export const HEADER_BYTES = 64 * 1024;
const CONCURRENCY = 6;

const TOOL_DIR = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(TOOL_DIR, '..');
const OUT_DIR = join(REPO_ROOT, 'build', 'maintenance');
const PLAN_FILE = join(OUT_DIR, 'resize_plan.json');
const APPLIED_FILE = join(OUT_DIR, 'resize_applied.json');
const BACKUP_DIR = join(OUT_DIR, 'originals');

// ---------------------------------------------------------------------------
// Pure logic: sizing (port of image_resize_rules.dart)
// ---------------------------------------------------------------------------

export function exifOrientationSwapsAxes(orientation) {
  return orientation >= 5 && orientation <= 8;
}

/** `side * maxEdge / longest`, rounded half up in integers, at least 1. */
function scaledEdge(side, maxEdge, longest) {
  const scaled = Math.floor((2 * side * maxEdge + longest) / (2 * longest));
  return scaled < 1 ? 1 : scaled;
}

/** Displayed {width, height} to resize to, or null to leave the file alone. */
export function uploadResizeTarget({ width, height, maxEdge = MAX_EDGE, exifOrientation = 1 }) {
  if (!(width > 0) || !(height > 0) || !(maxEdge > 0)) return null;
  const swap = exifOrientationSwapsAxes(exifOrientation);
  const shownWidth = swap ? height : width;
  const shownHeight = swap ? width : height;
  if (shownWidth <= maxEdge && shownHeight <= maxEdge) return null;
  if (shownWidth >= shownHeight) {
    return { width: maxEdge, height: scaledEdge(shownHeight, maxEdge, shownWidth) };
  }
  return { width: scaledEdge(shownWidth, maxEdge, shownHeight), height: maxEdge };
}

// ---------------------------------------------------------------------------
// Pure logic: formats and headers
// ---------------------------------------------------------------------------

export function extensionOf(path) {
  const name = path.split('/').pop() ?? '';
  const dot = name.lastIndexOf('.');
  return dot > 0 && dot < name.length - 1 ? name.substring(dot + 1).toLowerCase() : '';
}

/** 'jpeg' | 'png' for resizable names, 'other-image' for skipped image types, null otherwise. */
export function formatForExtension(ext) {
  if (ext === 'jpg' || ext === 'jpeg') return 'jpeg';
  if (ext === 'png') return 'png';
  if (['gif', 'webp', 'heic', 'heif', 'avif', 'bmp', 'tif', 'tiff', 'svg'].includes(ext)) return 'other-image';
  return null;
}

export function sniffFormat(buf) {
  if (!buf || buf.length < 12) return null;
  if (buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) return 'jpeg';
  if (buf.readUInt32BE(0) === 0x89504e47 && buf.readUInt32BE(4) === 0x0d0a1a0a) return 'png';
  if (buf.toString('latin1', 0, 4) === 'GIF8') return 'gif';
  if (buf.toString('latin1', 0, 4) === 'RIFF' && buf.toString('latin1', 8, 12) === 'WEBP') return 'webp';
  if (buf.toString('latin1', 4, 8) === 'ftyp') {
    const brand = buf.toString('latin1', 8, 12);
    if (brand.startsWith('avi')) return 'avif';
    return 'heic';
  }
  return null;
}

function readExifOrientation(buf, start, end) {
  if (end - start < 14 || buf.toString('latin1', start, start + 6) !== 'Exif\0\0') return null;
  const t = start + 6;
  const order = buf.toString('latin1', t, t + 2);
  if (order !== 'II' && order !== 'MM') return null;
  const le = order === 'II';
  const u16 = (o) => (le ? buf.readUInt16LE(o) : buf.readUInt16BE(o));
  const u32 = (o) => (le ? buf.readUInt32LE(o) : buf.readUInt32BE(o));
  const ifd = t + u32(t + 4);
  if (ifd + 2 > end) return null;
  const count = u16(ifd);
  for (let k = 0; k < count; k++) {
    const e = ifd + 2 + 12 * k;
    if (e + 12 > end) return null;
    if (u16(e) === 0x0112) {
      const v = u16(e + 8);
      return v >= 1 && v <= 8 ? v : 1;
    }
  }
  return null;
}

/**
 * Size and orientation from the start of a file.
 * { format, width, height, orientation } | { format, needMore: true } | { format, corrupt: true } | { format: null }
 */
export function readImageHeader(buf) {
  const format = sniffFormat(buf);
  if (format === 'png') {
    if (buf.length < 26 || buf.toString('latin1', 12, 16) !== 'IHDR') return { format, corrupt: true };
    const colorType = buf[25];
    return { format, width: buf.readUInt32BE(16), height: buf.readUInt32BE(20), orientation: 1, alphaChannel: colorType === 4 || colorType === 6 };
  }
  if (format !== 'jpeg') return { format };
  let orientation = 1;
  let i = 2;
  for (;;) {
    if (i + 4 > buf.length) return { format, needMore: true };
    if (buf[i] !== 0xff) return { format, corrupt: true };
    const marker = buf[i + 1];
    if (marker === 0xff) {
      i += 1;
      continue;
    }
    if (marker === 0xd8 || marker === 0x01 || (marker >= 0xd0 && marker <= 0xd7)) {
      i += 2;
      continue;
    }
    if (marker === 0xd9 || marker === 0xda) return { format, corrupt: true }; // image data before a frame header
    const len = buf.readUInt16BE(i + 2);
    if (len < 2) return { format, corrupt: true };
    const segStart = i + 4;
    const segEnd = i + 2 + len;
    const isFrame = marker >= 0xc0 && marker <= 0xcf && marker !== 0xc4 && marker !== 0xc8 && marker !== 0xcc;
    if (isFrame) {
      if (segStart + 5 > buf.length) return { format, needMore: true };
      const height = buf.readUInt16BE(segStart + 1);
      const width = buf.readUInt16BE(segStart + 3);
      if (!width || !height) return { format, corrupt: true };
      return { format, width, height, orientation };
    }
    if (marker === 0xe1) {
      if (segEnd > buf.length) return { format, needMore: true };
      const o = readExifOrientation(buf, segStart, segEnd);
      if (o != null) orientation = o;
    }
    i = segEnd;
  }
}

/** What the dry run decides for one listed object, given its header (or null). */
export function decide(object, header) {
  const extFormat = formatForExtension(extensionOf(object.path));
  const mimeImage = (object.mimetype ?? '').startsWith('image/');
  if (extFormat == null && !mimeImage) return { action: 'ignore' };
  if (extFormat === 'other-image') return { action: 'skip', reason: `format .${extensionOf(object.path)} is not resized` };
  if (!header || header.format == null) return { action: 'skip', reason: 'not a recognised image (failed to decode header)' };
  if (['gif', 'webp', 'heic', 'avif'].includes(header.format)) return { action: 'skip', reason: `bytes are ${header.format}, not resized` };
  if (header.corrupt || header.needMore) return { action: 'skip', reason: `${header.format} header could not be read (failed to decode)` };
  const expected = extFormat ?? (object.mimetype === 'image/png' ? 'png' : object.mimetype === 'image/jpeg' ? 'jpeg' : null);
  if (expected !== header.format) {
    return { action: 'skip', reason: `bytes are ${header.format} under a .${extensionOf(object.path) || '(no extension)'} name` };
  }
  const target = uploadResizeTarget({ width: header.width, height: header.height, exifOrientation: header.orientation });
  if (!target) return { action: 'ok' };
  return { action: 'resize', target };
}

/** A backup path under [root] for bucket/path; refuses traversal, maps Windows-invalid characters. */
export function backupPathFor(root, bucket, path) {
  const segments = path.split('/');
  if (segments.some((s) => s === '' || s === '.' || s === '..')) return null;
  const safe = segments.map((s) => s.replace(/[<>:"\\|?*\u0000-\u001f]/g, '_'));
  return join(root, bucket, ...safe);
}

export async function mapLimit(items, limit, fn) {
  const results = new Array(items.length);
  let next = 0;
  const workers = Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (next < items.length) {
      const i = next++;
      results[i] = await fn(items[i], i);
    }
  });
  await Promise.all(workers);
  return results;
}

// ---------------------------------------------------------------------------
// sharp (loaded only when resizing)
// ---------------------------------------------------------------------------

export function loadSharp() {
  const dir = process.env.MAINTENANCE_NODE_DIR || join(OUT_DIR, 'node');
  try {
    return createRequire(join(dir, 'noop.js'))('sharp');
  } catch {
    console.error(
      `Cannot load sharp from ${dir}. Install it (see --help, step 1):\n` +
        '  mkdir -p build/maintenance/node && cd build/maintenance/node && npm init -y && npm install sharp@0.34.5',
    );
    process.exit(2);
  }
}

/**
 * Resize one file's bytes. { action: 'resized', output, format, from, to }
 * or { action: 'skip', reason }.
 */
export async function resizeBuffer(sharp, input, { expectedFormat, maxEdge = MAX_EDGE }) {
  let meta;
  try {
    meta = await sharp(input, { failOn: 'error' }).metadata();
  } catch (e) {
    return { action: 'skip', reason: `failed to decode: ${e.message}` };
  }
  if (meta.format !== 'jpeg' && meta.format !== 'png') return { action: 'skip', reason: `bytes are ${meta.format}, not resized` };
  if (expectedFormat && meta.format !== expectedFormat) return { action: 'skip', reason: `bytes are ${meta.format}, expected ${expectedFormat}` };
  const orientation = meta.orientation ?? 1;
  const target = uploadResizeTarget({ width: meta.width, height: meta.height, maxEdge, exifOrientation: orientation });
  if (!target) return { action: 'skip', reason: `already within ${maxEdge} px (${meta.width}x${meta.height})` };

  let output;
  try {
    // rotate() with no angle bakes in the EXIF orientation and drops the tag;
    // no withMetadata(), so the orientation is not applied a second time.
    let pipeline = sharp(input, { failOn: 'error' }).rotate().resize(target.width, target.height, { fit: 'fill', kernel: 'lanczos3' });
    pipeline = meta.format === 'jpeg'
      ? pipeline.jpeg({ quality: JPEG_QUALITY })
      : pipeline.png({ compressionLevel: 9, adaptiveFiltering: true });
    output = await pipeline.toBuffer();
  } catch (e) {
    return { action: 'skip', reason: `failed to decode or encode: ${e.message}` };
  }
  const outMeta = await sharp(output).metadata();
  if (outMeta.format !== meta.format || outMeta.width !== target.width || outMeta.height !== target.height) {
    return { action: 'skip', reason: `result check failed: got ${outMeta.format} ${outMeta.width}x${outMeta.height}, wanted ${meta.format} ${target.width}x${target.height}` };
  }
  if (meta.hasAlpha && !outMeta.hasAlpha) return { action: 'skip', reason: 'result lost transparency' };
  return {
    action: 'resized',
    output,
    format: meta.format,
    from: { width: meta.width, height: meta.height, orientation },
    to: target,
  };
}

// ---------------------------------------------------------------------------
// Supabase access (fetch injected)
// ---------------------------------------------------------------------------

function headers(key, extra = {}) {
  return { apikey: key, Authorization: `Bearer ${key}`, ...extra };
}

async function download({ fetch, url, key, bucket, path, range }) {
  const res = await fetch(`${url}/storage/v1/object/${bucket}/${encodeKey(path)}`, {
    headers: headers(key, range ? { Range: `bytes=0-${range - 1}` } : {}),
  });
  if (!res.ok) throw new Error(`download ${bucket}/${path}: ${res.status} ${res.statusText}`);
  return Buffer.from(await res.arrayBuffer());
}

async function upload({ fetch, url, key, bucket, path, body, contentType, cacheControl }) {
  const res = await fetch(`${url}/storage/v1/object/${bucket}/${encodeKey(path)}`, {
    method: 'POST',
    headers: headers(key, {
      'Content-Type': contentType,
      'cache-control': cacheControl || 'max-age=3600',
      'x-upsert': 'true',
    }),
    body,
  });
  if (!res.ok) {
    const text = await res.text().catch(() => '');
    throw new Error(`upload ${bucket}/${path}: ${res.status} ${res.statusText} ${text.slice(0, 200)}`);
  }
}

async function headerFor({ fetch, url, key, bucket, object }) {
  let buf = await download({ fetch, url, key, bucket, path: object.path, range: HEADER_BYTES });
  let header = readImageHeader(buf);
  if (header.needMore && buf.length < object.size) {
    buf = await download({ fetch, url, key, bucket, path: object.path });
    header = readImageHeader(buf);
  }
  return header;
}

// ---------------------------------------------------------------------------
// Runs
// ---------------------------------------------------------------------------

export async function runDryRun({ fetch, url, key, buckets = BUCKETS, pageSize, log = console.log }) {
  const plan = { generated_at: new Date().toISOString(), max_edge: MAX_EDGE, buckets, candidates: [], skipped: [], within_limit: 0, ignored_non_images: 0, errors: [] };
  for (const bucket of buckets) {
    const objects = await listAllObjects({ fetch, url, key, bucket, pageSize });
    const images = [];
    for (const o of objects) {
      if (o.path.split('/').pop() === '.emptyFolderPlaceholder') continue;
      const first = decide(o, null);
      if (first.action === 'ignore') plan.ignored_non_images++;
      else if (first.action === 'skip' && formatForExtension(extensionOf(o.path)) === 'other-image') plan.skipped.push({ bucket, path: o.path, size: o.size, reason: first.reason });
      else images.push(o);
    }
    log(`${bucket}: ${objects.length} objects, reading ${images.length} image headers...`);
    await mapLimit(images, CONCURRENCY, async (o) => {
      let header;
      try {
        header = await headerFor({ fetch, url, key, bucket, object: o });
      } catch (e) {
        plan.errors.push({ bucket, path: o.path, error: e.message });
        return;
      }
      const d = decide(o, header);
      if (d.action === 'resize') {
        plan.candidates.push({ bucket, path: o.path, size: o.size, mimetype: o.mimetype, cache_control: o.cache_control, format: header.format, width: header.width, height: header.height, orientation: header.orientation, target: d.target, updated_at: o.updated_at });
      } else if (d.action === 'ok') plan.within_limit++;
      else if (d.action === 'skip') plan.skipped.push({ bucket, path: o.path, size: o.size, reason: d.reason });
    });
  }
  const order = (a, b) => a.bucket.localeCompare(b.bucket) || a.path.localeCompare(b.path);
  plan.candidates.sort(order);
  plan.skipped.sort(order);
  plan.candidate_bytes = plan.candidates.reduce((a, c) => a + c.size, 0);
  return plan;
}

export async function runApply({ fetch, url, key, plan, sharp, backupDir = BACKUP_DIR, limit, log = console.log }) {
  const list = limit ? plan.candidates.slice(0, limit) : plan.candidates;
  const summary = { ran_at: new Date().toISOString(), in_plan: plan.candidates.length, attempted: list.length, resized: [], skipped: [], failed: [], bytes_before: 0, bytes_after: 0 };
  for (const c of list) {
    const label = `${c.bucket}/${c.path}`;
    try {
      const backup = backupPathFor(backupDir, c.bucket, c.path);
      if (!backup) {
        summary.skipped.push({ path: label, reason: 'unsafe path for a backup' });
        continue;
      }
      const original = await download({ fetch, url, key, bucket: c.bucket, path: c.path });
      const expectedFormat = formatForExtension(extensionOf(c.path)) ?? c.format;
      const result = await resizeBuffer(sharp, original, { expectedFormat });
      if (result.action !== 'resized') {
        summary.skipped.push({ path: label, reason: result.reason });
        log(`  skip  ${label}: ${result.reason}`);
        continue;
      }
      if (!existsSync(backup)) {
        mkdirSync(dirname(backup), { recursive: true });
        writeFileSync(backup, original);
        if (statSync(backup).size !== original.length) throw new Error('backup write was short; not uploading');
      }
      const contentType = result.format === 'png' ? 'image/png' : 'image/jpeg';
      await upload({ fetch, url, key, bucket: c.bucket, path: c.path, body: result.output, contentType, cacheControl: c.cache_control });
      summary.bytes_before += original.length;
      summary.bytes_after += result.output.length;
      summary.resized.push({ path: label, from: `${result.from.width}x${result.from.height}`, orientation: result.from.orientation, to: `${result.to.width}x${result.to.height}`, bytes_before: original.length, bytes_after: result.output.length, backup });
      log(`  done  ${label}: ${result.from.width}x${result.from.height} -> ${result.to.width}x${result.to.height}, ${formatBytes(original.length)} -> ${formatBytes(result.output.length)}`);
    } catch (e) {
      summary.failed.push({ path: label, error: e.message });
      log(`  FAIL  ${label}: ${e.message}`);
    }
  }
  summary.bytes_saved = summary.bytes_before - summary.bytes_after;
  return summary;
}

// ---------------------------------------------------------------------------
// Self-check: real generated images and a fake storage API, no network
// ---------------------------------------------------------------------------

export async function selfCheck() {
  let passed = 0;
  const check = async (name, fn) => {
    await fn();
    passed++;
    console.log(`  ok  ${name}`);
  };
  const size = (t) => (t ? `${t.width}x${t.height}` : null);

  // The Dart assertions from reports/platform.md (2026-09-15), on the port.
  await check('sizing matches image_resize_rules.dart (dimensions)', () => {
    assert.equal(size(uploadResizeTarget({ width: 4608, height: 3456 })), '1600x1200');
    assert.equal(size(uploadResizeTarget({ width: 3456, height: 4608 })), '1200x1600');
    assert.equal(size(uploadResizeTarget({ width: 4000, height: 3000, maxEdge: 512 })), '512x384');
    assert.equal(size(uploadResizeTarget({ width: 3000, height: 3000 })), '1600x1600');
    assert.equal(size(uploadResizeTarget({ width: 4032, height: 1816 })), '1600x721');
    assert.equal(size(uploadResizeTarget({ width: 10000, height: 3 })), '1600x1');
  });
  await check('sizing: never upscale, invalid input', () => {
    assert.equal(uploadResizeTarget({ width: 800, height: 600 }), null);
    assert.equal(uploadResizeTarget({ width: 1600, height: 1200 }), null);
    assert.equal(size(uploadResizeTarget({ width: 1601, height: 1 })), '1600x1');
    assert.equal(uploadResizeTarget({ width: 0, height: 100 }), null);
  });
  await check('sizing: orientation swaps for 5-8 only', () => {
    assert.equal(size(uploadResizeTarget({ width: 4608, height: 3456, exifOrientation: 6 })), '1200x1600');
    assert.equal(size(uploadResizeTarget({ width: 4608, height: 3456, exifOrientation: 8 })), '1200x1600');
    assert.equal(size(uploadResizeTarget({ width: 4608, height: 3456, exifOrientation: 3 })), '1600x1200');
    for (let o = 1; o <= 8; o++) assert.equal(exifOrientationSwapsAxes(o), o >= 5);
  });
  await check('backup paths refuse traversal and map invalid characters', () => {
    assert.equal(backupPathFor('/b', 'post-media', 'a/../x.jpg'), null);
    assert.ok(backupPathFor('/b', 'post-media', 's/1_a:b?.jpg').endsWith('1_a_b_.jpg'));
  });

  const sharp = loadSharp();
  const dir = mkdtempSync(join(tmpdir(), 'resize-check-'));
  try {
    const solid = (w, h, rgb) => sharp({ create: { width: w, height: h, channels: 3, background: rgb } });
    const halves = async (w, h, left, right) => {
      const half = await solid(Math.floor(w / 2), h, right).png().toBuffer();
      return solid(w, h, left).composite([{ input: half, left: Math.floor(w / 2), top: 0 }]);
    };
    const red = { r: 220, g: 20, b: 20 };
    const blue = { r: 20, g: 20, b: 220 };
    const files = {};
    const save = (name, buf) => {
      files[name] = buf;
      writeFileSync(join(dir, name), buf);
    };
    save('landscape.jpg', await (await halves(3000, 2000, red, blue)).jpeg({ quality: 95 }).toBuffer());
    save('portrait.jpg', await solid(2000, 3000, red).jpeg().toBuffer());
    // Stored 3000x2000, left red / right blue, EXIF 6 (display = 90 degrees
    // clockwise): displayed 2000x3000 with red on top and blue at the bottom.
    save('oriented6.jpg', await (await halves(3000, 2000, red, blue)).jpeg({ quality: 95 }).withMetadata({ orientation: 6 }).toBuffer());
    const transparentLeft = await sharp({ create: { width: 2400, height: 1800, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } })
      .composite([{ input: await sharp({ create: { width: 1200, height: 1800, channels: 4, background: { r: 0, g: 200, b: 0, alpha: 1 } } }).png().toBuffer(), left: 1200, top: 0 }])
      .png()
      .toBuffer();
    save('alpha.png', transparentLeft);
    save('small.jpg', await solid(1200, 800, red).jpeg().toBuffer());
    save('edge.png', await solid(1600, 1200, blue).png().toBuffer());
    save('anim.gif', await solid(2000, 2000, red).gif().toBuffer());
    save('photo.webp', await solid(2000, 2000, red).webp().toBuffer());
    const heic = Buffer.alloc(64);
    heic.writeUInt32BE(24, 0);
    heic.write('ftypheic', 4, 'latin1');
    save('photo.heic', heic);
    save('corrupt.jpg', Buffer.concat([files['landscape.jpg'].subarray(0, 20), Buffer.alloc(2000, 0x41)]));
    // A readable header over a broken body: only decoding at --apply catches it.
    save('broken_body.jpg', Buffer.concat([files['landscape.jpg'].subarray(0, 1000), Buffer.alloc(5000, 0x41)]));
    save('jpeg_named.png', files['small.jpg'] && (await solid(2400, 1800, red).jpeg().toBuffer()));
    // A JPEG whose frame header sits after 70 KB of APP15 data: the 64 KB
    // range read is not enough and the whole file must be fetched.
    const big = files['landscape.jpg'];
    const pad = Buffer.alloc(4 + 65000);
    pad[0] = 0xff;
    pad[1] = 0xef;
    pad.writeUInt16BE(65002, 2);
    const pad2 = Buffer.from(pad);
    save('late_header.jpg', Buffer.concat([big.subarray(0, 2), pad, pad2, big.subarray(2)]));
    console.log(`      sample images written to ${dir}`);

    await check('header reader agrees with sharp on size and orientation', async () => {
      for (const name of ['landscape.jpg', 'portrait.jpg', 'oriented6.jpg', 'alpha.png', 'small.jpg', 'edge.png']) {
        const h = readImageHeader(files[name]);
        const m = await sharp(files[name]).metadata();
        assert.equal(`${h.width}x${h.height}/${h.orientation}`, `${m.width}x${m.height}/${m.orientation ?? 1}`, name);
      }
      assert.equal(readImageHeader(files['oriented6.jpg']).orientation, 6);
      assert.equal(readImageHeader(files['late_header.jpg'].subarray(0, HEADER_BYTES)).needMore, true);
      assert.equal(readImageHeader(files['late_header.jpg']).width, 3000);
    });

    await check('dry-run decisions per file', () => {
      const d = (name) => decide({ path: `s/${name}`, mimetype: null }, name.endsWith('.gif') || name.endsWith('.webp') || name.endsWith('.heic') ? null : readImageHeader(files[name]));
      assert.equal(size(d('landscape.jpg').target), '1600x1067');
      assert.equal(size(d('portrait.jpg').target), '1067x1600');
      assert.equal(size(d('oriented6.jpg').target), '1067x1600');
      assert.equal(size(d('alpha.png').target), '1600x1200');
      assert.equal(d('small.jpg').action, 'ok');
      assert.equal(d('edge.png').action, 'ok');
      assert.equal(d('anim.gif').action, 'skip');
      assert.equal(d('photo.webp').action, 'skip');
      assert.equal(d('photo.heic').action, 'skip');
      assert.equal(d('corrupt.jpg').action, 'skip');
      assert.match(d('jpeg_named.png').reason, /bytes are jpeg under a \.png name/);
      assert.equal(decide({ path: 's/clip.mp4', mimetype: 'video/mp4' }, null).action, 'ignore');
      assert.match(decide({ path: 's/x.jpg' }, readImageHeader(files['anim.gif'])).reason, /bytes are gif/);
    });

    const resized = {};
    for (const name of ['landscape.jpg', 'portrait.jpg', 'oriented6.jpg', 'alpha.png']) {
      resized[name] = await resizeBuffer(sharp, files[name], { expectedFormat: name.endsWith('.png') ? 'png' : 'jpeg' });
      writeFileSync(join(dir, `resized_${name}`), resized[name].output);
    }
    await check('resize: landscape and portrait keep aspect at 1600', async () => {
      assert.equal(size(resized['landscape.jpg'].to), '1600x1067');
      assert.equal(size(resized['portrait.jpg'].to), '1067x1600');
      const m = await sharp(resized['landscape.jpg'].output).metadata();
      assert.equal(`${m.format} ${m.width}x${m.height}`, 'jpeg 1600x1067');
    });
    await check('resize: EXIF 6 is applied once (red on top, blue at the bottom, no tag left)', async () => {
      const out = resized['oriented6.jpg'].output;
      const m = await sharp(out).metadata();
      assert.equal(`${m.width}x${m.height}`, '1067x1600');
      assert.ok(m.orientation == null || m.orientation === 1, `orientation tag left: ${m.orientation}`);
      const { data, info } = await sharp(out).raw().toBuffer({ resolveWithObject: true });
      const px = (x, y) => [...data.subarray((y * info.width + x) * info.channels, (y * info.width + x) * info.channels + 3)];
      const top = px(533, 100);
      const bottom = px(533, 1500);
      assert.ok(top[0] > 150 && top[2] < 80, `top should be red, got ${top}`);
      assert.ok(bottom[2] > 150 && bottom[0] < 80, `bottom should be blue, got ${bottom}`);
    });
    await check('resize: PNG stays PNG and keeps transparency', async () => {
      const out = resized['alpha.png'].output;
      const { data, info } = await sharp(out).raw().toBuffer({ resolveWithObject: true });
      assert.equal(info.channels, 4);
      assert.equal(`${info.width}x${info.height}`, '1600x1200');
      assert.equal((await sharp(out).metadata()).format, 'png');
      assert.equal(data[(600 * 1600 + 100) * 4 + 3], 0, 'left side should be transparent');
      assert.equal(data[(600 * 1600 + 1500) * 4 + 3], 255, 'right side should be opaque');
      assert.ok(data[(600 * 1600 + 1500) * 4 + 1] > 150, 'right side should be green');
    });
    await check('resize: skips small, GIF, WebP, HEIC, corrupt and mismatched files', async () => {
      assert.match((await resizeBuffer(sharp, files['small.jpg'], { expectedFormat: 'jpeg' })).reason, /already within/);
      assert.match((await resizeBuffer(sharp, files['anim.gif'], {})).reason, /bytes are gif/);
      assert.match((await resizeBuffer(sharp, files['photo.webp'], {})).reason, /bytes are webp/);
      assert.match((await resizeBuffer(sharp, files['photo.heic'], {})).reason, /failed to decode|bytes are heif/);
      assert.match((await resizeBuffer(sharp, files['corrupt.jpg'], { expectedFormat: 'jpeg' })).reason, /failed to decode/);
      assert.match((await resizeBuffer(sharp, files['jpeg_named.png'], { expectedFormat: 'png' })).reason, /expected png/);
    });

    // Fake storage: listing, range and full downloads, upserted uploads.
    const store = new Map();
    const put = (bucket, path, buf, mimetype) => store.set(`${bucket}/${path}`, { buf, mimetype, cache: 'max-age=3600' });
    put('store-images', 'stores/s1/store_image.jpg', files['oriented6.jpg'], 'image/jpeg');
    put('store-images', 'stores/s2/store_image.png', files['alpha.png'], 'image/png');
    put('product-images', '1726_small.jpg', files['small.jpg'], 'image/jpeg');
    put('product-images', 's1/u1_late header.jpg', files['late_header.jpg'], 'image/jpeg');
    put('product-images', '1727_anim.gif', files['anim.gif'], 'image/gif');
    put('product-images', '1728_old.png', files['jpeg_named.png'], 'image/png');
    put('post-media', 's1/p1/1_front.jpg', files['landscape.jpg'], 'image/jpeg');
    put('post-media', 's1/p2/2_clip.mp4', Buffer.alloc(100), 'video/mp4');
    put('post-media', 's1/p3/3_broken.jpg', files['corrupt.jpg'], 'image/jpeg');
    put('post-media', 's1/p4/4_broken_body.jpg', files['broken_body.jpg'], 'image/jpeg');
    const uploads = [];
    let rangeCalls = 0;
    const fake = async (href, init = {}) => {
      const u = new URL(href);
      const ok = (body, extra = {}) => ({ ok: true, status: 200, statusText: 'OK', json: async () => body, text: async () => '', arrayBuffer: async () => body, ...extra });
      if (u.pathname.startsWith('/storage/v1/object/list/')) {
        const bucket = u.pathname.split('/').pop();
        const { prefix, limit, offset } = JSON.parse(init.body);
        const entries = new Map();
        for (const [full, v] of store) {
          if (!full.startsWith(`${bucket}/${prefix}`)) continue;
          const rest = full.substring(bucket.length + 1 + prefix.length);
          const slash = rest.indexOf('/');
          if (slash >= 0) entries.set(rest.substring(0, slash), { name: rest.substring(0, slash), id: null });
          else entries.set(rest, { name: rest, id: 'x', created_at: '2026-09-01T00:00:00Z', updated_at: '2026-09-01T00:00:00Z', metadata: { size: v.buf.length, mimetype: v.mimetype, cacheControl: v.cache } });
        }
        return ok([...entries.values()].sort((a, b) => a.name.localeCompare(b.name)).slice(offset, offset + limit));
      }
      const m = u.pathname.match(/^\/storage\/v1\/object\/([^/]+)\/(.+)$/);
      if (m) {
        const id = `${m[1]}/${m[2].split('/').map(decodeURIComponent).join('/')}`;
        if ((init.method ?? 'GET') === 'GET') {
          const v = store.get(id);
          if (!v) return { ok: false, status: 404, statusText: 'Not Found' };
          const range = init.headers?.Range?.match(/bytes=0-(\d+)/);
          if (range) rangeCalls++;
          const body = range ? v.buf.subarray(0, Number(range[1]) + 1) : v.buf;
          return ok(body.buffer.slice(body.byteOffset, body.byteOffset + body.length), { status: range ? 206 : 200 });
        }
        assert.equal(init.headers['x-upsert'], 'true');
        uploads.push({ id, type: init.headers['Content-Type'], cache: init.headers['cache-control'], size: init.body.length });
        store.set(id, { buf: Buffer.from(init.body), mimetype: init.headers['Content-Type'], cache: init.headers['cache-control'] });
        return ok({ Key: id });
      }
      throw new Error(`unexpected ${href}`);
    };

    const base = 'https://abc.supabase.co';
    const plan = await runDryRun({ fetch: fake, url: base, key: 'k', pageSize: 2, log: () => {} });
    await check('dry run over a fake bucket finds five oversized headers', () => {
      assert.deepEqual(plan.candidates.map((c) => `${c.bucket}/${c.path} ${c.width}x${c.height}/${c.orientation} -> ${size(c.target)}`), [
        'post-media/s1/p1/1_front.jpg 3000x2000/1 -> 1600x1067',
        'post-media/s1/p4/4_broken_body.jpg 3000x2000/1 -> 1600x1067',
        'product-images/s1/u1_late header.jpg 3000x2000/1 -> 1600x1067',
        'store-images/stores/s1/store_image.jpg 3000x2000/6 -> 1067x1600',
        'store-images/stores/s2/store_image.png 2400x1800/1 -> 1600x1200',
      ]);
      assert.equal(plan.within_limit, 1);
      assert.equal(plan.ignored_non_images, 1);
      assert.deepEqual(plan.skipped.map((s) => s.path), ['s1/p3/3_broken.jpg', '1727_anim.gif', '1728_old.png']);
      assert.equal(plan.errors.length, 0);
    });
    for (const s of plan.skipped) console.log(`      skipped ${s.bucket}/${s.path}: ${s.reason}`);

    const backupDir = join(dir, 'originals');
    const summary = await runApply({ fetch: fake, url: base, key: 'k', plan, sharp, backupDir, log: () => {} });
    await check('apply uploads to the same paths with upsert, backs up originals, keeps types', async () => {
      assert.equal(summary.resized.length, 4);
      assert.equal(summary.failed.length, 0);
      assert.deepEqual(summary.skipped.map((x) => x.path), ['post-media/s1/p4/4_broken_body.jpg']);
      assert.match(summary.skipped[0].reason, /failed to decode/);
      assert.equal(existsSync(join(backupDir, 'post-media', 's1', 'p4', '4_broken_body.jpg')), false);
      assert.deepEqual(uploads.map((x) => `${x.id} ${x.type} ${x.cache}`).sort(), [
        'post-media/s1/p1/1_front.jpg image/jpeg max-age=3600',
        'product-images/s1/u1_late header.jpg image/jpeg max-age=3600',
        'store-images/stores/s1/store_image.jpg image/jpeg max-age=3600',
        'store-images/stores/s2/store_image.png image/png max-age=3600',
      ]);
      const backup = readFileSync(join(backupDir, 'store-images', 'stores', 's2', 'store_image.png'));
      assert.ok(backup.equals(files['alpha.png']));
      const now = await sharp(store.get('store-images/stores/s1/store_image.jpg').buf).metadata();
      assert.equal(`${now.width}x${now.height}`, '1067x1600');
      assert.ok(summary.bytes_saved > 0);
    });
    for (const x of summary.skipped) console.log(`      apply skipped ${x.path}: ${x.reason}`);
    console.log(`      apply: ${summary.resized.length} resized, ${formatBytes(summary.bytes_before)} -> ${formatBytes(summary.bytes_after)} (saved ${formatBytes(summary.bytes_saved)})`);
    for (const r of summary.resized) console.log(`      ${r.path}: ${r.from}/${r.orientation} -> ${r.to}, ${r.bytes_before} -> ${r.bytes_after} B`);

    const again = await runApply({ fetch: fake, url: base, key: 'k', plan, sharp, backupDir, log: () => {} });
    await check('a second apply skips files already resized and keeps the first backups', () => {
      assert.equal(again.resized.length, 0);
      assert.equal(again.skipped.length, 5);
      assert.ok(readFileSync(join(backupDir, 'post-media', 's1', 'p1', '1_front.jpg')).equals(files['landscape.jpg']));
    });
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
  console.log(`self-check: ${passed} passed, 0 failed`);
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

function printHelp() {
  const text = readFileSync(fileURLToPath(import.meta.url), 'utf8').split('\n');
  const end = text.findIndex((l) => l.startsWith('import '));
  console.log(text.slice(1, end).map((l) => l.replace(/^\/\/ ?/, '')).join('\n'));
}

function requireEnv() {
  const url = (process.env.SUPABASE_URL ?? '').trim().replace(/\/+$/, '');
  const key = (process.env.SUPABASE_SERVICE_ROLE_KEY ?? '').trim();
  if (!url || !key) {
    console.error('Refusing to run: set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in the environment (see --help).');
    process.exit(2);
  }
  if (!/^https:\/\//.test(url)) {
    console.error('Refusing to run: SUPABASE_URL must start with https://');
    process.exit(2);
  }
  return { url, key };
}

function flagValue(argv, name) {
  const i = argv.indexOf(name);
  return i >= 0 ? argv[i + 1] : undefined;
}

async function main(argv) {
  if (argv.includes('--help') || argv.includes('-h')) return printHelp();
  if (argv.includes('--self-check')) return selfCheck();
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--limit' || argv[i] === '--bucket') i++;
    else if (argv[i] !== '--apply') {
      console.error(`unknown argument: ${argv[i]} (see --help)`);
      process.exit(2);
    }
  }
  const bucket = flagValue(argv, '--bucket');
  if (bucket && !BUCKETS.includes(bucket)) {
    console.error(`--bucket must be one of ${BUCKETS.join(', ')}`);
    process.exit(2);
  }
  const { url, key } = requireEnv();
  mkdirSync(OUT_DIR, { recursive: true });

  if (argv.includes('--apply')) {
    if (!existsSync(PLAN_FILE)) {
      console.error(`No plan at ${PLAN_FILE}. Run the dry run first.`);
      process.exit(2);
    }
    const sharp = loadSharp();
    const plan = JSON.parse(readFileSync(PLAN_FILE, 'utf8'));
    if (bucket) plan.candidates = plan.candidates.filter((c) => c.bucket === bucket);
    const limit = Number(flagValue(argv, '--limit')) || undefined;
    console.log(`Plan from ${plan.generated_at}: ${plan.candidates.length} candidates${limit ? `, applying the first ${limit}` : ''}.`);
    const summary = await runApply({ fetch, url, key, plan, sharp, limit });
    console.log(`resized ${summary.resized.length}, skipped ${summary.skipped.length}, failed ${summary.failed.length}`);
    console.log(`bytes: ${formatBytes(summary.bytes_before)} -> ${formatBytes(summary.bytes_after)}, saved ${formatBytes(summary.bytes_saved)}`);
    console.log(`originals backed up under ${BACKUP_DIR}`);
    writeFileSync(APPLIED_FILE, JSON.stringify(summary, null, 2));
    console.log(`Wrote ${APPLIED_FILE}`);
    if (summary.failed.length) process.exitCode = 1;
    return;
  }

  const plan = await runDryRun({ fetch, url, key, buckets: bucket ? [bucket] : BUCKETS });
  for (const c of plan.candidates) {
    console.log(`  ${c.bucket}/${c.path}  ${c.width}x${c.height}${c.orientation !== 1 ? ` (EXIF ${c.orientation})` : ''} -> ${c.target.width}x${c.target.height}  ${formatBytes(c.size)}`);
  }
  for (const s of plan.skipped) console.log(`  skip  ${s.bucket}/${s.path}: ${s.reason}`);
  for (const e of plan.errors) console.log(`  error ${e.bucket}/${e.path}: ${e.error}`);
  console.log(`candidates: ${plan.candidates.length} (${formatBytes(plan.candidate_bytes)}); within 1600 px: ${plan.within_limit}; skipped: ${plan.skipped.length}; errors: ${plan.errors.length}; non-images ignored: ${plan.ignored_non_images}`);
  writeFileSync(PLAN_FILE, JSON.stringify(plan, null, 2));
  console.log(`Wrote ${PLAN_FILE}. Nothing was changed. Run with --apply --limit 3 to try a few.`);
}

const invokedDirectly =
  process.argv[1] && resolve(process.argv[1]).toLowerCase() === fileURLToPath(import.meta.url).toLowerCase();
if (invokedDirectly) {
  main(process.argv.slice(2)).catch((e) => {
    console.error(`Failed: ${e.message}`);
    process.exit(1);
  });
}
