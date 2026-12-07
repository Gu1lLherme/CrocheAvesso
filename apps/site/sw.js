// Service worker: pré-cache do shell; rede primeiro com fallback ao cache (funciona offline,
// mas nunca serve versão velha quando há conexão).
const CACHE = 'avesso-site-v2';
const SHELL = ['/', 'css/base.css', 'css/tokens.css', 'css/components.css', 'css/home.css',
  'js/main.js', 'js/config.js', 'js/content.js', 'js/format.js', 'icons/icon-192.png', 'manifest.webmanifest'];

self.addEventListener('install', (e) => e.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting())));
self.addEventListener('activate', (e) => e.waitUntil(
  caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim())));

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET' || new URL(req.url).origin !== location.origin) return;
  e.respondWith(fetch(req).then((res) => {
    if (res.ok) { const copy = res.clone(); caches.open(CACHE).then((c) => c.put(req, copy)); }
    return res;
  }).catch(() => caches.match(req).then((hit) => hit || caches.match('/'))));
});
