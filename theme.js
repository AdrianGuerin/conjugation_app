// Light/dark mode toggle, shared by index.html, index.fr.html and index.it.html.
// Loaded in <head> so a saved choice applies before the page paints.
//
// No saved choice = follow the device. Toggling to the opposite of the
// device's mode saves an override; toggling back to match the device clears
// it again, so there's no separate "match device" setting to manage.
(function () {
  var KEY = 'conjuga_theme_v1';
  var mq = window.matchMedia('(prefers-color-scheme: dark)');
  var override = null; // 'light' | 'dark' | null

  try {
    var t = localStorage.getItem(KEY);
    if (t === 'light' || t === 'dark') override = t;
  } catch (e) {
    // localStorage can be blocked on file:// pages; the toggle still works per visit.
  }

  function isDark() {
    return override ? override === 'dark' : mq.matches;
  }

  // Tell the browser which scheme is in use, so what it paints itself (the
  // window behind the page while the keyboard opens, the status bar, form
  // controls) matches. With no override the page's metas (color-scheme
  // "light dark", a theme-color per device mode) already follow the device.
  var BG = { light: '#faf7f2', dark: '#1c1815' }; // --bg in style.css
  function syncBrowser() {
    var root = document.documentElement;
    root.style.colorScheme = override || '';
    var cs = document.querySelector('meta[name="color-scheme"]');
    if (cs) cs.setAttribute('content', override || 'light dark');
    var metas = document.querySelectorAll('meta[name="theme-color"]');
    for (var i = 0; i < metas.length; i++) {
      var m = metas[i];
      if (!m.hasAttribute('data-content')) m.setAttribute('data-content', m.getAttribute('content'));
      m.setAttribute('content', override ? BG[override] : m.getAttribute('data-content'));
    }
  }

  function apply() {
    if (override) document.documentElement.setAttribute('data-theme', override);
    else document.documentElement.removeAttribute('data-theme');
    syncBrowser();
    var btn = document.getElementById('themeBtn');
    if (!btn) return;
    var dark = isDark();
    btn.textContent = dark ? '☀' : '☾'; // ☀ / ☾
    btn.title = dark ? 'Switch to light mode' : 'Switch to dark mode';
    btn.setAttribute('aria-label', btn.title);
  }

  // Used by the Settings dialog: 'system' (match device), 'light' or 'dark'.
  window.ConjugaTheme = {
    get: function () {
      return override || 'system';
    },
    set: function (v) {
      override = v === 'light' || v === 'dark' ? v : null;
      try {
        if (override) localStorage.setItem(KEY, override);
        else localStorage.removeItem(KEY);
      } catch (e) {}
      apply();
    }
  };

  apply();

  document.addEventListener('DOMContentLoaded', function () {
    var btn = document.getElementById('themeBtn');
    if (!btn) return;
    apply();
    btn.addEventListener('click', function () {
      var wantDark = !isDark();
      override = wantDark === mq.matches ? null : wantDark ? 'dark' : 'light';
      try {
        if (override) localStorage.setItem(KEY, override);
        else localStorage.removeItem(KEY);
      } catch (e) {}
      apply();
    });
    mq.addEventListener('change', apply);
  });
})();
