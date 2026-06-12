import React from 'react';
import { FaChartLine, FaArrowUp, FaArrowDown } from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import DataTable from '../shared/DataTable';

const safeConversionRate = (orders, views) => {
    if (!views || views <= 0) return '—';
    return `${((orders / views) * 100).toFixed(1)}%`;
};

export default function ResultsTab() {
    const { stores } = useAdmin();

    const columns = [
        {
            header: 'المتجر',
            render: (s) => <strong>{s.name || '—'}</strong>
        },
        {
            header: 'الزيارات',
            render: (s) => <span>{s.views != null ? s.views.toLocaleString('ar-JO') : '—'}</span>
        },
        {
            header: 'الطلبات',
            render: (s) => <span>{s.orders != null ? s.orders.toLocaleString('ar-JO') : '—'}</span>
        },
        {
            header: 'معدل التحويل',
            render: (s) => {
                const rate = safeConversionRate(s.orders, s.views);
                const numOrders = s.orders || 0;
                return (
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span>{rate}</span>
                        {rate !== '—' && (
                            numOrders > 10
                                ? <FaArrowUp color="#22c55e" title="أداء جيد" />
                                : <FaArrowDown color="#ef4444" title="أداء منخفض" />
                        )}
                    </div>
                );
            }
        }
    ];

    return (
        <div className="results-tab">
            <DataTable
                title="أداء المتاجر"
                subtitle="تحليل معدلات الوصول والتفاعل لكل متجر"
                columns={columns}
                data={stores}
            />
        </div>
    );
}
