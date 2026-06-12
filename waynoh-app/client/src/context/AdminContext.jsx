import React, { createContext, useContext, useState, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import Swal from 'sweetalert2';
import { buildApiUrl } from '../api';
import { getFreshToken } from '../session';

const AdminContext = createContext();

export const useAdmin = () => {
    const context = useContext(AdminContext);
    if (!context) throw new Error('useAdmin must be used within an AdminProvider');
    return context;
};

export const AdminProvider = ({ children }) => {
    const navigate = useNavigate();
    const API_BASE = buildApiUrl('');

    // States
    const [stats, setStats] = useState({
        total_users: 0, total_stores: 0, total_products: 0,
        reports: 0, reviews: 0
    });
    const [stores, setStores] = useState([]);
    const [products, setProducts] = useState([]);
    const [reports, setReports] = useState([]);
    const [logs, setLogs] = useState([]);
    const [banners, setBanners] = useState([]);
    const [notifications, setNotifications] = useState([]);
    const [loading, setLoading] = useState(false);
    // Per-tab loading flags
    const [tabLoading, setTabLoading] = useState({});
    // Per-resource error messages
    const [errors, setErrors] = useState({});
    const [maintenanceMode, setMaintenanceMode] = useState(false);

    // ── Auth Helper ────────────────────────────────────────────────────────────
    const fetchWithAuth = useCallback(async (url, options = {}) => {
        const token = await getFreshToken();
        if (!token) {
            localStorage.removeItem('waynoh_session');
            navigate('/loginpage', { replace: true });
            return null;
        }

        const headers = { 'Authorization': `Bearer ${token}`, ...options.headers };
        const response = await fetch(url, { ...options, headers });

        if (response.status === 401) {
            localStorage.removeItem('waynoh_session');
            Swal.fire({
                icon: 'warning',
                title: 'انتهت الجلسة',
                text: 'يرجى تسجيل الدخول مرة أخرى للمتابعة.',
                confirmButtonText: 'تسجيل الدخول'
            }).then(() => navigate('/loginpage', { replace: true }));
            return null;
        }
        return response;
    }, [navigate]);

    // Helper: show toast on non-OK responses
    const handleApiError = useCallback(async (res, resourceKey) => {
        if (!res) return;
        let msg = `HTTP ${res.status}`;
        try {
            const body = await res.clone().json();
            msg = body?.detail || body?.message || msg;
        } catch (_) { /* ignore */ }
        setErrors(prev => ({ ...prev, [resourceKey]: msg }));
        console.error(`[Admin] ${resourceKey} failed:`, msg);
    }, []);

    // ── Data Fetchers ──────────────────────────────────────────────────────────
    const fetchStats = useCallback(async () => {
        setTabLoading(p => ({ ...p, stats: true }));
        setErrors(p => ({ ...p, stats: null }));
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/stats`);
            if (res?.ok) {
                const data = await res.json();
                // Normalise: backend returns { total_users, total_stores, total_products }
                // possibly wrapped in { stats: {...} }
                const raw = data.stats || data;
                setStats({
                    total_users:    raw.total_users    ?? 0,
                    total_stores:   raw.total_stores   ?? 0,
                    total_products: raw.total_products ?? 0,
                    reports:        raw.reports        ?? 0,
                    reviews:        raw.reviews        ?? 0,
                });
            } else if (res) {
                await handleApiError(res, 'stats');
            }
        } catch (e) { console.error('[Admin] fetchStats:', e); }
        setTabLoading(p => ({ ...p, stats: false }));
    }, [API_BASE, fetchWithAuth, handleApiError]);

    const fetchStores = useCallback(async () => {
        setTabLoading(p => ({ ...p, stores: true }));
        setErrors(p => ({ ...p, stores: null }));
        try {
            const res = await fetchWithAuth(`${API_BASE}/stores?admin_mode=true&limit=200`);
            if (res?.ok) {
                const data = await res.json();
                setStores(data.stores || (Array.isArray(data) ? data : []));
            } else if (res) {
                await handleApiError(res, 'stores');
            }
        } catch (e) { console.error('[Admin] fetchStores:', e); }
        setTabLoading(p => ({ ...p, stores: false }));
    }, [API_BASE, fetchWithAuth, handleApiError]);

    const fetchProducts = useCallback(async () => {
        setTabLoading(p => ({ ...p, products: true }));
        setErrors(p => ({ ...p, products: null }));
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/products?limit=200`);
            if (res?.ok) {
                const data = await res.json();
                setProducts(data.products || []);
            } else if (res) {
                await handleApiError(res, 'products');
            }
        } catch (e) { console.error('[Admin] fetchProducts:', e); }
        setTabLoading(p => ({ ...p, products: false }));
    }, [API_BASE, fetchWithAuth, handleApiError]);

    const fetchReports = useCallback(async () => {
        setTabLoading(p => ({ ...p, reports: true }));
        setErrors(p => ({ ...p, reports: null }));
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/reports`);
            if (res?.ok) {
                const data = await res.json();
                setReports(data.reports || (Array.isArray(data) ? data : []));
            } else if (res) {
                await handleApiError(res, 'reports');
            }
        } catch (e) { console.error('[Admin] fetchReports:', e); }
        setTabLoading(p => ({ ...p, reports: false }));
    }, [API_BASE, fetchWithAuth, handleApiError]);

    const fetchLogs = useCallback(async () => {
        setTabLoading(p => ({ ...p, logs: true }));
        setErrors(p => ({ ...p, logs: null }));
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/logs`);
            if (res?.ok) {
                const data = await res.json();
                setLogs(data.logs || []);
            } else if (res) {
                await handleApiError(res, 'logs');
            }
        } catch (e) { console.error('[Admin] fetchLogs:', e); }
        setTabLoading(p => ({ ...p, logs: false }));
    }, [API_BASE, fetchWithAuth, handleApiError]);

    const fetchBanners = useCallback(async () => {
        setTabLoading(p => ({ ...p, banners: true }));
        setErrors(p => ({ ...p, banners: null }));
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/banners`);
            if (res?.ok) {
                const data = await res.json();
                setBanners(data.banners || []);
            } else if (res) {
                await handleApiError(res, 'banners');
            }
        } catch (e) { console.error('[Admin] fetchBanners:', e); }
        setTabLoading(p => ({ ...p, banners: false }));
    }, [API_BASE, fetchWithAuth, handleApiError]);

    const fetchNotifications = useCallback(async () => {
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/activity`);
            if (res?.ok) {
                const data = await res.json();
                const activity = data.activity || [];
                const lastCleared = localStorage.getItem('lastClearedNotifications');
                if (lastCleared) {
                    const clearedDate = new Date(lastCleared);
                    setNotifications(activity.filter(n => new Date(n.time) > clearedDate));
                } else {
                    setNotifications(activity);
                }
            }
        } catch (e) { console.error('[Admin] fetchNotifications:', e); }
    }, [API_BASE, fetchWithAuth]);

    // Initial data: stats + stores + notifications (fast/lightweight)
    const fetchAllData = useCallback(async () => {
        setLoading(true);
        await Promise.all([fetchStats(), fetchStores(), fetchNotifications()]);
        setLoading(false);
    }, [fetchStats, fetchStores, fetchNotifications]);

    // Trigger the right fetch when switching tabs (called from AdminPage)
    const fetchForTab = useCallback((tabId) => {
        switch (tabId) {
            case 'manage-stores':
            case 'results':
                fetchStores();
                break;
            case 'manage-products':
                fetchProducts();
                break;
            case 'reports':
                fetchReports();
                break;
            case 'system-logs':
                fetchLogs();
                break;
            case 'home-settings':
                fetchBanners();
                break;
            default:
                break;
        }
    }, [fetchStores, fetchProducts, fetchReports, fetchLogs, fetchBanners]);

    const value = {
        stats, stores, products, reports, logs, banners,
        notifications, loading, tabLoading, errors, maintenanceMode,
        setLoading, setMaintenanceMode, setBanners, setReports,
        fetchWithAuth, fetchStores, fetchStats, fetchReports,
        fetchProducts, fetchLogs, fetchBanners, fetchNotifications,
        fetchAllData, fetchForTab, API_BASE,
    };

    return <AdminContext.Provider value={value}>{children}</AdminContext.Provider>;
};
