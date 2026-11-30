#!/usr/bin/env node
// MyAgora redesign: headless-Chrome render check. No npm installs: Node 22+
// global WebSocket drives Chrome over CDP.
//
//   node tools/render-check.mjs [--out <dir>] [--only <substring>] [--no-shots]
//                               [--no-montage] [--chrome <path>] [--port 9333]
//
// For every page in the tree, at 390x844 and 1440x900, lang=en and lang=ar,
// light (plus dark at 390 for screens/*), it records:
//   overflow (documentElement.scrollWidth > clientWidth) and the elements that
//   stick out (outermost culprit, logical-side aware), console errors,
//   exceptions, failed requests (Google Fonts ignored), visible [[key]]
//   markers, html dir for Arabic, text < 14px, body text < 16px, weight < 400,
//   tight line-height, tap targets < 44x44 (inline text links in prose
//   ignored), #8FD6A8 text on light, contrast < 4.5:1 (3:1 large), Arabic-Indic
//   digits, <img> use, running animations under reduced motion, and a copy
//   scan for terms on the brief's must-not-appear list (candidates, to judge).
// screens/* at 390 also get a 200% root font-size test (re-check overflow).
// Full-page screenshots of screens/* at 390/1440 x en/ar (light) go to --out,
// plus montage bands (en | ar side by side) under <out>/montage for review.
// Results: <out>/results.json and <out>/summary.txt.

import { spawn } from 'node:child_process';
import { mkdirSync, writeFileSync, rmSync, existsSync } from 'node:fs';
import { pathToFileURL, fileURLToPath } from 'node:url';
import path from 'node:path';
import os from 'node:os';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..');

