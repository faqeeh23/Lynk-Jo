// Chat API Service with Firebase Authentication
import { auth } from '../firebase';
import { buildApiUrl } from '../api';
import { getApiErrorMessage } from '../utils/apiErrors';
import { getSession } from '../session';

/**
 * Get auth token - tries Firebase Auth first, falls back to session storage
 */
const getAuthHeader = async () => {
  // Try Firebase Auth first (preferred - fresh token)
  let token = null;

  if (auth.currentUser) {
    try {
      token = await auth.currentUser.getIdToken();
    } catch (e) {
      console.warn('Failed to get Firebase token:', e);
    }
  }

  // Fallback: wait briefly for Firebase auth to initialize
  if (!token) {
    token = await new Promise((resolve) => {
      const unsubscribe = auth.onAuthStateChanged(async (user) => {
        unsubscribe();
        if (user) {
          try {
            const t = await user.getIdToken();
            resolve(t);
          } catch {
            resolve(null);
          }
        } else {
          resolve(null);
        }
      });
      // Timeout after 3 seconds
      setTimeout(() => resolve(null), 3000);
    });
  }

  // Final fallback: use session storage token
  if (!token) {
    const session = getSession();
    token = session?.token;
  }

  if (!token) {
    throw new Error('يرجى تسجيل الدخول أولاً');
  }

  return {
    'Authorization': `Bearer ${token}`,
    'Content-Type': 'application/json'
  };
};

/**
 * Get or create chat between two users
 */
export const getOrCreateChat = async (user1Id, user2Id) => {
  try {
    const headers = await getAuthHeader();
    const response = await fetch(
      buildApiUrl(`/api/chats/between?user2_id=${user2Id}&user1_id=${user1Id}`),
      {
        method: 'GET',
        headers
      }
    );

    if (!response.ok) {
      const errorData = await response.json().catch(() => ({}));
      const msg = getApiErrorMessage(errorData, `Chat API error (${response.status})`);
      console.error('Chat API error response:', errorData);
      throw new Error(msg);
    }

    return await response.json();
  } catch (error) {
    console.error('Error getting chat:', error);
    throw error;
  }
};

/**
 * Send a message in a chat
 */
export const sendMessage = async (chatId, senderId, receiverId, text, type = 'text', productData = null) => {
  try {
    const headers = await getAuthHeader();
    const response = await fetch(
      buildApiUrl(`/api/chats/${chatId}/messages`),
      {
        method: 'POST',
        headers,
        body: JSON.stringify({
          sender_id: senderId,
          receiver_id: receiverId,
          text,
          type,
          product_data: productData
        })
      }
    );

    if (!response.ok) {
      const errorData = await response.json().catch(() => ({}));
      const msg = getApiErrorMessage(errorData, `فشل إرسال الرسالة (${response.status})`);
      console.error('Send message error:', errorData);
      throw new Error(msg);
    }

    return await response.json();
  } catch (error) {
    console.error('Error sending message:', error);
    throw error;
  }
};

/**
 * Delete a chat and all messages (server-side / Admin SDK).
 */
export const deleteChat = async (chatId) => {
  try {
    const headers = await getAuthHeader();
    const response = await fetch(
      buildApiUrl(`/api/chats/${encodeURIComponent(chatId)}`),
      {
        method: 'DELETE',
        headers
      }
    );

    if (!response.ok) {
      const errorData = await response.json().catch(() => ({}));
      const msg = getApiErrorMessage(errorData, `فشل حذف المحادثة (${response.status})`);
      console.error('Delete chat error response:', errorData);
      throw new Error(msg);
    }

    const data = await response.json().catch(() => ({}));
    const processing = response.status === 202 || data.processing === true;
    return {
      success: true,
      processing,
      message: data.message || ''
    };
  } catch (error) {
    console.error('Error deleting chat:', error);
    throw error;
  }
};
