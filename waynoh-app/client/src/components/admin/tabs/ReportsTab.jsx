import React, { useEffect } from 'react';
import { FaTrash, FaCheckCircle, FaSpinner } from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import DataTable from '../shared/DataTable';
import Swal from 'sweetalert2';

export default function ReportsTab() {
    const { reports, fetchReports, fetchWithAuth, API_BASE, tabLoading, errors, setReports } = useAdmin();

    useEffect(() => { fetchReports(); }, [fetchReports]);

    const handleMarkResolved = async (report) => {
        const result = await Swal.fire({
            title: 'تمت المعالجة؟',
            text: `هل تريد وضع علامة "تمت المعالجة" على هذا البلاغ؟`,
            icon: 'question',
            showCancelButton: true,
            confirmButtonText: 'نعم',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#22c55e',
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/reports/${report.id}`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ status: 'resolved' }),
            });
            if (res?.ok) {
                Swal.fire('تم', 'تم تحديث حالة البلاغ', 'success');
                fetchReports();
            } else {
                Swal.fire('خطأ', `تعذر التحديث (${res?.status})`, 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال', 'error');
        }
    };

    const handleDelete = async (report) => {
        const result = await Swal.fire({
            title: 'حذف البلاغ',
            text: 'هذا الإجراء لا يمكن التراجع عنه. هل أنت متأكد؟',
            icon: 'warning',
            showCancelButton: true,
            confirmButtonText: 'حذف',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#ef4444',
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/reports/${report.id}`, { method: 'DELETE' });
            if (res?.ok) {
                setReports(prev => prev.filter(r => r.id !== report.id));
                Swal.fire('تم', 'تم حذف البلاغ', 'success');
            } else {
                Swal.fire('خطأ', `تعذر الحذف (${res?.status})`, 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال', 'error');
        }
    };

    const columns = [
        { header: 'المتجر المستهدف', key: 'store_name', render: (r) => <strong>{r.store_name || r.target_name || '—'}</strong> },
        { header: 'النوع', key: 'report_type' },
        { header: 'الوصف', key: 'description', style: { maxWidth: '300px' } },
        { header: 'بواسطة', key: 'user_phone', render: (r) => r.user_phone || r.reporter_id || '—' },
        { header: 'التاريخ', key: 'created_at', render: (r) => r.created_at ? new Date(r.created_at).toLocaleDateString('ar-JO') : '—' },
        {
            header: 'الحالة',
            render: (r) => (
                <span className={`status-badge ${r.status === 'resolved' ? 'badge-resolved' : 'badge-pending'}`}>
                    {r.status === 'resolved' ? 'تمت المعالجة' : 'قيد الانتظار'}
                </span>
            )
        },
        {
            header: 'إجراءات',
            render: (r) => (
                <div className="action-bar">
                    {r.status !== 'resolved' && (
                        <button className="btn-icon btn-edit" title="تمت المعالجة" onClick={() => handleMarkResolved(r)}>
                            <FaCheckCircle />
                        </button>
                    )}
                    <button className="btn-icon btn-delete" title="حذف البلاغ" onClick={() => handleDelete(r)}>
                        <FaTrash />
                    </button>
                </div>
            )
        }
    ];

    if (tabLoading?.reports) {
        return (
            <div className="tab-loading-state">
                <FaSpinner className="spin-icon" /> جاري تحميل البلاغات...
            </div>
        );
    }

    if (errors?.reports) {
        return (
            <div className="tab-error-state">
                ⚠️ تعذر تحميل البلاغات: {errors.reports}
                <button className="retry-btn" onClick={fetchReports}>إعادة المحاولة</button>
            </div>
        );
    }

    return (
        <div className="reports-tab">
            <DataTable
                title="بلاغات المستخدمين"
                subtitle="إدارة الشكاوى والملاحظات الواردة من المستخدمين"
                columns={columns}
                data={reports}
            />
        </div>
    );
}
