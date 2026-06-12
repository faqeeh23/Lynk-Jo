import { useEffect, useState, useCallback } from 'react';
import { getMessaging, getToken, onMessage } from 'firebase/messaging';
import { app } from '../firebase';

// Hook to request notification permission, retrieve FCM token, and listen to foreground messages
export default function useFCM() {
  const [token, setToken] = useState(null);
  const [permission, setPermission] = useState(
    (typeof Notification !== 'undefined' && Notification.permission) || 'default'
  );

  const requestPermissionAndGetToken = useCallback(async () => {
    if (typeof window === 'undefined' || !('Notification' in window)) {
      throw new Error('Notifications are not supported in this environment');
    }

    const result = await Notification.requestPermission();
    setPermission(result);
    if (result !== 'granted') throw new Error('Permission not granted');

    // Wait for the main offline service worker which now handles FCM
    let registration = null;
    try {
      registration = await navigator.serviceWorker.ready;
    } catch (e) {
      console.warn('Could not get service worker registration', e);
    }

    const messaging = getMessaging(app);
    const vapidKey = import.meta.env.VITE_FIREBASE_VAPID_KEY || undefined;
    const currentToken = await getToken(messaging, { vapidKey, serviceWorkerRegistration: registration }).catch(err => {
      console.warn('FCM getToken error', err);
      return null;
    });
    if (currentToken) setToken(currentToken);
    return currentToken;
  }, []);

  useEffect(() => {
    if (typeof window === 'undefined') return;

    const messaging = getMessaging(app);
    const unsubscribe = onMessage(messaging, (payload) => {
      // Foreground notification handler - apps can show a custom UI or system notification
      console.info('FCM foreground message', payload);
      // Example: show a simple Notification when permission granted
      if (Notification.permission === 'granted') {
        const notif = payload.notification || {};
        try {
          new Notification(notif.title || 'Notification', { body: notif.body || '', icon: notif.icon || '/lynk-logo.png' });
        } catch (e) {
          console.warn('Foreground notification show failed', e);
        }
      }
    });

    return () => {
      // onMessage returns an unsubscribe function in firebase v9+, but the SDK returns a function directly
      if (typeof unsubscribe === 'function') unsubscribe();
    };
  }, []);

  return { token, permission, requestPermissionAndGetToken };
}
