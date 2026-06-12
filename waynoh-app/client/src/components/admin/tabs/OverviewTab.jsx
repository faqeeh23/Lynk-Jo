import React from 'react';
import {
    FaFlag, FaCheck, FaUsers, FaBox, FaHistory,
    FaRobot, FaBroom, FaDownload, FaToggleOn, FaStore
} from 'react-icons/fa';
import {
    BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip,
    ResponsiveContainer, PieChart, Pie, Cell, Legend
} from 'recharts';
import Swal from 'sweetalert2';
import { useAdmin } from '../../../context/AdminContext';
import StatCard from '../shared/StatCard';
import './OverviewTab.css';

const COLORS = ['#202644', '#FF8042', '#00C49F', '#FFBB28', '#0088FE', '#8884d8'];

const EMPTY_CHART_PLACEHOLDER = [
    { name: 'يناير', value: 0 },
    { name: 'فبراير', value: 0 },
    { name: 'مارس', value: 0 },
];

export default function OverviewTab() {
    const {
        stats, notifications = [],
        loading, maintenanceMode, setMaintenanceMode,
        fetchWithAuth, API_BASE
    } = useAdmin();

    // These are not yet fetched from the server; default to empty arrays
    const chartData = [];
    const categoryDistribution = [];

    if (loading) return <div className="loading-shimmer">جاري تحميل البيانات...</div>;

    const handleAiIndex = async () => {
        const result = await Swal.fire({
            title: 'تحديث فهرس الذكاء الاصطناعي',
            text: 'هل تريد إعادة بناء فهرس البحث الآن؟ قد تستغرق العملية دقيقة.',
            icon: 'question',
            showCancelButton: true,
            confirmButtonText: 'تحديث',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#202644',
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/reindex`, { method: 'POST' });
            if (res?.ok) {
                Swal.fire('نجاح', 'تم بدء عملية إعادة الفهرسة', 'success');
            } else {
                Swal.fire('خطأ', 'تعذر تشغيل الفهرسة', 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال بالسيرفر', 'error');
        }
    };

    const handleClearCache = async () => {
        const result = await Swal.fire({
            title: 'مسح الكاش',
            text: 'هل تريد مسح كاش السيرفر؟',
            icon: 'warning',
            showCancelButton: true,
            confirmButtonText: 'مسح',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#ef4444',
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/clear-cache`, { method: 'POST' });
            if (res?.ok) {
                Swal.fire('نجاح', 'تم مسح الكاش بنجاح', 'success');
            } else {
                Swal.fire('خطأ', 'تعذر مسح الكاش', 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال بالسيرفر', 'error');
        }
    };

    const handleExport = async () => {
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/export`);
            if (res?.ok) {
                const blob = await res.blob();
                const url = URL.createObjectURL(blob);
                const a = document.createElement('a');
                a.href = url;
                a.download = `waynoh-export-${new Date().toISOString().slice(0, 10)}.csv`;
                a.click();
                URL.revokeObjectURL(url);
            } else {
                Swal.fire('خطأ', 'تعذر تصدير البيانات', 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال بالسيرفر', 'error');
        }
    };

    const handleToggleMaintenance = async () => {
        const newMode = !maintenanceMode;
        const result = await Swal.fire({
            title: newMode ? 'تفعيل وضع الصيانة' : 'إلغاء وضع الصيانة',
            text: newMode
                ? 'سيتم إيقاف الموقع مؤقتاً للزوار. هل تريد المتابعة؟'
                : 'سيعود الموقع للعمل الطبيعي.',
            icon: 'warning',
            showCancelButton: true,
            confirmButtonText: newMode ? 'تفعيل' : 'إلغاء الصيانة',
            cancelButtonText: 'تراجع',
            confirmButtonColor: newMode ? '#ef4444' : '#22c55e',
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/maintenance`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ enabled: newMode }),
            });
            if (res?.ok) {
                setMaintenanceMode(newMode);
                Swal.fire('تم', newMode ? 'تم تفعيل وضع الصيانة' : 'تم إلغاء وضع الصيانة', 'success');
            } else {
                Swal.fire('خطأ', 'تعذر تغيير وضع الصيانة', 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال بالسيرفر', 'error');
        }
    };

    const pieData = categoryDistribution.length > 0 ? categoryDistribution : [];
    const barData = chartData.length > 0 ? chartData : EMPTY_CHART_PLACEHOLDER;

    return (
        <div className="overview-tab-container">
            {/* ── Stats Cards ── */}
            <div className="stats-cards-grid">
                <StatCard
                    title="إجمالي المتاجر"
                    value={stats.total_stores}
                    icon={FaStore}
                    colorClass="blue"
                />
                <StatCard
                    title="إجمالي المنتجات"
                    value={stats.total_products}
                    icon={FaBox}
                    colorClass="green"
                />
                <StatCard
                    title="إجمالي المستخدمين"
                    value={stats.total_users}
                    icon={FaUsers}
                    colorClass="amber"
                />
                <StatCard
                    title="البلاغات النشطة"
                    value={stats.reports}
                    icon={FaFlag}
                    colorClass="orange"
                />
            </div>

            {/* ── Charts ── */}
            <div className="charts-main-grid">
                <div className="chart-card glass">
                    <h3>توزيع المنتجات حسب القسم</h3>
                    <div className="chart-wrapper">
                        {pieData.length === 0 ? (
                            <div className="chart-empty">لا توجد بيانات بعد</div>
                        ) : (
                            <ResponsiveContainer width="100%" height="100%" minWidth={0}>
                                <PieChart>
                                    <Pie
                                        data={pieData}
                                        cx="50%" cy="50%"
                                        innerRadius={60} outerRadius={80}
                                        paddingAngle={5}
                                        dataKey="value"
                                        label={({ name, percent }) => `${name} ${(percent * 100).toFixed(0)}%`}
                                    >
                                        {pieData.map((_, index) => (
                                            <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                                        ))}
                                    </Pie>
                                    <Tooltip />
                                    <Legend />
                                </PieChart>
                            </ResponsiveContainer>
                        )}
                    </div>
                </div>

                <div className="chart-card glass">
                    <h3>النشاط عبر الزمن</h3>
                    <div className="chart-wrapper">
                        <ResponsiveContainer width="100%" height="100%" minWidth={0}>
                            <BarChart data={barData}>
                                <CartesianGrid strokeDasharray="3 3" vertical={false} />
                                <XAxis dataKey="name" />
                                <YAxis allowDecimals={false} />
                                <Tooltip />
                                <Bar dataKey="value" fill="#202644" radius={[4, 4, 0, 0]} />
                            </BarChart>
                        </ResponsiveContainer>
                    </div>
                </div>
            </div>

            {/* ── Bottom Sections ── */}
            <div className="bottom-sections-grid">
                <div className="activity-card glass">
                    <div className="card-header">
                        <FaHistory /> <h3>النشاطات الأخيرة</h3>
                    </div>
                    {notifications.length === 0 ? (
                        <p className="activity-empty">لا توجد نشاطات حديثة</p>
                    ) : (
                        <ul className="activity-list">
                            {notifications.slice(0, 10).map((item, idx) => (
                                <li key={idx}>
                                    <div className="msg">{item.message || item.action || item.description}</div>
                                    <div className="time">{item.time || item.timestamp}</div>
                                </li>
                            ))}
                        </ul>
                    )}
                </div>

                <div className="quick-actions-card glass">
                    <h3>إجراءات سريعة</h3>
                    <div className="actions-grid">
                        <button className="q-btn ai" onClick={handleAiIndex}>
                            <FaRobot /> تحديث الذكاء الاصطناعي
                        </button>
                        <button className="q-btn" onClick={handleClearCache}>
                            <FaBroom /> مسح الكاش
                        </button>
                        <button className="q-btn" onClick={handleExport}>
                            <FaDownload /> تصدير البيانات
                        </button>
                        <button className={`q-btn ${maintenanceMode ? 'active-maintenance' : 'red'}`} onClick={handleToggleMaintenance}>
                            <FaToggleOn /> {maintenanceMode ? 'إلغاء الصيانة' : 'وضع الصيانة'}
                        </button>
                    </div>
                </div>
            </div>
        </div>
    );
}
