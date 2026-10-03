#!/usr/bin/env node
// check_so_alignment.mjs - does this build satisfy Android's 16 KB page-size
// requirement? (platform team, 2026-09-27)
//
// Android 15 can run with 16 KB memory pages, and Google Play requires that
// apps targeting API 35+ work on such a device. Two separate things have to be
// true, and only one of them is about the zip:
//
//   1. ELF: every PT_LOAD segment of every .so must have p_align >= 16384.
//      This is baked in by whoever compiled the library (the Flutter engine,
//      a plugin's prebuilt AAR), not by Gradle. This is the check Play runs.
//   2. Zip: in an APK that the device installs, each .so must be STORED
//      (uncompressed, so it can be mapped straight from the file) and start at
//      an offset that is a multiple of 16384. AGP 8.5+ does this for us. An
//      .aab is not installed, so its own entries are compressed and their
//      offsets mean nothing - bundletool/Play re-align when they generate the
//      APKs. For a bundle, only check 1 applies.
//
// Usage (Node 22; `dart`/`zipalign` not needed):
//
//   node tool/check_so_alignment.mjs                     # the last build's outputs
//   node tool/check_so_alignment.mjs build/app/outputs/bundle/release/app-release.aab
//   node tool/check_so_alignment.mjs <any .apk|.aab|.so|directory>
//   node tool/check_so_alignment.mjs --self-check        # test the ELF parser
//
// Exit code 0 = every library passes, 1 = a failure or nothing to check.
// Run it from the repo root. It only reads files.

import { readFileSync, existsSync, statSync, readdirSync } from 'node:fs';
import { inflateRawSync } from 'node:zlib';
import { join } from 'node:path';

const PAGE = 16384;

const DEFAULT_PATHS = [
  'build/app/outputs/bundle/release/app-release.aab',
  'build/app/outputs/apk/release/app-release.apk',
  'build/app/outputs/flutter-apk/app-release.apk',
  'android/app/build/outputs/bundle/release/app-release.aab',
  'android/app/build/outputs/apk/release/app-release.apk',
  'android/app/build/intermediates/stripped_native_libs/release/stripReleaseDebugSymbols/out/lib',
];

// --- ELF -------------------------------------------------------------------

/** PT_LOAD alignments of an ELF image held in a Buffer. */
function elfLoadSegments(buf) {
  if (buf.length < 64) return { error: 'too short to be an ELF' };
  if (buf.readUInt32BE(0) !== 0x7f454c46) return { error: 'not an ELF (bad magic)' };
  const is64 = buf[4] === 2;
  const phoff = is64 ? Number(buf.readBigUInt64LE(0x20)) : buf.readUInt32LE(0x1c);
  const phentsize = buf.readUInt16LE(is64 ? 0x36 : 0x2a);
  const phnum = buf.readUInt16LE(is64 ? 0x38 : 0x2c);
  if (!phentsize || !phnum || phoff + phentsize * phnum > buf.length) {
    return { error: 'program header table out of range' };
  }
  const loads = [];
  for (let i = 0; i < phnum; i++) {
    const o = phoff + i * phentsize;
    if (buf.readUInt32LE(o) !== 1) continue; // PT_LOAD
    const align = is64
      ? Number(buf.readBigUInt64LE(o + 48))
      : buf.readUInt32LE(o + 28);
    loads.push(align);
  }
  return { is64, loads };
}

// --- zip -------------------------------------------------------------------

/** Entries of a zip, with the offset and bytes of each one. */
function zipEntries(buf) {
  let eocd = -1;
  const floor = Math.max(0, buf.length - 70000);
  for (let i = buf.length - 22; i >= floor; i--) {
    if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
  }
  if (eocd < 0) throw new Error('no end-of-central-directory record; not a zip?');
  let p = buf.readUInt32LE(eocd + 16);
  const count = buf.readUInt16LE(eocd + 10);
  const out = [];
  for (let i = 0; i < count; i++) {
    if (buf.readUInt32LE(p) !== 0x02014b50) break;
    const method = buf.readUInt16LE(p + 10);
    const csize = buf.readUInt32LE(p + 20);
    const nameLen = buf.readUInt16LE(p + 28);
    const extraLen = buf.readUInt16LE(p + 30);
    const cmtLen = buf.readUInt16LE(p + 32);
    const lho = buf.readUInt32LE(p + 42);
    const name = buf.toString('utf8', p + 46, p + 46 + nameLen);
    const dataOff = lho + 30 + buf.readUInt16LE(lho + 26) + buf.readUInt16LE(lho + 28);
    out.push({ name, method, csize, dataOff });
    p += 46 + nameLen + extraLen + cmtLen;
  }
  return out;
}

function entryBytes(buf, e) {
  const raw = buf.subarray(e.dataOff, e.dataOff + e.csize);
  return e.method === 0 ? raw : inflateRawSync(raw);
}

// --- reporting -------------------------------------------------------------

let failures = 0;
let checked = 0;

