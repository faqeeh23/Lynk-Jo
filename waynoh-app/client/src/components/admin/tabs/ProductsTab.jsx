import React, { useEffect, useState } from 'react';
import { FaEye, FaTrash, FaSpinner, FaExternalLinkAlt } from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import DataTable from '../shared/DataTable';
import Swal from 'sweetalert2';

export default function ProductsTab() {
    const { products, fetchProducts, fetchWithAuth, API_BASE, tabLoading, errors, setProducts: _setProducts } = useAdmin();
    const [localProducts, setLocalProducts] = useState(products);
    const [searchTerm, setSearchTerm] = useState('');

    useEffect(() => { fetchProducts(); }, [fetchProducts]);
    useEffect(() => { setLocalProducts(products); }, [products]);

    const filtered = localProducts.filter(p => {
        const name = (p.name_ar || p.name || '').toLowerCase();
        const store = (p.store_name || p.shop_id || '').toLowerCase();
        const q = searchTerm.toLowerCase();
        return name.includes(q) || store.includes(q);
    });

    const handleDelete = async (product) => {
        const result = await Swal.fire({
            title: 'حذف المنتج',
            html: `هل تريد حذف <strong>${product.name_ar || product.name || 'هذا المنتج'}</strong>؟<br/>هذا الإجراء لا يمكن التراجع عنه.`,
            icon: 'warning',
            showCancelButton: true,
            confirmButtonText: 'حذف',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#ef4444',
        });
        if (!result.isConfirmed) return;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/products/${product.id}`, { method: 'DELETE' });
            if (res?.ok) {
                setLocalProducts(prev => prev.filter(p => p.id !== product.id));
                Swal.fire('تم', 'تم حذف المنتج', 'success');
            } else {
                Swal.fire('خطأ', `تعذر حذف المنتج (${res?.status})`, 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال', 'error');
        }
    };

    const handleView = (product) => {
        const storeSlug = product.shop_id || product.store_id || product.store_slug;
        if (storeSlug && product.id) {
            window.open(`/store/${storeSlug}/product/${product.id}`, '_blank', 'noopener');
        } else {
            Swal.fire('تنبيه', 'تعذر فتح صفحة المنتج — بيانات غير مكتملة', 'info');
        }
    };

    const columns = [
        {
            header: 'الصورة',
            render: (p) => (
                <img
                    src={p.image_url || p.images?.[0] || 'https://placehold.co/44x44/e2e8f0/94a3b8?text=?'}
                    alt="prod"
                    style={{ width: 44, height: 44, borderRadius: 8, objectFit: 'cover' }}
                />
            )
        },
        {
            header: 'اسم المنتج',
            render: (p) => <span>{p.name_ar || p.name || '—'}</span>
        },
        {
            header: 'المتجر',
            render: (p) => <span>{p.store_name || p.shop_id || '—'}</span>
        },
        {
            header: 'السعر',
            render: (p) => <span className="price-badge">{p.price != null ? `${p.price} JOD` : '—'}</span>
        },
        {
            header: 'الحالة',
            render: (p) => (
                <span className={`status-badge ${p.is_active !== false ? 'badge-active' : 'badge-hidden'}`}>
                    {p.is_active !== false ? 'ظاهر' : 'مخفي'}
                </span>
            )
        },
        {
            header: 'إجراءات',
            render: (p) => (
                <div className="action-bar">
                    <button className="btn-icon btn-edit" title="عرض المنتج" onClick={() => handleView(p)}>
                        <FaExternalLinkAlt />
                    </button>
                    <button className="btn-icon btn-delete" title="حذف" onClick={() => handleDelete(p)}>
                        <FaTrash />
                    </button>
                </div>
            )
        }
    ];

    if (tabLoading?.products) {
        return (
            <div className="tab-loading-state">
                <FaSpinner className="spin-icon" /> جاري تحميل المنتجات...
            </div>
        );
    }

    if (errors?.products) {
        return (
            <div className="tab-error-state">
                ⚠️ تعذر تحميل المنتجات: {errors.products}
                <button className="retry-btn" onClick={fetchProducts}>إعادة المحاولة</button>
            </div>
        );
    }

    return (
        <div className="products-tab">
            <DataTable
                title="إدارة المنتجات"
                subtitle={`عرض وتعديل كافة المنتجات (${filtered.length} منتج)`}
                columns={columns}
                data={filtered}
                onSearch={setSearchTerm}
            />
        </div>
    );
}
