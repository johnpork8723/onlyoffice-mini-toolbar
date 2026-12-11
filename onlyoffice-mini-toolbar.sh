#!/bin/bash
# Adds a floating mini toolbar to the ONLYOFFICE Flatpak (Document editor).
# Unofficial; not made or endorsed by ONLYOFFICE. License: AGPL-3.0 (see LICENSE).
#   Install:  sudo bash onlyoffice-mini-toolbar.sh
#   Remove:   sudo bash onlyoffice-mini-toolbar.sh remove
set -euo pipefail
APP=org.onlyoffice.desktopeditors
TAG='<script src="mini-toolbar.js"></script>'

ROOT="${ONLYOFFICE_DIR:-$(flatpak info --show-location "$APP")}"
PAGE=$(find "$ROOT" -type f -path '*/web-apps/apps/documenteditor/main/index.html' | head -n 1)
[ -n "$PAGE" ] || { echo "Could not find the Document editor inside $ROOT. Nothing was changed."; exit 1; }
DIR=$(dirname "$PAGE")

if [ "${1:-}" = "remove" ]; then
  for f in "$DIR"/index.html "$DIR"/index_loader.html; do
    [ -f "$f.orig" ] && mv -f "$f.orig" "$f"
  done
  rm -f "$DIR/mini-toolbar.js"
  echo "Mini toolbar removed. Restart ONLYOFFICE."
  exit 0
fi

