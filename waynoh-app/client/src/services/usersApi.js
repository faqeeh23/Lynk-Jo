// Users API Service
// Replaces direct Firestore queries for user-related operations

import { API_BASE_URL } from './api';
import { auth } from '../firebase';
import { getApiErrorMessage, parseApiErrorResponse } from '../utils/apiErrors';

/**
 * Get user profile data
 * @param {string} userId - User ID
 * @returns {Promise<{success: boolean, user: Object}>}
 */
export const getUser = async (userId) => {
  try {
    const response = await fetch(
      `${API_BASE_URL}/users/${userId}`,
      {
        method: 'GET',
        headers: {
          'Content-Type': 'application/json',
        },
      }
    );

    if (!response.ok) {
      throw new Error(await parseApiErrorResponse(response, `Failed to get user: ${response.statusText}`));
    }

    return await response.json();
  } catch (error) {
    console.error('Error getting user:', error);
    throw error;
  }
};

/**
 * Sync user from Firebase Auth to Firestore
 * Creates user document if it doesn't exist, returns existing data if it does
 * @param {string} uid - Firebase Auth UID
 * @param {string} email - User email
 * @param {string} name - User name (optional)
 * @param {string} displayName - Display name from Firebase Auth (optional)
 * @returns {Promise<{success: boolean, user: Object, exists?: boolean, created?: boolean}>}
 */
export const syncUserFromFirebase = async (uid, email, name = null, displayName = null) => {
  try {
    const payload = {
      uid,
      email,
      name,
      display_name: displayName,
    };

    const response = await fetch(
      `${API_BASE_URL}/users/sync-firebase`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(payload),
      }
    );

    if (!response.ok) {
      const error = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(error, `Failed to sync user: ${response.statusText}`));
    }

    return await response.json();
  } catch (error) {
    console.error('Error syncing user from Firebase:', error);
    throw error;
  }
};

/**
 * Update user profile
 * @param {string} userId - User ID
 * @param {Object} updateData - Fields to update {name, phone, password}
 * @param {string} authToken - Firebase Auth ID token for authentication
 * @returns {Promise<{success: boolean}>}
 */
export const updateUser = async (userId, updateData, authToken) => {
  try {
    const response = await fetch(
      `${API_BASE_URL}/users/${userId}`,
      {
        method: 'PUT',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${authToken}`,
        },
        body: JSON.stringify(updateData),
      }
    );

    if (!response.ok) {
      const error = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(error, `Failed to update user: ${response.statusText}`));
    }

    return await response.json();
  } catch (error) {
    console.error('Error updating user:', error);
    throw error;
  }
};

/**
 * Get user's followed stores
 * @param {string} userId - User ID
 * @returns {Promise<{success: boolean, following: Array}>}
 */
export const getUserFollowing = async (userId) => {
  try {
    const response = await fetch(
      `${API_BASE_URL}/users/${userId}/following`,
      {
        method: 'GET',
        headers: {
          'Content-Type': 'application/json',
        },
      }
    );

    if (!response.ok) {
      throw new Error(await parseApiErrorResponse(response, `Failed to get following: ${response.statusText}`));
    }

    return await response.json();
  } catch (error) {
    console.error('Error getting user following:', error);
    throw error;
  }
};

/**
 * Current user's favorite products (enriched). Uses GET /favorites.
 * @param {string|null} expectedUserId - If set, must match the signed-in Firebase user
 * @returns {Promise<{ success?: boolean, favorites: Array, count?: number }>}
 */
export const getUserFavorites = async (expectedUserId = null) => {
  try {
    const user = auth.currentUser;
    if (!user) {
      throw new Error('User not authenticated');
    }
    if (expectedUserId && user.uid !== expectedUserId) {
      throw new Error('Cannot fetch favorites for another user');
    }
    const token = await user.getIdToken();
    const response = await fetch(`${API_BASE_URL}/favorites`, {
      method: 'GET',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
    });

    if (!response.ok) {
      throw new Error(await parseApiErrorResponse(response, `Failed to get favorites: ${response.statusText}`));
    }

    return await response.json();
  } catch (error) {
    console.error('Error getting user favorites:', error);
    throw error;
  }
};
