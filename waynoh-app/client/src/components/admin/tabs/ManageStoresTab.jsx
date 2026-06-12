import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { FaEdit, FaTrash, FaCheckCircle, FaTimesCircle, FaToggleOn, FaToggleOff, FaStore, FaSpinner } from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import DataTable from '../shared/DataTable';
import Swal from 'sweetalert2';
import './ManageStoresTab.css';

export default function ManageStoresTab() {
    const { stores, fetchStores, fetchWithAuth, API_BASE, tabLoading, errors, setStores } = useAdmin();
    const [searchTerm, setSearchTerm] = useState('');
    const navigate = useNavigate();

    const filteredStores = stores.filter(store =>
        (store.name && store.name.toLowerCase().includes(searchTerm.toLowerCase())) ||
        (store.location && store.location.toLowerCase().includes(searchTerm.toLowerCase())) ||
        (store.category && store.category.toLowerCase().includes(searchTerm.toLowerCase()))
    );

    const handleToggleActive = async (store) => {
        const newActive = store.is_active === false ? true : false;
        const label = newActive ? 'إظهار المتجر' : 'إخفاء المتجر';
        const result = await Swal.fire({
            title: label,
            text: newActive
                ? `هل تريد إظهار متجر "${store.name}" للزوار؟`
                : `هل تريد إخفاء متجر "${store.name}" مؤقتاً؟`,
            icon: 'question',
            showCancelButton: true,
            confirmButtonText: label,
            cancelButtonText: 'إلغاء',
            confirmButtonColor: newActive ? '#22c55e' : '#f59e0b',
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/stores/${store.id}`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ is_active: newActive }),
            });
            if (res?.ok) {
                setStores(prev => prev.map(s => s.id === store.id ? { ...s, is_active: newActive } : s));
                Swal.fire('تم', `تم ${label} بنجاح`, 'success');
            } else {
                Swal.fire('خطأ', `تعذرت العملية (${res?.status})`, 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال', 'error');
        }
    };

    const handleDelete = async (store) => {
        const result = await Swal.fire({
            title: 'حذف المتجر',
            html: `هل تريد حذف متجر <strong>${store.name}</strong> نهائياً؟<br/><small>سيتم حذف جميع منتجاته ومعلوماته.</small>`,
            icon: 'warning',
            showCancelButton: true,
            confirmButtonText: 'حذف نهائياً',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#ef4444',
            input: 'text',
            inputPlaceholder: `اكتب اسم المتجر للتأكيد: ${store.name}`,
            preConfirm: (inputVal) => {
                if (inputVal !== store.name) {
                    Swal.showValidationMessage('اسم المتجر غير مطابق');
                }
            },
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/stores/${store.id}`, { method: 'DELETE' });
            if (res?.ok) {
                setStores(prev => prev.filter(s => s.id !== store.id));
                Swal.fire('تم', 'تم حذف المتجر', 'success');
            } else {
                Swal.fire('خطأ', `تعذر الحذف (${res?.status})`, 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال', 'error');
        }
    };

    const columns = [
        {
            header: 'الشعار',
            render: (store) => (
                <img
                    src={store.logoUrl || store.image_url || 'https://placehold.co/44x44/202644/ffffff?text=S'}
                    alt="logo"
                    className="store-mini-logo"
                />
            )
        },
        {
            header: 'اسم المتجر',
            key: 'name',
            render: (store) => (
                <a
                    href={`/store/${store.id}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="store-name-link"
                >
                    {store.name}
                </a>
            )
        },
        { header: 'القسم', render: (s) => s.category || s.category_id || '—' },
        {
            header: 'الباقة',
            render: (store) => (
                <span className={`badge badge-${store.package || 'standard'}`}>
                    {store.package === 'premium' ? 'مميزة' : store.package === 'pro' ? 'احترافية' : 'عادية'}
                </span>
            )
        },
        { header: 'الموقع', render: (s) => s.location || s.city || '—' },
        {
            header: 'التوثيق',
            render: (store) => (
                <div className={`status-chip ${store.isVerified ? 'status-verified' : 'status-unverified'}`}>
                    {store.isVerified ? <FaCheckCircle /> : <FaTimesCircle />}
                    <span>{store.isVerified ? 'موثق' : 'غير موثق'}</span>
                </div>
            )
        },
        {
            header: 'الحالة',
            render: (store) => (
                <button
                    className={`status-chip status-btn ${store.is_active !== false ? 'status-active' : 'status-hidden'}`}
                    title={store.is_active !== false ? 'اضغط لإخفاء المتجر' : 'اضغط لإظهار المتجر'}
                    onClick={() => handleToggleActive(store)}
                >
                    {store.is_active !== false ? <FaToggleOn /> : <FaToggleOff />}
                    <span>{store.is_active !== false ? 'ظاهر' : 'مخفي'}</span>
                </button>
            )
        },
        {
            header: 'إجراءات',
            render: (store) => (
                <div className="action-bar">
                    <button
                        className="btn-icon btn-edit"
                        title="تعديل المتجر"
                        onClick={() => navigate(`/adminpage?tab=add-store&editId=${store.id}`)}
                    >
                        <FaEdit />
                    </button>
                    <button className="btn-icon btn-delete" title="حذف نهائي" onClick={() => handleDelete(store)}>
                        <FaTrash />
                    </button>
                </div>
            )
        }
    ];

    if (tabLoading?.stores) {
        return (
            <div className="tab-loading-state">
                <FaSpinner className="spin-icon" /> جاري تحميل المتاجر...
            </div>
        );
    }

    if (errors?.stores) {
        return (
            <div className="tab-error-state">
                ⚠️ تعذر تحميل المتاجر: {errors.stores}
                <button className="retry-btn" onClick={fetchStores}>إعادة المحاولة</button>
            </div>
        );
    }

    return (
        <div className="manage-stores-tab">
            <DataTable
                title="إدارة المتاجر"
                subtitle={`${filteredStores.length} من أصل ${stores.length} متجر مسجل`}
                columns={columns}
                data={filteredStores}
                onSearch={setSearchTerm}
                actions={
                    <button className="add-store-quick-btn" onClick={() => navigate('/adminpage?tab=add-store')}>
                        <FaStore /> إضافة متجر
                    </button>
                }
            />
        </div>
    );
}
