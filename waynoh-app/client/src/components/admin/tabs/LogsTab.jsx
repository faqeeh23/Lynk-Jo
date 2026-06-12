import React, { useEffect } from 'react';
import { FaHistory, FaSpinner } from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import DataTable from '../shared/DataTable';

const LOG_TYPE_LABELS = {
    create: { label: 'إنشاء', cls: 'log-create' },
    update: { label: 'تعديل', cls: 'log-update' },
    delete: { label: 'حذف',  cls: 'log-delete' },
    login:  { label: 'دخول', cls: 'log-login'  },
    error:  { label: 'خطأ',  cls: 'log-error'  },
};

export default function LogsTab() {
    const { logs, fetchLogs, tabLoading, errors } = useAdmin();

    useEffect(() => { fetchLogs(); }, [fetchLogs]);

    // Backend returns: admin_name, action, target_id, target_type, timestamp
    const columns = [
        {
            header: 'النوع',
            render: (l) => {
                const action = l.action || '';
                const type = Object.keys(LOG_TYPE_LABELS).find(k => action.toLowerCase().includes(k)) || 'update';
                const meta = LOG_TYPE_LABELS[type] || { label: action, cls: '' };
                return <span className={`log-badge ${meta.cls}`}>{meta.label}</span>;
            }
        },
        {
            header: 'الحدث / الإجراء',
            render: (l) => <span>{l.action || l.message || '—'}</span>
        },
        {
            header: 'العنصر المستهدف',
            render: (l) => (
                <span className="log-target">
                    {l.target_type ? `${l.target_type}: ` : ''}
                    {l.target_id || '—'}
                </span>
            )
        },
        {
            header: 'المشرف',
            render: (l) => <span>{l.admin_name || l.user || l.admin_id || '—'}</span>
        },
        {
            header: 'التاريخ',
            render: (l) => {
                const raw = l.timestamp || l.created_at;
                if (!raw) return '—';
                try { return new Date(raw).toLocaleString('ar-JO'); }
                catch { return raw; }
            }
        }
    ];

    if (tabLoading?.logs) {
        return (
            <div className="tab-loading-state">
                <FaSpinner className="spin-icon" /> جاري تحميل السجلات...
            </div>
        );
    }

    if (errors?.logs) {
        return (
            <div className="tab-error-state">
                ⚠️ تعذر تحميل السجلات: {errors.logs}
                <button className="retry-btn" onClick={fetchLogs}>إعادة المحاولة</button>
            </div>
        );
    }

    return (
        <div className="logs-tab">
            <DataTable
                title="سجلات النظام"
                subtitle="مراقبة العمليات والأحداث المسجلة مؤخراً"
                columns={columns}
                data={logs}
                actions={
                    <button className="q-btn" onClick={() => window.print()}>
                        <FaHistory /> طباعة التقرير
                    </button>
                }
            />
        </div>
    );
}
