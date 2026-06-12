import React, { useState, useEffect } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import './StoreDashboard.css';
import { buildApiUrl } from '../api';
import Swal from 'sweetalert2';
import { reauthenticateWithCredential, EmailAuthProvider, updatePassword } from 'firebase/auth';
import { auth } from '../firebase';
import {
    FaLock, FaEye, FaEyeSlash, FaTimes, FaUsers, FaStar,
    FaChartLine, FaShapes, FaEnvelope, FaBoxOpen
} from 'react-icons/fa';

import DashboardSidebar   from '../components/store-dashboard/DashboardSidebar';
import OverviewTab        from '../components/store-dashboard/OverviewTab';
import ShowcaseManager    from '../components/store-dashboard/ShowcaseManager';
import StoreProfileEditor from '../components/store-dashboard/StoreProfileEditor';
import OrdersManager      from '../components/store-dashboard/OrdersManager';
import ChatPage           from './ChatPage';

export default function StoreDashboard({ user }) {
    const navigate = useNavigate();
    const location = useLocation();

    const [activeTab,        setActiveTab]        = useState('overview');
    const [store,            setStore]            = useState(null);
    const [products,         setProducts]         = useState([]);
    const [loading,          setLoading]          = useState(true);
    const [error,            setError]            = useState(null);
    const [pendingOrdersCount, setPendingOrdersCount] = useState(0);
    const [addModalTrigger, setAddModalTrigger] = useState(0);

    // Password modal state
    const [pwModalOpen, setPwModalOpen] = useState(false);
    const [pwForm, setPwForm] = useState({ currentPassword: '', newPassword: '', confirmPassword: '' });
    const [visibility, setVisibility]  = useState({ current: false, new: false, confirm: false });
    const [strength,   setStrength]    = useState({ score: 0, label: '', color: '#e2e8f0' });

    // Deep-link via navigation state
    useEffect(() => {
        if (location.state?.tab) {
            setActiveTab(location.state.tab);
            navigate(location.pathname, { replace: true, state: {} });
        }
    }, [location.state, navigate, location.pathname]);

    // ── Data fetching ─────────────────────────────────────────────────────
    const fetchStoreData = async () => {
        if (!user?.uid) { setError('User not authenticated'); setLoading(false); return; }
        try {
            const token = await auth.currentUser?.getIdToken();
            const res   = await fetch(buildApiUrl(`/stores/owner/${user.uid}`), {
                headers: { Authorization: `Bearer ${token}` },
            });
            if (!res.ok) {
                setError(res.status === 404 ? 'لا يوجد متجر مسجل لهذا الحساب' : 'فشل تحميل بيانات المتجر');
                setLoading(false);
                return;
            }
            const data = await res.json();
            setStore(data);
            if (data.id) { fetchProducts(data.id); fetchPendingOrders(); }
        } catch { setError('حدث خطأ أثناء تحميل البيانات'); }
        finally   { setLoading(false); }
    };

    const fetchProducts = async (storeId) => {
        try {
            const res = await fetch(buildApiUrl(`/products?shop_id=${storeId}&include_inactive=true`));
            if (res.ok) { const d = await res.json(); setProducts(d.products || []); }
        } catch { /* silent */ }
    };

    const fetchPendingOrders = async () => {
        try {
            const token = await auth.currentUser?.getIdToken();
            const res   = await fetch(buildApiUrl('/orders/store'), { headers: { Authorization: `Bearer ${token}` } });
            if (res.ok) {
                const d = await res.json();
                setPendingOrdersCount((d.orders || []).filter(o => o.status === 'pending').length);
            }
        } catch { /* silent */ }
    };

    useEffect(() => { if (user) fetchStoreData(); }, [user]); // eslint-disable-line

    const handleLogout = () => { localStorage.removeItem('waynoh_session'); window.location.href = '/'; };

    const handleQuickAction = (action) => {
        if (action === 'add-item') {
            setActiveTab('showcase');
            setAddModalTrigger(prev => prev + 1);
        }
        if (action === 'hours')    navigate('/store-hours');
        if (action === 'offers')   navigate('/store-offers');
        if (action === 'profile')  setActiveTab('profile');
        if (action === 'security') setPwModalOpen(true);
    };

    // ── Password logic ────────────────────────────────────────────────────
    const calcStrength = (pwd) => {
        if (!pwd) return { score: 0, label: '', color: '#e2e8f0' };
        let s = 0;
        if (pwd.length > 5) s++;
        if (/[a-zA-Z]/.test(pwd) && /[0-9]/.test(pwd)) s++;
        if (/[^a-zA-Z0-9]/.test(pwd)) s++;
        if (pwd.length > 8) s++;
        return { score: s, label: ['','ضعيفة','متوسطة','قوية','ممتازة'][s], color: ['#e2e8f0','#ef4444','#f59e0b','#10b981','#059669'][s] };
    };

    const onPwChange = (e) => {
        const { name, value } = e.target;
        setPwForm(p => ({ ...p, [name]: value }));
        if (name === 'newPassword') setStrength(calcStrength(value));
    };

    const handlePasswordUpdate = async (e) => {
        e.preventDefault();
        if (!auth.currentUser) return;
        if (pwForm.newPassword !== pwForm.confirmPassword) { Swal.fire('تنبيه','كلمة المرور غير متطابقة','warning'); return; }
        if (strength.score < 2) { Swal.fire('تنبيه','كلمة المرور ضعيفة جداً','warning'); return; }
        try {
            Swal.showLoading();
            const cred = EmailAuthProvider.credential(auth.currentUser.email, pwForm.currentPassword);
            await reauthenticateWithCredential(auth.currentUser, cred);
            await updatePassword(auth.currentUser, pwForm.newPassword);
            setPwModalOpen(false);
            setPwForm({ currentPassword: '', newPassword: '', confirmPassword: '' });
            setStrength({ score: 0, label: '', color: '#e2e8f0' });
            Swal.fire('تم بنجاح', 'تم تغيير كلمة المرور!', 'success');
        } catch (err) {
            Swal.fire('خطأ', err.code === 'auth/wrong-password' ? 'كلمة السر الحالية غير صحيحة' : 'فشل تغيير كلمة المرور', 'error');
        }
    };

    // ── States ─────────────────────────────────────────────────────────────
    if (loading) return <div className="ds-loading"><div className="ds-spinner" /><span>جاري تحضير لوحتك...</span></div>;
    if (error)   return <div className="ds-error"><span>⚠️ {error}</span></div>;
    if (!store)  return <div className="ds-error"><span>لا يوجد متجر</span></div>;

    // ── Render ─────────────────────────────────────────────────────────────
    return (
        <div className="ds-root">
            <DashboardSidebar
                activeTab={activeTab}
                setActiveTab={setActiveTab}
                onLogout={handleLogout}
                store={store}
                pendingOrders={pendingOrdersCount}
            />

            <main className="ds-main">
                <div className="ds-content">

                    {activeTab === 'overview' && (
                        <OverviewTab
                            store={store}
                            products={products}
                            pendingOrders={pendingOrdersCount}
                            onQuickAction={handleQuickAction}
                        />
                    )}

                    {activeTab === 'showcase' && (
                        <ShowcaseManager
                            products={products}
                            store={store}
                            onUpdateProducts={() => fetchProducts(store.id)}
                            autoOpenModal={addModalTrigger}
                        />
                    )}

                    {activeTab === 'orders' && <OrdersManager store={store} />}

                    {activeTab === 'profile' && (
                        <StoreProfileEditor store={store} onUpdate={fetchStoreData} />
                    )}

                    {activeTab === 'messages' && (
                        <div className="ds-tab-wrapper fade-in">
                            <div className="ds-page-header">
                                <FaEnvelope className="ds-page-icon" />
                                <div>
                                    <h2>الرسائل</h2>
                                    <p>تواصل مع الزبائن المهتمين بمتجرك</p>
                                </div>
                            </div>
                            <div className="ds-chat-container">
                                <ChatPage />
                            </div>
                        </div>
                    )}

                    {activeTab === 'insights' && (
                        <div className="ds-tab-wrapper fade-in">
                            <div className="ds-page-header">
                                <FaChartLine className="ds-page-icon" />
                                <div>
                                    <h2>الإحصائيات والتحليلات</h2>
                                    <p>تتبع أداء متجرك بالتفصيل</p>
                                </div>
                            </div>

                            <div className="ds-stats-grid">
                                {[
                                    { label: 'إجمالي الزيارات',  value: store.page_visits    || 0, icon: <FaChartLine />, color: '#6366f1' },
                                    { label: 'نقرات التواصل',     value: store.contact_clicks || 0, icon: <FaUsers />,     color: '#10b981' },
                                    { label: 'متوسط التقييم',     value: store.rating ? Number(store.rating).toFixed(1) : '—', icon: <FaStar />, color: '#f59e0b' },
                                    { label: 'عدد المنتجات',      value: products.length,           icon: <FaShapes />,   color: '#8b5cf6' },
                                ].map((s, i) => (
                                    <div key={i} className="ds-stat-card">
                                        <div className="ds-stat-icon" style={{ background: s.color + '18', color: s.color }}>{s.icon}</div>
                                        <div className="ds-stat-body">
                                            <span className="ds-stat-value">{s.value}</span>
                                            <span className="ds-stat-label">{s.label}</span>
                                        </div>
                                    </div>
                                ))}
                            </div>

                            {/* Top products */}
                            <div className="ds-card" style={{ marginTop: '1.5rem' }}>
                                <h3 className="ds-card-title">المنتجات الأكثر مشاهدة</h3>
                                <div className="ds-top-products">
                                    {products.length > 0
                                        ? [...products].sort((a,b) => (b.views||0)-(a.views||0)).slice(0,5).map((p, idx) => (
                                            <div key={p.id} className="ds-top-product-row">
                                                <span className="ds-rank">#{idx+1}</span>
                                                <img src={p.image_url || (p.images?.[0]) || 'https://placehold.co/40x40/f1f5f9/94a3b8?text=P'} alt={p.name_ar} className="ds-prod-thumb" />
                                                <span className="ds-prod-name">{p.name_ar}</span>
                                                <span className="ds-prod-views"><FaEye style={{fontSize:'12px'}}/> {p.views || 0}</span>
                                            </div>
                                        ))
                                        : <p className="ds-empty-msg">لا توجد منتجات لعرضها.</p>
                                    }
                                </div>
                            </div>

                            <div className="ds-tip-card">
                                <span className="ds-tip-icon">💡</span>
                                <p>المتاجر التي تُحدِّث صور منتجاتها أسبوعياً تحصل على نسبة نقرات تواصل أعلى بـ 40%. جرّب تحديث المعرض اليوم!</p>
                            </div>
                        </div>
                    )}

                    {activeTab === 'settings' && (
                        <div className="ds-tab-wrapper fade-in">
                            <div className="ds-page-header">
                                <FaLock className="ds-page-icon" />
                                <div>
                                    <h2>الإعدادات والأمان</h2>
                                    <p>إدارة حساب متجرك وكلمة المرور</p>
                                </div>
                            </div>

                            <div className="ds-card">
                                <div className="ds-settings-row">
                                    <div>
                                        <h4 className="ds-settings-title">البريد الإلكتروني</h4>
                                        <p className="ds-settings-val">{user?.email}</p>
                                    </div>
                                </div>
                                <div className="ds-divider-h" />
                                <div className="ds-settings-row">
                                    <div>
                                        <h4 className="ds-settings-title">كلمة المرور</h4>
                                        <p className="ds-settings-hint">تغيير كلمة مرور حسابك</p>
                                    </div>
                                    <button className="ds-btn-primary" onClick={() => setPwModalOpen(true)}>
                                        <FaLock /> تغيير كلمة المرور
                                    </button>
                                </div>
                            </div>
                        </div>
                    )}
                </div>
            </main>

            {/* ── Password Modal ─────────────────────────────── */}
            {pwModalOpen && (
                <div className="ds-modal-overlay" onClick={() => setPwModalOpen(false)}>
                    <div className="ds-modal" onClick={e => e.stopPropagation()}>
                        <div className="ds-modal-header">
                            <h3><FaLock /> تغيير كلمة المرور</h3>
                            <button className="ds-modal-close" onClick={() => setPwModalOpen(false)}><FaTimes /></button>
                        </div>
                        <form className="ds-modal-body" onSubmit={handlePasswordUpdate}>
                            {[
                                { name: 'currentPassword', label: 'كلمة السر الحالية', key: 'current' },
                                { name: 'newPassword',     label: 'كلمة السر الجديدة',  key: 'new' },
                                { name: 'confirmPassword', label: 'تأكيد كلمة السر',    key: 'confirm' },
                            ].map(({ name, label, key }) => (
                                <div key={name} className="ds-form-group">
                                    <label>{label}</label>
                                    <div className="ds-pw-field">
                                        <input
                                            type={visibility[key] ? 'text' : 'password'}
                                            name={name}
                                            value={pwForm[name]}
                                            onChange={onPwChange}
                                            placeholder="••••••••"
                                            required
                                        />
                                        <button
                                            type="button"
                                            className="ds-pw-toggle"
                                            onClick={() => setVisibility(v => ({...v, [key]: !v[key]}))}
                                            aria-label={visibility[key] ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور'}
                                        >
                                            {visibility[key] ? <FaEyeSlash /> : <FaEye />}
                                        </button>
                                    </div>
                                    {name === 'newPassword' && pwForm.newPassword && (
                                        <div className="ds-strength">
                                            <div className="ds-strength-bar">
                                                <div style={{ width: `${(strength.score/4)*100}%`, background: strength.color }} />
                                            </div>
                                            <span style={{ color: strength.color }}>{strength.label}</span>
                                        </div>
                                    )}
                                </div>
                            ))}
                            <div className="ds-modal-actions">
                                <button type="button" className="ds-btn-ghost" onClick={() => setPwModalOpen(false)}>إلغاء</button>
                                <button type="submit"  className="ds-btn-primary" disabled={strength.score < 2 && pwForm.newPassword}>حفظ</button>
                            </div>
                        </form>
                    </div>
                </div>
            )}
        </div>
    );
}
