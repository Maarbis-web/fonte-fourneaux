/* Service worker : l'appli s'ouvre depuis le cache (hors ligne) et se met à jour en arrière-plan. */
const V = 'ff-v10';
const CORE = ['./', './index.html', './manifest.webmanifest', './icon-192.png', './icon-512.png', './icon-maskable.png'];
// cache: 'reload' / 'no-cache' : GitHub Pages met les fichiers 10 min en cache HTTP ; sans ça, une mise à jour
// pouvait remettre l'ancienne page dans le cache de l'appli.
self.addEventListener('install', e => {
  e.waitUntil(caches.open(V).then(c => c.addAll(CORE.map(u => new Request(u, { cache: 'reload' })))).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim()));
  // Photos d'exercices (≈ 2,7 Mo) : mises en cache en arrière-plan pour être disponibles hors ligne à la salle.
  precachePhotos();
});
async function precachePhotos() {
  try {
    const ids = [...new Set(Object.values(await (await fetch('./img/exos/index.json', { cache: 'no-cache' })).json()))];
    const c = await caches.open(V);
    for (const id of ids) for (const i of [0, 1]) {
      const u = `./img/exos/${id}-${i}.jpg`;
      if (!(await c.match(u))) { const r = await fetch(u); if (r.ok) await c.put(u, r); }
    }
  } catch (err) { /* hors ligne : on réessaiera à la prochaine activation, et chaque photo vue est gardée */ }
}
const save = (req, res) => { if (res && (res.ok || res.type === 'opaque')) { const cp = res.clone(); caches.open(V).then(c => c.put(req, cp)); } return res; };
self.addEventListener('fetch', e => {
  const r = e.request;
  if (r.method !== 'GET') return;
  const u = new URL(r.url);
  if (r.mode === 'navigate') {
    e.respondWith(caches.match('./index.html').then(m => {
      const net = fetch('./index.html', { cache: 'no-cache' }).then(res => { if (res.ok) { const cp = res.clone(); caches.open(V).then(c => c.put('./index.html', cp)); } return res; }).catch(() => m);
      return m || net;
    }));
    return;
  }
  if (u.origin === location.origin || /(^|\.)fonts\.(googleapis|gstatic)\.com$/.test(u.hostname)) {
    e.respondWith(caches.match(r).then(m => m || fetch(r).then(res => save(r, res))));
  }
});
// Boutons de la notification du minuteur (−15 s, +15 s, OK) : relayés à la page ouverte.
// Un appui sur la notification elle-même ramène l'appli au premier plan.
self.addEventListener('notificationclick', e => {
  e.notification.close();
  e.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(cs => {
    const c = cs[0];
    if (e.action) { if (c) c.postMessage({ type: 'timer', action: e.action }); return; }
    if (c) return c.focus();
    return self.clients.openWindow('./#programme');
  }));
});
