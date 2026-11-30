/* MyAgora redesign prototype: the shell.
 *
 * Implements the shell.js API in BRIEF.md part 2. Load order on every page:
 *   shared/tokens.css, shared/components.css,
 *   shared/categories.js, shared/icons.js, shared/copy.js, shared/shell.js
 * (scripts at the end of <body>, or deferred). copy.js may be missing; the
 * shell's own strings have defaults below.
 *
 * Page usage:
 *   <main id="main"> ... </main>
 *   <script> MA.mountShell({ kind:'customer', active:'ranked',
 *            title: MA.t('nav.ranked'), back: null }); </script>
 */
(function () {
  'use strict';

  // ---- Where the prototype root is (pages live at two depths) ------------
  // Captured now: document.currentScript is null once this file has run.
  var SCRIPT = document.currentScript;
  var ROOT = (function () {
    var src = SCRIPT && SCRIPT.src ? SCRIPT.src : '';
    var i = src.lastIndexOf('shared/shell.js');
    return i >= 0 ? src.slice(0, i) : '';
  })();

  // ---- URL state ---------------------------------------------------------
  var params = new URLSearchParams(window.location.search);
  var lang = params.get('lang') === 'en' ? 'en' : 'ar';          // default ar
  var themeParam = params.get('theme');
  themeParam = themeParam === 'dark' || themeParam === 'light' ? themeParam : null;

  function effectiveTheme() {
    if (themeParam) return themeParam;
    try {
      return window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
    } catch (e) { return 'light'; }
  }

  var html = document.documentElement;
  html.setAttribute('lang', lang);
  html.setAttribute('dir', lang === 'ar' ? 'rtl' : 'ltr');
  // With no ?theme= the attribute stays unset and tokens.css uses the OS setting
  // (prefers-color-scheme). An explicit ?theme= always wins.
  if (themeParam) html.setAttribute('data-theme', themeParam);
  else html.removeAttribute('data-theme');

  // ---- Fonts: add the Google Fonts link if the page did not ---------------
  (function ensureFonts() {
    var links = document.querySelectorAll('link[href*="fonts.googleapis.com"]');
    if (links.length) return;
    var head = document.head || document.getElementsByTagName('head')[0];
    ['https://fonts.googleapis.com', 'https://fonts.gstatic.com'].forEach(function (u, i) {
      var p = document.createElement('link');
      p.rel = 'preconnect'; p.href = u;
      if (i === 1) p.crossOrigin = 'anonymous';
      head.appendChild(p);
    });
    var l = document.createElement('link');
    l.rel = 'stylesheet';
    l.href = 'https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@400;500;600;700&family=Readex+Pro:wght@400;500;600;700&display=swap';
    head.appendChild(l);
  })();

  // ---- Shell strings ------------------------------------------------------
  // Used ONLY when neither MA_PAGE_COPY nor MA_COPY has the key, so the
  // shell works before copy.js exists. Keys are the ones copy.js should use.
  var SHELL_COPY = {
    en: {
      'nav.discover': 'Discover',
      'nav.ranked': 'Ranked',
      'nav.feed': 'Feed',
      'nav.chat': 'Chat',
      'nav.nearMe': 'Near me',
      'nav.search': 'Search',
      'nav.orders': 'Orders',
      'nav.account': 'Account',
      'nav.ownerPage': 'Page',
      'nav.ownerOffer': 'What you offer',
      'nav.ownerOrders': 'Orders',
      'nav.ownerPosts': 'Posts & chat',
      'nav.ownerInsights': 'Insights',
      'nav.myBusiness': 'My business',
      'nav.backToShopping': 'Back to browsing',
      'nav.main': 'Main menu',
      'nav.ownerMain': 'My business menu',
      'nav.back': 'Back',
      'common.home': 'MyAgora home',
      'search.placeholder': 'Search businesses or what they offer',
      'nav.languageSwitch': 'ع',
      'nav.languageSwitchLabel': 'اقرا بالعربي',
      'common.themeToDark': 'Switch to dark theme',
      'common.themeToLight': 'Switch to light theme',
      'nav.collapse': 'Collapse menu',
      'nav.expand': 'Expand menu',
      'nav.skipToContent': 'Skip to content'
    },
    ar: {
      'nav.discover': 'اكتشف',
      'nav.ranked': 'الترتيب',
      'nav.feed': 'المنشورات',
      'nav.chat': 'الشات',
      'nav.nearMe': 'جنبي',
      'nav.search': 'دوّر',
      'nav.orders': 'طلباتي',
      'nav.account': 'حسابي',
      'nav.ownerPage': 'الصفحة',
      'nav.ownerOffer': 'اللي بتقدّمه',
      'nav.ownerOrders': 'الطلبات',
      'nav.ownerPosts': 'المنشورات والشات',
      'nav.ownerInsights': 'الأرقام',
      'nav.myBusiness': 'شغلي',
      'nav.backToShopping': 'ارجع للتصفح',
      'nav.main': 'القايمة الرئيسية',
      'nav.ownerMain': 'قايمة شغلي',
      'nav.back': 'رجوع',
      'common.home': 'الصفحة الرئيسية لـ MyAgora',
      'search.placeholder': 'دوّر على مكان أو على حاجة بيقدّمها',
      'nav.languageSwitch': 'EN',
      'nav.languageSwitchLabel': 'Switch to English',
      'common.themeToDark': 'خلّي الشاشة غامقة',
      'common.themeToLight': 'خلّي الشاشة فاتحة',
      'nav.collapse': 'صغّر القايمة',
      'nav.expand': 'كبّر القايمة',
      'nav.skipToContent': 'روح للمحتوى'
    }
  };

  function lookup(table, key, forLang) {
    if (!table) return undefined;
    var l = table[forLang || lang];
    if (l && Object.prototype.hasOwnProperty.call(l, key)) return l[key];
    return undefined;
  }

  // Read MA_PAGE_COPY / MA_COPY at call time (pages may define them late).
  function t(key, vars) {
    var s = lookup(window.MA_PAGE_COPY, key);
    if (s === undefined) s = lookup(window.MA_COPY, key);
    if (s === undefined) s = lookup(SHELL_COPY, key);
    if (s === undefined) return '[[' + key + ']]';
    if (vars) {
      s = String(s).replace(/\{(\w+)\}/g, function (m, k) {
        return Object.prototype.hasOwnProperty.call(vars, k) ? String(vars[k]) : m;
      });
    }
    return s;
  }
  // The same chain for a given language (sheets that show both at once).
  function tFor(forLang, key) {
    var s = lookup(window.MA_PAGE_COPY, key, forLang);
    if (s === undefined) s = lookup(window.MA_COPY, key, forLang);
    if (s === undefined) s = lookup(SHELL_COPY, key, forLang);
    return s === undefined ? "[[" + key + "]]" : s;
  }
  function has(key) {
    return lookup(window.MA_PAGE_COPY, key) !== undefined ||
      lookup(window.MA_COPY, key) !== undefined ||
      lookup(SHELL_COPY, key) !== undefined;
  }

  // ---- Categories ---------------------------------------------------------
  function categories() { return window.MA_CATEGORIES || []; }
  function cat(id) {
    var list = categories();
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i];
    return null;
  }
  function catLabel(id) {
    var c = cat(id);
    return c ? c[lang] : '[[cat.' + id + ']]';
  }

  // ---- Links ----------------------------------------------------------------
  // href('category.html', {cat:'pets'}) -> 'category.html?cat=pets&lang=ar'
  // A path starting with '~/' resolves from the prototype root, so it works
  // from any depth: href('~/screens/discover.html').
  // lang always carried; theme carried only when the URL set it explicitly.
  // Sticky params (STICKY) are carried too while the current URL has them:
  // flow=1 keeps the clickable walk-through going on every link the shell or
  // a page builds. Pass {flow: null} to leave it.
  // A param set to null/undefined is dropped.
  var STICKY = ['flow'];
  function href(path, extra) {
    path = path == null ? '' : String(path);
    if (path.indexOf('~/') === 0) path = ROOT + path.slice(2);
    var hash = '';
    var h = path.indexOf('#');
    if (h >= 0) { hash = path.slice(h); path = path.slice(0, h); }
    var q = '';
    var qi = path.indexOf('?');
    if (qi >= 0) { q = path.slice(qi + 1); path = path.slice(0, qi); }
    var sp = new URLSearchParams(q);
    if (extra) {
      Object.keys(extra).forEach(function (k) {
        var v = extra[k];
        if (v === null || v === undefined) sp.delete(k);
        else sp.set(k, String(v));
      });
    }
    if (!extra || !Object.prototype.hasOwnProperty.call(extra, 'lang')) sp.set('lang', lang);
    if (!extra || !Object.prototype.hasOwnProperty.call(extra, 'theme')) {
      if (themeParam) sp.set('theme', themeParam); else sp.delete('theme');
    }
    STICKY.forEach(function (k) {
      if (extra && Object.prototype.hasOwnProperty.call(extra, k)) return;
      if (sp.has(k)) return;
      var v = params.get(k);
      if (v !== null && v !== '') sp.set(k, v);
    });
    var qs = sp.toString();
    return path + (qs ? '?' + qs : '') + hash;
  }

  // The current page with some params changed; every other param kept.
  function selfHref(changes) {
    var sp = new URLSearchParams(window.location.search);
    Object.keys(changes).forEach(function (k) {
      if (changes[k] === null) sp.delete(k); else sp.set(k, changes[k]);
    });
    var qs = sp.toString();
    return window.location.pathname + (qs ? '?' + qs : '') + window.location.hash;
  }

  // ---- Icons --------------------------------------------------------------
  // Icons that point along the reading direction; they flip in RTL.
  // 'send' points along the reading direction too. Media and overflow glyphs
  // (play, share, more) never flip.
  var DIR_ICONS = { back: 1, forward: 1, chevron: 1, collapse: 1, send: 1 };
  function icon(name, opts) {
    opts = opts || {};
    var icons = window.MA_ICONS || {};
    var svg = icons[name];
    if (!svg) return '<span class="ma-icon ma-icon--missing" aria-hidden="true">[' + name + ']</span>';
    var cls = 'ma-icon';
    if (opts.dir || (opts.dir !== false && DIR_ICONS[name])) cls += ' icon-dir';
    if (opts.class) cls += ' ' + opts.class;
    var attrs = 'class="' + cls + '"';
    if (opts.size) attrs += ' width="' + opts.size + '" height="' + opts.size + '"';
    if (opts.label) {
      svg = svg.replace(' aria-hidden="true"', '');
      attrs += ' role="img" aria-label="' + escapeAttr(opts.label) + '"';
    }
    return svg.replace('<svg ', '<svg ' + attrs + ' ');
  }
  function catIcon(id, opts) { return icon('cat-' + id, opts); }

  function escapeHtml(s) {
    return String(s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function escapeAttr(s) { return escapeHtml(s); }

  // ---- Copy into the DOM -------------------------------------------------
  // data-t="key"                 -> textContent
  // data-t-placeholder="key"     -> placeholder
  // data-t-aria-label="key"      -> aria-label
  // data-t-title="key"           -> title
  function applyCopy(scope) {
    var rootEl = scope || document;
    rootEl.querySelectorAll('[data-t]').forEach(function (el) {
      el.textContent = t(el.getAttribute('data-t'));
    });
    [['data-t-placeholder', 'placeholder'], ['data-t-aria-label', 'aria-label'], ['data-t-title', 'title']]
      .forEach(function (pair) {
        rootEl.querySelectorAll('[' + pair[0] + ']').forEach(function (el) {
          el.setAttribute(pair[1], t(el.getAttribute(pair[0])));
        });
      });
  }

  // ---- Navigation config --------------------------------------------------
  // Customer destinations. ORDER OF THIS ARRAY = order of the tabs (bottom
  // bar and side nav), and the wordmark links to the FIRST entry.
  // Open product decision (brief): to put the board (Ranked) first, move the
  // 'ranked' line above the 'discover' line. Nothing else changes (both are
  // bar:true, so the bottom bar keeps the same five tabs).
  // bar:true = in the mobile bottom bar: Discover · Ranked · Feed · Near me ·
  // Account (Part 1c: Ranked replaced Categories; a category is the board
  // filtered, screens/ranked.html?cat=<id>). Keep it to five: renderBottomBar
  // takes the first five bar:true items and silently drops a sixth.
  // bar:false = side nav only (desktop lists every destination). Search lives
  // in the top bar of every customer screen; Orders is the top row of Account
  // (plus the "Your order" banner on Discover); Chat is reached from business
  // pages, posts and Account (amendment 1b).
  var CUSTOMER_NAV = [
    { id: 'discover',   key: 'nav.discover', icon: 'discover',   path: 'screens/discover.html',   bar: true },
    { id: 'ranked',     key: 'nav.ranked', icon: 'ranked',     path: 'screens/ranked.html',     bar: true },
    { id: 'feed',       key: 'nav.feed', icon: 'feed',       path: 'screens/feed.html',       bar: true },
    { id: 'search',     key: 'nav.search', icon: 'search',     path: 'screens/search.html',     bar: false },
    { id: 'near-me',    key: 'nav.nearMe', icon: 'near-me',    path: 'screens/near-me.html',    bar: true },
    { id: 'orders',     key: 'nav.orders', icon: 'orders',     path: 'screens/orders.html',     bar: false, barHome: 'account' },
    { id: 'chat',       key: 'nav.chat', icon: 'chat',       path: 'screens/chat.html',       bar: false, barHome: 'account' },
    { id: 'account',    key: 'nav.account', icon: 'account',    path: 'screens/account.html',    bar: true }
  ];

  // Owner space ("My business"). Insights and Posts & chat are designed;
  // the rest open the honest stub.
  var OWNER_NAV = [
    { id: 'owner-page',     key: 'nav.ownerPage', icon: 'store',    path: 'screens/stub.html?s=owner-page' },
    { id: 'owner-offer',    key: 'nav.ownerOffer', icon: 'offer',    path: 'screens/stub.html?s=owner-offer' },
    { id: 'owner-orders',   key: 'nav.ownerOrders', icon: 'orders',   path: 'screens/stub.html?s=owner-orders' },
    { id: 'owner-posts',    key: 'nav.ownerPosts', icon: 'posts',    path: 'screens/owner-posts.html' },
    { id: 'owner-insights', key: 'nav.ownerInsights', icon: 'insights', path: 'screens/owner-insights.html' }
  ];
  var OWNER_EXIT = 'screens/account.html';

  function navHref(item) { return href('~/' + item.path); }
  function navLabel(item) { return t(item.key); }
  // Label for any nav id (customer or owner), or null if unknown.
  function navLabelFor(id) {
    var all = CUSTOMER_NAV.concat(OWNER_NAV);
    for (var i = 0; i < all.length; i++) if (all[i].id === id) return t(all[i].key);
    return null;
  }

  // ---- Side nav collapsed state (per viewer convenience) -----------------
  var NAV_KEY = 'ma.sidenav.collapsed';
  function readCollapsed() {
    try { return window.localStorage.getItem(NAV_KEY) === '1'; } catch (e) { return false; }
  }
  function writeCollapsed(v) {
    try { window.localStorage.setItem(NAV_KEY, v ? '1' : '0'); } catch (e) { /* private mode */ }
  }
  function setCollapsed(v) {
    html.setAttribute('data-nav', v ? 'collapsed' : 'expanded');
    var btn = document.querySelector('.ma-sidenav__collapse');
    if (btn) {
      btn.setAttribute('aria-expanded', v ? 'false' : 'true');
      var lbl = t(v ? 'nav.expand' : 'nav.collapse');
      btn.setAttribute('aria-label', lbl);
      var txt = btn.querySelector('.ma-sidenav__label');
      if (txt) txt.textContent = lbl;
    }
  }

  // ---- Rendering ------------------------------------------------------------
  function wordmark(cls, toHref) {
    return '<a class="ma-wordmark ' + (cls || '') + '" href="' + escapeAttr(toHref) + '" aria-label="' +
      escapeAttr(t('common.home')) + '" lang="en" dir="ltr">MyAgora</a>';
  }

  function renderSideNav(kind, active) {
    var items = kind === 'owner' ? OWNER_NAV : CUSTOMER_NAV;
    var homeHref = kind === 'owner' ? navHref(OWNER_NAV[OWNER_NAV.length - 1]) : navHref(CUSTOMER_NAV[0]);
    var out = '<nav class="ma-sidenav" aria-label="' + escapeAttr(t(kind === 'owner' ? 'nav.ownerMain' : 'nav.main')) + '">';
    out += '<div class="ma-sidenav__head">' + wordmark('ma-sidenav__wordmark', homeHref) + '</div>';
    if (kind === 'owner') {
      out += '<p class="ma-sidenav__context"><span class="ma-sidenav__context-icon">' + icon('store') +
        '</span><span class="ma-sidenav__label">' + escapeHtml(t('nav.myBusiness')) + '</span></p>';
    }
    out += '<ul class="ma-sidenav__list" role="list">';
    items.forEach(function (it) {
      var cur = it.id === active;
      out += '<li><a class="ma-sidenav__item' + (cur ? ' is-active' : '') + (it.id === 'search' ? ' ma-sidenav__item--search' : '') +
        '" href="' + escapeAttr(navHref(it)) + '"' + (cur ? ' aria-current="page"' : '') +
        ' data-tip="' + escapeAttr(navLabel(it)) + '">' + icon(it.icon) +
        '<span class="ma-sidenav__label">' + escapeHtml(navLabel(it)) + '</span></a></li>';
    });
    out += '</ul>';
    out += '<div class="ma-sidenav__foot">';
    if (kind === 'owner') {
      out += '<a class="ma-sidenav__item ma-sidenav__exit" href="' + escapeAttr(href('~/' + OWNER_EXIT)) +
        '" data-tip="' + escapeAttr(t('nav.backToShopping')) + '">' + icon('back') +
        '<span class="ma-sidenav__label">' + escapeHtml(t('nav.backToShopping')) + '</span></a>';
    }
    out += '<button type="button" class="ma-sidenav__item ma-sidenav__collapse" aria-expanded="true">' +
      icon('collapse') + '<span class="ma-sidenav__label"></span></button>';
    out += '</div></nav>';
    return out;
  }

  function renderBottomBar(kind, active) {
    var items = kind === 'owner' ? OWNER_NAV : CUSTOMER_NAV.filter(function (i) { return i.bar; });
    var out = '<nav class="ma-bottombar" aria-label="' + escapeAttr(t(kind === 'owner' ? 'nav.ownerMain' : 'nav.main')) + '"><ul role="list">';
    // A destination outside the bar (barHome) lights the bar item a phone
    // reaches it from (Orders and Chat live in Account), without aria-current.
    var home = null;
    CUSTOMER_NAV.forEach(function (i) { if (i.id === active && i.barHome) home = i.barHome; });
    items.slice(0, 5).forEach(function (it) {
      var cur = it.id === active;
      var lit = cur || (kind !== 'owner' && it.id === home);
      out += '<li><a class="ma-bottombar__item' + (lit ? ' is-active' : '') + '" href="' + escapeAttr(navHref(it)) + '"' +
        (cur ? ' aria-current="page"' : '') + '>' + icon(it.icon) +
        '<span class="ma-bottombar__label">' + escapeHtml(navLabel(it)) + '</span></a></li>';
    });
    out += '</ul></nav>';
    return out;
  }

  function renderTopBar(opts) {
    var kind = opts.kind;
    var isTop = opts.back === null || opts.back === undefined;
    var out = '<header class="ma-topbar' + (isTop ? ' is-top' : '') + (kind === 'owner' ? ' ma-topbar--owner' : '') + '">';
    out += '<div class="ma-topbar__row">';

    // Leading position: a way back, always.
    if (!isTop && opts.back === 'history') {
      out += '<button type="button" class="ma-iconbtn ma-topbar__back" data-ma-back aria-label="' +
        escapeAttr(t('nav.back')) + '">' + icon('back') + '</button>';
    } else if (!isTop) {
      out += '<a class="ma-iconbtn ma-topbar__back" href="' + escapeAttr(href(opts.back)) + '" aria-label="' +
        escapeAttr(t('nav.back')) + '">' + icon('back') + '</a>';
    } else if (kind === 'owner') {
      // Top-level owner tab: the way back is the exit to shopping.
      out += '<a class="ma-iconbtn ma-topbar__back" href="' + escapeAttr(href('~/' + OWNER_EXIT)) + '" aria-label="' +
        escapeAttr(t('nav.backToShopping')) + '">' + icon('back') + '</a>';
    } else {
      // Top-level customer tab: the wordmark is the home link.
      out += wordmark('ma-topbar__wordmark', navHref(CUSTOMER_NAV[0]));
    }

    var tag = opts.heading === false ? 'div' : 'h1';
    out += '<' + tag + ' class="ma-topbar__title">' + escapeHtml(opts.title || '') + '</' + tag + '>';

    out += '<div class="ma-topbar__actions">';
    if (kind === 'customer' && opts.active !== 'search') {
      var sHref = href('~/screens/search.html');
      out += '<a class="ma-topbar__search-field" href="' + escapeAttr(sHref) + '">' + icon('search') +
        '<span>' + escapeHtml(t('search.placeholder')) + '</span></a>';
      out += '<a class="ma-iconbtn ma-topbar__search-btn" href="' + escapeAttr(sHref) + '" aria-label="' +
        escapeAttr(t('nav.search')) + '">' + icon('search') + '</a>';
    }
    var other = lang === 'ar' ? 'en' : 'ar';
    out += '<a class="ma-iconbtn ma-langswitch" href="' + escapeAttr(selfHref({ lang: other })) + '" hreflang="' + other +
      '" lang="' + other + '" aria-label="' + escapeAttr(t('nav.languageSwitchLabel')) + '">' +
      '<span aria-hidden="true">' + escapeHtml(t('nav.languageSwitch')) + '</span></a>';
    var dark = effectiveTheme() === 'dark';
    out += '<a class="ma-iconbtn ma-themeswitch" href="' + escapeAttr(selfHref({ theme: dark ? 'light' : 'dark' })) +
      '" aria-label="' + escapeAttr(t(dark ? 'common.themeToLight' : 'common.themeToDark')) + '">' +
      icon(dark ? 'sun' : 'moon') + '</a>';
    out += '</div></div>';

    // Mobile search row on top-level customer tabs.
    if (kind === 'customer' && isTop && opts.active !== 'search') {
      out += '<div class="ma-topbar__searchrow"><a class="ma-searchentry" href="' + escapeAttr(href('~/screens/search.html')) + '">' +
        icon('search') + '<span>' + escapeHtml(t('search.placeholder')) + '</span></a></div>';
    }
    // Owner context strip (mobile): which space you are in, and the exit.
    if (kind === 'owner') {
      out += '<div class="ma-topbar__context"><span class="ma-topbar__context-label">' + icon('store') +
        '<span>' + escapeHtml(t('nav.myBusiness')) + '</span></span>' +
        '<a class="ma-textlink" href="' + escapeAttr(href('~/' + OWNER_EXIT)) + '">' + escapeHtml(t('nav.backToShopping')) + '</a></div>';
    }
    out += '</header>';
    return out;
  }

  var mounted = false;
  function mountShell(opts) {
    opts = opts || {};
    var kind = opts.kind === 'owner' ? 'owner' : 'customer';
    opts.kind = kind;
    if (mounted) {
      document.querySelectorAll('.ma-skip, .ma-sidenav, .ma-topbar, .ma-bottombar').forEach(function (n) { n.remove(); });
    }
    mounted = true;
    if (opts.title) document.title = opts.title + ' · MyAgora';

    var body = document.body;
    body.classList.add('ma-app', 'ma-app--' + kind);

    var main = document.getElementById('main');
    if (!main) {
      main = document.createElement('main');
      main.id = 'main';
      body.appendChild(main);
    }
    main.setAttribute('tabindex', '-1');

    var skip = document.createElement('a');
    skip.className = 'ma-skip';
    skip.href = '#main';
    skip.textContent = t('nav.skipToContent');

    var tmp = document.createElement('div');
    tmp.innerHTML = renderSideNav(kind, opts.active) + renderTopBar(opts) + renderBottomBar(kind, opts.active);
    var side = tmp.children[0], top = tmp.children[1], bottom = tmp.children[2];

    body.insertBefore(skip, body.firstChild);
    body.insertBefore(side, skip.nextSibling);
    main.parentNode.insertBefore(top, main);
    body.appendChild(bottom);

    setCollapsed(readCollapsed());
    side.querySelector('.ma-sidenav__collapse').addEventListener('click', function () {
      var v = html.getAttribute('data-nav') !== 'collapsed';
      writeCollapsed(v);
      setCollapsed(v);
    });
    var backBtn = top.querySelector('[data-ma-back]');
    if (backBtn) {
      backBtn.addEventListener('click', function () {
        if (window.history.length > 1) window.history.back();
        else window.location.href = navHref(CUSTOMER_NAV[0]);
      });
    }
    applyCopy();
    return { sideNav: side, topBar: top, bottomBar: bottom, main: main };
  }

  // ---- Public API ---------------------------------------------------------
  window.MA = {
    lang: lang,
    dir: lang === 'ar' ? 'rtl' : 'ltr',
    theme: effectiveTheme(),        // 'light' | 'dark' as rendered
    themeParam: themeParam,         // what the URL asked for, or null
    root: ROOT,
    flow: params.get('flow') === '1', // the clickable walk-through is on
    t: t,
    tFor: tFor,
    has: has,
    cat: cat,
    catLabel: catLabel,
    catIcon: catIcon,
    categories: categories,
    href: href,
    selfHref: selfHref,
    icon: icon,
    escape: escapeHtml,
    applyCopy: applyCopy,
    mountShell: mountShell,
    navLabel: navLabelFor,
    CUSTOMER_NAV: CUSTOMER_NAV,
    OWNER_NAV: OWNER_NAV
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', function () { applyCopy(); });
  } else {
    applyCopy();
  }
})();
