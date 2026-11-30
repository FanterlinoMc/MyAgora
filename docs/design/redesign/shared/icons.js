/* MyAgora redesign prototype: line icons.
 * window.MA_ICONS[name] = a complete inline SVG string, drawn by hand on a
 * 24x24 grid, stroke = currentColor, stroke-width 1.75, no fill.
 * The one exception is 'star-filled', filled with currentColor on purpose
 * (a filled star is how a given rating reads at a glance).
 * Use MA.icon(name) from shell.js: it adds the class, and the 'icon-dir'
 * class (mirrored in RTL) for back / forward / chevron / collapse.
 * Category icons: 'cat-<id>' for every id in categories.js.
 */
(function () {
  'use strict';
  function svg(body, filled) {
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" ' +
      (filled ? 'fill="currentColor" stroke="currentColor" stroke-width="1.25"' : 'fill="none" stroke="currentColor" stroke-width="1.75"') +
      ' stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">' + body + '</svg>';
  }
  var STAR = 'M12 3.2l2.7 5.6 6.1.8-4.5 4.2 1.1 6.1L12 17l-5.4 2.9 1.1-6.1-4.5-4.2 6.1-.8z';

  window.MA_ICONS = {
    // ---- navigation ----
    'discover':   svg('<circle cx="12" cy="12" r="9"/><path d="M15.6 8.4l-2.1 5.1-5.1 2.1 2.1-5.1z"/>'),
    'categories': svg('<rect x="4" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.5"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.5"/>'),
    // ranked: a podium (the board). Not the owner's Insights bars.
    'ranked':     svg('<path d="M3.5 20.5h17"/><path d="M9 20.5V8.5h6v12"/><path d="M3.5 20.5v-7H9M15 11.5h5.5v9"/><path d="M11.3 5.2l.7-1.7.7 1.7"/>'),
    'near-me':    svg('<path d="M12 21s-6.5-5.8-6.5-11a6.5 6.5 0 0 1 13 0c0 5.2-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.3"/><path d="M4 21h16"/>'),
    'search':     svg('<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5L20 20"/>'),
    'orders':     svg('<path d="M6 3.5h12v17l-2.4-1.6-2.4 1.6-2.4-1.6-2.4 1.6L6 20.5z"/><path d="M9 8.5h6M9 12h6M9 15.5h3.5"/>'),
    'account':    svg('<circle cx="12" cy="8" r="4"/><path d="M4.5 20.5c.6-3.8 3.7-6 7.5-6s6.9 2.2 7.5 6"/>'),
    'store':      svg('<path d="M4.5 4h15l1.5 5H3z"/><path d="M3 9a3 3 0 0 0 6 0 3 3 0 0 0 6 0 3 3 0 0 0 6 0"/><path d="M5 11.5V20h14v-8.5"/><path d="M10 20v-4.5h4V20"/>'),
    'offer':      svg('<path d="M6 3.5h10.5a2.5 2.5 0 0 1 2.5 2.5v14.5H8.5A2.5 2.5 0 0 1 6 18z"/><path d="M6 18a2.5 2.5 0 0 1 2.5-2.5H19"/><path d="M9.5 7.5h6M9.5 11h4"/>'),
    'posts':      svg('<rect x="3.5" y="7" width="13.5" height="13.5" rx="2"/><path d="M7 4h11a2.5 2.5 0 0 1 2.5 2.5V17"/><path d="M7 11.5h6.5M7 15h4"/>'),
    'insights':   svg('<path d="M4 20h16"/><path d="M7 16.5V12M12 16.5V6.5M17 16.5v-7"/>'),
    'chat':       svg('<path d="M4.5 5h15a1 1 0 0 1 1 1v9.5a1 1 0 0 1-1 1H10l-5.5 4v-4h0a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1z"/><path d="M8.5 9.5h7M8.5 12.5h4.5"/>'),

    // ---- direction (flip in RTL via .icon-dir) ----
    'back':       svg('<path d="M19.5 12h-15"/><path d="M10.5 6l-6 6 6 6"/>'),
    'forward':    svg('<path d="M4.5 12h15"/><path d="M13.5 6l6 6-6 6"/>'),
    'chevron':    svg('<path d="M9.5 6l6 6-6 6"/>'),
    'chevron-down': svg('<path d="M6 9.5l6 6 6-6"/>'),   /* not directional: never flips */
    'collapse':   svg('<rect x="3.5" y="4.5" width="17" height="15" rx="2"/><path d="M9 4.5v15"/><path d="M15.5 9.5L13 12l2.5 2.5"/>'),

    // ---- views & objects ----
    'map':        svg('<path d="M3.5 6.5L9 4l6 2.5L20.5 4v13.5L15 20l-6-2.5L3.5 20z"/><path d="M9 4v13.5M15 6.5V20"/>'),
    'list':       svg('<path d="M9 6.5h11M9 12h11M9 17.5h11"/><path d="M4.5 6.5h.5M4.5 12h.5M4.5 17.5h.5"/>'),
    'star':       svg('<path d="' + STAR + '"/>'),
    'star-filled': svg('<path d="' + STAR + '"/>', true),
    'clock':      svg('<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>'),
    'pin':        svg('<path d="M12 21s-6.5-5.8-6.5-11a6.5 6.5 0 0 1 13 0c0 5.2-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.3"/>'),
    'helpful':    svg('<path d="M7.5 10.5V20H4.5v-9.5z"/><path d="M7.5 10.5l3.6-6.6a1.9 1.9 0 0 1 2.9 1.6v3.7h4.7a2 2 0 0 1 2 2.3l-1.2 6.8a2 2 0 0 1-2 1.7H7.5"/>'),
    'info':       svg('<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5.5"/><path d="M12 7.8v.1"/>'),
    'check':      svg('<path d="M5 12.5l4.5 4.5L19 7.5"/>'),
    'plus':       svg('<path d="M12 5v14M5 12h14"/>'),
    'minus':      svg('<path d="M5 12h14"/>'),
    'close':      svg('<path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/>'),
    'language':   svg('<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17"/><path d="M12 3.5c2.3 2.4 3.5 5.2 3.5 8.5s-1.2 6.1-3.5 8.5c-2.3-2.4-3.5-5.2-3.5-8.5s1.2-6.1 3.5-8.5z"/>'),
    'filter':     svg('<path d="M4 6.5h16M7 12h10M10 17.5h4"/>'),
    'pen':        svg('<path d="M4.5 19.5h4l10-10-4-4-10 10z"/><path d="M13 7l4 4"/>'),
    'photo':      svg('<rect x="3.5" y="4.5" width="17" height="15" rx="2"/><circle cx="9" cy="10" r="1.8"/><path d="M20.5 16l-4.5-4.5-8.5 8"/>'),
    'sun':        svg('<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4"/>'),
    'moon':       svg('<path d="M19.5 14.5A8 8 0 0 1 9.5 4.5a8 8 0 1 0 10 10z"/>'),

    // ---- social layer (Feed, posts, chat) ----
    // 'heart-filled' is the second deliberate filled glyph: a liked post.
    'feed':       svg('<rect x="4" y="3.5" width="16" height="17" rx="2"/><rect x="7" y="6.5" width="10" height="6" rx="1"/><path d="M7 15.5h10M7 18h6"/>'),
    'heart':      svg('<path d="M12 19.5s-7.5-4.4-7.5-10A4.2 4.2 0 0 1 12 7a4.2 4.2 0 0 1 7.5 2.5c0 5.6-7.5 10-7.5 10z"/>'),
    'heart-filled': svg('<path d="M12 19.5s-7.5-4.4-7.5-10A4.2 4.2 0 0 1 12 7a4.2 4.2 0 0 1 7.5 2.5c0 5.6-7.5 10-7.5 10z"/>', true),
    'share':      svg('<circle cx="17.5" cy="5.5" r="2.3"/><circle cx="6.5" cy="12" r="2.3"/><circle cx="17.5" cy="18.5" r="2.3"/><path d="M8.5 10.8l7-4.1M8.5 13.2l7 4.1"/>'),
    'play':       svg('<path d="M8 5.5v13l10.5-6.5z"/>'),
    'video':      svg('<rect x="3.5" y="6" width="12.5" height="12" rx="2"/><path d="M16 10.5l4.5-2.5v8l-4.5-2.5"/>'),
    'image':      svg('<rect x="3.5" y="4.5" width="17" height="15" rx="2"/><circle cx="9" cy="10" r="1.8"/><path d="M20.5 16l-4.5-4.5-8.5 8"/>'),
    'send':       svg('<path d="M4 12h9.5"/><path d="M4 4.5l16.5 7.5L4 19.5l2.5-7.5z"/>'),
    'edit':       svg('<path d="M4.5 19.5h4l10-10-4-4-10 10z"/><path d="M13 7l4 4"/><path d="M13 19.5h6.5"/>'),
    'trash':      svg('<path d="M4.5 7h15"/><path d="M9.5 7V4.5h5V7"/><path d="M6.5 7l.9 12.6a1 1 0 0 0 1 .9h7.2a1 1 0 0 0 1-.9L17.5 7"/><path d="M10.2 11v6M13.8 11v6"/>'),
    'more':       svg('<circle cx="5.5" cy="12" r="1.3"/><circle cx="12" cy="12" r="1.3"/><circle cx="18.5" cy="12" r="1.3"/>'),

    // ---- one per category (ids from categories.js) ----
    'cat-active-life':       svg('<path d="M6.5 7v10M17.5 7v10M3.5 9.5v5M20.5 9.5v5M6.5 12h11"/>'),
    'cat-art-entertainment': svg('<path d="M12 3.5a8.5 8.5 0 1 0 0 17c1.2 0 1.8-.9 1.4-1.9-.4-1.1.3-2.1 1.5-2.1h2.1a3.5 3.5 0 0 0 3.5-3.5c0-5.3-3.8-9.5-8.5-9.5z"/><circle cx="7.8" cy="11" r="1.1"/><circle cx="10" cy="7.3" r="1.1"/><circle cx="14.4" cy="7.3" r="1.1"/>'),
    'cat-beauty-spa':        svg('<path d="M12 20c-4.3 0-8-2.6-8-7 2.8 0 5.4 1.2 8 4 2.6-2.8 5.2-4 8-4 0 4.4-3.7 7-8 7z"/><path d="M12 17c-2.2-2.6-2.6-6 0-10.5 2.6 4.5 2.2 7.9 0 10.5z"/>'),
    'cat-cinema':            svg('<rect x="4" y="3.5" width="16" height="17" rx="2"/><path d="M8 3.5v17M16 3.5v17M4 8h4M4 12h4M4 16h4M16 8h4M16 12h4M16 16h4"/>'),
    'cat-coffee-shops':      svg('<path d="M4.5 9h11v5a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5z"/><path d="M15.5 10.5h1.5a2.5 2.5 0 0 1 0 5h-1.8"/><path d="M8 3.5v2.5M11.5 3.5v2.5"/>'),
    'cat-event-planning':    svg('<ellipse cx="12" cy="9" rx="5" ry="6"/><path d="M11 15l1 1.5 1-1.5"/><path d="M12 16.5c0 1.6-1.6 2-1.6 4"/>'),
    'cat-fashion':           svg('<path d="M10.2 5.8a1.9 1.9 0 1 1 1.8 2.4v1.3"/><path d="M12 9.5l-8.4 6.3a.9.9 0 0 0 .5 1.7h15.8a.9.9 0 0 0 .5-1.7z"/>'),
    'cat-health-medical':    svg('<path d="M12 20s-8-4.6-8-10.3A4.3 4.3 0 0 1 12 7a4.3 4.3 0 0 1 8 2.7C20 15.4 12 20 12 20z"/><path d="M7 12.5h2.8l1.5-2.5 2.2 5 1.4-2.5H17"/>'),
    'cat-home-services':     svg('<rect x="4" y="4" width="13" height="5" rx="1.5"/><path d="M17 6.5h2.5V11.5H11V14"/><rect x="9.5" y="14" width="3" height="6.5" rx="1"/>'),
    'cat-hotels-travel':     svg('<rect x="4" y="7" width="16" height="13" rx="2"/><path d="M9 7V5a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2"/><path d="M8.5 7v13M15.5 7v13"/>'),
    'cat-local-flavor':      svg('<path d="M3.5 11h17"/><path d="M5 11a7 7 0 0 0 14 0"/><path d="M9.5 20.5h5"/><path d="M9.5 7.5c0-1.2 1.2-1.2 1.2-2.5M13.3 7.5c0-1.2 1.2-1.2 1.2-2.5"/>'),
    'cat-pets':              svg('<circle cx="6.5" cy="10.5" r="1.6"/><circle cx="9.8" cy="6.5" r="1.6"/><circle cx="14.2" cy="6.5" r="1.6"/><circle cx="17.5" cy="10.5" r="1.6"/><path d="M12 12c-2.6 0-5 3-5 5.6 0 1.5 1.1 2.4 2.4 2.4 1 0 1.7-.6 2.6-.6s1.6.6 2.6.6c1.3 0 2.4-.9 2.4-2.4C17 15 14.6 12 12 12z"/>'),
    'cat-shopping':          svg('<path d="M5 8.5h14l-1.1 11.5H6.1z"/><path d="M9 11V7a3 3 0 0 1 6 0v4"/>'),
    'cat-tech-stores':       svg('<rect x="5" y="4.5" width="14" height="10" rx="1.5"/><path d="M2.5 19.5h19l-2.2-5H4.7z"/>')
  };
})();
