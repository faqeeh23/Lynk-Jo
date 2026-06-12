// API Service for Store Reviews
// Replaces direct Firestore calls for review operations

import { API_BASE_URL } from './api';
import { getApiErrorMessage } from '../utils/apiErrors';

/**
 * Get all reviews for a store
 */
export const getStoreReviews = async (storeId, limit = 20, offset = 0) => {
  try {
    const response = await fetch(
      `${API_BASE_URL}/stores/${storeId}/reviews?limit=${limit}&offset=${offset}`,
      {
        method: 'GET',
        headers: {
          'Content-Type': 'application/json',
        },
      }
    );

    if (!response.ok) {
      const error = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(error, 'فشل في جلب التقييمات'));
    }

    const data = await response.json();
    return data.reviews || [];
  } catch (error) {
    console.error('Error fetching reviews:', error);
    throw error;
  }
};

/**
 * Check if user has reviewed a store
 */
export const checkUserReview = async (userId, storeId) => {
  try {
    const response = await fetch(
      `${API_BASE_URL}/reviews/check?user_id=${userId}&store_id=${storeId}`,
      {
        method: 'GET',
        headers: {
          'Content-Type': 'application/json',
        },
      }
    );

    if (!response.ok) {
      const err = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(err, 'فشل في التحقق من التقييم'));
    }

    return await response.json();
  } catch (error) {
    console.error('Error checking review:', error);
    return { has_reviewed: false, review: null };
  }
};

/**
 * Add a new review
 */
export const addReview = async (storeId, userId, rating, comment) => {
  // Force rebuild
  try {
    const body = {
      user_id: userId,
      rating: rating,
    };
    if (comment) {
      body.comment = comment;
    }

    const response = await fetch(
      `${API_BASE_URL}/stores/${storeId}/reviews`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(body),
      }
    );

    if (!response.ok) {
      const error = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(error, 'فشل في إضافة التقييم'));
    }

    return await response.json();
  } catch (error) {
    console.error('Error adding review:', error);
    throw error;
  }
};

/**
 * Update an existing review
 */
export const updateReview = async (reviewId, rating, comment) => {
  try {
    const formData = new FormData();
    if (rating !== null) {
      formData.append('rating', rating);
    }
    if (comment !== null) {
      formData.append('comment', comment);
    }

    const response = await fetch(
      `${API_BASE_URL}/reviews/${reviewId}`,
      {
        method: 'PUT',
        body: formData,
      }
    );

    if (!response.ok) {
      const error = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(error, 'فشل في تحديث التقييم'));
    }

    return await response.json();
  } catch (error) {
    console.error('Error updating review:', error);
    throw error;
  }
};
