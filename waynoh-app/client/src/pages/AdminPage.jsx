import React, { useState, useEffect, Suspense, lazy } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { AdminProvider, useAdmin } from '../context/AdminContext';
import AdminLayout from '../components/admin/layout/AdminLayout';
import { getSession } from '../session';
import './AdminPage.css';

// Lazy loading tabs
const OverviewTab      = lazy(() => import('../components/admin/tabs/OverviewTab'));
const ManageStoresTab  = lazy(() => import('../components/admin/tabs/ManageStoresTab'));
const StoreFormTab     = lazy(() => import('../components/admin/tabs/StoreFormTab'));
const ReportsTab       = lazy(() => import('../components/admin/tabs/ReportsTab'));
const ProductsTab      = lazy(() => import('../components/admin/tabs/ProductsTab'));
const ResultsTab       = lazy(() => import('../components/admin/tabs/ResultsTab'));
const HomeSettingsTab  = lazy(() => import('../components/admin/tabs/HomeSettingsTab'));
const LogsTab          = lazy(() => import('../components/admin/tabs/LogsTab'));
const AddUserTab       = lazy(() => import('../components/admin/tabs/AddUserTab'));
const CategoriesTab    = lazy(() => import('../components/admin/tabs/CategoriesTab'));

// ── Security Guard ─────────────────────────────────────────────────────────────
// Block non-admin users before rendering the dashboard.
// The session stores the user object directly; admin users have position === 'admin'.
function AdminGuard({ children }) {
    const navigate = useNavigate();
    const session = getSession();

    useEffect(() => {
        if (!session) {
            navigate('/loginpage', { replace: true });
            return;
        }
        // Support both field names used across the codebase
        const isAdmin =
            session.position === 'admin' ||
            session.role === 'admin' ||
            session.is_admin === true ||
            session.user?.position === 'admin' ||
            session.user?.role === 'admin';

        if (!isAdmin) {
            navigate('/', { replace: true });
        }
    }, [navigate, session]);

    if (!session) return null;
    return children;
}

// ── Main Content ───────────────────────────────────────────────────────────────
const AdminPageContent = () => {
    const location = useLocation();
    const navigate = useNavigate();
    const { fetchAllData, fetchForTab } = useAdmin();

    const getTabFromUrl = () => new URLSearchParams(location.search).get('tab') || 'overview';
    const [activeTab, setActiveTab] = useState(getTabFromUrl);

    // Initial data fetch (stats + stores + notifications)
    useEffect(() => { fetchAllData(); }, [fetchAllData]);

    // Sync URL → activeTab state
    useEffect(() => {
        const tab = new URLSearchParams(location.search).get('tab');
        if (tab && tab !== activeTab) {
            setActiveTab(tab);
        }
    }, [location.search]); // eslint-disable-line react-hooks/exhaustive-deps

    // Trigger lazy data fetch when switching tabs
    useEffect(() => {
        fetchForTab(activeTab);
    }, [activeTab, fetchForTab]);

    const handleTabChange = (tabId) => {
        setActiveTab(tabId);
        navigate(`/adminpage?tab=${tabId}`, { replace: true });
    };

    const renderTab = () => {
        switch (activeTab) {
            case 'overview':        return <OverviewTab />;
            case 'manage-stores':   return <ManageStoresTab />;
            case 'add-store':       return <StoreFormTab />;
            case 'reports':         return <ReportsTab />;
            case 'manage-products': return <ProductsTab />;
            case 'results':         return <ResultsTab />;
            case 'home-settings':   return <HomeSettingsTab />;
            case 'system-logs':     return <LogsTab />;
            case 'add-user':        return <AddUserTab />;
            case 'categories':      return <CategoriesTab />;
            default:                return <OverviewTab />;
        }
    };

    return (
        <AdminLayout activeTab={activeTab} onTabChange={handleTabChange}>
            <Suspense fallback={<div className="tab-loading">جاري التحميل...</div>}>
                {renderTab()}
            </Suspense>
        </AdminLayout>
    );
};

// ── Entry Point ────────────────────────────────────────────────────────────────
export default function AdminPage() {
    return (
        <AdminProvider>
            <AdminGuard>
                <AdminPageContent />
            </AdminGuard>
        </AdminProvider>
    );
}
