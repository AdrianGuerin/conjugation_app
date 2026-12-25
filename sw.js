// Offline support (same approach as Repaso). Network first, so a new version on
// GitHub Pages shows up on the next load; the cache is only used when offline.
// Pages and data files are cached as they are fetched; the shell below is
// cached on install. Bump CACHE only when the shell list changes.

const CACHE = 'conjuga-v2';
const SHELL = [
  './',
  'index.html',
  'index.fr.html',
  'index.it.html',
  'manifest.webmanifest',
  'style.css',
  'tour.css',
  'pwa.js',
  'install.js',
  'theme.js',
  'mobile.js',
  'langmenu.js',
  'tour.js',
  'tour-steps.js',
  'drillsettings.js',
  'progress.js',
  'whatsnew.js',
  'credits.js',
  'stats.js',
  'settings.js',
  'app.js',
  'app.french.js',
  'app.italian.js',
  'data/verbs.json',
  'data/verbs.french.json',
  'data/verbs.italian.json',
  'icons/icon.svg',
  'icons/icon-192.png',
  'icons/icon-512.png',
];

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

// Only this app's old caches: Repaso is on the same address and has its own.
self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k.startsWith('conjuga-') && k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;
  e.respondWith(
    // no-cache: always ask the server whether a file changed, so a new release
    // is not hidden behind the browser's HTTP cache (GitHub Pages sets 10 minutes).
    fetch(e.request, { cache: 'no-cache' })
      .then((res) => {
        if (res.ok) {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put(e.request, copy));
        }
        return res;
      })
      .catch(() => caches.match(e.request, { ignoreSearch: true })),
  );
});
