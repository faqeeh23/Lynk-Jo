import React from 'react';
import {
    FaEye, FaMousePointer, FaBoxOpen, FaUsers,
    FaPlus, FaClock, FaTag, FaEdit,
    FaCheckCircle, FaExclamationCircle, FaClipboardList
} from 'react-icons/fa';

export default function OverviewTab({ store, products, pendingOrders = 0, onQuickAction }) {
    const pageVisits    = store.page_visits    || 0;
    const contactClicks = store.contact_clicks || 0;
    const followers     = store.followerCount  || 0;

    const stats = [
        { label: 'زيارات الصفحة',  value: pageVisits,    icon: FaEye,          color: '#6366f1', bg: '#eef2ff' },
        { label: 'نقرات التواصل',   value: contactClicks, icon: FaMousePointer, color: '#10b981', bg: '#ecfdf5' },
        { label: 'عناصر المعرض',    value: products.length, icon: FaBoxOpen,    color: '#f59e0b', bg: '#fffbeb' },
        { label: 'عدد المتابعين',   value: followers,     icon: FaUsers,        color: '#8b5cf6', bg: '#f5f3ff' },
    ];

    const calcCompleteness = () => {
        let s = 0;
        if (store.logoUrl)                           s += 20;
        if (store.bannerUrl)                         s += 15;
        if (store.governorate || store.location)     s += 15;
        if (store.description)                       s += 15;
        if (store.whatsapp_phone || store.phone)     s += 15;
        if (products.length > 0)                     s += 20;
        return Math.min(s, 100);
    };

    const completeness = calcCompleteness();

    const missing = [
        !store.logoUrl              && { label: 'أضف شعار المتجر',      action: 'profile' },
        !store.bannerUrl            && { label: 'أضف صورة الغلاف',     action: 'profile' },
        !store.description          && { label: 'أكتب وصف المتجر',     action: 'profile' },
        !store.whatsapp_phone       && { label: 'أضف رقم واتساب',      action: 'profile' },
        products.length === 0       && { label: 'أضف أول منتج',        action: 'add-item' },
    ].filter(Boolean);

    const quickActions = [
        { icon: FaPlus,         label: 'إضافة منتج',    action: 'add-item',  color: '#6366f1' },
        { icon: FaClock,        label: 'أوقات الدوام',  action: 'hours',     color: '#10b981' },
        { icon: FaTag,          label: 'إنشاء عرض',     action: 'offers',    color: '#f59e0b' },
        { icon: FaEdit,         label: 'تعديل الملف',   action: 'profile',   color: '#8b5cf6' },
    ];

    const today = new Date().toLocaleDateString('ar-JO', {
        weekday: 'long', year: 'numeric', month: 'long', day: 'numeric',
    });

    return (
        <div className="ov-root fade-in">

            {/* ── Welcome ──────────────────────────────── */}
            <div className="ov-welcome">
                <div className="ov-welcome-text">
                    <h2>مرحباً، {store.name_ar || store.name} 👋</h2>
                    <p>{today}</p>
                </div>
                {pendingOrders > 0 && (
                    <button className="ov-orders-alert" onClick={() => onQuickAction('orders')}>
                        <FaClipboardList />
                        <span>لديك <strong>{pendingOrders}</strong> طلب جديد</span>
                    </button>
                )}
            </div>

            {/* ── Stats ────────────────────────────────── */}
            <div className="ov-stats">
                {stats.map((s, i) => (
                    <div key={i} className="ov-stat">
                        <div className="ov-stat-icon" style={{ background: s.bg, color: s.color }}>
                            <s.icon />
                        </div>
                        <div className="ov-stat-body">
                            <span className="ov-stat-value">{s.value}</span>
                            <span className="ov-stat-label">{s.label}</span>
                        </div>
                    </div>
                ))}
            </div>

            {/* ── Quick Actions ─────────────────────────── */}
            <div className="ov-section">
                <h3 className="ov-section-title">إجراءات سريعة</h3>
                <div className="ov-actions">
                    {quickActions.map((a, i) => (
                        <button key={i} className="ov-action" onClick={() => onQuickAction(a.action)}>
                            <div className="ov-action-icon" style={{ background: a.color + '18', color: a.color }}>
                                <a.icon />
                            </div>
                            <span>{a.label}</span>
                        </button>
                    ))}
                </div>
            </div>

            {/* ── Profile Completeness ───────────────────── */}
            <div className="ov-section">
                <div className="ov-completeness-header">
                    <h3 className="ov-section-title" style={{margin:0}}>اكتمال الملف الشخصي</h3>
                    <span className="ov-pct" style={{ color: completeness === 100 ? '#10b981' : '#6366f1' }}>
                        {completeness}%
                    </span>
                </div>
                <div className="ov-progress-track">
                    <div
                        className="ov-progress-fill"
                        style={{
                            width: `${completeness}%`,
                            background: completeness === 100 ? '#10b981' : 'linear-gradient(90deg,#6366f1,#8b5cf6)',
                        }}
                    />
                </div>

                {completeness === 100 ? (
                    <p className="ov-complete-msg">
                        <FaCheckCircle style={{color:'#10b981'}} /> ملفك مكتمل 100%! متجرك يظهر بأفضل صورة.
                    </p>
                ) : (
                    <div className="ov-missing">
                        {missing.slice(0, 3).map((m, i) => (
                            <button key={i} className="ov-missing-item" onClick={() => onQuickAction(m.action)}>
                                <FaExclamationCircle style={{color:'#f59e0b'}} />
                                <span>{m.label}</span>
                            </button>
                        ))}
                    </div>
                )}
            </div>
        </div>
    );
}
