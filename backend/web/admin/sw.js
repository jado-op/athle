// ATHLE Admin service worker: only push alerts. Nothing is cached — the panel is always live.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

self.addEventListener('push', (event) => {
  let m = {};
  try { m = event.data ? event.data.json() : {}; } catch { m = { title: 'ATHLE Admin', body: event.data?.text() ?? '' }; }
  event.waitUntil(self.registration.showNotification(m.title || 'ATHLE Admin', {
    body: m.body || '',
    icon: 'icon-512.png',
    badge: '../dashboard/icon.png',
    tag: m.tag || undefined,
    renotify: Boolean(m.tag),
    silent: m.sound === false,
    data: { href: m.href || '' },
  }));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const target = new URL(`./${event.notification.data?.href || ''}`, self.registration.scope).href;
  event.waitUntil((async () => {
    const open = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const c of open) {
      if (c.url.startsWith(self.registration.scope)) {
        await c.focus();
        c.navigate?.(target);
        return;
      }
    }
    await self.clients.openWindow(target);
  })());
});
