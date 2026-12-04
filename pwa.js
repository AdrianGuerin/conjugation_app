// Installing as an app (Android "Install app" / "Add to Home screen"), shared
// by all three language pages. One app, "Conjuga", covers all three languages
// (manifest.webmanifest). Loaded early in <head>.
//
// - Remembers which language page was used last. The installed app opens
//   index.html?app=1 (the manifest's start_url); from there it goes straight to
//   the last language used, so a French learner lands on French.
// - Registers sw.js (offline support) on https only, as Repaso does.
(function () {
  var KEY = 'conjuga_last_page';
  var pages = ['index.html', 'index.fr.html', 'index.it.html'];
  var file = location.pathname.split('/').pop() || 'index.html';

  try {
    var launched = /[?&]app=1\b/.test(location.search);
    var last = localStorage.getItem(KEY);
    if (launched && file === 'index.html' && last && last !== 'index.html' && pages.indexOf(last) !== -1) {
      location.replace(last);
      return;
    }
    if (pages.indexOf(file) !== -1) localStorage.setItem(KEY, file);
  } catch (e) { /* storage blocked: just open Spanish */ }

  if ('serviceWorker' in navigator && location.protocol === 'https:') {
    window.addEventListener('load', function () {
      navigator.serviceWorker.register('sw.js').catch(function (e) {
        console.warn('Service worker not registered', e);
      });
    });
  }
})();
