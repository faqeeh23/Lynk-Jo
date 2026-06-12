import { useState, useCallback } from 'react';
import { buildApiUrl } from '../api';

/**
 * Custom hook for managing store data and operations.
 * Provides centralized state management for the Store Dashboard.
 */
export function useStore(userEmail) {
    const [store, setStore] = useState(null);
    const [products, setProducts] = useState([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState(null);

    // Fetch store data by user email
    const fetchStoreData = useCallback(async () => {
        if (!userEmail) return;
        
        try {
            const response = await fetch(buildApiUrl('/stores'));
            if (response.ok) {
                const data = await response.json();
                const stores = data.stores || [];
                const myStore = stores.find(s => s.email === userEmail);

                if (myStore) {
                    setStore(myStore);
                    await fetchProducts(myStore.id);
                } else {
                    setError('لم يتم العثور على متجر مرتبط بهذا الحساب.');
                }
            } else {
                throw new Error('فشل الاتصال بالخادم');
            }
        } catch (err) {
            console.error(err);
            setError('حدث خطأ أثناء تحميل البيانات.');
        } finally {
            setLoading(false);
        }
    }, [userEmail]);

    // Fetch products for a store
    const fetchProducts = async (storeId) => {
        try {
            const response = await fetch(buildApiUrl(`/products?shop_id=${storeId}`));
            if (response.ok) {
                const data = await response.json();
                setProducts(data.products || []);
            }
        } catch (e) {
            console.error("Error fetching items", e);
        }
    };

    // Refresh store data
    const refreshStore = useCallback(() => {
        if (store?.id) {
            fetchStoreData();
        }
    }, [store, fetchStoreData]);

    // Refresh products only
    const refreshProducts = useCallback(() => {
        if (store?.id) {
            fetchProducts(store.id);
        }
    }, [store]);

    return {
        store,
        products,
        loading,
        error,
        fetchStoreData,
        refreshStore,
        refreshProducts,
    };
}

export default useStore;
