// Simple service worker for basic offline support and runtime caching

const CACHE_NAME = 'waynoh-core-v3';
const RUNTIME_CACHE = 'waynoh-runtime-v3';

const PRECACHE_URLS = [
  '/',
  '/index.html',
  '/lynk-logo.png',
  '/favicon.png'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then(cache => cache.addAll(PRECACHE_URLS))
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then(keys => Promise.all(
      keys.filter(k => k !== CACHE_NAME && k !== RUNTIME_CACHE).map(k => caches.delete(k))
    ))
  );
  self.clients.claim();
});

self.addEventListener('push', (event) => {
  console.log('[SW] Background push event:', event);
  if (event.data) {
    try {
      const data = event.data.json();
      const notification = data.notification || {};
      event.waitUntil(
        self.registration.showNotification(notification.title || 'Notification', {
          body: notification.body || '',
          icon: notification.icon || '/lynk-logo.png',
          badge: '/favicon.png',
          data: data.data || {},
          tag: notification.tag || 'fcm-message',
          requireInteraction: false
        }).catch(err => console.error('[SW] Notification show error:', err))
      );
    } catch (e) { console.error('[SW] Push error:', e); }
  }
});

self.addEventListener('notificationclick', function(event) {
  event.notification.close();
  const urlToOpen = event.notification?.data?.click_action || event.notification?.data?.url || '/';
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then(windowClients => {
      for (let client of windowClients) {
        if (client.url === urlToOpen && 'focus' in client) {
          return client.focus();
        }
      }
      if (clients.openWindow) {
        return clients.openWindow(urlToOpen);
      }
    })
  );
});

// Basic fetch strategy: API calls -> network-first, others -> cache-first with fallback
self.addEventListener('fetch', (event) => {
  const { request } = event;
  const url = new URL(request.url);

  // Bypass SW for firebase messaging worker
  if (request.url.endsWith('/firebase-messaging-sw.js')) return;

  // Bypass cross-origin requests to prevent intercepting external APIs like api.lynkjo.com
  if (url.origin !== location.origin) return;

  // Network-first for API requests
  if (url.pathname.startsWith('/api') || url.pathname.startsWith('/auth')) {
    event.respondWith(
      fetch(request)
        .then(response => {
          const copy = response.clone();
          caches.open(RUNTIME_CACHE).then(cache => cache.put(request, copy));
          return response;
        })
        .catch(() => caches.match(request).then(r => r || new Response('Offline', { status: 503, statusText: 'Service Unavailable' })))
    );
    return;
  }

    // For scripts and modules, always use network (never serve stale code)
  if (request.destination === 'script' || request.destination === 'worker') {
    event.respondWith(fetch(request).catch(() => caches.match(request)));
    return;
  }

  // 🚨 CRITICAL FIX: Network-first for navigation (index.html) requests
  // This prevents the app from loading a cached index.html that points to
  // old Javascript chunks which have been deleted from the server.
  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request)
        .then(response => {
          // Optionally cache the latest version
          const copy = response.clone();
          caches.open(RUNTIME_CACHE).then(cache => cache.put(request, copy));
          return response;
        })
        .catch(() => caches.match('/index.html').then(r => r || new Response('Offline', { status: 503, statusText: 'Service Unavailable' })))
    );
    return;
  }

  // For static assets (images, css), try cache first
  event.respondWith(
    caches.match(request).then(cached => cached || fetch(request).then(networkResponse => {
      // Only cache images and CSS (never cache JS to avoid serving stale code)
      if (request.destination === 'image' || request.destination === 'style') {
        const copy = networkResponse.clone();
        caches.open(RUNTIME_CACHE).then(cache => cache.put(request, copy));
      }
      return networkResponse;
    })).catch(() => caches.match('/index.html').then(r => r || new Response('Offline', { status: 503, statusText: 'Service Unavailable' })))
  );
});
