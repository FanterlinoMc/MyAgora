#!/usr/bin/env node
// One-off maintenance: find (and, when asked, delete) files in the `post-media`
// storage bucket that no `posts` row references. Platform team, 2026-09-17
// (CTO-approved, STATUS 1.7).
//
// WHAT COUNTS AS AN ORPHAN
//   An object in `post-media` whose key appears in no `posts` row. Every column
//   of every row is read (`select=*`) and every string in it is checked, in
//   every shape the app has stored: a full public URL, a signed or render URL,
//   `storage/v1/object/public/<bucket>/<key>`, `<bucket>/<key>` and a bare key.
//   Query strings are dropped and percent-encoding is decoded. The bucket a URL
//   names is ignored (the legacy `posts` bucket counts too), which errs toward
//   keeping files. As a last check, an object is kept when its key occurs
//   anywhere in the rows' text.
//   Assumption: only `posts` references post-media (`post_from.dart` is the one
//   writer, 2026-09-17). If another table ever stores post-media URLs, this
//   tool must read it too, or it will delete that table's files.
//   Not swept: the legacy `posts` bucket, and `.emptyFolderPlaceholder` files.
//
// GRACE PERIOD
//   An object created or updated in the last 24 hours is never listed or
//   deleted: the composer uploads the file before it saves the post row.
//
// RUN STEPS (lead or CTO; Node 22, no npm packages needed)
//   Run this before tool/resize_existing_photos.mjs --apply: a resized file counts
//   as touched, so the grace period would hide resized orphans for a day.
//   1. From the repo root, in Git Bash:
//        export SUPABASE_URL='https://<project>.supabase.co'
//        export SUPABASE_SERVICE_ROLE_KEY='<service role key>'   # never commit it
//      PowerShell:  $env:SUPABASE_URL = '...'; $env:SUPABASE_SERVICE_ROLE_KEY = '...'
//   2. Dry run (the default; changes nothing):
//        node tool/sweep_orphaned_post_media.mjs
//      Prints object, reference and orphan counts, total bytes and a sample,
//      and writes build/maintenance/orphaned_post_media.json (build/ is
//      gitignored). Read the sample: open a few of the URLs and confirm no live
//      post shows them.
//   3. Delete, only after reading the dry run:
//        node tool/sweep_orphaned_post_media.mjs --delete
//      Deletes only the objects listed in that JSON, after re-listing the bucket
//      and re-reading every post: an object is skipped if it is gone, is now
//      referenced, or was touched in the last 24 hours. Deletes in batches of
//      100, prints a summary and writes
//      build/maintenance/orphaned_post_media.deleted.json.
//      There is no undo: Storage has no trash. Take a copy first if in doubt.
//
// FLAGS
//   (none)          dry run
//   --delete        delete the orphans listed in the dry-run JSON (re-checked)
//   --force-ratio   allow --delete even when over half the bucket looks
//                   orphaned (normally refused: that shape means the matcher
//                   is wrong, not that the bucket is dirty)
//   --sample <n>    how many orphans the dry run prints (default 15)
//   --self-check    run the offline checks (fake bucket and post rows; no
//                   network, no environment variables)
//   --help          print this header
//
// Refuses to run (other than --self-check/--help) without SUPABASE_URL and
// SUPABASE_SERVICE_ROLE_KEY. The key is sent only as request headers to
// SUPABASE_URL and is never printed or written to a file.

import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';

export const BUCKET = 'post-media';
export const POST_MEDIA_BUCKETS = ['post-media', 'posts'];
export const GRACE_MS = 24 * 60 * 60 * 1000;
export const LIST_PAGE = 1000;
export const POSTS_PAGE = 1000;
export const DELETE_BATCH = 100;
const PLACEHOLDER = '.emptyFolderPlaceholder';

const TOOL_DIR = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(TOOL_DIR, '..');
const OUT_DIR = join(REPO_ROOT, 'build', 'maintenance');
const PLAN_FILE = join(OUT_DIR, 'orphaned_post_media.json');
const DELETED_FILE = join(OUT_DIR, 'orphaned_post_media.deleted.json');

// ---------------------------------------------------------------------------
// Pure logic
// ---------------------------------------------------------------------------

