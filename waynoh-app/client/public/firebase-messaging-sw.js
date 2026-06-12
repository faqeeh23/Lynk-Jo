/* Firebase Messaging Service Worker
   Handles background FCM messages and notification clicks.

   Firebase Hosting automatically serves /__/firebase/init.js which calls
   firebase.initializeApp() with the project config — no hardcoded credentials needed.
*/

importScripts('https://www.gstatic.com/firebasejs/9.22.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.22.1/firebase-messaging-compat.js');
importScripts('/__/firebase/init.js');

let messaging;

try {
  messaging = firebase.messaging();
  console.info('[FCM-SW] Firebase messaging initialized');
} catch (e) {
  console.warn('[FCM-SW] Firebase messaging init failed:', e);
}

// Handle background messages
self.addEventListener('push', (event) => {
  console.log('[FCM-SW] Background push event received:', event);
  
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
        }).catch(err => console.error('[FCM-SW] showNotification error:', err))
      );
    } catch (e) {
      console.error('[FCM-SW] Error processing push event:', e);
    }
  }
});

// Handle notification clicks
self.addEventListener('notificationclick', function(event) {
  console.log('[FCM-SW] Notification clicked:', event.notification.tag);
  event.notification.close();

  const notifData = event.notification?.data || {};

  // Resolve the destination URL from explicit fields first, then from
  // the structured 'type' + id fields that the backend sends.
  let urlToOpen = notifData.click_action || notifData.url;

  if (!urlToOpen) {
    switch (notifData.type) {
      case 'chat_message':
        urlToOpen = notifData.chatId ? `/chat/${notifData.chatId}` : '/chat';
        break;
      case 'order_update':
      case 'order_placed':
      case 'order_confirmed':
      case 'order_shipped':
      case 'order_delivered':
        urlToOpen = notifData.orderId ? `/orders/${notifData.orderId}` : '/profile?tab=orders';
        break;
      case 'new_review':
        urlToOpen = '/storedashboard?tab=reviews';
        break;
      default:
        urlToOpen = '/';
    }
  }

  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then(windowClients => {
      // If the target page is already open, focus it instead of opening a new tab
      for (let client of windowClients) {
        const clientPath = new URL(client.url).pathname + new URL(client.url).search;
        const targetPath = urlToOpen.startsWith('http') ? new URL(urlToOpen).pathname : urlToOpen;
        if (clientPath === targetPath && 'focus' in client) {
          return client.focus();
        }
      }
      if (clients.openWindow) {
        return clients.openWindow(urlToOpen);
      }
    }).catch(err => console.error('[FCM-SW] notificationclick error:', err))
  );
});
