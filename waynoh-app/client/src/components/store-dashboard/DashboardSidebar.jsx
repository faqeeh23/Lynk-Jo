import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import {
    FaHome, FaBoxOpen, FaStore, FaChartBar,
    FaEnvelope, FaSignOutAlt, FaCog, FaClipboardList,
    FaBars, FaTimes, FaStar, FaArrowLeft
} from 'react-icons/fa';

const NAV_ITEMS = [
    { id: 'overview',  label: 'الرئيسية',    icon: FaHome },
    { id: 'orders',    label: 'الطلبات',      icon: FaClipboardList },
    { id: 'showcase',  label: 'المنتجات',     icon: FaBoxOpen },
    { id: 'messages',  label: 'الرسائل',      icon: FaEnvelope },
    { id: 'profile',   label: 'ملف المتجر',   icon: FaStore },
    { id: 'insights',  label: 'الإحصائيات',   icon: FaChartBar },
    { id: 'settings',  label: 'الإعدادات',    icon: FaCog },
];

export default function DashboardSidebar({ activeTab, setActiveTab, onLogout, store, pendingOrders }) {
    const [mobileOpen, setMobileOpen] = useState(false);

    const handleNav = (id) => {
        setActiveTab(id);
        setMobileOpen(false);
    };

    // Prevent body scroll when sidebar open on mobile
    React.useEffect(() => {
        if (mobileOpen) {
            document.body.style.overflow = 'hidden';
        } else {
            document.body.style.overflow = '';
        }
        return () => { document.body.style.overflow = ''; };
    }, [mobileOpen]);

    const Logo = store?.logoUrl
        ? <img src={store.logoUrl} alt={store.name} className="ds-store-logo" />
        : <div className="ds-store-logo-placeholder">{(store?.name || 'S')[0]}</div>;

    return (
        <>
            {/* ── Mobile Top Bar ───────────────────────────────── */}
            <header className="ds-mobile-header">
                <button className="ds-burger" onClick={() => setMobileOpen(true)} aria-label="القائمة">
                    <FaBars />
                </button>
                <div className="ds-mobile-brand">
                    {Logo}
                    <span>{store?.name_ar || store?.name || 'لوحة التاجر'}</span>
                </div>
                <Link to="/" className="ds-mobile-back-btn" aria-label="العودة للموقع" title="العودة للموقع">
                    <FaArrowLeft />
                </Link>
            </header>

            {/* ── Mobile Overlay ───────────────────────────────── */}
            {mobileOpen && <div className="ds-overlay" onClick={() => setMobileOpen(false)} />}

            {/* ── Sidebar ──────────────────────────────────────── */}
            <aside className={`ds-sidebar ${mobileOpen ? 'ds-sidebar--open' : ''}`}>
                <div className="ds-sidebar-inner">

                    {/* Close on mobile */}
                    <button className="ds-close-btn" onClick={() => setMobileOpen(false)}>
                        <FaTimes />
                    </button>

                    {/* Store Identity */}
                    <div className="ds-store-identity">
                        {Logo}
                        <div className="ds-store-info">
                            <span className="ds-store-name">{store?.name_ar || store?.name || '—'}</span>
                            <span className={`ds-store-badge ds-badge--${store?.package || 'standard'}`}>
                                {store?.package === 'premium' ? '⭐ مميزة' : store?.package === 'pro' ? '🚀 احترافية' : '🏪 عادية'}
                            </span>
                        </div>
                    </div>

                    {/* Store quick stats */}
                    <div className="ds-mini-stats">
                        <div className="ds-mini-stat">
                            <span className="ds-mini-val">{store?.page_visits || 0}</span>
                            <span className="ds-mini-lbl">زيارة</span>
                        </div>
                        <div className="ds-mini-stat">
                            <span className="ds-mini-val">{store?.followerCount || 0}</span>
                            <span className="ds-mini-lbl">متابع</span>
                        </div>
                        <div className="ds-mini-stat">
                            <span className="ds-mini-val">{store?.rating ? Number(store.rating).toFixed(1) : '—'}</span>
                            <span className="ds-mini-lbl"><FaStar style={{color:'#f59e0b',fontSize:'10px'}}/></span>
                        </div>
                    </div>

                    <div className="ds-divider" />

                    {/* Nav Items */}
                    <nav className="ds-nav">
                        {NAV_ITEMS.map(({ id, label, icon: Icon }) => (
                            <button
                                key={id}
                                className={`ds-nav-item ${activeTab === id ? 'ds-nav-item--active' : ''}`}
                                onClick={() => handleNav(id)}
                            >
                                <Icon className="ds-nav-icon" />
                                <span className="ds-nav-label">{label}</span>
                                {id === 'orders' && pendingOrders > 0 && (
                                    <span className="ds-badge-pill">{pendingOrders}</span>
                                )}
                            </button>
                        ))}
                    </nav>

                    <div className="ds-sidebar-bottom">
                        <Link to="/" className="ds-back-site-btn" title="الخروج من لوحة التحكم والعودة إلى الصفحة الرئيسية للموقع">
                            <FaArrowLeft />
                            <span>العودة للموقع</span>
                        </Link>
                        <button className="ds-logout-btn" onClick={onLogout}>
                            <FaSignOutAlt />
                            <span>تسجيل الخروج</span>
                        </button>
                    </div>
                </div>
            </aside>

            {/* ── Mobile Bottom Nav ────────────────────────────── */}
            <nav className={`ds-bottom-nav ${mobileOpen ? 'ds-bottom-nav--hidden' : ''}`}>
                {NAV_ITEMS.slice(0, 5).map(({ id, label, icon: Icon }) => (
                    <button
                        key={id}
                        className={`ds-bottom-item ${activeTab === id ? 'ds-bottom-item--active' : ''}`}
                        onClick={() => handleNav(id)}
                    >
                        <Icon />
                        {id === 'orders' && pendingOrders > 0 && <span className="ds-bottom-badge">{pendingOrders}</span>}
                        <span>{label}</span>
                    </button>
                ))}
            </nav>
        </>
    );
}
