/*
 * Type-to-search for every city and country field.
 *
 * 1. Dropdowns of places (Bangladesh districts, countries) become a search box with a
 *    list under it. Each letter narrows the list; names that START with what was typed
 *    come first, then names with a word starting with it, then names containing it.
 *    The real <select> stays in the form (hidden), so saving works exactly as before.
 * 2. Free-typed city boxes for people abroad get suggestions from a list of that
 *    country's cities (largest first). Members can still type any city.
 *
 * Works for forms that open later in pop-ups too (watches the page for new fields).
 */
(function () {
  'use strict';

  var SELECT_NAME = /(hometown|present_location|birth_place|country|(^|\[)location(\]|$))/i;
  var SKIP_NAME = /(code|phone|dial)/i;
  var CITY_NAME = /_city(\]|$)/i;
  var MAX_CITY = 8;

  var css = '' +
    '.bkps{position:relative;width:100%}' +
    '.bkps select.bkps-real{position:absolute!important;left:0;bottom:0;width:100%!important;height:1px!important;opacity:0!important;pointer-events:none!important}' +
    '.bkps-input{width:100%;box-sizing:border-box;padding-right:30px!important;background:#fff url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 width=%2712%27 height=%278%27%3E%3Cpath d=%27M1 1l5 5 5-5%27 stroke=%27%23996C0A%27 stroke-width=%271.6%27 fill=%27none%27/%3E%3C/svg%3E") no-repeat right 12px center!important}' +
    '.bkps-list{position:absolute;left:0;right:0;top:calc(100% + 4px);z-index:2000;max-height:260px;overflow-y:auto;margin:0;padding:4px;list-style:none;background:#fff;border:1px solid #EADBB8;border-radius:12px;box-shadow:0 10px 28px rgba(65,36,2,.16);display:none}' +
    '.bkps-list.open{display:block}' +
    '.bkps-list li{padding:8px 10px;border-radius:8px;font-size:14px;color:#2b2016;cursor:pointer;line-height:1.3}' +
    '.bkps-list li.act,.bkps-list li:hover{background:#FFF4D6}' +
    '.bkps-list li.sel{font-weight:700;color:#996C0A}' +
    '.bkps-list li b{color:#996C0A}' +
    '.bkps-list li.none{color:#8a7a66;cursor:default;background:none}';

  function addCss() {
    if (document.getElementById('bkps-css')) return;
    var s = document.createElement('style');
    s.id = 'bkps-css';
    s.textContent = css;
    document.head.appendChild(s);
  }

  // Lower case, accents removed ("Montréal" -> "montreal")
  function norm(s) {
    return (s || '').toString().normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();
  }

  // 0 = exact, 1 = starts with, 2 = a word starts with, 3 = contains, -1 = no match
  function score(text, q) {
    var t = norm(text);
    if (!q) return 4;
    if (t === q) return 0;
    if (t.indexOf(q) === 0) return 1;
    if ((' ' + t).indexOf(' ' + q) >= 0 || t.indexOf('(' + q) >= 0 || t.indexOf('-' + q) >= 0) return 2;
    if (t.indexOf(q) >= 0) return 3;
    return -1;
  }

  function escapeHtml(s) {
    return s.replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; });
  }

  // Bold the typed part (accent-insensitive, same length as the original text)
  function mark(text, q) {
    if (!q) return escapeHtml(text);
    var i = norm(text).indexOf(q);
    if (i < 0 || norm(text).length !== text.length) return escapeHtml(text);
    return escapeHtml(text.slice(0, i)) + '<b>' + escapeHtml(text.slice(i, i + q.length)) + '</b>' + escapeHtml(text.slice(i + q.length));
  }

  // A small list under a box: items = [{label, value, keys:[...]}]
  function makeList(wrap) {
    var ul = document.createElement('ul');
    ul.className = 'bkps-list';
    ul.setAttribute('role', 'listbox');
    wrap.appendChild(ul);
    return ul;
  }

  function rank(items, q, limit) {
    var found = [];
    items.forEach(function (it, idx) {
      var best = -1;
      it.keys.forEach(function (k) {
        var s = score(k, q);
        if (s >= 0 && (best < 0 || s < best)) best = s;
      });
      if (best >= 0) found.push({ it: it, s: best, i: idx });
    });
    found.sort(function (a, b) { return a.s - b.s || a.i - b.i; });
    if (limit) found = found.slice(0, limit);
    return found.map(function (f) { return f.it; });
  }

  function bindKeys(input, ul, choose) {
    input.addEventListener('keydown', function (e) {
      var rows = ul.querySelectorAll('li[data-i]');
      if (!ul.classList.contains('open') || !rows.length) return;
      var act = ul.querySelector('li.act');
      var pos = act ? Array.prototype.indexOf.call(rows, act) : -1;
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        pos = e.key === 'ArrowDown' ? Math.min(rows.length - 1, pos + 1) : Math.max(0, pos - 1);
        if (act) act.classList.remove('act');
        rows[pos].classList.add('act');
        rows[pos].scrollIntoView({ block: 'nearest' });
      } else if (e.key === 'Enter') {
        e.preventDefault();
        choose(+(act || rows[0]).getAttribute('data-i'));
      } else if (e.key === 'Escape') {
        ul.classList.remove('open');
      }
    });
  }

  /* ---------- 1. Place dropdowns ---------- */

  function enhanceSelect(sel) {
    if (sel.dataset.bkps || sel.multiple || sel.classList.contains('selectpicker') || sel.closest('.bootstrap-select')) return;
    sel.dataset.bkps = '1';
    addCss();

    var wrap = document.createElement('div');
    wrap.className = 'bkps';
    sel.parentNode.insertBefore(wrap, sel);
    wrap.appendChild(sel);
    sel.classList.add('bkps-real');
    sel.tabIndex = -1;

    var input = document.createElement('input');
    input.type = 'text';
    input.className = (sel.className.replace('bkps-real', '') + ' bkps-input').trim();
    input.setAttribute('autocomplete', 'off');
    input.setAttribute('role', 'combobox');
    var prompt = sel.options.length && sel.options[0].value === '' ? sel.options[0].text : '';
    input.placeholder = prompt || (document.documentElement.lang === 'bn' ? 'খুঁজতে লিখুন…' : 'Type to search…');
    if (sel.id) input.setAttribute('aria-label', (document.querySelector('label[for="' + sel.id + '"]') || {}).textContent || input.placeholder);
    wrap.insertBefore(input, sel);
    var ul = makeList(wrap);
    var shown = [];

    function items() {
      return Array.prototype.filter.call(sel.options, function (o) { return o.value !== '' && !o.disabled; }).map(function (o) {
        return { label: o.text, value: o.value, keys: [o.text, o.value, o.getAttribute('data-tokens') || ''] };
      });
    }
    function currentLabel() {
      var o = sel.options[sel.selectedIndex];
      return o && o.value !== '' ? o.text : '';
    }
    function sync() { input.value = currentLabel(); input.disabled = sel.disabled; }
    function render(q) {
      shown = rank(items(), norm(q));
      if (!shown.length) {
        ul.innerHTML = '<li class="none">' + (document.documentElement.lang === 'bn' ? 'কিছু পাওয়া যায়নি' : 'No match') + '</li>';
      } else {
        ul.innerHTML = shown.map(function (it, i) {
          return '<li role="option" data-i="' + i + '" class="' + (i === 0 && q ? 'act ' : '') + (it.value === sel.value ? 'sel' : '') + '">' + mark(it.label, norm(q)) + '</li>';
        }).join('');
      }
      ul.classList.add('open');
    }
    function choose(i) {
      var it = shown[i];
      if (!it) return;
      sel.value = it.value;
      // One real change event: the page's own handlers (e.g. showing the abroad fields) run as before
      sel.dispatchEvent(new Event('change', { bubbles: true }));
      sync();
      ul.classList.remove('open');
    }

    input.addEventListener('focus', function () { input.select(); render(''); });
    input.addEventListener('input', function () { render(input.value); });
    input.addEventListener('blur', function () { setTimeout(function () { ul.classList.remove('open'); sync(); }, 150); });
    ul.addEventListener('mousedown', function (e) {
      var li = e.target.closest('li[data-i]');
      if (li) { e.preventDefault(); choose(+li.getAttribute('data-i')); }
    });
    bindKeys(input, ul, choose);
    sel.addEventListener('change', sync);
    sel.addEventListener('invalid', function () { input.focus(); });
    sync();
  }

  /* ---------- 2. City boxes for places abroad ---------- */

  var countryCodes = null;
  var cityCache = {};
  function loadJson(url) {
    return fetch(url, { credentials: 'same-origin' }).then(function (r) { return r.ok ? r.json() : null; }).catch(function () { return null; });
  }
  function citiesFor(country) {
    if (!country) return Promise.resolve([]);
    var codes = countryCodes ? Promise.resolve(countryCodes) : loadJson('/cities/countries.json?v=1').then(function (m) { countryCodes = m || {}; return countryCodes; });
    return codes.then(function (m) {
      var code = m[country];
      if (!code) return [];
      if (!cityCache[code]) cityCache[code] = loadJson('/cities/' + code + '.json?v=1').then(function (l) { return l || []; });
      return cityCache[code];
    });
  }

  function countrySelectFor(input) {
    var name = input.name.replace(/_city(\]|$)/, '_country$1');
    var form = input.form || document;
    return form.querySelector('select[name="' + name.replace(/"/g, '\\"') + '"]');
  }

  function enhanceCity(input) {
    if (input.dataset.bkps) return;
    var countrySel = countrySelectFor(input);
    if (!countrySel) return;
    input.dataset.bkps = '1';
    addCss();
    input.setAttribute('autocomplete', 'off');

    var wrap = document.createElement('div');
    wrap.className = 'bkps';
    input.parentNode.insertBefore(wrap, input);
    wrap.appendChild(input);
    var ul = makeList(wrap);
    var shown = [];
    var asked = 0;

    function render() {
      var q = norm(input.value);
      var ticket = ++asked;
      citiesFor(countrySel.value).then(function (list) {
        if (ticket !== asked) return;
        if (!list.length || !q) { ul.classList.remove('open'); return; }
        shown = rank(list.map(function (c) { return { label: c, value: c, keys: [c] }; }), q, MAX_CITY);
        if (!shown.length) { ul.classList.remove('open'); return; }
        ul.innerHTML = shown.map(function (it, i) {
          return '<li role="option" data-i="' + i + '" class="' + (i === 0 ? 'act' : '') + '">' + mark(it.label, q) + '</li>';
        }).join('');
        ul.classList.add('open');
      });
    }
    function choose(i) {
      var it = shown[i];
      if (!it) return;
      input.value = it.value;
      input.dispatchEvent(new Event('change', { bubbles: true }));
      ul.classList.remove('open');
    }
    input.addEventListener('input', render);
    input.addEventListener('focus', function () { if (input.value) render(); citiesFor(countrySel.value); });
    input.addEventListener('blur', function () { setTimeout(function () { ul.classList.remove('open'); }, 150); });
    ul.addEventListener('mousedown', function (e) {
      var li = e.target.closest('li[data-i]');
      if (li) { e.preventDefault(); choose(+li.getAttribute('data-i')); }
    });
    bindKeys(input, ul, choose);
  }

  /* ---------- Find the fields, now and later ---------- */

  function scan(root) {
    (root.querySelectorAll ? root : document).querySelectorAll('select').forEach(function (sel) {
      var n = sel.name || '';
      if (sel.hasAttribute('data-bk-search') || (SELECT_NAME.test(n) && !SKIP_NAME.test(n))) enhanceSelect(sel);
    });
    (root.querySelectorAll ? root : document).querySelectorAll('input[type="text"]').forEach(function (inp) {
      if (CITY_NAME.test(inp.name || '')) enhanceCity(inp);
    });
  }

  function start() {
    if (document.body.closest && document.body.closest('.active_admin')) return;
    scan(document);
    new MutationObserver(function (muts) {
      muts.forEach(function (m) {
        m.addedNodes.forEach(function (node) { if (node.nodeType === 1) scan(node); });
      });
    }).observe(document.body, { childList: true, subtree: true });
  }

  window.bkPlaceSearch = { scan: scan };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
  else start();
})();
