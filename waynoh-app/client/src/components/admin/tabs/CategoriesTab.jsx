import React, { useState, useEffect, useCallback } from 'react';
import { FaPlus, FaEdit, FaTrash, FaToggleOn, FaToggleOff, FaSave, FaTimes, FaTag } from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import Swal from 'sweetalert2';
import './CategoriesTab.css';

export default function CategoriesTab() {
    const { fetchWithAuth, API_BASE } = useAdmin();
    const [categories, setCategories] = useState([]);
    const [loading, setLoading] = useState(true);
    const [saving, setSaving] = useState(false);
    const [editingId, setEditingId] = useState(null);
    const [editValue, setEditValue] = useState('');
    const [editOrder, setEditOrder] = useState(0);
    const [showAddForm, setShowAddForm] = useState(false);
    const [newName, setNewName] = useState('');
    const [newOrder, setNewOrder] = useState(0);

    const fetchCategories = useCallback(async () => {
        setLoading(true);
        const res = await fetchWithAuth(`${API_BASE}/admin/store-categories`);
        if (res?.ok) {
            const data = await res.json();
            setCategories(data);
        }
        setLoading(false);
    }, [fetchWithAuth, API_BASE]);

    useEffect(() => { fetchCategories(); }, [fetchCategories]);

    const invalidatePublicCache = () => {
        // Bust the public cache by calling the endpoint (backend will refresh on next request)
    };

    const handleAdd = async () => {
        if (!newName.trim()) return Swal.fire('تنبيه', 'يرجى إدخال اسم القسم', 'warning');
        setSaving(true);
        const res = await fetchWithAuth(`${API_BASE}/admin/store-categories`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name_ar: newName.trim(), order: newOrder, is_active: true }),
        });
        if (res?.ok) {
            Swal.fire({ icon: 'success', title: 'تم الإضافة', timer: 1500, showConfirmButton: false });
            setNewName('');
            setNewOrder(0);
            setShowAddForm(false);
            fetchCategories();
        } else {
            Swal.fire('خطأ', 'فشل إضافة القسم', 'error');
        }
        setSaving(false);
    };

    const handleSaveEdit = async (id) => {
        if (!editValue.trim()) return;
        setSaving(true);
        const res = await fetchWithAuth(`${API_BASE}/admin/store-categories/${id}`, {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name_ar: editValue.trim(), order: editOrder }),
        });
        if (res?.ok) {
            Swal.fire({ icon: 'success', title: 'تم الحفظ', timer: 1200, showConfirmButton: false });
            setEditingId(null);
            fetchCategories();
        } else {
            Swal.fire('خطأ', 'فشل تحديث القسم', 'error');
        }
        setSaving(false);
    };

    const handleToggle = async (cat) => {
        const res = await fetchWithAuth(`${API_BASE}/admin/store-categories/${cat.id}`, {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ is_active: !cat.is_active }),
        });
        if (res?.ok) fetchCategories();
    };

    const handleDelete = async (id, name) => {
        const result = await Swal.fire({
            title: `حذف "${name}"؟`,
            text: 'لا يمكن التراجع عن هذا الإجراء',
            icon: 'warning',
            showCancelButton: true,
            confirmButtonText: 'حذف',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#e74c3c',
        });
        if (!result.isConfirmed) return;

        const res = await fetchWithAuth(`${API_BASE}/admin/store-categories/${id}`, { method: 'DELETE' });
        if (res?.ok) {
            Swal.fire({ icon: 'success', title: 'تم الحذف', timer: 1200, showConfirmButton: false });
            fetchCategories();
        } else {
            Swal.fire('خطأ', 'فشل حذف القسم', 'error');
        }
    };

    return (
        <div className="categories-tab">
            <div className="categories-header">
                <div className="header-title">
                    <FaTag className="header-icon" />
                    <div>
                        <h2>أقسام المتاجر</h2>
                        <p>إدارة الأقسام التي تظهر عند إضافة متجر جديد</p>
                    </div>
                </div>
                <button className="add-btn" onClick={() => setShowAddForm(v => !v)}>
                    <FaPlus /> إضافة قسم
                </button>
            </div>

            {showAddForm && (
                <div className="add-form-card">
                    <h4>قسم جديد</h4>
                    <div className="add-form-row">
                        <div className="add-form-field">
                            <label>اسم القسم</label>
                            <input
                                value={newName}
                                onChange={e => setNewName(e.target.value)}
                                placeholder="مثال: الإلكترونيات"
                                onKeyDown={e => e.key === 'Enter' && handleAdd()}
                            />
                        </div>
                        <div className="add-form-field small">
                            <label>الترتيب</label>
                            <input
                                type="number"
                                value={newOrder}
                                onChange={e => setNewOrder(Number(e.target.value))}
                                min={0}
                            />
                        </div>
                        <div className="add-form-actions">
                            <button className="save-btn" onClick={handleAdd} disabled={saving}>
                                <FaSave /> حفظ
                            </button>
                            <button className="cancel-btn" onClick={() => { setShowAddForm(false); setNewName(''); }}>
                                <FaTimes />
                            </button>
                        </div>
                    </div>
                </div>
            )}

            {loading ? (
                <div className="loading-state">جاري التحميل...</div>
            ) : categories.length === 0 ? (
                <div className="empty-state">
                    <FaTag />
                    <p>لا توجد أقسام حتى الآن</p>
                    <span>أضف أول قسم باستخدام زر "إضافة قسم"</span>
                </div>
            ) : (
                <div className="categories-list">
                    {categories.map(cat => (
                        <div key={cat.id} className={`category-card ${!cat.is_active ? 'inactive' : ''}`}>
                            {editingId === cat.id ? (
                                <div className="edit-row">
                                    <input
                                        value={editValue}
                                        onChange={e => setEditValue(e.target.value)}
                                        className="edit-input"
                                        autoFocus
                                        onKeyDown={e => e.key === 'Enter' && handleSaveEdit(cat.id)}
                                    />
                                    <input
                                        type="number"
                                        value={editOrder}
                                        onChange={e => setEditOrder(Number(e.target.value))}
                                        className="edit-order"
                                        min={0}
                                    />
                                    <button className="save-btn small" onClick={() => handleSaveEdit(cat.id)} disabled={saving}>
                                        <FaSave />
                                    </button>
                                    <button className="cancel-btn" onClick={() => setEditingId(null)}>
                                        <FaTimes />
                                    </button>
                                </div>
                            ) : (
                                <div className="card-content">
                                    <div className="cat-info">
                                        <span className="cat-name">{cat.name_ar}</span>
                                        <span className="cat-order">ترتيب: {cat.order}</span>
                                        <span className={`cat-status ${cat.is_active ? 'active' : 'disabled'}`}>
                                            {cat.is_active ? 'مفعّل' : 'معطّل'}
                                        </span>
                                    </div>
                                    <div className="card-actions">
                                        <button
                                            className="toggle-btn"
                                            title={cat.is_active ? 'تعطيل' : 'تفعيل'}
                                            onClick={() => handleToggle(cat)}
                                        >
                                            {cat.is_active ? <FaToggleOn className="on" /> : <FaToggleOff className="off" />}
                                        </button>
                                        <button
                                            className="edit-btn"
                                            title="تعديل"
                                            onClick={() => { setEditingId(cat.id); setEditValue(cat.name_ar); setEditOrder(cat.order); }}
                                        >
                                            <FaEdit />
                                        </button>
                                        <button
                                            className="delete-btn"
                                            title="حذف"
                                            onClick={() => handleDelete(cat.id, cat.name_ar)}
                                        >
                                            <FaTrash />
                                        </button>
                                    </div>
                                </div>
                            )}
                        </div>
                    ))}
                </div>
            )}

            <div className="categories-note">
                <strong>ملاحظة:</strong> الأقسام المعطّلة لن تظهر في نموذج إضافة المتجر. التغييرات تُطبَّق فوراً.
            </div>
        </div>
    );
}
