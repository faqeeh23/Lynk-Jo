import React from 'react';
import useFCM from '../hooks/useFCM';
import { buildApiUrl } from '../services/api';
import { getAuth } from 'firebase/auth';

export default function EnableNotificationsButton({ className = '', user }) {
  const { token, permission, requestPermissionAndGetToken } = useFCM();

  const saveFcmTokenToBackend = async (fcmToken, userId) => {
    try {
      const auth = getAuth();
      const idToken = auth.currentUser
        ? await auth.currentUser.getIdToken()
        : null;

      await fetch(buildApiUrl(`/api/users/${userId}/fcm-token`), {
        method: 'PUT',
        headers: {
          'Content-Type': 'application/json',
          ...(idToken ? { Authorization: `Bearer ${idToken}` } : {}),
        },
        body: JSON.stringify({ fcm_token: fcmToken }),
      });
    } catch (err) {
      console.warn('[FCM] Failed to save token to backend:', err);
    }
  };

  const onEnable = async () => {
    try {
      const t = await requestPermissionAndGetToken();
      if (!t) return;

      const userId = user?.uid || user?.localId || user?.id;
      if (userId) {
        await saveFcmTokenToBackend(t, userId);
        console.info('[FCM] Token saved for user', userId);
      } else {
        console.warn('[FCM] Token obtained but no userId available to save it');
      }
    } catch (e) {
      console.error('[FCM] Enable notifications error', e);
    }
  };

  if (permission === 'granted') return null;

  return (
    <button
      type="button"
      className={`enable-notifications-btn ${className}`}
      onClick={onEnable}
      aria-pressed={false}
    >
      تفعيل الإشعارات
    </button>
  );
}