cat > "$DIR/mini-toolbar.js" <<'JS'
(function () {
  'use strict';
  var bar, api, state = {}, hooked = false;
  function getApi() { return (window.Asc && window.Asc.editor) || window.editor; }
  function rgb(hex) { return window.Common.Utils.ThemeColor.getRgbColor(hex); }

  function done() {
    if (api.asc_enableKeyEvents) api.asc_enableKeyEvents(true);
    if (window.Common && Common.NotificationCenter) Common.NotificationCenter.trigger('edit:complete');
  }
  function run(fn) {
    try { fn(); done(); } catch (e) { console.error('mini-toolbar', e); }
  }
  function hide() { closeMenu(); if (bar) bar.style.display = 'none'; }

  var fontSel, sizeSel, menu, painting = false;
  var last = { highlight: 'ffff00', color: 'ff0000' };
  var fonts = ['Aptos', 'Arial', 'Calibri', 'Cambria', 'Courier New', 'Georgia', 'Liberation Sans', 'Times New Roman', 'Verdana'];
  var SIZES = [8, 9, 10, 11, 12, 14, 16, 18, 20, 22, 24, 26, 28, 36, 48, 72];

  function el(tag, css, parent) {
    var e = document.createElement(tag);
    e.style.cssText = css || '';
    if (parent) parent.appendChild(e);
    return e;
  }
  function svg(body, w) {
    return '<svg width="' + (w || 20) + '" height="20" viewBox="0 0 ' + (w || 20) + ' 20" fill="none" stroke="currentColor" stroke-width="1.3">' + body + '</svg>';
  }
  function button(parent, html, title, css, onClick) {
    var b = el('button', 'border:0;color:var(--text-normal,#222);min-width:28px;height:28px;padding:0 3px;cursor:pointer;border-radius:4px;display:flex;flex-direction:column;align-items:center;justify-content:center;font:15px sans-serif;' + css, parent);
    b.innerHTML = html; b.title = title;
    b.addEventListener('mousedown', function (e) { e.preventDefault(); });
    b.addEventListener('click', function () { onClick(b); });
    return b;
  }
  function closeMenu() { if (menu) { menu.remove(); menu = null; } }
  function arrow(parent, title, items) {
    button(parent, svg('<path d="M2 8l3 3 3-3"/>', 10), title, 'min-width:12px;padding:0;margin-right:3px;', function (b) {
      var again = menu && menu.owner === b;
      closeMenu();
      if (again) return;
      menu = el('div', 'position:absolute;top:100%;margin-top:3px;background:var(--background-toolbar,#fff);color:var(--text-normal,#222);border:1px solid var(--border-toolbar,#bbb);border-radius:6px;box-shadow:0 3px 12px rgba(0,0,0,.25);padding:4px;display:grid;grid-template-columns:repeat(4,34px);gap:3px', bar);
      menu.owner = b;
      menu.style.left = Math.max(0, Math.min(b.offsetLeft - 60, bar.offsetWidth - 160)) + 'px';
      items.forEach(function (it) {
        button(menu, it[0], it[1], it[2], function () { closeMenu(); run(it[3]); });
      });
    });
  }

  function select(parent, title, width, onPick) {
    var s = el('select', 'height:30px;color:var(--text-normal,#222);background:var(--background-normal,#fff);border:1px solid var(--border-regular-control,#bbb);border-radius:5px;margin-right:3px;width:' + width + 'px', parent);
    s.title = title;
    s.addEventListener('change', function () { var v = s.value; run(function () { onPick(v); }); });
    return s;
  }
  // Build the option list only when it changes; otherwise just move the selection.
  function fill(s, values, current) {
    if (!s) return;
    if (s.source !== values) {
      s.textContent = ''; s.source = values; s.extra = null;
      var frag = document.createDocumentFragment();
      values.forEach(function (v) { el('option', '', frag).textContent = v; });
      s.appendChild(frag);
    }
    var v = String(current);
    if (s.value === v) return;
    if (s.extra) { s.extra.remove(); s.extra = null; }
    s.value = v;
    if (s.value !== v) {
      s.extra = el('option'); s.extra.textContent = v;
      s.insertBefore(s.extra, s.firstChild); s.value = v;
    }
  }
  function row() { return el('div', 'display:flex;gap:2px;align-items:center', bar); }
  function toggle(parent, key, html, title, css, method) {
    var b = button(parent, html, title, css, function () {
      run(function () { var on = !state[key]; api[method](on); state[key] = on; paint(); });
    });
    b.setAttribute('data-key', key);
  }
  function paint() {
    if (!bar || bar.style.display === 'none') return;
    bar.querySelectorAll('[data-key]').forEach(function (b) {
      b.style.background = state[b.getAttribute('data-key')] ? 'var(--highlight-button-pressed,#cde0ff)' : '';
    });
    fill(fontSel, fonts, state.font || '');
    fill(sizeSel, SIZES, state.size || '');
  }
  function stripe(c) { return '<span style="display:block;width:20px;height:4px;background:#' + c + '"></span>'; }
  function swatch(c) { return '<span style="display:block;width:20px;height:20px;border:1px solid #999;background:#' + c + '"></span>'; }
  function lines(marks) { return svg(marks + '<path d="M8 4h11M8 10h11M8 16h11"/>'); }
  function dots() { return '<g fill="#4c9be8" stroke="none"><rect x="1" y="2.5" width="3" height="3"/><rect x="1" y="8.5" width="3" height="3"/><rect x="1" y="14.5" width="3" height="3"/></g>'; }
  function nums() { return '<g fill="#4c9be8" stroke="none" font-size="6" font-family="sans-serif" font-weight="bold"><text x="1" y="6">1</text><text x="1" y="12">2</text><text x="1" y="18">3</text></g>'; }

  function highlight(c) {
    if (!c) api.SetMarkerFormat(true, false);
    else api.SetMarkerFormat(true, true, parseInt(c.slice(0, 2), 16), parseInt(c.slice(2, 4), 16), parseInt(c.slice(4), 16));
    api.SetMarkerFormat(false);
  }
  function split(parent, key, icon, title, apply, colors, extra) {
    var main = button(parent, icon + stripe(last[key]), title, '', function () { run(function () { apply(last[key]); }); });
    var items = colors.map(function (c) {
      return [swatch(c), '#' + c, '', function () { last[key] = c; main.lastChild.style.background = '#' + c; apply(c); }];
    });
    arrow(parent, title + ' options', items.concat(extra || []));
  }
  function listStyle(label, info) {
    return [label, 'List style', 'font-size:13px;', function () { api.put_ListTypeCustom(info); }];
  }
  function bulletStyle(ch, text, font) {
    return listStyle(ch, { Type: 'bullet', Lvl: [{ lvlJc: 'left', suff: 'tab', numFmt: { val: 'bullet' }, lvlText: text,
      rPr: { rFonts: { ascii: font, cs: font, eastAsia: font, hAnsi: font } } }] });
  }
  function numberStyle(label, fmt, text) {
    return listStyle(label, { Type: 'number', Lvl: [{ lvlJc: 'left', suff: 'tab', numFmt: { val: fmt }, lvlText: text }] });
  }
  var REMOVE = ['None', 'Remove list', 'font-size:10px;', function () { api.put_ListTypeCustom({ Type: 'remove' }); }];

  function build() {
    bar = el('div', 'position:fixed;display:none;z-index:900;background:var(--background-toolbar,#fff);color:var(--text-normal,#222);border:1px solid var(--border-toolbar,#bbb);border-radius:8px;box-shadow:0 3px 12px rgba(0,0,0,.25);padding:6px;zoom:0.8;flex-direction:column;gap:5px;font:13px sans-serif', document.body);
    bar.id = 'mini-toolbar';
    el('style', '', document.head).textContent = '#mini-toolbar button{background:transparent}#mini-toolbar button:hover{background:var(--highlight-button-hover,#e0e0e0)}';
    ['pointerdown', 'pointerup', 'mousedown', 'mouseup', 'click', 'wheel'].forEach(function (n) {
      bar.addEventListener(n, function (e) { e.stopPropagation(); });
    });
    var top = row();
    fontSel = select(top, 'Font', 170, function (v) { api.put_TextPrFontName(v); state.font = v; });
    sizeSel = select(top, 'Font size', 64, function (v) { api.put_TextPrFontSize(Number(v)); state.size = v; });
    button(top, 'A<sup style="color:#4c9be8">▲</sup>', 'Increase font size', 'display:block;font-size:17px;', function () { run(function () { api.FontSizeIn(); }); });
    button(top, 'A<sup style="color:#4c9be8">▼</sup>', 'Decrease font size', 'display:block;', function () { run(function () { api.FontSizeOut(); }); });
    button(top, svg('<path d="M3 11l6 6 4-5-5-5z" fill="#e8a15a"/><path d="M10 9l5-6 3 2-5 6"/>'), 'Format painter', '', function () {
      run(function () { painting = !painting; api.SetPaintFormat(painting ? 1 : 0); });
    }).setAttribute('data-key', 'painter');

    var bottom = row();
    toggle(bottom, 'bold', 'B', 'Bold', 'font-weight:bold;font-size:17px;', 'put_TextPrBold');
    toggle(bottom, 'italic', 'I', 'Italic', 'font-style:italic;font-family:serif;font-size:18px;', 'put_TextPrItalic');
    toggle(bottom, 'underline', '<u>U</u>', 'Underline', 'font-size:17px;', 'put_TextPrUnderline');
    split(bottom, 'highlight', '<span style="height:18px">' + svg('<path d="M3 17l2-5 9-9 3 3-9 9z"/>') + '</span>', 'Highlight', highlight,
      ['ffff00', '00ff00', '00ffff', 'ff00ff', '0000ff', 'ff0000', 'c0c0c0'],
      [['None', 'No highlight', 'font-size:10px;', function () { highlight(null); }]]);
    split(bottom, 'color', '<span style="line-height:17px">A</span>', 'Font color', function (c) { api.put_TextColor(rgb(c)); },
      ['000000', '7f7f7f', 'ff0000', 'ffc000', 'ffff00', '00b050', '0070c0', '7030a0']);
    button(bottom, lines(dots()), 'Bullets', '', function () { run(function () { api.put_ListTypeCustom({ Type: 'bullet' }); }); });
    arrow(bottom, 'Bullet options', [bulletStyle('•', '·', 'Symbol'), bulletStyle('o', 'o', 'Courier New'),
      bulletStyle('▪', '§', 'Wingdings'), bulletStyle('➢', 'Ø', 'Wingdings'), bulletStyle('✓', 'ü', 'Wingdings'), bulletStyle('–', '–', 'Arial'), REMOVE]);
    button(bottom, lines(nums()), 'Numbering', '', function () { run(function () { api.put_ListTypeCustom({ Type: 'number' }); }); });
    arrow(bottom, 'Numbering options', [numberStyle('1.', 'decimal', '%1.'), numberStyle('1)', 'decimal', '%1)'),
      numberStyle('A.', 'upperLetter', '%1.'), numberStyle('a)', 'lowerLetter', '%1)'), numberStyle('I.', 'upperRoman', '%1.'), numberStyle('i.', 'lowerRoman', '%1.'), REMOVE]);
  }

  function hook() {
    api = getApi();
    if (!api || hooked || !api.asc_registerCallback) return;
    hooked = true;
    [['asc_onBold', 'bold'], ['asc_onItalic', 'italic'], ['asc_onUnderline', 'underline']].forEach(function (p) {
      api.asc_registerCallback(p[0], function (v) { state[p[1]] = !!v; paint(); });
    });
    api.asc_registerCallback('asc_onFontFamily', function (f) {
      state.font = f.asc_getFontName ? f.asc_getFontName() : f.get_Name(); paint();
    });
    api.asc_registerCallback('asc_onFontSize', function (v) { state.size = v || ''; paint(); });
    api.asc_registerCallback('asc_onPaintFormatChanged', function (v) { painting = state.painter = !!v; paint(); });
    api.asc_registerCallback('asc_onInitEditorFonts', function (list) {
      var names = list.map(function (f) { return f.asc_getFontName(); }).sort();
      if (!names.length) return;
      fonts = names;
      // Prepare the toolbar and its font list now, so the first opening is instant.
      setTimeout(function () { if (!bar) build(); fill(fontSel, fonts, state.font || ''); paint(); }, 1000);
    });
  }

  var timer, down = null, lastClick = { t: 0, x: 0, y: 0 };
  function cancel() { clearTimeout(timer); hide(); }
  function dialogOpen() {
    return Array.prototype.some.call(document.querySelectorAll('.asc-window.modal'), function (w) { return w.offsetWidth > 0; });
  }
  function show(x, y) {
    if (!api || !api.asc_GetSelectedText || dialogOpen() || !api.asc_GetSelectedText()) return hide();
    if (!bar) build();
    bar.style.display = 'flex'; paint();
    var view = document.getElementById('id_main_view').getBoundingClientRect();
    var box = bar.getBoundingClientRect(), w = box.width, h = box.height;
    var left = Math.max(view.left + 4, Math.min(x - w / 3, view.right - w - 4));
    var topPos = y - h - 18;
    if (topPos < view.top + 4) topPos = y + 22;
    bar.style.left = left / 0.8 + 'px'; bar.style.top = topPos / 0.8 + 'px';
  }

  var wait = setInterval(function () { hook(); if (hooked) clearInterval(wait); }, 500);

  window.addEventListener('pointerdown', function (e) {
    if (bar && bar.contains(e.target)) return;
    cancel(); hook();
    // Only the page itself counts: not scrollbars, rulers, menus or panels.
    var onPage = e.button === 0 && e.target.closest && e.target.closest('#id_main_view');
    down = onPage ? { x: e.clientX, y: e.clientY } : null;
  }, true);
  window.addEventListener('pointerup', function (e) {
    if (!down || e.button !== 0) return;
    var x = e.clientX, y = e.clientY, now = Date.now();
    var dragged = Math.abs(x - down.x) + Math.abs(y - down.y) > 4;
    var again = now - lastClick.t < 500 && Math.abs(x - lastClick.x) + Math.abs(y - lastClick.y) < 6;
    lastClick = { t: now, x: x, y: y };
    down = null;
    if (!dragged && !again && !e.shiftKey) return;
    clearTimeout(timer);
    // Open as soon as the editor has handled the click; check once more if it was not ready.
    timer = setTimeout(function () {
      hook(); show(x, y);
      if (!bar || bar.style.display === 'none') timer = setTimeout(function () { show(x, y); }, 120);
    }, 10);
  }, true);
  window.addEventListener('keydown', function (e) {
    if (e.key === 'Escape' || !(bar && bar.contains(e.target))) cancel();
  }, true);
  window.addEventListener('wheel', function (e) { if (!(bar && bar.contains(e.target))) cancel(); }, { capture: true, passive: true });
  window.addEventListener('contextmenu', cancel, true);
  window.addEventListener('resize', cancel);
  window.addEventListener('blur', function () { if (!(bar && bar.contains(document.activeElement))) cancel(); });
})();
JS
chmod 644 "$DIR/mini-toolbar.js"

for f in "$DIR"/index.html "$DIR"/index_loader.html; do
  [ -f "$f" ] || continue
  grep -qF "$TAG" "$f" && continue
  grep -q '</body>' "$f" || { echo "Unexpected file layout: $f was not changed."; continue; }
  cp -p "$f" "$f.orig"
  # Write a new file and swap it in, so Flatpak's stored original is never edited.
  cp -p "$f" "$f.new"
  sed "s|</body>|$TAG</body>|" "$f.orig" > "$f.new"
  mv -f "$f.new" "$f"
done
grep -qF "$TAG" "$PAGE" || { echo "Install failed: the editor page was not changed."; exit 1; }
echo "Mini toolbar installed. Close ONLYOFFICE completely, then open it again."
