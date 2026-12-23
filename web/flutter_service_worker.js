'use strict';

// Self-destructing cleanup service worker replacing Flutter's legacy SW.
// Returning browsers that still have an old flutter_service_worker.js active
// will fetch this update, purge stale Cache Storage entries, unregister the
// service worker completely, and reload open tabs onto the fresh build.
self.addEventListener('install', function () {
  self.skipWaiting();
});

self.addEventListener('activate', function (event) {
  event.waitUntil((async function () {
    try {
      const keys = await caches.keys();
      await Promise.all(keys.map(function (key) {
        return caches.delete(key);
      }));
    } catch (_) {}

    try {
      await self.registration.unregister();
    } catch (_) {}

    try {
      const clients = await self.clients.matchAll({
        type: 'window',
        includeUncontrolled: false
      });
      for (const client of clients) {
        client.navigate(client.url);
      }
    } catch (_) {}
  })());
});
