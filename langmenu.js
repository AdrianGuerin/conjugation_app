// Language menu, shared by all three language pages.
//
// Replaces the plain language <select> with one button (flag + name on wide
// screens, just the flag on phones) that opens a short list of languages.
// Which verbs to practice (Top 20/50/100, Essentials...) is chosen in the 📖
// popup, see drillsettings.js; choosing another language keeps that choice.
//
// (On phones CSS hides this menu and the plain <select> shows flag-only with
// its native picker.)
//
// The original <select>s stay in the page, hidden, as the source of truth for
// the app code, so this only navigates to the other language's page.
(function () {
  function build() {
    var langSel = document.getElementById('langSwitch');
    var controls = document.querySelector('.topbar-controls');
    var topbar = document.querySelector('.topbar');
    if (!langSel || !controls || !topbar) return;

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
    btn.title = 'Language';
    var cur = split(langSel.selectedOptions[0].textContent);
    btn.appendChild(el('span', 'lang-btn-flag', cur.flag));
    btn.appendChild(el('span', 'lang-btn-name', cur.name));
    btn.appendChild(el('span', 'lang-btn-caret', '▾'));
    wrap.appendChild(btn);

    var list = el('div', 'lang-list');
    list.setAttribute('role', 'menu');

    Array.prototype.forEach.call(langSel.options, function (lo) {
      var isHere = lo.value === here;
      var item = el('button', 'lang-item' + (isHere ? ' current' : ''));
      item.type = 'button';
      item.setAttribute('role', 'menuitemradio');
      item.setAttribute('aria-checked', isHere ? 'true' : 'false');
      item.appendChild(el('span', 'lang-item-label', lo.textContent));
      item.appendChild(el('span', 'lang-item-arrow', isHere ? '✓' : ''));
      item.addEventListener('click', function () {
        close();
        if (!isHere) window.location.href = lo.value;
      });
      list.appendChild(item);
    });
    wrap.appendChild(list);

    function open() {
      list.classList.remove('align-right');
      wrap.classList.add('open');
      if (list.getBoundingClientRect().right > document.documentElement.clientWidth - 4) {
        list.classList.add('align-right');
      }
      btn.setAttribute('aria-expanded', 'true');
    }
    function close() {
      wrap.classList.remove('open');
      btn.setAttribute('aria-expanded', 'false');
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

    controls.insertBefore(wrap, controls.firstChild);
    document.documentElement.classList.add('has-lang-menu');
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', build);
  } else {
    build();
  }
})();
