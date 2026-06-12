import { useState, useEffect } from 'react';
import { auth } from '../firebase';
import { getSession } from '../session';
import Swal from 'sweetalert2';
import { useContext } from 'react';
import { DataContext } from '../contexts/DataContext';
import { buildApiUrl } from '../api';

/**
 * useFollowStatus Hook (API Version with Authentication)
 * Provides a unified way to track and toggle follow status for a store.
 * 
 * Security: Uses Firebase auth tokens for all API requests
 */
export const useFollowStatus = (storeId) => {
  const [loading, setLoading] = useState(true);
  const currentUser = getSession();
  const userId = currentUser?.uid || currentUser?.localId;
  const { updateStoreFollowers, followedStores, toggleFollowedStore } = useContext(DataContext);

  // ✅ Use global state instead of local
  const isFollowing = followedStores.has(String(storeId));

  // Fetch follow status — wait for Firebase Auth to be ready first
  useEffect(() => {
    if (!userId || !storeId) {
      setLoading(false);
      return;
    }

    // Listen for auth state — ensures we wait for auth to initialize after refresh
    const unsubscribe = auth.onAuthStateChanged(async (user) => {
      if (!user) {
        setLoading(false);
        return;
      }

      try {
        let token = await user.getIdToken();

        let response = await fetch(
          buildApiUrl(`/stores/${storeId}/follow/check`),
          {
            headers: {
              'Authorization': `Bearer ${token}`,
              'Content-Type': 'application/json'
            }
          }
        );

        if (response.status === 401) {
          token = await user.getIdToken(true);
          response = await fetch(
            buildApiUrl(`/stores/${storeId}/follow/check`),
            {
              headers: {
                'Authorization': `Bearer ${token}`,
                'Content-Type': 'application/json'
              }
            }
          );
        }

        if (response.ok) {
          const data = await response.json();
          toggleFollowedStore(storeId, data.is_following); // ✅ Update global state
        }
      } catch (error) {
        console.error('Error checking follow status:', error);
      } finally {
        setLoading(false);
      }
    });

    return () => unsubscribe();
  }, [userId, storeId, toggleFollowedStore]);

  const toggleFollow = async (storeName) => {
    if (!userId) {
      return { success: false, requireLogin: true };
    }

    const prevStatus = isFollowing;

    // Optimistic UI Update
    toggleFollowedStore(storeId, !prevStatus); // ✅ Update global state
    updateStoreFollowers(storeId, prevStatus ? -1 : 1);

    try {
      // Get auth token
      let token = await auth.currentUser?.getIdToken();
      if (!token) {
        throw new Error('Not authenticated');
      }

      const endpoint = prevStatus
        ? `/users/${userId}/following/${storeId}` // Unfollow (DELETE)
        : `/users/${userId}/following`; // Follow (POST)

      const method = prevStatus ? 'DELETE' : 'POST';
      const body = prevStatus ? null : JSON.stringify({
        store_id: storeId,
        store_name: storeName || 'متجر'
      });

      let response = await fetch(buildApiUrl(endpoint), {
        method,
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json'
        },
        body
      });

      if (response.status === 401) {
        console.warn('401 on toggleFollow, retrying with force refresh...');
        token = await auth.currentUser?.getIdToken(true);
        response = await fetch(buildApiUrl(endpoint), {
          method,
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json'
          },
          body
        });
      }

      if (!response.ok) {
        throw new Error('Failed to toggle follow status');
      }

      return { success: true };

    } catch (error) {
      console.error("Toggle follow error:", error);

      // Rollback Optimistic UI on failure
      toggleFollowedStore(storeId, prevStatus); // ✅ Rollback global state
      updateStoreFollowers(storeId, prevStatus ? 1 : -1);

      Swal.fire({
        icon: 'error',
        title: 'خطأ',
        text: 'حدث خطأ أثناء معالجة طلبك بالمتابعة',
        timer: 2000,
        showConfirmButton: false
      });

      return { success: false, error };
    }
  };

  return { isFollowing, loading, toggleFollow };
};
