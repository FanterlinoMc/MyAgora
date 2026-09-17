// The Node half of tool/team_verify.sh. Run that script, not this file.
//
//   node tool/team_verify.mjs <repo-relative files...>
//
// Three checks, each judged against HEAD so that problems already committed
// do not drown out the ones this change adds:
//
//   1. Invisible characters: control characters, U+200B-U+200F, U+202A-U+202E,
//      U+2066-U+2069 and U+FEFF. Fails when a file holds more of one than it
//      did at HEAD (the deliberate U+200E marks CLAUDE.md lists are already
//      in HEAD, so they pass).
//   2. Missing strings: every `l10n.foo`, `AppLocalizations.of(context)!.foo`,
//      or `x.foo` where `x` is bound to AppLocalizations in the same file,
//      must be a member of AppLocalizations. This is the error that cost the
//      2026-09-14 batch a 13-minute analyze round trip (15 missing getters).
//   3. When app_localizations.dart differs from HEAD: no new key present in
//      one language map and absent from the other (a silent blank), no new
//      duplicate key, no new getter whose key is absent from a map, and the
//      Arabic character count before and after, so the change can be checked
//      by arithmetic.
//
// Exit code 1 when anything fails.
import fs from 'node:fs';
import { execFileSync } from 'node:child_process';

const L10N = 'lib/l10n/app_localizations.dart';
const files = process.argv.slice(2);
let problems = 0;
const fail = (msg) => {
  problems++;
  console.log(`  FAIL  ${msg}`);
};
const info = (msg) => console.log(`  ok    ${msg}`);

const read = (p) => (fs.existsSync(p) ? fs.readFileSync(p, 'utf8') : null);
function headText(p) {
  try {
    return execFileSync('git', ['show', `HEAD:${p}`], {
      encoding: 'utf8',
      maxBuffer: 256 * 1024 * 1024,
      stdio: ['ignore', 'pipe', 'ignore'],
    });
  } catch {
    return null; // untracked or new
  }
}
const lineAt = (text, index) => text.slice(0, index).split('\n').length;

// ---------------------------------------------------------------- 1. invisible
const invisible = new Set([0xfeff]);
for (let c = 0; c < 0x20; c++) if (c !== 9 && c !== 10 && c !== 13) invisible.add(c);
for (const [a, b] of [
  [0x200b, 0x200f],
  [0x202a, 0x202e],
  [0x2066, 0x2069],
]) {
  for (let c = a; c <= b; c++) invisible.add(c);
}

function scanInvisible(text) {
  const found = new Map(); // code point -> line numbers
  let line = 1;
  for (const ch of text) {
    const cp = ch.codePointAt(0);
    if (cp === 10) {
      line++;
      continue;
    }
    if (invisible.has(cp)) {
      if (!found.has(cp)) found.set(cp, []);
      found.get(cp).push(line);
    }
  }
  return found;
}

const hex = (cp) => 'U+' + cp.toString(16).toUpperCase().padStart(4, '0');
let invisibleClean = 0;
for (const f of files) {
  const now = read(f);
  if (now === null) continue; // deleted
  const before = headText(f);
  const nowFound = scanInvisible(now);
  const beforeFound = before === null ? new Map() : scanInvisible(before);
  let clean = true;
  for (const [cp, lines] of nowFound) {
    const had = beforeFound.get(cp)?.length ?? 0;
    if (lines.length > had) {
      clean = false;
      fail(
        `${f}: ${lines.length - had} new ${hex(cp)} (now on lines ${lines
          .slice(0, 12)
          .join(', ')}${lines.length > 12 ? ', ...' : ''})`,
      );
    }
  }
  if (clean) invisibleClean++;
}
info(`invisible characters: ${invisibleClean}/${files.filter((f) => read(f) !== null).length} files add none`);

// ------------------------------------------------------------ 2. missing strings
const l10nNow = read(L10N);
if (l10nNow === null) {
  fail(`${L10N} not found; run from the repo root`);
  process.exit(1);
}

