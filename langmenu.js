// Cascading language menu, shared by all three language pages.
//
// Replaces the separate language and "Top N verbs" dropdowns with one button
// (flag + name on wide screens, just the flag on phones). Opening it lists the
// languages; hovering one (mouse) or tapping it (touch) pulls a second list out
// to the right with the verb-list sizes, e.g. Top 20 / 50 / 100 verbs.
// Choosing a size switches to that language with that size.
//
// (On phones CSS hides this menu: the plain language <select> shows flag-only
// with its native picker, and the Top N select moves into the Options popup.)
//
// The original <select>s stay in the page, hidden, as the source of truth: the
// app code listens to their `change` events and reads their values, so
// choosing a size for the current language just sets the select and fires
// `change`. For another language we store the size and navigate there.
(function () {
  var TIER_KEY = 'verb_tier_v1'; // same key the app files use

  function build() {
    var langSel = document.getElementById('langSwitch');
    var tierSel = document.getElementById('verbListSize');
    var controls = document.querySelector('.topbar-controls');
    var topbar = document.querySelector('.topbar');
    if (!langSel || !tierSel || !controls || !topbar) return;

    var here = langSel.value;

    function el(tag, cls, text) {
      var n = document.createElement(tag);
      if (cls) n.className = cls;
      if (text != null) n.textContent = text;
      return n;
    }
    // "🇪🇸 Español" -> flag "🇪🇸", name "Español"
    function split(label) {
      var i = label.indexOf(' ');
      return i < 0 ? { flag: label, name: '' } : { flag: label.slice(0, i), name: label.slice(i + 1) };
    }

    var wrap = el('div', 'lang-menu');
    var btn = el('button', 'lang-btn');
    btn.type = 'button';
    btn.setAttribute('aria-haspopup', 'true');
    btn.setAttribute('aria-expanded', 'false');
    btn.title = 'Language and number of verbs';
    var cur = split(langSel.selectedOptions[0].textContent);
    btn.appendChild(el('span', 'lang-btn-flag', cur.flag));
    btn.appendChild(el('span', 'lang-btn-name', cur.name));
    btn.appendChild(el('span', 'lang-btn-caret', '▾'));
    wrap.appendChild(btn);

    var list = el('div', 'lang-list');
    list.setAttribute('role', 'menu');
    var rows = [];

    Array.prototype.forEach.call(langSel.options, function (lo) {
      var isHere = lo.value === here;
      var parts = split(lo.textContent);

      var row = el('div', 'lang-row' + (isHere ? ' current' : ''));
      var head = el('button', 'lang-item');
      head.type = 'button';
      head.setAttribute('role', 'menuitem');
      head.setAttribute('aria-haspopup', 'true');
      head.appendChild(el('span', 'lang-item-label', lo.textContent));
      head.appendChild(el('span', 'lang-item-arrow', '›'));
      row.appendChild(head);

      var sub = el('div', 'size-list');
      sub.setAttribute('role', 'menu');
      Array.prototype.forEach.call(tierSel.options, function (to) {
        var b = el('button', 'size-item');
        b.type = 'button';
        b.setAttribute('role', 'menuitemradio');
        b.dataset.value = to.value;
        b.appendChild(el('span', 'size-check', ''));
        b.appendChild(el('span', null, 'Top ' + to.value + ' verbs'));
        b.addEventListener('click', function () {
          choose(lo.value, to.value);
        });
        sub.appendChild(b);
      });
      row.appendChild(sub);

      // Mouse: hover opens the sub-list, clicking the name switches language
      // keeping the current size. Touch: tapping opens the sub-list.
      row.addEventListener('mouseenter', function (e) {
        if (canHover()) openRow(row);
      });
      head.addEventListener('focus', function () { openRow(row); });
      head.addEventListener('click', function (e) {
        if (canHover() && e.detail > 0 && e.pointerType !== 'touch') {
          choose(lo.value, tierSel.value);
        } else {
          openRow(row);
        }
      });

      list.appendChild(row);
      rows.push({ row: row, href: lo.value, name: parts.name });
    });
    wrap.appendChild(list);

    function canHover() {
      return window.matchMedia('(hover: hover) and (pointer: fine)').matches;
    }

    function syncChecks() {
      rows.forEach(function (r) {
        Array.prototype.forEach.call(r.row.querySelectorAll('.size-item'), function (b) {
          var on = r.href === here && b.dataset.value === tierSel.value;
          b.classList.toggle('active', on);
          b.setAttribute('aria-checked', on ? 'true' : 'false');
          b.firstChild.textContent = on ? '✓' : '';
        });
      });
    }

    // Keep a list on-screen: if it would run past the right edge, flip it.
    function fits(node) {
      return node.getBoundingClientRect().right <= document.documentElement.clientWidth - 4;
    }

    function openRow(row) {
      rows.forEach(function (r) { r.row.classList.toggle('open', r.row === row); });
      var sub = row.querySelector('.size-list');
      sub.classList.remove('flip');
      if (!fits(sub)) {
        sub.classList.add('flip');
        // No room on the left either: stay on the right rather than go off-screen.
        if (sub.getBoundingClientRect().left < 4) sub.classList.remove('flip');
      }
    }

    function open() {
      syncChecks();
      list.classList.remove('align-right');
      wrap.classList.add('open');
      if (!fits(list)) list.classList.add('align-right');
      btn.setAttribute('aria-expanded', 'true');
      // Pre-open the current language's sizes on touch screens so the menu
      // isn't a dead end, but not on desktop where hover reveals them.
      if (!canHover()) {
        rows.forEach(function (r) { if (r.href === here) openRow(r.row); });
      }
    }
    function close() {
      wrap.classList.remove('open');
      btn.setAttribute('aria-expanded', 'false');
      rows.forEach(function (r) { r.row.classList.remove('open'); });
    }

    function choose(href, size) {
      if (href === here) {
        if (tierSel.value !== size) {
          tierSel.value = size;
          tierSel.dispatchEvent(new Event('change', { bubbles: true }));
        }
        close();
        return;
      }
      try { localStorage.setItem(TIER_KEY, size); } catch (e) { /* size just won't carry over */ }
      window.location.href = href;
    }

    btn.addEventListener('click', function (e) {
      e.stopPropagation();
      if (wrap.classList.contains('open')) close(); else open();
    });
    document.addEventListener('click', function (e) {
      if (wrap.classList.contains('open') && !wrap.contains(e.target)) close();
    });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') close();
    });
    window.addEventListener('resize', close);
    tierSel.addEventListener('change', syncChecks);
    window.addEventListener('load', syncChecks); // app restores the saved size on start

    // Phone: the Top N select lives in the Options popup (a "Verbs" row), and
    // the language <select> is shown flag-only by CSS. It's the same element
    // the app already holds a reference to; only its parent changes.
    var optionsPanel = document.getElementById('optionsPanel');
    if (optionsPanel) {
      var tierRow = el('label', 'tier-row');
      tierRow.appendChild(el('span', null, 'Verbs'));
      var phone = window.matchMedia('(max-width: 600px)');
      var placeTier = function () {
        if (phone.matches) {
          tierRow.appendChild(tierSel);
          optionsPanel.insertBefore(tierRow, optionsPanel.firstChild);
        } else {
          tierRow.remove();
          langSel.insertAdjacentElement('afterend', tierSel);
        }
      };
      placeTier();
      if (phone.addEventListener) phone.addEventListener('change', placeTier);
    }

    controls.insertBefore(wrap, controls.firstChild);
    document.documentElement.classList.add('has-lang-menu');
    syncChecks();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', build);
  } else {
    build();
  }
})();