const args = process.argv.slice(2);
const opt = (name, def) => { const i = args.indexOf(name); return i >= 0 ? args[i + 1] : def; };
const flag = (name) => args.includes(name);
const OUT = path.resolve(opt('--out', path.join(os.tmpdir(), 'redesign-shots')));
const ONLY = opt('--only', '');
const CHROME = opt('--chrome', 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe');
const PORT = Number(opt('--port', '9333'));
const SHOTS = !flag('--no-shots');
const MONTAGE = SHOTS && !flag('--no-montage');

// ---------------------------------------------------------------- pages
const SCREENS = [
  ['screens/discover.html', ''],
  ['screens/ranked.html', ''],
  ['screens/ranked.html', 'cat=coffee-shops'],
  ['screens/ranked.html', 'cat=event-planning'],
  ['screens/ranked.html', 'cat=pets'],
  ['screens/ranked.html', 'cat=cinema&empty=1'],
  ['screens/ranked.html', 'empty=1'],
  ['screens/category.html', ''],
  ['screens/category.html', 'cat=coffee-shops'],
  ['screens/category.html', 'cat=event-planning'],
  ['screens/category.html', 'compare=1'],
  ['screens/category.html', 'open=1'],
  ['screens/category.html', 'loc=off'],
  ['screens/category.html', 'empty=1'],
  ['screens/category.html', 'sub=1'],
  ['screens/near-me.html', ''],
  ['screens/near-me.html', 'loc=off'],
  ['screens/near-me.html', 'view=map'],
  ['screens/near-me.html', 'closed=1&hide=1'],
  ['screens/search.html', ''],
  ['screens/search.html', 'q=cafe'],
  ['screens/search.html', 'tab=biz&open=1'],
  ['screens/search.html', 'state=none&q=xyz'],
  ['screens/search.html', 'tab=biz&sheet=1'],
  ['screens/business.html', ''],
  ['screens/business.html', 'tab=posts'],
  ['screens/business.html', 'cat=event-planning'],
  ['screens/business.html', 'cat=coffee-shops&tab=posts'],
  ['screens/business.html', 'posts=0&tab=posts'],
  ['screens/business.html', 'reviews=0'],
  ['screens/business.html', 'offers=0'],
  ['screens/business.html', 'new=1'],
  ['screens/business.html', 'tab=about'],
  ['screens/business.html', 'sort=price-desc&group=2'],
  ['screens/earned.html', ''],
  ['screens/earned.html', 'for=business'],
  ['screens/earned.html', 'for=business&cat=pets&few=1'],
  ['screens/earned.html', 'for=business&cat=pets&new=1'],
  ['screens/review.html', ''],
  ['screens/review.html', 'done=1'],
  ['screens/review.html', 'write=1'],
  ['screens/review.html', 'write=1&step=2'],
  ['screens/review.html', 'write=1&step=3&edit=1'],
  ['screens/review.html', 'reviews=0'],
  ['screens/review.html', 'star=2'],
  ['screens/orders.html', ''],
  ['screens/orders.html', 'id=1'],
  ['screens/orders.html', 'id=4'],
  ['screens/orders.html', 'empty=1'],
  ['screens/orders.html', 'one=1'],
  ['screens/orders.html', 'tab=completed'],
  ['screens/account.html', ''],
  ['screens/account.html', 'owner=0'],
  ['screens/account.html', 'signedin=0'],
  ['screens/owner-insights.html', ''],
  ['screens/owner-insights.html', 'few=1'],
  ['screens/owner-insights.html', 'new=1'],
  ['screens/discover.html', 'order=0'],
  ['screens/discover.html', 'order=1'],
  ['screens/feed.html', ''],
  ['screens/feed.html', 'tab=top'],
  ['screens/feed.html', 'empty=1'],
  ['screens/feed.html', 'more=fail'],
  ['screens/chat.html', ''],
  ['screens/chat.html', 'with=1'],
  ['screens/chat.html', 'biz=pets'],
  ['screens/chat.html', 'empty=1'],
  ['screens/owner-posts.html', ''],
  ['screens/owner-posts.html', 'tab=chat'],
  ['screens/owner-posts.html', 'tab=chat&with=2'],
  ['screens/owner-posts.html', 'empty=1'],
  ['screens/owner-posts.html', 'tab=chat&empty=1'],
  ['screens/stub.html', 's=owner-page'],
];
const TOP = ['index.html', 'viewer.html', 'sitemap.html', 'flow.html', 'contact-sheet.html', 'tokens.html', 'components.html']
  .map((p) => [p, '']);

function fileUrl(rel, query) {
  let u = pathToFileURL(path.join(ROOT, rel)).href.replace(/'/g, '%27');
  return u + '?' + query;
}
const slugOf = (rel, q) => (rel.replace(/^screens\//, '').replace(/\.html$/, '') +
  (q ? '_' + q.replace(/[=&]/g, '-') : '')).replace(/[^a-z0-9_-]/gi, '');

const jobs = [];
for (const [rel, q] of [...SCREENS, ...TOP]) {
  const isScreen = rel.startsWith('screens/');
  for (const w of [390, 1440]) for (const lang of ['en', 'ar']) {
    jobs.push({ rel, q, w, h: w === 390 ? 844 : 900, lang, theme: 'light', isScreen,
      shot: isScreen && SHOTS, text200: isScreen && w === 390 });
    if (isScreen && w === 390) jobs.push({ rel, q, w, h: 844, lang, theme: 'dark', isScreen, shot: false, text200: false });
  }
}
const todo = ONLY ? jobs.filter((j) => (j.rel + '?' + j.q).includes(ONLY)) : jobs;

// ---------------------------------------------------------------- CDP
class CDP {
  constructor(url) { this.url = url; this.id = 0; this.pending = new Map(); this.handlers = new Map(); }
  open() {
    return new Promise((res, rej) => {
      this.ws = new WebSocket(this.url);
      this.ws.onopen = () => res();
      this.ws.onerror = (e) => rej(e);
      this.ws.onmessage = (m) => {
        const msg = JSON.parse(m.data);
        if (msg.id && this.pending.has(msg.id)) {
          const { res, rej } = this.pending.get(msg.id); this.pending.delete(msg.id);
          msg.error ? rej(new Error(msg.error.message)) : res(msg.result);
        } else if (msg.method) (this.handlers.get(msg.method) || []).forEach((f) => f(msg.params));
      };
    });
  }
  send(method, params = {}) {
    const id = ++this.id;
    this.ws.send(JSON.stringify({ id, method, params }));
    return new Promise((res, rej) => this.pending.set(id, { res, rej }));
  }
  on(ev, f) { if (!this.handlers.has(ev)) this.handlers.set(ev, []); this.handlers.get(ev).push(f); }
  once(ev, ms) {
    return new Promise((res) => {
      const t = setTimeout(() => { done(); res(null); }, ms);
      const f = (p) => { clearTimeout(t); done(); res(p); };
      const done = () => { const a = this.handlers.get(ev) || []; const i = a.indexOf(f); if (i >= 0) a.splice(i, 1); };
      this.on(ev, f);
    });
  }
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function launch() {
  const prof = path.join(OUT, '.chrome-profile');
  rmSync(prof, { recursive: true, force: true });
  const proc = spawn(CHROME, ['--headless=new', `--remote-debugging-port=${PORT}`, `--user-data-dir=${prof}`,
    '--allow-file-access-from-files', '--hide-scrollbars', '--no-first-run', '--no-default-browser-check',
    '--disable-gpu', '--force-color-profile=srgb', 'about:blank'], { stdio: 'ignore' });
  for (let i = 0; i < 60; i++) {
    try {
      const list = await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json();
      const page = list.find((t) => t.type === 'page');
      if (page) return { proc, ws: page.webSocketDebuggerUrl };
    } catch { /* not up yet */ }
    await sleep(250);
  }
  proc.kill(); throw new Error('Chrome did not start');
}

// ---------------------------------------------------------------- in-page check
// Runs inside the page. Returns plain JSON.
const CHECK = String.raw`(async () => {
  const de = document.documentElement, vw = de.clientWidth, vh = innerHeight;
  const rtl = getComputedStyle(de).direction === 'rtl';
  const out = { dir: de.getAttribute('dir'), lang: de.getAttribute('lang'), scrollWidth: de.scrollWidth, clientWidth: vw,
    overflow: de.scrollWidth > vw + 1, offenders: [], markers: [], small: [], body15: [], thin: [], lh: [], tap: [],
    green: [], contrast: [], indic: [], imgs: [], anim: [], terms: [], msa: [], fontsLoaded: [] };
  const desc = (el) => {
    if (!el || el.nodeType !== 1) return '?';
    let s = el.tagName.toLowerCase();
    if (el.id) s += '#' + el.id;
    const cls = [...el.classList].slice(0, 3); if (cls.length) s += '.' + cls.join('.');
    const dt = el.getAttribute('data-t'); if (dt) s += '[data-t=' + dt + ']';
    const p = el.parentElement; let ps = '';
    if (p && p !== document.body) { ps = p.tagName.toLowerCase() + (p.id ? '#' + p.id : '') + ([...p.classList].slice(0,2).map(c=>'.'+c).join('')); }
    return ps ? ps + ' > ' + s : s;
  };
  const vis = (el) => el.checkVisibility ? el.checkVisibility({ opacityProperty: true, visibilityProperty: true }) : true;
  const txt = (el) => (el.innerText || el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 60);
  // ---- overflow culprits
  const outside = (r) => r.right > vw + 1 || r.left < -1;
  const clippedInside = (el) => {
    for (let a = el.parentElement; a && a !== document.body && a !== de; a = a.parentElement) {
      const cs = getComputedStyle(a);
      if (cs.overflowX !== 'visible' && !outside(a.getBoundingClientRect())) return true;
    }
    return false;
  };
  for (const el of document.body.querySelectorAll('*')) {
    if (!vis(el)) continue;
    const r = el.getBoundingClientRect();
    if (r.width < 1 || r.height < 1 || !outside(r)) continue;
    const p = el.parentElement;
    if (el.closest('svg') && el.tagName.toLowerCase() !== 'svg') continue;
    if (p && p !== document.body && vis(p) && outside(p.getBoundingClientRect())) continue;
    if (clippedInside(el)) continue;
    const endSide = rtl ? r.left < -1 : r.right > vw + 1;
    out.offenders.push({ el: desc(el), left: Math.round(r.left), right: Math.round(r.right), width: Math.round(r.width),
      side: endSide ? 'end (causes scroll)' : 'start (cut off)', text: txt(el) });
    if (out.offenders.length > 12) break;
  }
  // ---- markers, digits, img, copy scan
  const body = document.body.innerText || '';
  out.markers = [...new Set(body.match(/\[\[[^\]\n]{1,80}\]\]/g) || [])];
  out.indic = [...new Set((body.match(/.{0,20}[\u0660-\u0669\u06F0-\u06F9]+.{0,20}/g) || []))].slice(0, 6);
  out.imgs = [...document.images].map((i) => i.getAttribute('src')).slice(0, 6);
  const EN = [/\bpay(ment|ments|ing|s)?\b/i, /\bwallets?\b/i, /\bbook(ing|ings|ed)?\b/i, /\bappointments?\b/i, /\bcalendar/i, /\bslots?\b/i, /\bdeposits?\b/i,
    /\btrack(ing|ed)?\b/i, /\bcouriers?\b/i, /\barriv/i, /\bdeliver(y|ies|ed)?\b/i, /\bstock\b/i, /\bavailability\b/i, /\binventory/i, /\bbarcode/i,
    /\bpromotions?\b/i, /\bdiscounts?\b/i, /\bspecial offers?\b/i, /\bfollow(ing|ers|s|ed)?\b/i, /\bvisitors?\b/i, /\bnotifications?\b/i,
    /\bcomments?\b/i, /\bdownload\b/i, /\bbest\b/i, /\bnumber one\b/i, /\bguarantee/i, /\bAI\b/, /\balgorithm/i, /\bpopular(ity)?\b/i,
    /\bfourteen\b/i, /(^|[^\d.#\[\]:])14([^\d.:\]]|$)/, /\bmonthly\b/i, /\b(each|every|per|a) month\b/i, /\bcarts?\b/i, /\bpush\b/i, /\bneighbou?rhood/i, /\bwho bought\b/i, /\brepeat\b/i];
  const AR = [/دفع/, /ادفع/, /محفظ/, /كارت/, /حجز/, /احجز/, /موعد/, /تتبع/, /تتبّع/, /مندوب/, /توصيل/, /هيوصل/, /مخزون/, /خصم/, /خصومات/, /عروض/, /تخفيض/,
    /تابع/, /متابع/, /إشعار/, /اشعار/, /تعليق/, /حمّل/, /نزّل/, /تحميل/, /أفضل/, /الأفضل/, /رقم 1/, /رقم واحد/, /مضمون/, /ضمان/, /ذكاء اصطناعي/, /خوارزم/,
    /شعبي/, /سلة/, /عربية التسوق/, /كل شهر/, /١٤/, /أربعتاشر/, /أربعطاشر/, /أربعة عشر/, /(^|[^\d.#\[\]:])14([^\d.:\]]|$)/, /الشهر/, /شهري/];
  const MSA = [/سوف/, /(^|\s)هذا(\s|$)/, /(^|\s)هذه(\s|$)/, /(^|\s)الذي(\s|$)/, /(^|\s)التي(\s|$)/, /لا يوجد/, /يمكنك/, /ماذا/, /(^|\s)ليس(\s|$)/, /لدينا/, /(^|\s)لماذا/, /(^|\s)كيف(\s|$)/, /الآن/, /(^|\s)أريد/];
  // Deliberate negations the brief allows ("nobody can pay for a place"): exact
  // lines only, so a real "pay" anywhere else still trips.
  const ALLOW = new Set(['Nobody can pay for a place.', 'Nobody can pay for a place', 'Payment of any kind', 'Social media followers', 'Likes, views or engagement',
    'أي فلوس بتتدفع', 'المتابعين على السوشيال ميديا', 'اللايكات والمشاهدات والتفاعل',
    'هنا المكان بيبان باللي زباينه بيقولوه عنه، مش عشان دفع في إعلانات.']);
  const lines = body.split(/\n+/).map((l) => l.trim()).filter(Boolean);
  for (const l of lines) {
    if (ALLOW.has(l)) continue;
    for (const re of EN) if (re.test(l)) out.terms.push(re.source + ' :: ' + l.slice(0, 140));
    for (const re of AR) if (re.test(l)) out.terms.push(re.source + ' :: ' + l.slice(0, 140));
    for (const re of MSA) if (re.test(l)) out.msa.push(re.source + ' :: ' + l.slice(0, 140));
  }
  out.terms = [...new Set(out.terms)].slice(0, 40); out.msa = [...new Set(out.msa)].slice(0, 30);
  // ---- colours
  const parse = (c) => { const m = c.match(/rgba?\(([^)]+)\)/); if (!m) return null; const p = m[1].split(/[ ,\/]+/).filter(Boolean).map(Number); return { r: p[0], g: p[1], b: p[2], a: p.length > 3 ? p[3] : 1 }; };
  const lum = ({ r, g, b }) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
  const blend = (top, bot) => ({ r: top.r * top.a + bot.r * (1 - top.a), g: top.g * top.a + bot.g * (1 - top.a), b: top.b * top.a + bot.b * (1 - top.a), a: 1 });
  const bgOf = (el) => {
    const layers = [];
    for (let a = el; a; a = a.parentElement) {
      const cs = getComputedStyle(a);
      if (cs.backgroundImage && cs.backgroundImage !== 'none') return null;
      const c = parse(cs.backgroundColor);
      if (c && c.a > 0) { layers.push(c); if (c.a >= 1) break; }
    }
    let base = { r: 255, g: 255, b: 255, a: 1 };
    for (let i = layers.length - 1; i >= 0; i--) base = blend(layers[i], base);
    return base;
  };
  const opac = (el) => { let o = 1; for (let a = el; a; a = a.parentElement) o *= Number(getComputedStyle(a).opacity); return o; };
  // ---- text checks (per text node's parent element)
  const seen = new Set();
  const tw = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  const BODYTAGS = /^(P|LI|DD|BLOCKQUOTE|TD|FIGCAPTION)$/;
  for (let n; (n = tw.nextNode());) {
    const s = n.nodeValue.replace(/\s+/g, ' ').trim(); if (!s) continue;
    const el = n.parentElement; if (!el || seen.has(el)) continue; seen.add(el);
    if (/^(SCRIPT|STYLE|NOSCRIPT|TEMPLATE)$/.test(el.tagName)) continue;
    if (!vis(el)) continue;
    const r = el.getBoundingClientRect(); if (r.width <= 2 || r.height <= 2) continue;
    if (el.closest('svg')) continue;
    const cs = getComputedStyle(el); const fs = parseFloat(cs.fontSize); const fw = Number(cs.fontWeight) || 400;
    const block = el.closest('p,li,dd,blockquote,td,figcaption');
    const isBody = (BODYTAGS.test(el.tagName) && s.length >= 40) || s.length >= 90;
    const sample = s.slice(0, 50);
    if (fs < 13.95) out.small.push(Math.round(fs * 10) / 10 + 'px ' + desc(el) + ' "' + sample + '"');
    else if (isBody && fs < 15.95) out.body15.push(Math.round(fs * 10) / 10 + 'px ' + desc(el) + ' "' + sample + '"');
    if (fw < 400) out.thin.push(fw + ' ' + desc(el) + ' "' + sample + '"');
    if ((el.tagName === 'P' || s.length >= 70) && fs <= 19.5 && cs.lineHeight !== 'normal') {
      const lh = parseFloat(cs.lineHeight) / fs; const ar = /[\u0600-\u06FF]/.test(s);
      if ((ar && lh < 1.65) || (!ar && lh < 1.45)) out.lh.push(lh.toFixed(2) + (ar ? ' ar ' : ' en ') + desc(el) + ' "' + sample + '"');
    }
    const fg = parse(cs.color); if (!fg) continue;
    const bg = bgOf(el); if (!bg) continue;
    const o = opac(el); const f2 = blend({ ...fg, a: fg.a * o }, bg);
    const L1 = lum(f2), L2 = lum(bg); const ratio = (Math.max(L1, L2) + 0.05) / (Math.min(L1, L2) + 0.05);
    const large = fs >= 23.9 || (fs >= 18.6 && fw >= 700);
    if (fg.r === 143 && fg.g === 214 && fg.b === 168 && lum(bg) > 0.5) out.green.push(desc(el) + ' "' + sample + '"');
    if (ratio < (large ? 3 : 4.5)) out.contrast.push(ratio.toFixed(2) + ':1 ' + cs.color + ' on rgb(' + [bg.r, bg.g, bg.b].map(Math.round) + ') ' + Math.round(fs) + 'px ' + desc(el) + ' "' + sample + '"');
  }
  // inputs' own text
  for (const el of document.querySelectorAll('input:not([type=hidden]):not([type=checkbox]):not([type=radio]),select,textarea')) {
    if (!vis(el)) continue; const fs = parseFloat(getComputedStyle(el).fontSize);
    if (fs < 15.95) out.body15.push(fs + 'px input ' + desc(el));
  }
  // ---- tap targets
  for (const el of document.querySelectorAll('a[href],button,input:not([type=hidden]),select,textarea,summary,[role=button],[role=tab],[role=link],[role=switch],[role=checkbox],[role=radio],[role=option]')) {
    if (!vis(el)) continue;
    const r = el.getBoundingClientRect(); if (r.width <= 2 || r.height <= 2) continue;
    if (r.width >= 43.5 && r.height >= 43.5) continue;
    const cs = getComputedStyle(el);
    if (el.tagName === 'A' && cs.display === 'inline') {
      const blk = el.parentElement && el.parentElement.closest('p,li,dd,td,span,div,small,figcaption,label');
      const own = (el.textContent || '').trim().length, all = blk ? (blk.textContent || '').trim().length : 0;
      if (all > own + 8) continue; // inline link inside prose
    }
    // a control wrapped in a big enough label/target counts as that target
    const lab = el.closest('label'); if (lab) { const lr = lab.getBoundingClientRect(); if (lr.width >= 43.5 && lr.height >= 43.5) continue; }
    out.tap.push(Math.round(r.width) + 'x' + Math.round(r.height) + ' ' + desc(el) + ' "' + (txt(el) || el.getAttribute('aria-label') || '') + '"');
  }
  // ---- motion under reduced motion
  try { for (const a of document.getAnimations()) { const t = a.effect && a.effect.getTiming ? a.effect.getTiming() : {}; const d = Number(t.duration) || 0; if (d > 20 && a.playState === 'running') out.anim.push((a.animationName || a.transitionProperty || a.constructor.name) + ' ' + d + 'ms ' + desc(a.effect && a.effect.target)); } } catch (e) {}
  out.anim = [...new Set(out.anim)].slice(0, 8);
  // ---- fonts
  try { out.fontsLoaded = [...document.fonts].filter((f) => f.status === 'loaded').map((f) => f.family.replace(/"/g, '')).filter((v, i, a) => a.indexOf(v) === i); } catch (e) {}
  out.shell = { bodyPadStart: getComputedStyle(document.body).paddingInlineStart, innerWidth, desktopMQ: matchMedia('(min-width: 900px)').matches, nav: de.getAttribute('data-nav') };
  for (const k of ['small', 'body15', 'thin', 'lh', 'tap', 'green', 'contrast']) out[k] = [...new Set(out[k])].slice(0, 25);
  return out;
})()`;

const OVERFLOW_ONLY = String.raw`(() => {
  const de = document.documentElement, vw = de.clientWidth; const rtl = getComputedStyle(de).direction === 'rtl';
  const bodyFs = parseFloat(getComputedStyle(document.querySelector('main') || document.body).fontSize);
  const offenders = [];
  const outside = (r) => r.right > vw + 1 || r.left < -1;
  const vis = (el) => el.checkVisibility ? el.checkVisibility({ opacityProperty: true, visibilityProperty: true }) : true;
  const clippedInside = (el) => { for (let a = el.parentElement; a && a !== document.body && a !== de; a = a.parentElement) { if (getComputedStyle(a).overflowX !== 'visible' && !outside(a.getBoundingClientRect())) return true; } return false; };
  for (const el of document.body.querySelectorAll('*')) {
    if (!vis(el)) continue; const r = el.getBoundingClientRect(); if (r.width < 1 || r.height < 1 || !outside(r)) continue;
    if (el.closest('svg') && el.tagName.toLowerCase() !== 'svg') continue;
    const p = el.parentElement; if (p && p !== document.body && vis(p) && outside(p.getBoundingClientRect())) continue;
    if (clippedInside(el)) continue;
    const cls = [...el.classList].slice(0, 3).map((c) => '.' + c).join('');
    const pp = el.parentElement ? el.parentElement.tagName.toLowerCase() + [...el.parentElement.classList].slice(0,2).map((c)=>'.'+c).join('') + ' > ' : '';
    offenders.push({ el: pp + el.tagName.toLowerCase() + (el.id ? '#' + el.id : '') + cls, left: Math.round(r.left), right: Math.round(r.right),
      side: (rtl ? r.left < -1 : r.right > vw + 1) ? 'end (causes scroll)' : 'start (cut off)', text: (el.innerText || '').replace(/\s+/g, ' ').trim().slice(0, 50) });
    if (offenders.length > 10) break;
  }
  return { scrollWidth: de.scrollWidth, clientWidth: vw, overflow: de.scrollWidth > vw + 1, offenders, mainFontPx: bodyFs };
})()`;

// ---------------------------------------------------------------- run
async function main() {
  mkdirSync(OUT, { recursive: true });
  const { proc, ws } = await launch();
  const cdp = new CDP(ws); await cdp.open();
  let log = [];
  cdp.on('Runtime.consoleAPICalled', (p) => { if (p.type === 'error' || p.type === 'assert') log.push('console.' + p.type + ': ' + p.args.map((a) => a.value ?? a.description ?? '').join(' ').slice(0, 300)); });
  cdp.on('Runtime.exceptionThrown', (p) => { const d = p.exceptionDetails; log.push('exception: ' + ((d.exception && d.exception.description) || d.text).split('\n')[0].slice(0, 300) + ' @' + (d.url || '').split('/').pop() + ':' + d.lineNumber); });
  cdp.on('Log.entryAdded', (p) => { const e = p.entry; if (e.level === 'error' && !/fonts\.(googleapis|gstatic)/.test(e.url || e.text)) log.push('log: ' + e.text.slice(0, 300) + (e.url ? ' ' + e.url.split('/').slice(-2).join('/') : '')); });
  const reqs = new Map();
  cdp.on('Network.requestWillBeSent', (p) => reqs.set(p.requestId, p.request.url));
  cdp.on('Network.loadingFailed', (p) => { const u = reqs.get(p.requestId) || ''; if (!/fonts\.(googleapis|gstatic)/.test(u) && !p.canceled) log.push('failed request: ' + p.errorText + ' ' + u.split('/').slice(-2).join('/')); });
  cdp.on('Network.responseReceived', (p) => { if (p.response.status >= 400) log.push('HTTP ' + p.response.status + ' ' + p.response.url.split('/').slice(-2).join('/')); });
  await cdp.send('Page.enable'); await cdp.send('Runtime.enable'); await cdp.send('Log.enable'); await cdp.send('Network.enable');
  await cdp.send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-motion', value: 'reduce' }, { name: 'prefers-color-scheme', value: 'light' }] });

  const results = [];
  const shotsMade = {};
  let i = 0;
  for (const j of todo) {
    i++;
    const url = fileUrl(j.rel, (j.q ? j.q + '&' : '') + `lang=${j.lang}&theme=${j.theme}`);
    const view = `${j.w} ${j.lang} ${j.theme}`;
    process.stderr.write(`[${i}/${todo.length}] ${j.rel}${j.q ? '?' + j.q : ''} ${view}\n`);
    log = []; reqs.clear();
    await cdp.send('Emulation.setDeviceMetricsOverride', { width: j.w, height: j.h, deviceScaleFactor: 1, mobile: j.w < 900 });
    await cdp.send('Page.navigate', { url: 'about:blank' }); await sleep(50);
    const loaded = cdp.once('Page.loadEventFired', 20000);
    await cdp.send('Page.navigate', { url });
    if (!(await loaded)) log.push('load event did not fire within 20s');
    await cdp.send('Runtime.evaluate', { expression: 'document.fonts.ready.then(() => true)', awaitPromise: true, returnByValue: true }).catch(() => {});
    await sleep(700);
    const ev = await cdp.send('Runtime.evaluate', { expression: CHECK, awaitPromise: true, returnByValue: true });
    const r = ev.result.value || { error: ev.exceptionDetails && ev.exceptionDetails.text };
    const rec = { page: j.rel + (j.q ? '?' + j.q : ''), view, url, ...r, errors: [...new Set(log)] };
    if (j.lang === 'ar' && r.dir !== 'rtl') rec.dirProblem = 'html dir is "' + r.dir + '", expected rtl';
    if (j.shot) {
      const m = await cdp.send('Page.getLayoutMetrics');
      const H = Math.min(Math.ceil(m.cssContentSize.height), 16000);
      // Grow the viewport to the page instead of captureBeyondViewport, which
      // re-evaluated media queries mid-capture and dropped the desktop shell offset.
      await cdp.send('Emulation.setDeviceMetricsOverride', { width: j.w, height: H, deviceScaleFactor: 1, mobile: j.w < 900 });
      await sleep(400);
      const shot = await cdp.send('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: j.w, height: H, scale: 1 } });
      const name = `${slugOf(j.rel, j.q)}_${j.w}_${j.lang}.png`;
      writeFileSync(path.join(OUT, name), Buffer.from(shot.data, 'base64'));
      rec.screenshot = name; rec.pageHeight = H;
      const key = `${slugOf(j.rel, j.q)}_${j.w}`; (shotsMade[key] ||= {})[j.lang] = { name, H };
      await cdp.send('Emulation.setDeviceMetricsOverride', { width: j.w, height: j.h, deviceScaleFactor: 1, mobile: j.w < 900 });
    }
    if (j.text200) {
      await cdp.send('Runtime.evaluate', { expression: "document.documentElement.style.fontSize='200%'" });
      await sleep(400);
      const t = await cdp.send('Runtime.evaluate', { expression: OVERFLOW_ONLY, returnByValue: true });
      rec.text200 = t.result.value;
    }
    results.push(rec);
  }

  // ---- montage bands for review: en | ar side by side
  if (MONTAGE) {
    const mdir = path.join(OUT, 'montage'); mkdirSync(mdir, { recursive: true });
    for (const [key, s] of Object.entries(shotsMade)) {
      if (!s.en || !s.ar) continue;
      const w = Number(key.split('_').pop());
      const scale = w === 1440 ? 0.5 : 1;
      const colW = w * scale, gap = 12, band = 1500;
      const H = Math.ceil(Math.max(s.en.H, s.ar.H) * scale);
      const bands = Math.ceil(H / band);
      for (let b = 0; b < bands; b++) {
        const top = b * band, bh = Math.min(band, H - top);
        const img = (n) => pathToFileURL(path.join(OUT, n)).href.replace(/'/g, '%27');
        const html = `<!doctype html><html><body style="margin:0;background:#888;width:${colW * 2 + gap}px;height:${bh}px;overflow:hidden;position:relative">` +
          `<div style="position:absolute;left:0;top:0;width:${colW}px;height:${bh}px;overflow:hidden;background:#fff"><img src="${img(s.en.name)}" style="position:absolute;left:0;top:${-top}px;width:${colW}px"></div>` +
          `<div style="position:absolute;left:${colW + gap}px;top:0;width:${colW}px;height:${bh}px;overflow:hidden;background:#fff"><img src="${img(s.ar.name)}" style="position:absolute;left:0;top:${-top}px;width:${colW}px"></div></body></html>`;
        const hp = path.join(mdir, '_m.html'); writeFileSync(hp, html);
        await cdp.send('Emulation.setDeviceMetricsOverride', { width: colW * 2 + gap, height: Math.max(bh, 10), deviceScaleFactor: 1, mobile: false });
        const ld = cdp.once('Page.loadEventFired', 10000);
        await cdp.send('Page.navigate', { url: pathToFileURL(hp).href.replace(/'/g, '%27') }); await ld; await sleep(150);
        const shot = await cdp.send('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: colW * 2 + gap, height: bh, scale: 1 } });
        writeFileSync(path.join(mdir, `${key}_band${b + 1}of${bands}.png`), Buffer.from(shot.data, 'base64'));
      }
    }
    rmSync(path.join(mdir, '_m.html'), { force: true });
  }

  try { await cdp.send('Browser.close'); } catch { /* closing */ }
  proc.kill();
  writeFileSync(path.join(OUT, 'results.json'), JSON.stringify(results, null, 1));

  // ---- summary
  const L = [];
  for (const r of results) {
    const p = [];
    if (r.error) p.push('CHECK FAILED: ' + r.error);
    if (r.dirProblem) p.push(r.dirProblem);
    if (r.overflow) p.push(`OVERFLOW scrollWidth ${r.scrollWidth} > ${r.clientWidth}`);
    for (const o of r.offenders || []) p.push(`  sticks out [${o.side}] ${o.el} (${o.left}..${o.right}) "${o.text}"`);
    for (const e of r.errors || []) p.push('ERROR ' + e);
    if (r.markers && r.markers.length) p.push('MISSING COPY ' + r.markers.join(' '));
    const sec = (k, label) => { if (r[k] && r[k].length) { p.push(label + ' (' + r[k].length + ')'); r[k].forEach((x) => p.push('  ' + x)); } };
    sec('small', 'TEXT <14px'); sec('body15', 'BODY <16px'); sec('thin', 'WEIGHT <400'); sec('lh', 'LINE-HEIGHT tight'); sec('tap', 'TAP <44');
    sec('green', '#8FD6A8 TEXT ON LIGHT'); sec('contrast', 'CONTRAST'); sec('indic', 'ARABIC-INDIC DIGITS'); sec('imgs', 'IMG'); sec('anim', 'ANIM under reduced motion');
    sec('terms', 'COPY-SCAN candidates'); sec('msa', 'MSA candidates');
    if (r.text200) {
      if (r.text200.overflow) { p.push(`200% TEXT OVERFLOW ${r.text200.scrollWidth} > ${r.text200.clientWidth}`); r.text200.offenders.forEach((o) => p.push(`  sticks out [${o.side}] ${o.el} (${o.left}..${o.right}) "${o.text}"`)); }
      if (r.text200.mainFontPx < 30) p.push('200% TEXT did not scale main text (font ' + r.text200.mainFontPx + 'px)');
    }
    if (r.fontsLoaded && r.fontsLoaded.length < 2) p.push('fonts loaded: ' + JSON.stringify(r.fontsLoaded));
    if (p.length) L.push(`== ${r.page} [${r.view}]` + (r.screenshot ? ` shot=${r.screenshot}` : ''), ...p, '');
  }
  writeFileSync(path.join(OUT, 'summary.txt'), L.join('\n'));
  process.stderr.write(`done: ${results.length} runs -> ${OUT}\n`);
}

main().catch((e) => { console.error(e); process.exit(1); });
