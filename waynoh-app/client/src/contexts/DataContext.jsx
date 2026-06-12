import React, { createContext, useState, useEffect, useCallback, useMemo } from 'react';
import { buildApiUrl } from '../api';

export const DataContext = createContext({});

export const DataProvider = ({ children }) => {
    const [storesMap, setStoresMap] = useState({});
    const [products, setProducts] = useState([]);
    const [mainCategories, setMainCategories] = useState([]);
    const [appInfo, setAppInfo] = useState({});
    const [isPrefetched, setIsPrefetched] = useState(false);
    const [followedStores, setFollowedStores] = useState(new Set()); // ✅ Global followed stores

    // Derived array version for easier consumption if needed
    const stores = useMemo(() => Object.values(storesMap), [storesMap]);

    // Function to update store data globally (optimistically)
    const updateStoreFollowers = useCallback((storeId, amount) => {
        setStoresMap(prevMap => {
            const sid = String(storeId);
            const currentStore = prevMap[sid] || {};
            return {
                ...prevMap,
                [sid]: {
                    ...currentStore,
                    followerCount: (currentStore.followerCount || 0) + amount,
                    _lastLocalUpdate: Date.now() // Grace period for optimistic updates
                }
            };
        });
    }, []);

    // ✅ Toggle followed store globally
    const toggleFollowedStore = useCallback((storeId, isFollowing) => {
        setFollowedStores(prev => {
            const next = new Set(prev);
            if (isFollowing) {
                next.add(String(storeId));
            } else {
                next.delete(String(storeId));
            }
            return next;
        });
    }, []);

    const setGlobalStores = useCallback((newStores) => {
        setStoresMap(prevMap => {
            const nextMap = { ...prevMap };
            const now = Date.now();

            newStores.forEach(s => {
                const sid = s.id ? String(s.id) : null;
                if (!sid) return;

                const existing = prevMap[sid] || {};

                // If we recently updated this store locally (e.g., follow toggle),
                // we ignore minor differences (stale read) from the API for a short period.
                const isGracePeriod = existing._lastLocalUpdate && (now - existing._lastLocalUpdate < 10000);

                let followerCount = s.followerCount;
                if (isGracePeriod && s.followerCount !== undefined && existing.followerCount !== undefined) {
                    if (Math.abs(existing.followerCount - s.followerCount) <= 1) {
                        followerCount = existing.followerCount;
                    }
                }

                nextMap[sid] = {
                    ...existing,
                    ...s,
                    followerCount: followerCount !== undefined ? followerCount : existing.followerCount,
                    // Always sync rating fields — use the highest non-zero value as truth
                    rating: Math.max(s.averageRating || 0, s.rating || 0, existing.averageRating || 0, existing.rating || 0),
                    averageRating: Math.max(s.averageRating || 0, s.rating || 0, existing.averageRating || 0, existing.rating || 0),
                };
            });
            return nextMap;
        });
    }, []);

    useEffect(() => {
        let cancelled = false;

        const prefetch = async () => {
            try {
                const [storesRes, prodRes, catRes, infoRes] = await Promise.all([
                    fetch(buildApiUrl('/stores?limit=50')),
                    fetch(buildApiUrl('/products?limit=20')),
                    fetch(buildApiUrl('/categories/main')),
                    fetch(buildApiUrl('/support/info')),
                ]);

                if (cancelled) return;

                const [storesData, prodData, catData, infoData] = await Promise.all([
                    storesRes.ok ? storesRes.json().catch(() => ({})) : Promise.resolve({}),
                    prodRes.ok ? prodRes.json().catch(() => ({})) : Promise.resolve({}),
                    catRes.ok ? catRes.json().catch(() => ({})) : Promise.resolve({}),
                    infoRes.ok ? infoRes.json().catch(() => ({})) : Promise.resolve({}),
                ]);

                if (cancelled) return;

                if (storesData.stores) setGlobalStores(storesData.stores);
                if (prodData.products) setProducts(prodData.products);
                if (catData.categories) setMainCategories(catData.categories);
                if (infoData.info) setAppInfo(infoData.info);
            } catch (err) {
                if (!cancelled) console.warn('⚠️ Data prefetch failed:', err);
            } finally {
                if (!cancelled) setIsPrefetched(true);
            }
        };

        const id = requestAnimationFrame(() => {
            prefetch();
        });

        return () => {
            cancelled = true;
            cancelAnimationFrame(id);
        };
    }, [setGlobalStores]);

    const contextValue = useMemo(
        () => ({
            stores,
            storesMap,
            products,
            mainCategories,
            appInfo,
            isPrefetched,
            updateStoreFollowers,
            setGlobalStores,
            setProducts,
            followedStores,
            toggleFollowedStore,
        }),
        [
            stores,
            storesMap,
            products,
            mainCategories,
            appInfo,
            isPrefetched,
            updateStoreFollowers,
            setGlobalStores,
            setProducts,
            followedStores,
            toggleFollowedStore,
        ]
    );

    return (
        <DataContext.Provider value={contextValue}>
            {children}
        </DataContext.Provider>
    );
};