function reportElf(label, bytes) {
  checked++;
  const r = elfLoadSegments(bytes);
  if (r.error) {
    failures++;
    console.log(`  FAIL ${label}: ${r.error}`);
    return;
  }
  if (!r.loads.length) {
    failures++;
    console.log(`  FAIL ${label}: no PT_LOAD segment`);
    return;
  }
  const min = Math.min(...r.loads);
  const ok = min >= PAGE;
  if (!ok) failures++;
  console.log(
    `  ${ok ? 'ok  ' : 'FAIL'} ${label}: ${r.loads.length} PT_LOAD, ` +
    `p_align [${r.loads.map((a) => a / 1024 + 'K').join(', ')}], min ${min / 1024}K` +
    (ok ? '' : ` - needs >= ${PAGE / 1024}K`),
  );
}

function checkArchive(path) {
  const buf = readFileSync(path);
  const isApk = path.toLowerCase().endsWith('.apk');
  const sos = zipEntries(buf).filter((e) => e.name.endsWith('.so'));
  console.log(`${path} (${buf.length} bytes, ${sos.length} native librar${sos.length === 1 ? 'y' : 'ies'})`);
  if (!sos.length) {
    failures++;
    console.log('  FAIL no .so entries at all - wrong file, or the libraries did not get packaged');
    return;
  }
  for (const e of sos) {
    if (isApk) {
      const stored = e.method === 0;
      const aligned = e.dataOff % PAGE === 0;
      if (!stored || !aligned) failures++;
      console.log(
        `  ${stored && aligned ? 'ok  ' : 'FAIL'} ${e.name}: zip ` +
        `${stored ? 'STORED' : 'DEFLATED'}, data offset ${e.dataOff}` +
        ` (offset % ${PAGE} = ${e.dataOff % PAGE})`,
      );
    }
    reportElf(e.name, entryBytes(buf, e));
  }
  if (!isApk) {
    console.log('  note: .aab entries are compressed by design; zip alignment is bundletool\'s job, so only the ELF check above applies.');
  }
}

function checkDir(dir) {
  const stack = [dir];
  const found = [];
  while (stack.length) {
    const d = stack.pop();
    for (const name of readdirSync(d)) {
      const p = join(d, name);
      if (statSync(p).isDirectory()) stack.push(p);
      else if (name.endsWith('.so')) found.push(p);
    }
  }
  console.log(`${dir} (${found.length} .so on disk)`);
  if (!found.length) failures++;
  for (const p of found) reportElf(p.slice(dir.length + 1), readFileSync(p));
}

function checkPath(path) {
  if (statSync(path).isDirectory()) return checkDir(path);
  const lower = path.toLowerCase();
  if (lower.endsWith('.apk') || lower.endsWith('.aab') || lower.endsWith('.zip')) return checkArchive(path);
  if (lower.endsWith('.so')) {
    console.log(path);
    return reportElf(path.split(/[\\/]/).pop(), readFileSync(path));
  }
  failures++;
  console.log(`${path}: not an .apk, .aab, .so or directory`);
}

// --- self-check ------------------------------------------------------------

function selfCheck() {
  // A synthetic 64-bit ELF with two PT_LOAD segments, aligned 16K and 64K, and
  // one PT_DYNAMIC that must be ignored.
  const phentsize = 56;
  const phoff = 64;
  const buf = Buffer.alloc(phoff + phentsize * 3);
  buf.writeUInt32BE(0x7f454c46, 0);
  buf[4] = 2; // 64-bit
  buf.writeBigUInt64LE(BigInt(phoff), 0x20);
  buf.writeUInt16LE(phentsize, 0x36);
  buf.writeUInt16LE(3, 0x38);
  const put = (i, type, align) => {
    const o = phoff + i * phentsize;
    buf.writeUInt32LE(type, o);
    buf.writeBigUInt64LE(BigInt(align), o + 48);
  };
  put(0, 1, 16384);
  put(1, 1, 65536);
  put(2, 2, 8); // PT_DYNAMIC, ignored
  const r = elfLoadSegments(buf);
  const expect = (cond, what) => {
    console.log(`  ${cond ? 'ok  ' : 'FAIL'} ${what}`);
    if (!cond) failures++;
  };
  console.log('--self-check');
  expect(!r.error, 'parses a synthetic ELF64');
  expect(r.loads.length === 2, 'reads 2 PT_LOAD segments and skips PT_DYNAMIC');
  expect(r.loads[0] === 16384 && r.loads[1] === 65536, 'reads p_align 16K and 64K');
  expect(Math.min(...r.loads) >= PAGE, '16K and 64K both satisfy the 16 KB rule');
  expect(elfLoadSegments(Buffer.alloc(64)).error !== undefined, 'rejects a non-ELF buffer');
  expect(elfLoadSegments(Buffer.alloc(8)).error !== undefined, 'rejects a short buffer');
}

// --- main ------------------------------------------------------------------

const args = process.argv.slice(2);
if (args.includes('--self-check')) {
  selfCheck();
} else {
  const targets = args.length ? args : DEFAULT_PATHS.filter((p) => existsSync(p));
  if (!targets.length) {
    console.log('nothing to check. Build an .aab or .apk first, or pass a path.');
    console.log('tried: ' + DEFAULT_PATHS.join(', '));
    process.exit(1);
  }
  for (const t of targets) {
    if (!existsSync(t)) {
      failures++;
      console.log(`${t}: does not exist`);
      continue;
    }
    checkPath(t);
  }
  console.log(`\n${checked} librar${checked === 1 ? 'y' : 'ies'} checked, ${failures} failure${failures === 1 ? '' : 's'}`);
}
process.exit(failures ? 1 : 0);
