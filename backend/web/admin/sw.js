// ATHLE Admin service worker: push alerts, and a calm page when the network is gone.
// Nothing is cached: the panel and its data are always live, so a stale screen can never mislead.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

const OFFLINE = `<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"><meta name="theme-color" content="#ecebf1">
<title>ATHLE Admin · offline</title><style>
html,body{margin:0;height:100%;background:#ecebf1;color:#1a1820;font:16px/1.5 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif;-webkit-tap-highlight-color:transparent}
main{min-height:100svh;display:grid;place-items:center;padding:24px;box-sizing:border-box;text-align:center}
h1{font-weight:500;font-size:30px;letter-spacing:-.02em;margin:0 0 6px}p{color:rgba(26,24,32,.68);margin:0 0 22px}
button{font:inherit;font-weight:600;font-size:15px;min-height:46px;padding:0 24px;border:0;border-radius:999px;background:#1c1b22;color:#fff;touch-action:manipulation}
button:active{transform:scale(.97)}</style></head><body><main><div><h1>No connection</h1>
<p>The admin shows only live data, so it waits for the network.</p>
<button onclick="location.reload()">Try again</button></div></main>
<script>addEventListener('online',()=>location.reload())</script></body></html>`;

// Pages only: try the network, and only when it fails show the offline page. The API is never touched.
self.addEventListener('fetch', (event) => {
  if (event.request.mode !== 'navigate') return;
  event.respondWith(fetch(event.request).catch(() => new Response(OFFLINE, { headers: { 'Content-Type': 'text/html; charset=utf-8' } })));
});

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
