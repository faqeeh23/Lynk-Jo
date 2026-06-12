import { API_BASE_URL } from './services/api';

console.log("[SESSION] session.js loaded - version 3");

const SESSION_KEY = 'waynoh_session';

export const getSession = () => {
  try {
    const raw = localStorage.getItem(SESSION_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
};

/**
 * Get a fresh Firebase ID token (auto-refresh if expired).
 * Firebase ID tokens expire every 60 minutes.
 * This function gets a fresh one from the Firebase SDK and updates localStorage.
 * 
 * @returns {Promise<string|null>} Fresh token or null if not signed in
 */
export const getFreshToken = async () => {
  try {
    // Dynamically import Firebase `auth` only when a fresh token is needed.
    const { auth } = await import('./firebase');
    const user = auth.currentUser;
    if (!user) {
      // No Firebase user signed in — return stored token as fallback
      const session = getSession();
      return session?.token || null;
    }
    // Force refresh the token
    const freshToken = await user.getIdToken(true);

    // Update stored session with fresh token
    const session = getSession();
    if (session) {
      session.token = freshToken;
      localStorage.setItem(SESSION_KEY, JSON.stringify(session));
    }

    return freshToken;
  } catch (error) {
    console.warn('[SESSION] Token refresh failed:', error);
    // Fallback to stored token
    const session = getSession();
    return session?.token || null;
  }
};

export const setSession = async (session) => {
  try {
    // Sync with backend to set HttpOnly cookie
    if (session.token) {
      await fetch(`${API_BASE_URL}/auth/session`, {
        method: 'POST',
        credentials: 'include',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ token: session.token })
      });
    }
  } catch (error) {
    console.warn('Backend session sync failed:', error);
  }

  localStorage.setItem(SESSION_KEY, JSON.stringify(session));
  window.dispatchEvent(new Event('session-changed'));
};

export const clearSession = async () => {
  try {
    await fetch(`${API_BASE_URL}/auth/logout`, {
      method: 'POST',
      credentials: 'include'
    });
  } catch (error) {
    console.warn('Backend logout failed:', error);
  }

  localStorage.removeItem(SESSION_KEY);
  window.dispatchEvent(new Event('session-changed'));
};
