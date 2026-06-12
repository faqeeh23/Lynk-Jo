// Favorites API Service with Firebase Authentication
// Replaces direct Firestore queries for favorites functionality

import { auth } from '../firebase';

import { API_BASE_URL } from './api';
import { getApiErrorMessage } from '../utils/apiErrors';

/**
 * Get Firebase auth token for API requests
 */
/**
 * Get Firebase auth token for API requests
 */
const getAuthHeader = async (forceRefresh = false) => {
  const user = auth.currentUser;
  if (!user) {
    throw new Error('User not authenticated');
  }
  const token = await user.getIdToken(forceRefresh);
  return {
    'Authorization': `Bearer ${token}`,
    'Content-Type': 'application/json'
  };
};

/**
 * Check if a product is in user's favorites
 */
export const checkFavorite = async (userId, productId) => {
  try {
    // Return false if user not logged in (instead of throwing error)
    if (!auth.currentUser) {
      return { isFavorite: false };
    }

    let headers = await getAuthHeader();
    let response = await fetch(
      `${API_BASE_URL}/favorites/check?product_id=${productId}`,
      {
        method: 'GET',
        headers
      }
    );

    // Retry once with forced token refresh on 401
    if (response.status === 401) {
      console.warn('401 on checkFavorite, retrying with force refresh...');
      headers = await getAuthHeader(true);
      response = await fetch(
        `${API_BASE_URL}/favorites/check?product_id=${productId}`,
        {
          method: 'GET',
          headers
        }
      );
    }

    if (!response.ok) {
      return { isFavorite: false };
    }

    const data = await response.json();
    return { isFavorite: data.is_favorite || data.isFavorite };
  } catch (error) {
    console.debug('Check favorite failed:', error.message);
    return { isFavorite: false };
  }
};

/**
 * Add product to user's favorites
 */
export const addToFavorites = async (userId, productId, productData = {}) => {
  try {
    const headers = await getAuthHeader();
    const params = new URLSearchParams({
      product_id: productId
    });

    // Add optional fields if provided
    if (productData.name) params.append('product_name', productData.name);
    if (productData.price !== undefined) params.append('product_price', productData.price);
    if (productData.image) params.append('product_image', productData.image);
    if (productData.shop_id) params.append('shop_id', productData.shop_id);

    const response = await fetch(
      `${API_BASE_URL}/favorites/add?${params.toString()}`,
      {
        method: 'POST',
        headers
      }
    );

      // Handle idempotent server responses: server may return 200 for "already in favorites"
      if (!response.ok) {
        // Try to parse error body
        let errorBody = {};
        try { errorBody = await response.json(); } catch (e) { /* ignore */ }

        // Treat known "already in favorites" as success for idempotency
        if (errorBody && (errorBody.already_favorite || (errorBody.detail && String(errorBody.detail).toLowerCase().includes('already')))) {
          return { success: true, already_favorite: true, favoriteId: errorBody.favoriteId || null };
        }

        throw new Error(getApiErrorMessage(errorBody, `Failed to add to favorites: ${response.statusText}`));
      }

      return await response.json();
  } catch (error) {
    console.error('Error adding to favorites:', error);
    throw error;
  }
};

/**
 * Remove product from user's favorites
 */
export const removeFromFavorites = async (userId, productId) => {
  try {
    const headers = await getAuthHeader();
    const response = await fetch(
      `${API_BASE_URL}/favorites/remove?product_id=${productId}`,
      {
        method: 'DELETE',
        headers
      }
    );

      if (!response.ok) {
        let errorBody = {};
        try { errorBody = await response.json(); } catch (e) { /* ignore */ }

        // Treat not-found as idempotent success
        if (response.status === 404 || (errorBody && (errorBody.already_removed || (errorBody.detail && String(errorBody.detail).toLowerCase().includes('not found'))))) {
          return { success: true, already_removed: true };
        }

        throw new Error(getApiErrorMessage(errorBody, `Failed to remove from favorites: ${response.statusText}`));
      }

      return await response.json();
  } catch (error) {
    console.error('Error removing from favorites:', error);
    throw error;
  }
};

/**
 * Paginated favorite documents (not enriched product rows). Prefer GET /favorites for UI lists.
 */
export const getUserFavoritesList = async (_userId = null, limit = 50, offset = 0) => {
  try {
    const headers = await getAuthHeader();
    const response = await fetch(
      `${API_BASE_URL}/favorites/list?limit=${limit}&offset=${offset}`,
      {
        method: 'GET',
        headers
      }
    );

    if (!response.ok) {
      const body = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(body, `Failed to get favorites: ${response.statusText}`));
    }

    return await response.json();
  } catch (error) {
    console.error('Error getting favorites:', error);
    throw error;
  }
};
