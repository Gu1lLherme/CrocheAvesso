// Service worker único da origem (site + app Flutter). Rede primeiro; cache como fallback offline.
const CACHE = 'avesso-v4';
const SHELL = ['/', '/app.html', '/css/base.css', '/css/tokens.css', '/css/components.css', '/css/home.css',
  '/js/main.js', '/js/config.js', '/js/content.js', '/js/format.js', '/icons/icon-192.png', '/manifest.webmanifest'];
const APP_ROUTES = /^\/(loja|admin|conta|checkout|carrinho|entrar|cadastrar|encomenda|acesso-restrito)(\/|$)/;

self.addEventListener('install', (e) => e.waitUntil(
  caches.open(CACHE).then((c) => Promise.allSettled(SHELL.map((u) => c.add(u)))).then(() => self.skipWaiting())));
self.addEventListener('activate', (e) => e.waitUntil(
  caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim())));

self.addEventListener('fetch', (e) => {
  const req = e.request;
  const url = new URL(req.url);
  if (req.method !== 'GET' || url.origin !== location.origin) return;
  e.respondWith(fetch(req).then((res) => {
    if (res.ok) { const copy = res.clone(); caches.open(CACHE).then((c) => c.put(req, copy)); }
    return res;
  }).catch(async () => {
    const hit = await caches.match(req);
    if (hit) return hit;
    if (req.mode === 'navigate') return caches.match(APP_ROUTES.test(url.pathname) ? '/app.html' : '/');
    return Response.error();
  }));
});