function safeDecode(text) {
  try {
    return decodeURIComponent(text);
  } catch {
    return text;
  }
}

/** Object keys a stored value may point at. Empty when it cannot be one. */
export function referenceKeys(value, buckets = POST_MEDIA_BUCKETS) {
  let raw = String(value ?? '').trim();
  if (!raw || raw === 'null') return [];
  if (raw.startsWith('data:') || raw.startsWith('blob:')) return [];
  raw = raw.split(/[?#]/)[0];

  const keys = new Set();
  const add = (k) => {
    const trimmed = k.replace(/^\/+/, '');
    if (!trimmed) return;
    keys.add(trimmed);
    keys.add(safeDecode(trimmed));
  };

  const storage = raw.match(
    /(?:^|\/)storage\/v1\/(?:object|render\/image)\/(?:(?:public|authenticated|sign)\/)?([^/]+)\/(.+)$/,
  );
  if (storage) {
    add(storage[2]);
    return [...keys];
  }
  if (/^[a-z][a-z0-9+.-]*:/i.test(raw)) return []; // another URL: not storage
  if (/\s/.test(raw.trim()) && !raw.includes('/')) return [];
  const bare = raw.replace(/^\/+/, '');
  for (const bucket of buckets) {
    if (bare.startsWith(`${bucket}/`)) add(bare.substring(bucket.length + 1));
  }
  add(bare);
  return [...keys];
}

/** Every string leaf of a row, with JSON-in-a-string and URLs in text opened. */
export function collectStrings(value, out = []) {
  if (value == null) return out;
  if (typeof value === 'string') {
    out.push(value);
    const t = value.trim();
    if ((t.startsWith('[') || t.startsWith('{')) && t.length < 1_000_000) {
      try {
        collectStrings(JSON.parse(t), out);
      } catch {
        /* not JSON */
      }
    }
    for (const m of value.matchAll(/https?:\/\/[^\s"'<>)\]]+/g)) {
      if (m[0] !== value) out.push(m[0]);
    }
    return out;
  }
  if (Array.isArray(value)) {
    for (const v of value) collectStrings(v, out);
    return out;
  }
  if (typeof value === 'object') {
    for (const v of Object.values(value)) collectStrings(v, out);
    return out;
  }
  out.push(String(value));
  return out;
}

export function buildReferenceIndex(rows) {
  const keys = new Set();
  const strings = [];
  for (const row of rows) {
    for (const s of collectStrings(row)) {
      strings.push(s);
      for (const k of referenceKeys(s)) keys.add(k);
    }
  }
  return { keys, haystack: strings.join('\n'), rowCount: rows.length };
}

export function encodeKey(key) {
  return key.split('/').map(encodeURIComponent).join('/');
}

export function isReferenced(key, index) {
  if (index.keys.has(key)) return true;
  return index.haystack.includes(key) || index.haystack.includes(encodeKey(key));
}

/** Most recent time the object was created, replaced or modified (ms). */
export function lastTouchedMs(object) {
  const times = [object.created_at, object.updated_at, object.last_modified]
    .map((t) => (t ? Date.parse(t) : NaN))
    .filter((t) => Number.isFinite(t));
  // No timestamp at all: treat as brand new, so it is never deleted.
  return times.length ? Math.max(...times) : Number.POSITIVE_INFINITY;
}

export function isWithinGrace(object, nowMs, graceMs = GRACE_MS) {
  return nowMs - lastTouchedMs(object) < graceMs;
}

export function classifyObjects(objects, index, nowMs, graceMs = GRACE_MS) {
  const referenced = [];
  const young = [];
  const orphans = [];
  for (const o of objects) {
    if (o.path.split('/').pop() === PLACEHOLDER) continue;
    if (isReferenced(o.path, index)) referenced.push(o);
    else if (isWithinGrace(o, nowMs, graceMs)) young.push(o);
    else orphans.push(o);
  }
  return { referenced, young, orphans };
}

/** Reasons to refuse deleting. Empty means go. */
export function deleteRefusals({ postRows, referenceKeyCount, objectCount, orphanCount, forceRatio }) {
  const reasons = [];
  if (postRows === 0) reasons.push('the posts read returned no rows');
  if (referenceKeyCount === 0) reasons.push('no post row references any file');
  if (!forceRatio && objectCount >= 10 && orphanCount * 2 > objectCount) {
    reasons.push(
      `${orphanCount} of ${objectCount} objects look orphaned (over half); check the matcher, or pass --force-ratio`,
    );
  }
  return reasons;
}

export function formatBytes(n) {
  if (n < 1024) return `${n} B`;
  if (n < 1024 * 1024) return `${(n / 1024).toFixed(1)} KB`;
  if (n < 1024 * 1024 * 1024) return `${(n / 1024 / 1024).toFixed(1)} MB`;
  return `${(n / 1024 / 1024 / 1024).toFixed(2)} GB`;
}

// ---------------------------------------------------------------------------
// Supabase access (fetch is injected so the self-check can fake it)
// ---------------------------------------------------------------------------

function headers(key, extra = {}) {
  return { apikey: key, Authorization: `Bearer ${key}`, ...extra };
}

async function failText(res) {
  const body = await res.text().catch(() => '');
  return `${res.status} ${res.statusText} ${body.slice(0, 300)}`;
}

/** Every object under [prefix], walking folders. Paths are full keys. */
export async function listAllObjects({ fetch, url, key, bucket, prefix = '', pageSize = LIST_PAGE }) {
  const objects = [];
  const queue = [prefix];
  while (queue.length) {
    const folder = queue.shift();
    for (let offset = 0; ; offset += pageSize) {
      const res = await fetch(`${url}/storage/v1/object/list/${bucket}`, {
        method: 'POST',
        headers: headers(key, { 'Content-Type': 'application/json' }),
        body: JSON.stringify({
          prefix: folder,
          limit: pageSize,
          offset,
          sortBy: { column: 'name', order: 'asc' },
        }),
      });
      if (!res.ok) throw new Error(`list ${bucket}/${folder}: ${await failText(res)}`);
      const page = await res.json();
      if (!Array.isArray(page)) throw new Error(`list ${bucket}/${folder}: not an array`);
      if (page.length > pageSize) throw new Error(`list ${bucket}/${folder}: page larger than limit`);
      for (const entry of page) {
        const full = folder ? `${folder.replace(/\/+$/, '')}/${entry.name}` : entry.name;
        if (entry.id == null) {
          queue.push(`${full}/`);
        } else {
          objects.push({
            path: full,
            size: Number(entry.metadata?.size ?? entry.metadata?.contentLength ?? 0),
            mimetype: entry.metadata?.mimetype ?? null,
            cache_control: entry.metadata?.cacheControl ?? null,
            created_at: entry.created_at ?? null,
            updated_at: entry.updated_at ?? null,
            last_modified: entry.metadata?.lastModified ?? null,
          });
        }
      }
      if (page.length < pageSize) break;
    }
  }
  return objects;
}

/** Every posts row, keyset-paged on id, checked against the exact count. */
export async function readAllPosts({ fetch, url, key, pageSize = POSTS_PAGE }) {
  const rows = [];
  let expected = null;
  let last = null;
  for (;;) {
    const q = new URLSearchParams({ select: '*', order: 'id.asc', limit: String(pageSize) });
    if (last != null) q.set('id', `gt.${last}`);
    const res = await fetch(`${url}/rest/v1/posts?${q}`, {
      headers: headers(key, expected == null ? { Prefer: 'count=exact' } : {}),
    });
    if (!res.ok) throw new Error(`read posts: ${await failText(res)}`);
    if (expected == null) {
      const range = res.headers.get('content-range') ?? '';
      const total = Number(range.split('/')[1]);
      if (!Number.isFinite(total)) throw new Error(`read posts: no exact count (content-range "${range}")`);
      expected = total;
    }
    const page = await res.json();
    if (!Array.isArray(page)) throw new Error('read posts: not an array');
    rows.push(...page);
    if (page.length === 0) break;
    last = page[page.length - 1].id;
    if (rows.length >= expected && page.length < pageSize) break;
  }
  // Rows can only be added while reading (new posts), never fewer than counted
  // at the start unless posts were deleted. A short read (a server row cap
  // below pageSize) would under-count references, so it is fatal.
  if (rows.length < expected) {
    throw new Error(`read posts: read ${rows.length} rows but the table has ${expected}; refusing to continue`);
  }
  return rows;
}

export async function removeObjects({ fetch, url, key, bucket, paths }) {
  const res = await fetch(`${url}/storage/v1/object/${bucket}`, {
    method: 'DELETE',
    headers: headers(key, { 'Content-Type': 'application/json' }),
    body: JSON.stringify({ prefixes: paths }),
  });
  if (!res.ok) throw new Error(`remove: ${await failText(res)}`);
  const removed = await res.json();
  return Array.isArray(removed) ? removed.map((r) => r.name ?? r) : [];
}

// ---------------------------------------------------------------------------
// Runs
// ---------------------------------------------------------------------------

export async function runDryRun({ fetch, url, key, nowMs = Date.now(), pageSize, log = console.log }) {
  const objects = await listAllObjects({ fetch, url, key, bucket: BUCKET, pageSize });
  const rows = await readAllPosts({ fetch, url, key, pageSize });
  const index = buildReferenceIndex(rows);
  const { referenced, young, orphans } = classifyObjects(objects, index, nowMs);
  const sum = (list) => list.reduce((a, o) => a + o.size, 0);
  const plan = {
    generated_at: new Date(nowMs).toISOString(),
    bucket: BUCKET,
    grace_hours: GRACE_MS / 3600000,
    post_rows: rows.length,
    reference_keys: index.keys.size,
    objects: objects.length,
    objects_bytes: sum(objects),
    referenced: referenced.length,
    young_skipped: young.length,
    orphan_count: orphans.length,
    orphan_bytes: sum(orphans),
    orphans: orphans.map(({ path, size, created_at, updated_at }) => ({ path, size, created_at, updated_at })),
    young: young.map(({ path, size, created_at, updated_at }) => ({ path, size, created_at, updated_at })),
  };
  log(`post-media objects: ${plan.objects} (${formatBytes(plan.objects_bytes)})`);
  log(`posts rows: ${plan.post_rows}, distinct reference keys: ${plan.reference_keys}`);
  log(`referenced: ${plan.referenced}; younger than 24 h (kept): ${plan.young_skipped}`);
  log(`orphans: ${plan.orphan_count} (${formatBytes(plan.orphan_bytes)})`);
  return plan;
}

export async function runDelete({ fetch, url, key, plan, nowMs = Date.now(), pageSize, forceRatio = false, log = console.log }) {
  if (plan?.bucket !== BUCKET || !Array.isArray(plan.orphans)) {
    throw new Error('the plan file is not a post-media orphan list');
  }
  const objects = await listAllObjects({ fetch, url, key, bucket: BUCKET, pageSize });
  const rows = await readAllPosts({ fetch, url, key, pageSize });
  const index = buildReferenceIndex(rows);
  const fresh = classifyObjects(objects, index, nowMs);
  const refusals = deleteRefusals({
    postRows: rows.length,
    referenceKeyCount: index.keys.size,
    objectCount: objects.length,
    orphanCount: fresh.orphans.length,
    forceRatio,
  });
  if (refusals.length) throw new Error(`refusing to delete: ${refusals.join('; ')}`);

  const current = new Map(objects.map((o) => [o.path, o]));
  const deletable = [];
  const skipped = { gone: [], now_referenced: [], within_grace: [] };
  for (const listed of plan.orphans) {
    const now = current.get(listed.path);
    if (!now) skipped.gone.push(listed.path);
    else if (isReferenced(now.path, index)) skipped.now_referenced.push(now.path);
    else if (isWithinGrace(now, nowMs)) skipped.within_grace.push(now.path);
    else deletable.push(now);
  }

  const deleted = [];
  const notDeleted = [];
  for (let i = 0; i < deletable.length; i += DELETE_BATCH) {
    const batch = deletable.slice(i, i + DELETE_BATCH).map((o) => o.path);
    try {
      const removed = new Set(await removeObjects({ fetch, url, key, bucket: BUCKET, paths: batch }));
      for (const p of batch) (removed.has(p) ? deleted : notDeleted).push(p);
    } catch (e) {
      log(`  batch ${i / DELETE_BATCH + 1} failed: ${e.message}`);
      notDeleted.push(...batch);
    }
    log(`  batch ${i / DELETE_BATCH + 1}: ${deleted.length} deleted so far`);
  }
  const bytes = deletable.filter((o) => deleted.includes(o.path)).reduce((a, o) => a + o.size, 0);
  const summary = {
    ran_at: new Date(nowMs).toISOString(),
    in_plan: plan.orphans.length,
    deleted: deleted.length,
    deleted_bytes: bytes,
    not_deleted: notDeleted,
    skipped,
    deleted_paths: deleted,
  };
  log(`in plan: ${summary.in_plan}; deleted: ${summary.deleted} (${formatBytes(bytes)})`);
  log(`skipped: gone ${skipped.gone.length}, now referenced ${skipped.now_referenced.length}, within 24 h ${skipped.within_grace.length}`);
  log(`refused or failed by storage: ${notDeleted.length}`);
  return summary;
}

// ---------------------------------------------------------------------------
// Self-check: fake bucket listing and post rows, no network
// ---------------------------------------------------------------------------

function fakeSupabase({ files, posts }) {
  // files: { path: {size, created_at, updated_at} }
  const store = new Map(Object.entries(files));
  const calls = { removed: [] };
  const json = (body, extra = {}) => ({
    ok: true,
    status: 200,
    statusText: 'OK',
    headers: new Map(Object.entries(extra)),
    json: async () => body,
    text: async () => JSON.stringify(body),
  });
  const fetch = async (href, init = {}) => {
    const u = new URL(href);
    if (u.pathname.startsWith('/storage/v1/object/list/')) {
      const { prefix, limit, offset } = JSON.parse(init.body);
      const entries = new Map();
      for (const [path, meta] of store) {
        if (!path.startsWith(prefix)) continue;
        const rest = path.substring(prefix.length);
        const slash = rest.indexOf('/');
        if (slash >= 0) entries.set(rest.substring(0, slash), { name: rest.substring(0, slash), id: null, metadata: null });
        else entries.set(rest, { name: rest, id: `id-${path}`, created_at: meta.created_at, updated_at: meta.updated_at, metadata: { size: meta.size, mimetype: 'image/jpeg' } });
      }
      const sorted = [...entries.values()].sort((a, b) => a.name.localeCompare(b.name));
      return json(sorted.slice(offset, offset + limit));
    }
    if (u.pathname === '/rest/v1/posts') {
      const limit = Number(u.searchParams.get('limit'));
      const gt = u.searchParams.get('id')?.replace(/^gt\./, '');
      const sorted = [...posts].sort((a, b) => a.id.localeCompare(b.id));
      const page = sorted.filter((p) => gt == null || p.id > gt).slice(0, limit);
      return json(page, { 'content-range': `0-${page.length - 1}/${posts.length}` });
    }
    if (u.pathname === `/storage/v1/object/${BUCKET}` && init.method === 'DELETE') {
      const { prefixes } = JSON.parse(init.body);
      const removed = prefixes.filter((p) => store.delete(p) && !p.includes('refuse'));
      calls.removed.push(...prefixes);
      return json(removed.map((name) => ({ name })));
    }
    throw new Error(`unexpected request ${href}`);
  };
  fetch.headers = null;
  return { fetch, store, calls };
}

// Map has .get, which is all readAllPosts uses from res.headers.

export async function selfCheck() {
  let passed = 0;
  const check = (name, fn) => {
    fn();
    passed++;
    console.log(`  ok  ${name}`);
  };
  const base = 'https://abc.supabase.co';
  const pub = `${base}/storage/v1/object/public/post-media/`;

  check('public URL gives its key, decoded and raw', () => {
    const keys = referenceKeys(`${pub}s1/u1/1726_shop%20front.jpg?t=1`);
    assert.ok(keys.includes('s1/u1/1726_shop front.jpg'));
    assert.ok(keys.includes('s1/u1/1726_shop%20front.jpg'));
  });
  check('render, signed and relative storage URLs', () => {
    assert.ok(referenceKeys(`${base}/storage/v1/render/image/public/post-media/s1/a.jpg?width=200`).includes('s1/a.jpg'));
    assert.ok(referenceKeys(`${base}/storage/v1/object/sign/post-media/s1/b.mp4?token=x`).includes('s1/b.mp4'));
    assert.ok(referenceKeys('/storage/v1/object/public/post-media/s1/c.jpg').includes('s1/c.jpg'));
    assert.ok(referenceKeys('post-media/s1/d.jpg').includes('s1/d.jpg'));
    assert.ok(referenceKeys('posts/s1/e.jpg').includes('s1/e.jpg'));
    assert.ok(referenceKeys('s1/f.jpg').includes('s1/f.jpg'));
  });
  check('empty, null, data: and foreign URLs give nothing', () => {
    assert.deepEqual(referenceKeys(''), []);
    assert.deepEqual(referenceKeys(null), []);
    assert.deepEqual(referenceKeys('null'), []);
    assert.deepEqual(referenceKeys('data:image/png;base64,xx'), []);
    assert.deepEqual(referenceKeys('https://example.com/s1/a.jpg'), []);
  });
  check('strings are collected from JSON columns, JSON text and captions', () => {
    const s = collectStrings({ photos: '["x/1.jpg"]', metadata: { thumb: { url: 'x/2.jpg' } }, content: `see ${pub}x/3.jpg now` });
    assert.ok(s.includes('x/1.jpg') && s.includes('x/2.jpg') && s.includes(`${pub}x/3.jpg`));
  });
  check('grace period uses the latest of created and updated', () => {
    const now = Date.parse('2026-09-17T12:00:00Z');
    assert.equal(isWithinGrace({ created_at: '2026-09-10T00:00:00Z', updated_at: '2026-09-17T01:00:00Z' }, now), true);
    assert.equal(isWithinGrace({ created_at: '2026-09-16T11:59:00Z' }, now), false);
    assert.equal(isWithinGrace({ created_at: '2026-09-16T12:01:00Z' }, now), true);
    assert.equal(isWithinGrace({}, now), true);
  });
  check('delete refusals: no rows, no references, over half orphaned', () => {
    assert.equal(deleteRefusals({ postRows: 0, referenceKeyCount: 5, objectCount: 3, orphanCount: 1 }).length, 1);
    assert.equal(deleteRefusals({ postRows: 4, referenceKeyCount: 0, objectCount: 3, orphanCount: 1 }).length, 1);
    assert.equal(deleteRefusals({ postRows: 4, referenceKeyCount: 5, objectCount: 20, orphanCount: 11 }).length, 1);
    assert.equal(deleteRefusals({ postRows: 4, referenceKeyCount: 5, objectCount: 20, orphanCount: 11, forceRatio: true }).length, 0);
    assert.equal(deleteRefusals({ postRows: 4, referenceKeyCount: 5, objectCount: 20, orphanCount: 3 }).length, 0);
  });

  // A fake bucket: 12 objects across store/post folders, with posts in every
  // stored shape. Page sizes of 2 force folder walking and paging.
  const now = Date.parse('2026-09-17T12:00:00Z');
  const old = '2026-09-01T00:00:00Z';
  const recent = '2026-09-17T06:00:00Z';
  const files = {
    'storeA/p1/1_front.jpg': { size: 100, created_at: old, updated_at: old },
    'storeA/p2/2_shop front.jpg': { size: 200, created_at: old, updated_at: old },
    'storeA/p3/3_clip.mp4': { size: 3000, created_at: old, updated_at: old },
    'storeA/p4/4_orphan.jpg': { size: 400, created_at: old, updated_at: old },
    'storeA/p5/5_upload_in_progress.jpg': { size: 500, created_at: recent, updated_at: recent },
    'storeB/p6/6_meta.jpg': { size: 600, created_at: old, updated_at: old },
    'storeB/p7/7_caption.jpg': { size: 700, created_at: old, updated_at: old },
    'storeB/p8/8_relative.jpg': { size: 800, created_at: old, updated_at: old },
    'storeB/p9/9_orphan.png': { size: 900, created_at: old, updated_at: old },
    'storeB/p10/10_reuploaded.jpg': { size: 1000, created_at: old, updated_at: recent },
    'storeC/11_bare.jpg': { size: 1100, created_at: old, updated_at: old },
    'storeC/.emptyFolderPlaceholder': { size: 0, created_at: old, updated_at: old },
  };
  const posts = [
    { id: 'a1', photos: [`${pub}storeA/p1/1_front.jpg`], video_url: null, metadata: {} },
    { id: 'a2', photos: [`${pub}storeA/p2/2_shop%20front.jpg`], video_url: '', metadata: {} },
    { id: 'a3', photos: [], video_url: `${pub}storeA/p3/3_clip.mp4`, metadata: {} },
    { id: 'b1', photos: '[]', video_url: null, metadata: { media: [{ url: `${pub}storeB/p6/6_meta.jpg` }] } },
    { id: 'b2', photos: [], video_url: null, content: `New in! ${pub}storeB/p7/7_caption.jpg`, metadata: {} },
    { id: 'b3', photos: ['post-media/storeB/p8/8_relative.jpg'], video_url: null, metadata: {} },
    { id: 'c1', photos: ['storeC/11_bare.jpg'], video_url: null, metadata: {} },
  ];

  const fake = fakeSupabase({ files, posts });
  const quiet = () => {};
  const listed = await listAllObjects({ fetch: fake.fetch, url: base, key: 'k', bucket: BUCKET, pageSize: 2 });
  check('listing walks folders and pages (12 objects at page size 2)', () => {
    assert.equal(listed.length, 12);
    assert.ok(listed.some((o) => o.path === 'storeB/p10/10_reuploaded.jpg'));
  });
  const rows = await readAllPosts({ fetch: fake.fetch, url: base, key: 'k', pageSize: 2 });
  check('posts read pages by id and matches the count (7 rows)', () => assert.equal(rows.length, 7));

  const plan = await runDryRun({ fetch: fake.fetch, url: base, key: 'k', nowMs: now, pageSize: 2, log: quiet });
  check('dry run: orphans are exactly the two old unreferenced files', () => {
    assert.deepEqual(plan.orphans.map((o) => o.path).sort(), ['storeA/p4/4_orphan.jpg', 'storeB/p9/9_orphan.png']);
    assert.equal(plan.orphan_bytes, 1300);
    assert.deepEqual(plan.young.map((o) => o.path).sort(), ['storeA/p5/5_upload_in_progress.jpg', 'storeB/p10/10_reuploaded.jpg']);
    assert.equal(plan.referenced, 7);
  });
  console.log(`      dry run: ${plan.objects} objects, ${plan.post_rows} rows, ${plan.referenced} referenced, ${plan.young_skipped} young, ${plan.orphan_count} orphans (${formatBytes(plan.orphan_bytes)})`);

  const truncating = async (href, init) => {
    const res = await fake.fetch(href, init);
    if (!href.includes('/rest/v1/posts')) return res;
    const body = await res.json();
    return { ...res, json: async () => body.slice(0, 1) };
  };
  const capped = await readAllPosts({ fetch: truncating, url: base, key: 'k', pageSize: 2 });
  check('a server row cap below the page size still reads every row', () => assert.equal(capped.length, 7));
  const miscounted = async (href, init) => {
    const res = await fake.fetch(href, init);
    if (!href.includes('/rest/v1/posts')) return res;
    return { ...res, headers: new Map([['content-range', `0-1/${posts.length + 1}`]]) };
  };
  let threw = null;
  try {
    await readAllPosts({ fetch: miscounted, url: base, key: 'k', pageSize: 2 });
  } catch (e) {
    threw = e;
  }
  check('fewer rows read than the exact count is fatal', () => {
    assert.ok(threw && /refusing to continue/.test(threw.message));
  });

  // Between the dry run and --delete: one orphan gets referenced by a new
  // post, the other survives; an extra plan entry is already gone; one is
  // re-uploaded (young again).
  const planForDelete = {
    ...plan,
    orphans: [
      ...plan.orphans,
      { path: 'storeZ/gone.jpg', size: 1 },
      { path: 'storeB/p6/6_meta.jpg', size: 600 },
    ],
  };
  posts.push({ id: 'd1', photos: [`${pub}storeA/p4/4_orphan.jpg`], video_url: null, metadata: {} });
  fake.store.set('storeC/12_touched.jpg', { size: 5, created_at: old, updated_at: old });
  planForDelete.orphans.push({ path: 'storeC/12_touched.jpg', size: 5 });
  fake.store.set('storeC/12_touched.jpg', { size: 5, created_at: old, updated_at: recent });

  const summary = await runDelete({ fetch: fake.fetch, url: base, key: 'k', plan: planForDelete, nowMs: now, pageSize: 2, log: quiet });
  check('delete re-checks: only the still-orphaned old file is removed', () => {
    assert.deepEqual(fake.calls.removed, ['storeB/p9/9_orphan.png']);
    assert.deepEqual(summary.deleted_paths, ['storeB/p9/9_orphan.png']);
    assert.deepEqual(summary.skipped.gone, ['storeZ/gone.jpg']);
    assert.deepEqual(summary.skipped.now_referenced.sort(), ['storeA/p4/4_orphan.jpg', 'storeB/p6/6_meta.jpg']);
    assert.deepEqual(summary.skipped.within_grace, ['storeC/12_touched.jpg']);
    assert.ok(fake.store.has('storeB/p6/6_meta.jpg'));
  });
  console.log(`      delete: in plan ${summary.in_plan}, deleted ${summary.deleted}, gone ${summary.skipped.gone.length}, now referenced ${summary.skipped.now_referenced.length}, within 24 h ${summary.skipped.within_grace.length}`);

  let refused = null;
  try {
    const empty = fakeSupabase({ files, posts: [] });
    await runDelete({ fetch: empty.fetch, url: base, key: 'k', plan, nowMs: now, pageSize: 2, log: quiet });
  } catch (e) {
    refused = e;
  }
  check('delete refuses when the posts read is empty', () => assert.ok(refused && /refusing to delete/.test(refused.message)));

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

async function main(argv) {
  if (argv.includes('--help') || argv.includes('-h')) return printHelp();
  if (argv.includes('--self-check')) return selfCheck();
  const known = new Set(['--delete', '--force-ratio', '--sample']);
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--sample') i++;
    else if (!known.has(argv[i])) {
      console.error(`unknown argument: ${argv[i]} (see --help)`);
      process.exit(2);
    }
  }
  const { url, key } = requireEnv();
  const sampleAt = argv.indexOf('--sample');
  const sample = sampleAt >= 0 ? Number(argv[sampleAt + 1]) || 15 : 15;
  mkdirSync(OUT_DIR, { recursive: true });

  if (argv.includes('--delete')) {
    if (!existsSync(PLAN_FILE)) {
      console.error(`No plan at ${PLAN_FILE}. Run the dry run first.`);
      process.exit(2);
    }
    const plan = JSON.parse(readFileSync(PLAN_FILE, 'utf8'));
    console.log(`Plan from ${plan.generated_at}: ${plan.orphans.length} orphans. Re-checking against the live bucket and posts...`);
    const summary = await runDelete({ fetch, url, key, plan, forceRatio: argv.includes('--force-ratio') });
    writeFileSync(DELETED_FILE, JSON.stringify(summary, null, 2));
    console.log(`Wrote ${DELETED_FILE}`);
    return;
  }

  const plan = await runDryRun({ fetch, url, key });
  for (const o of plan.orphans.slice(0, sample)) {
    console.log(`  ${formatBytes(o.size).padStart(9)}  ${o.updated_at ?? o.created_at}  ${url}/storage/v1/object/public/${BUCKET}/${encodeKey(o.path)}`);
  }
  if (plan.orphans.length > sample) console.log(`  ... and ${plan.orphans.length - sample} more`);
  const refusals = deleteRefusals({
    postRows: plan.post_rows,
    referenceKeyCount: plan.reference_keys,
    objectCount: plan.objects,
    orphanCount: plan.orphan_count,
  });
  if (refusals.length) console.log(`Note: --delete would refuse: ${refusals.join('; ')}`);
  writeFileSync(PLAN_FILE, JSON.stringify(plan, null, 2));
  console.log(`Wrote ${PLAN_FILE}. Nothing was deleted. Review it, then run with --delete.`);
}

const invokedDirectly =
  process.argv[1] && resolve(process.argv[1]).toLowerCase() === fileURLToPath(import.meta.url).toLowerCase();
if (invokedDirectly) {
  main(process.argv.slice(2)).catch((e) => {
    console.error(`Failed: ${e.message}`);
    process.exit(1);
  });
}