// Class members sit at exactly two spaces of indent; map entries sit at six,
// so they cannot match. Covers `String get x =>`, `String x(...) =>`,
// `String x(...) {`, multi-line signatures, fields and static members.
function declaredMembers(text) {
  const names = new Set();
  const re =
    /^  (?:@override\s+)?(?:(?:static|final|const|late|external)\s+)*(?:[A-Za-z_][\w<>?,]*\s+)?(?:get\s+)?([A-Za-z_]\w*)\s*(?:=>|\(|=|;|\{)/gm;
  for (const m of text.matchAll(re)) names.add(m[1]);
  return names;
}
const members = declaredMembers(l10nNow);

function stripLineComments(text) {
  // Blank whole-line comments, keeping line numbers.
  return text.replace(/^[ \t]*\/\/.*$/gm, '');
}

const escapeRe = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
let accessorCount = 0;
const missing = new Map(); // name -> [file:line]
for (const f of files) {
  if (!f.endsWith('.dart') || f === L10N) continue;
  const raw = read(f);
  if (raw === null) continue;
  const text = stripLineComments(raw);
  const bound = new Set(['l10n']);
  for (const m of text.matchAll(/\b([A-Za-z_]\w*)\s*=\s*AppLocalizations\s*\.\s*of\s*\(/g)) bound.add(m[1]);
  for (const m of text.matchAll(/\bAppLocalizations\??\s+([A-Za-z_]\w*)\s*[,;)=]/g)) bound.add(m[1]);
  const patterns = [
    /AppLocalizations\s*\.\s*of\s*\(\s*\w+\s*\)\s*[!?]?\s*\.\s*([A-Za-z_]\w*)/g,
    // `ref.l((l) => l.x)` / `context.l((l) => l.x)`: the closure's parameter
    // is the AppLocalizations (merchant report 2026-09-17).
    /\.\s*l\s*\(\s*\(\s*(?:AppLocalizations\s+)?(\w+)\s*\)\s*=>\s*\1\s*\.\s*([A-Za-z_]\w*)/g,
  ];
  for (const name of bound) {
    patterns.push(new RegExp(`(?<![\\w.])${escapeRe(name)}\\s*[!?]?\\s*\\.\\s*([A-Za-z_]\\w*)`, 'g'));
  }
  for (const re of patterns) {
    for (const m of text.matchAll(re)) {
      accessorCount++;
      const name = m[m.length - 1];
      if (members.has(name)) continue;
      if (!missing.has(name)) missing.set(name, []);
      missing.get(name).push(`${f}:${lineAt(text, m.index)}`);
    }
  }
}
for (const [name, where] of [...missing].sort()) {
  fail(`missing string getter \`${name}\`, used at ${where.slice(0, 4).join(', ')}${where.length > 4 ? ', ...' : ''}`);
}
info(`strings: ${accessorCount} uses checked against ${members.size} AppLocalizations members, ${missing.size} missing`);

// ---------------------------------------------------- 3. the localisation file
function mapKeys(text, lang) {
  const start = text.indexOf(`\n    '${lang}': {`);
  if (start < 0) return null;
  const end = text.indexOf('\n    },', start);
  const keys = [];
  for (const m of text.slice(start, end).matchAll(/^ {6}'([A-Za-z0-9_]+)'\s*:/gm)) keys.push(m[1]);
  return keys;
}
function l10nFacts(text) {
  const en = mapKeys(text, 'en') ?? [];
  const ar = mapKeys(text, 'ar') ?? [];
  const enSet = new Set(en);
  const arSet = new Set(ar);
  const dupes = (keys) => new Set(keys.filter((k, i) => keys.indexOf(k) !== i));
  const translateKeys = new Set();
  for (const m of text.matchAll(/_translate\('([A-Za-z0-9_]+)'\)/g)) translateKeys.add(m[1]);
  const countBases = new Set();
  for (const m of text.matchAll(/_countPhrase\('([A-Za-z0-9_]+)'/g)) countBases.add(m[1]);
  let arabic = 0;
  for (const ch of text) {
    const cp = ch.codePointAt(0);
    if ((cp >= 0x0600 && cp <= 0x06ff) || (cp >= 0x0750 && cp <= 0x077f) || (cp >= 0x08a0 && cp <= 0x08ff) ||
        (cp >= 0xfb50 && cp <= 0xfdff) || (cp >= 0xfe70 && cp <= 0xfeff)) {
      arabic++;
    }
  }
  const unresolved = new Set();
  for (const k of translateKeys) {
    if (!enSet.has(k)) unresolved.add(`${k} (no 'en')`);
    if (!arSet.has(k)) unresolved.add(`${k} (no 'ar')`);
  }
  for (const b of countBases) {
    for (const form of ['One', 'Other']) {
      if (!enSet.has(b + form)) unresolved.add(`${b}${form} (no 'en')`);
      if (!arSet.has(b + form)) unresolved.add(`${b}${form} (no 'ar')`);
    }
  }
  return {
    enOnly: new Set(en.filter((k) => !arSet.has(k))),
    arOnly: new Set(ar.filter((k) => !enSet.has(k))),
    enDupes: dupes(en),
    arDupes: dupes(ar),
    unresolved,
    arabic,
    en: en.length,
    ar: ar.length,
  };
}

// git may hand back LF where the checkout has CRLF; compare content, not endings.
const lf = (t) => (t === null ? null : t.replace(/\r\n/g, '\n'));
const l10nHead = headText(L10N);
if (l10nHead !== null && lf(l10nHead) !== lf(l10nNow)) {
  const now = l10nFacts(l10nNow);
  const before = l10nFacts(l10nHead);
  const added = (a, b) => [...a].filter((x) => !b.has(x));
  for (const k of added(now.enOnly, before.enOnly)) fail(`l10n: '${k}' is in 'en' but not 'ar' (blank for Arabic readers)`);
  for (const k of added(now.arOnly, before.arOnly)) fail(`l10n: '${k}' is in 'ar' but not 'en' (blank for English readers)`);
  for (const k of added(now.enDupes, before.enDupes)) fail(`l10n: '${k}' is listed twice in 'en'`);
  for (const k of added(now.arDupes, before.arDupes)) fail(`l10n: '${k}' is listed twice in 'ar'`);
  for (const k of added(now.unresolved, before.unresolved)) fail(`l10n: a getter reads ${k}`);
  const delta = now.arabic - before.arabic;
  const line = `l10n: keys en ${before.en} -> ${now.en}, ar ${before.ar} -> ${now.ar}; Arabic characters ${before.arabic} -> ${now.arabic} (${delta >= 0 ? '+' : ''}${delta}); parity en-only ${before.enOnly.size} -> ${now.enOnly.size}, ar-only ${before.arOnly.size} -> ${now.arOnly.size}`;
  if (delta < 0) {
    console.log(`  WARN  ${line}. Arabic went DOWN: fine only if the change removed or reworded Arabic on purpose.`);
  } else {
    info(line);
  }
} else {
  info('l10n: app_localizations.dart unchanged from HEAD');
}

process.exit(problems > 0 ? 1 : 0);
