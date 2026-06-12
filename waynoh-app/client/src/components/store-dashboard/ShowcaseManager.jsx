import React, { useState, useEffect } from 'react';
import { FaPlus, FaEdit, FaTrash, FaSearch, FaFilter, FaTimes, FaCamera, FaCheck, FaArrowLeft, FaArrowRight, FaInfoCircle, FaEye, FaEyeSlash, FaCopy } from 'react-icons/fa';
import Swal from 'sweetalert2';
import ImageSlider from '../ImageSlider';
import { buildApiUrl } from '../../api';
import { getFreshToken } from '../../session';
import { getApiErrorMessage } from '../../utils/apiErrors';
import { getAuth } from 'firebase/auth';
import './ShowcaseManager.css'; // Dedicated styles for consistent layout match.

// Categories Configuration
const mainCategories = ['ملابس', 'عطور', 'احذية', 'اكسسوارات', 'هدايا'];
const subCategories = {
    'ملابس': ['T-Shirt', 'Pants', 'Hoodie', 'Jacket', 'Shirt', 'Shorts', 'Dress', 'Coat', 'Sweater', 'Abaya'],
    'عطور': ['رجالي', 'نسائي', 'عطر مختلط', 'عطر خفيف'],
    'احذية': ['حذاء رياضي', 'حذاء كلاسيكي', 'شبشب', 'حذاء عالي', 'حذاء بدون كعب'],
    'اكسسوارات': ['حقيبة', 'ساعة', 'نظارة', 'حزام', 'خاتم'],
    'هدايا': ['هدايا نسائية', 'هدايا رجالية', 'هدايا أطفال', 'مجموعات هدايا'],
};

const PRICE_TYPES = [
    { value: 'ask', label: 'اسأل المتجر' },
    { value: 'fixed', label: 'سعر ثابت' },
    { value: 'approximate', label: 'سعر تقريبي' },
];

const SEASONS = [
    { value: '', label: 'غير محدد' },
    { value: 'Spring', label: 'ربيع' },
    { value: 'Summer', label: 'صيف' },
    { value: 'Fall', label: 'خريف' },
    { value: 'Winter', label: 'شتاء' },
    { value: 'All Seasons', label: 'جميع المواسم' },
];

// Available colors for selection
const AVAILABLE_COLORS = [
    { value: 'Black', label: 'أسود', hex: '#000000' },
    { value: 'White', label: 'أبيض', hex: '#FFFFFF' },
    { value: 'Red', label: 'أحمر', hex: '#EF4444' },
    { value: 'Blue', label: 'أزرق', hex: '#3B82F6' },
    { value: 'Green', label: 'أخضر', hex: '#10B981' },
    { value: 'Yellow', label: 'أصفر', hex: '#F59E0B' },
    { value: 'Pink', label: 'زهري', hex: '#EC4899' },
    { value: 'Purple', label: 'بنفسجي', hex: '#A855F7' },
    { value: 'Orange', label: 'برتقالي', hex: '#F97316' },
    { value: 'Brown', label: 'بني', hex: '#92400E' },
    { value: 'Gray', label: 'رمادي', hex: '#6B7280' },
    { value: 'Beige', label: 'بيج', hex: '#D4C5B9' },
];

// Utility function for dynamic sizes based on item type
const getSizesByItemType = (itemType) => {
    const type = itemType?.toLowerCase();

    // Clothing with letter sizes
    if (['t-shirt', 'shirt', 'hoodie', 'jacket', 'coat', 'sweater'].includes(type)) {
        return ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
    }

    // Dress
    if (type === 'dress') {
        return ['XS', 'S', 'M', 'L', 'XL'];
    }

    // Abaya - Numeric sizes 50-60
    if (type === 'abaya') {
        return ['50', '52', '54', '56', '58', '60'];
    }

    // Pants/Jeans with numeric sizes
    if (['pants', 'jeans', 'trousers', 'shorts'].includes(type)) {
        return ['28', '30', '32', '34', '36', '38', '40'];
    }

    // Shoes category or shoe types
    if (type.includes('حذاء') || type.includes('shoe')) {
        return ['39', '40', '41', '42', '43', '44', '45'];
    }

    // Accessories, bags, watches - no size needed
    if (['حقيبة', 'ساعة', 'نظارة', 'حزام', 'خاتم', 'bag', 'watch', 'accessory'].includes(type)) {
        return null; // No sizes applicable
    }

    // Default: return null (no size or free text)
    return [];
};

const PLAN_LIMITS = { standard: 15, pro: 30, premium: Infinity };
const PLAN_NAMES = { standard: 'Standard', pro: 'Pro', premium: 'Premium' };

const ShowcaseManager = ({ products, store, onUpdateProducts, autoOpenModal = 0 }) => {
    const [isModalOpen, setIsModalOpen] = useState(false);
    const [searchTerm, setSearchTerm] = useState('');
    const [filterCategory, setFilterCategory] = useState('All');
    const [editingItem, setEditingItem] = useState(null);
    const [uploading, setUploading] = useState(false);
    const [modalStep, setModalStep] = useState(1); // Two-step form
    const [showAdvanced, setShowAdvanced] = useState(false); // Progressive disclosure for advanced fields

    // Form State with smart defaults
    const initialFormState = {
        name_ar: '',
        price: '',
        priceType: 'ask',
        description: '',
        description_short: '',
        mainCategory: 'ملابس',
        subCategory: 'T-Shirt',
        colors: [], // Now an array for multi-select
        sizes: [], // Now an array for multi-select
        audience: '', // Required — user must select
        season: '', // Smart default (not specified)
        availability_note: '',
        perfume_volume: '',
        tags: '',
        images: [],
        category_ai: '', // NEW: Granular AI category
        discount_percent: '',
        discount_start: '',
        discount_end: '',
        discount_note: '',
        quantity: '' // NEW: Quantity field
    };
    const [formData, setFormData] = useState(initialFormState);
    const [imagePreview, setImagePreview] = useState([]);
    const [imageFiles, setImageFiles] = useState([]); // New File objects only
    const [existingImages, setExistingImages] = useState([]); // Existing remote URLs to keep

    // ✅ Product limit logic
    const subscriptionPlan = (store?.package || 'standard').toLowerCase();
    const productLimit = PLAN_LIMITS[subscriptionPlan] || 15;
    const productCount = products.length;
    const isAtLimit = productCount >= productLimit;
    const limitPercentage = productLimit === Infinity ? 0 : Math.min((productCount / productLimit) * 100, 100);

    // Auto-open "add product" modal when triggered from OverviewTab quick action
    useEffect(() => {
        if (autoOpenModal > 0) {
            handleOpenModal(null);
        }
    }, [autoOpenModal]); // eslint-disable-line

    const handleOpenModal = (item = null) => {
        // If adding new (not editing) and at limit, show upgrade message
        if (!item && isAtLimit) {
            Swal.fire({
                icon: 'warning',
                title: 'وصلت للحد الأقصى! 🚫',
                html: `
                    <div style="text-align: center; direction: rtl;">
                        <p style="font-size: 1.05rem; margin-bottom: 12px;">لقد وصلت للحد الأقصى من المنتجات (<strong>${productLimit === Infinity ? '∞' : productLimit}</strong>) لحزمة <strong>${PLAN_NAMES[subscriptionPlan]}</strong>.</p>
                        ${subscriptionPlan !== 'premium' ? '<p style="color: #6366f1; font-weight: 600;">قم بالترقية للحزمة الأعلى لإضافة المزيد من المنتجات! 🚀</p>' : ''}
                    </div>
                `,
                confirmButtonText: 'حسنًا',
                confirmButtonColor: '#202644'
            });
            return;
        }
        if (item) {
            setEditingItem(item);
            // Parse sizes: can be array, comma-separated string, or empty
            let parsedSizes = [];
            if (Array.isArray(item.sizes)) {
                parsedSizes = item.sizes;
            } else if (typeof item.sizes === 'string' && item.sizes) {
                parsedSizes = item.sizes.split(',').map(s => s.trim());
            }

            // Parse colors: can be array, comma-separated string, or empty
            let parsedColors = [];
            if (Array.isArray(item.colors)) {
                parsedColors = item.colors;
            } else if (typeof item.colors === 'string' && item.colors) {
                parsedColors = item.colors.split(',').map(c => c.trim());
            }

            setFormData({
                name_ar: item.name_ar,
                price: item.price || '',
                priceType: item.price ? 'fixed' : 'ask',
                description: item.description || '',
                description_short: item.description_short || '',
                mainCategory: item.category || 'ملابس',
                subCategory: item.clothing_type || 'T-Shirt',
                colors: parsedColors,
                sizes: parsedSizes,
                audience: item.audience || '',
                season: item.season || '',
                availability_note: item.availability_note || '',
                perfume_volume: item.perfume_volume || '',
                tags: Array.isArray(item.tags) ? item.tags.join(', ') : (item.tags || ''),
                images: [],
                category_ai: item.category_ai || '',
                discount_percent: item.discount_percent || '',
                discount_start: item.discount_start ? new Date(item.discount_start).toISOString().slice(0, 16) : '',
                discount_end: item.discount_end ? new Date(item.discount_end).toISOString().slice(0, 16) : '',
                discount_note: item.discount_note || '',
                quantity: item.quantity !== undefined && item.quantity !== null ? item.quantity : ''
            });
            const existingUrls = item.images?.length ? item.images : (item.image_url ? [item.image_url] : []);
            setExistingImages(existingUrls);
            setImagePreview(existingUrls);
            setImageFiles([]);
        } else {
            setEditingItem(null);
            setFormData(initialFormState);
            setImagePreview([]);
            setImageFiles([]);
            setExistingImages([]);
        }
        setModalStep(1);
        setIsModalOpen(true);
    };

    const handleCloseModal = () => {
        setIsModalOpen(false);
        setEditingItem(null);
        setModalStep(1);
        setShowAdvanced(false);
        setImageFiles([]);
        setImagePreview([]);
        setExistingImages([]);
    };

    const handleImageChange = (e) => {
        const files = Array.from(e.target.files);
        if (files.length > 0) {
            setImageFiles(prev => [...prev, ...files]);
            const newPreviews = files.map(f => URL.createObjectURL(f));
            setImagePreview(prev => [...prev, ...newPreviews]);
        }
    };

    const handleRemoveImage = (index) => {
        const existingCount = existingImages.length;
        if (index < existingCount) {
            // Removing an existing remote URL
            setExistingImages(prev => prev.filter((_, i) => i !== index));
        } else {
            // Removing a newly added file
            const fileIndex = index - existingCount;
            setImageFiles(prev => prev.filter((_, i) => i !== fileIndex));
        }
        setImagePreview(prev => prev.filter((_, i) => i !== index));
    };

    const handleNextStep = () => {
        // Validate Step 1
        if (!formData.name_ar.trim()) {
            Swal.fire('تنبيه', 'يرجى إدخال اسم العنصر', 'warning');
            return;
        }
        if (imagePreview.length === 0 && !editingItem) {
            Swal.fire('تنبيه', 'يرجى إضافة صورة على الأقل', 'warning');
            return;
        }
        if (!formData.audience) {
            Swal.fire('تنبيه', 'يرجى تحديد الفئة المستهدفة', 'warning');
            return;
        }
        setModalStep(2);
    };

    const handleSaveItem = async (e) => {
        e.preventDefault();
        setUploading(true);

        const data = new FormData();
        data.append('shop_id', store.id);
        data.append('name_ar', formData.name_ar);
        data.append('category', formData.mainCategory);
        data.append('clothing_type', formData.subCategory);

        // Construct detailed AI category: e.g., "ملابس_T-Shirt"
        const aiCategory = `${formData.mainCategory}_${formData.subCategory}`;
        data.append('category_ai', aiCategory);

        // Optional fields
        if (formData.priceType !== 'ask' && formData.price) {
            data.append('price', formData.price);
            data.append('price_type', formData.priceType);
        } else {
            data.append('price_type', 'ask');
        }
        if (formData.quantity !== '' && formData.quantity !== null) {
            data.append('quantity', formData.quantity);
        }
        if (formData.description) data.append('description', formData.description);
        if (formData.description_short) data.append('description_short', formData.description_short);
        // Send colors as comma-separated string or array (backend will handle both)
        if (formData.colors && formData.colors.length > 0) {
            const colorsValue = Array.isArray(formData.colors) ? formData.colors.join(',') : formData.colors;
            data.append('colors', colorsValue);
        }
        // Send sizes as comma-separated string or array (backend will handle both)
        if (formData.sizes && formData.sizes.length > 0) {
            const sizesValue = Array.isArray(formData.sizes) ? formData.sizes.join(',') : formData.sizes;
            data.append('sizes', sizesValue);
        }
        if (formData.audience) data.append('audience', formData.audience);
        if (formData.season) data.append('season', formData.season);
        if (formData.availability_note) data.append('availability_note', formData.availability_note);
        if (formData.perfume_volume) data.append('perfume_volume', formData.perfume_volume);
        if (formData.tags) data.append('tags', formData.tags);

        // Discount Fields
        if (formData.discount_percent) data.append('discount_percent', formData.discount_percent);
        if (formData.discount_start) data.append('discount_start', formData.discount_start);
        if (formData.discount_end) data.append('discount_end', formData.discount_end);
        if (formData.discount_note) data.append('discount_note', formData.discount_note);

        // When editing: send the list of existing URLs the merchant wants to keep
        if (editingItem) {
            for (const url of existingImages) {
                data.append('existing_images', url);
            }
        }

        // New image files to upload
        if (imageFiles.length > 0) {
            for (let i = 0; i < imageFiles.length; i++) {
                data.append('images', imageFiles[i]);
            }
        }

        try {
            const url = editingItem
                ? buildApiUrl(`/products/${editingItem.id}`)
                : buildApiUrl('/products/add');

            const method = editingItem ? 'PUT' : 'POST';

            const token = await getFreshToken();
            if (!token) {
                Swal.fire('تنبيه', 'يرجى تسجيل الدخول لإدارة المنتجات', 'warning');
                return;
            }

            const response = await fetch(url, {
                method,
                headers: { Authorization: `Bearer ${token}` },
                body: data,
            });

            if (response.ok) {
                Swal.fire({
                    icon: 'success',
                    title: editingItem ? 'تم التحديث!' : 'تمت الإضافة بنجاح ✓',
                    text: 'يمكنك تعديل العنصر أو إضافة تفاصيل أخرى لاحقًا في أي وقت',
                    confirmButtonText: 'حسنًا',
                    confirmButtonColor: '#202644'
                });
                handleCloseModal();
                if (onUpdateProducts) {
                    onUpdateProducts();
                }
            } else {
                let errorMessage = 'فشل الحفظ';
                try {
                    const errorData = await response.json();
                    errorMessage = getApiErrorMessage(errorData, errorMessage);
                } catch (e) {
                    errorMessage = response.statusText || errorMessage;
                }
                throw new Error(errorMessage);
            }
        } catch (error) {
            console.error('[SAVE ERROR]', error);
            Swal.fire('خطأ', error.message || 'حدثت مشكلة أثناء الحفظ. يرجى المحاولة لاحقاً', 'error');
        } finally {
            setUploading(false);
        }
    };

    const handleDelete = async (id) => {
        const result = await Swal.fire({
            title: 'حذف العنصر؟',
            text: "لن يظهر هذا العنصر للزبائن بعد الآن",
            icon: 'warning',
            showCancelButton: true,
            confirmButtonColor: '#ef4444',
            cancelButtonColor: '#64748b',
            confirmButtonText: 'نعم، احذفه',
            cancelButtonText: 'إلغاء'
        });

        if (result.isConfirmed) {
            try {
                console.log(`[DELETE] Deleting product: ${id}`);
                const headers = {};
                const auth = getAuth();
                if (auth.currentUser) {
                    const token = await auth.currentUser.getIdToken(true);
                    headers['Authorization'] = `Bearer ${token}`;
                }
                const response = await fetch(buildApiUrl(`/products/${id}`), { method: 'DELETE', headers });
                const data = await response.json();
                console.log(`[DELETE] Response:`, response.status, data);

                if (response.ok && data.success) {
                    onUpdateProducts();
                    Swal.fire('تم الحذف', 'تم حذف المنتج من قاعدة البيانات', 'success');
                } else {
                    Swal.fire('خطأ', getApiErrorMessage(data, 'فشل الحذف'), 'error');
                }
            } catch (error) {
                console.error('[DELETE] Error:', error);
                Swal.fire('خطأ', 'فشل حذف المنتج. يرجى المحاولة لاحقاً', 'error');
            }
        }
    };

    const handleToggleActive = async (product) => {
        const newStatus = !product.isActive;
        const statusText = newStatus ? 'تفعيل' : 'إيقاف';

        try {
            const token = await getFreshToken();
            if (!token) {
                Swal.fire('تنبيه', 'يرجى تسجيل الدخول', 'warning');
                return;
            }

            const response = await fetch(buildApiUrl(`/products/${product.id}`), {
                method: 'PUT',
                headers: {
                    'Content-Type': 'application/json',
                    Authorization: `Bearer ${token}`,
                },
                body: JSON.stringify({ isActive: newStatus }),
            });

            if (response.ok) {
                onUpdateProducts();
                Swal.fire({
                    icon: 'success',
                    title: `تم ${statusText} المنتج`,
                    text: newStatus
                        ? 'المنتج الآن مرئي للزبائن'
                        : 'المنتج مخفي عن الزبائن (يمكنك إعادة تفعيله لاحقًا)',
                    timer: 2000,
                    showConfirmButton: false
                });
            } else {
                const errorData = await response.json().catch(() => ({}));
                throw new Error(getApiErrorMessage(errorData, 'فشل التحديث'));
            }
        } catch (error) {
            Swal.fire('خطأ', error.message || 'حدثت مشكلة أثناء تحديث حالة المنتج', 'error');
        }
    };

    // Filter Logic - search by name or product code
    const filteredProducts = products.filter(p => {
        const search = searchTerm.toLowerCase();
        const matchesSearch = p.name_ar.toLowerCase().includes(search) ||
            (p.product_code && p.product_code.toLowerCase().includes(search));
        const matchesCategory = filterCategory === 'All' || p.category === filterCategory;
        return matchesSearch && matchesCategory;
    });

    return (
        <div className="showcase-manager fade-in">
            <div className="showcase-header">
                <div>
                    <h2>معرضي ({products.length})</h2>
                    <p style={{ color: 'var(--text-secondary)', fontSize: '0.9rem' }}>
                        <FaInfoCircle style={{ marginLeft: '4px' }} />
                        هذه العناصر للعرض فقط — الزبائن يتواصلون معك للاستفسار والشراء.
                    </p>
                </div>
                <button
                    className="add-item-btn"
                    onClick={() => handleOpenModal()}
                    style={isAtLimit ? { opacity: 0.5, cursor: 'not-allowed' } : {}}
                >
                    <FaPlus /> إضافة عنصر
                </button>
            </div>

            {/* ✅ Product Limit Progress Bar */}
            <div style={{
                background: 'var(--card-bg, #fff)',
                borderRadius: '12px',
                padding: '14px 18px',
                marginBottom: '16px',
                border: '1px solid var(--border)',
                display: 'flex',
                alignItems: 'center',
                gap: '14px',
                direction: 'rtl'
            }}>
                <div style={{ flex: 1 }}>
                    <div style={{
                        display: 'flex',
                        justifyContent: 'space-between',
                        alignItems: 'center',
                        marginBottom: '6px'
                    }}>
                        <span style={{ fontSize: '0.85rem', fontWeight: '600', color: 'var(--text-primary)' }}>
                            المنتجات: {productCount} / {productLimit === Infinity ? '∞' : productLimit}
                        </span>
                        <span style={{
                            fontSize: '0.75rem',
                            fontWeight: '600',
                            padding: '3px 10px',
                            borderRadius: '20px',
                            background: subscriptionPlan === 'premium'
                                ? 'linear-gradient(135deg, #f59e0b, #d97706)'
                                : subscriptionPlan === 'pro'
                                    ? 'linear-gradient(135deg, #6366f1, #4f46e5)'
                                    : 'linear-gradient(135deg, #64748b, #475569)',
                            color: 'white'
                        }}>
                            {PLAN_NAMES[subscriptionPlan] || 'Standard'}
                        </span>
                    </div>
                    {productLimit !== Infinity && (
                        <div style={{
                            height: '8px',
                            borderRadius: '10px',
                            background: 'var(--background-alt, #f1f5f9)',
                            overflow: 'hidden'
                        }}>
                            <div style={{
                                height: '100%',
                                borderRadius: '10px',
                                width: `${limitPercentage}%`,
                                background: limitPercentage >= 100
                                    ? 'linear-gradient(90deg, #ef4444, #dc2626)'
                                    : limitPercentage >= 80
                                        ? 'linear-gradient(90deg, #f59e0b, #d97706)'
                                        : 'linear-gradient(90deg, #10b981, #059669)',
                                transition: 'width 0.5s ease'
                            }} />
                        </div>
                    )}
                    {productLimit === Infinity && (
                        <p style={{ fontSize: '0.8rem', color: '#10b981', margin: 0, fontWeight: '500' }}>
                            ✨ حزمة بريميوم — بدون حد للمنتجات!
                        </p>
                    )}
                    {isAtLimit && productLimit !== Infinity && (
                        <p style={{ fontSize: '0.8rem', color: '#ef4444', margin: '4px 0 0', fontWeight: '500' }}>
                            ⚠️ وصلت للحد الأقصى! قم بالترقية لإضافة المزيد.
                        </p>
                    )}
                </div>
            </div>

            <div className="showcase-controls">
                <div className="search-bar">
                    <FaSearch className="search-icon" />
                    <input
                        type="text"
                        placeholder="بحث في المعرض..."
                        value={searchTerm}
                        onChange={(e) => setSearchTerm(e.target.value)}
                    />
                </div>
                <div className="category-filter">
                    <FaFilter className="filter-icon" />
                    <select value={filterCategory} onChange={(e) => setFilterCategory(e.target.value)}>
                        <option value="All">كل الفئات</option>
                        {mainCategories.map(cat => <option key={cat} value={cat}>{cat}</option>)}
                    </select>
                </div>
            </div>

            {filteredProducts.length > 0 ? (
                <div className="items-grid">
                    {filteredProducts.map(item => (
                        <div key={item.id} className="showcase-card" style={{
                            opacity: item.isActive === false ? 0.6 : 1,
                            position: 'relative'
                        }}>
                            {item.isActive === false && (
                                <div style={{
                                    position: 'absolute',
                                    top: '10px',
                                    left: '10px',
                                    background: 'rgba(239, 68, 68, 0.9)',
                                    color: 'white',
                                    padding: '4px 10px',
                                    borderRadius: '12px',
                                    fontSize: '0.75rem',
                                    fontWeight: '600',
                                    zIndex: 10,
                                    display: 'flex',
                                    alignItems: 'center',
                                    gap: '4px'
                                }}>
                                    <FaEyeSlash size={12} /> مخفي
                                </div>
                            )}
                            <div className="card-image">
                                <ImageSlider images={item.images || [item.image_url]} height="200px" />
                                <span className="category-tag">{item.category}</span>
                            </div>
                            <div className="card-details">
                                <h3>{item.name_ar}</h3>
                                {item.product_code && (
                                    <div style={{
                                        display: 'inline-flex',
                                        alignItems: 'center',
                                        gap: '6px',
                                        background: 'linear-gradient(135deg, #eef2ff, #e0e7ff)',
                                        padding: '4px 10px',
                                        borderRadius: '8px',
                                        marginBottom: '6px',
                                        fontSize: '0.78rem',
                                        fontWeight: '700',
                                        color: '#4338ca',
                                        fontFamily: 'monospace',
                                        letterSpacing: '1px',
                                        border: '1px solid #c7d2fe'
                                    }}>
                                        <span>📦 {item.product_code}</span>
                                        <button
                                            onClick={(e) => {
                                                e.preventDefault();
                                                e.stopPropagation();
                                                navigator.clipboard.writeText(item.product_code);
                                                Swal.fire({
                                                    icon: 'success',
                                                    title: 'تم نسخ الكود!',
                                                    text: item.product_code,
                                                    timer: 1200,
                                                    showConfirmButton: false,
                                                    toast: true,
                                                    position: 'top-end'
                                                });
                                            }}
                                            style={{
                                                background: 'none',
                                                border: 'none',
                                                cursor: 'pointer',
                                                color: '#6366f1',
                                                padding: '2px',
                                                display: 'flex',
                                                alignItems: 'center'
                                            }}
                                            title="نسخ الكود"
                                        >
                                            <FaCopy size={12} />
                                        </button>
                                    </div>
                                )}
                                {item.price ? (
                                    <p className="price-tag">{item.price} د.أ (تقريبي)</p>
                                ) : (
                                    <p className="price-tag" style={{ color: 'var(--text-secondary)' }}>اسأل المتجر</p>
                                )}
                                <div className="card-actions">
                                    <button
                                        onClick={() => handleToggleActive(item)}
                                        className="icon-btn"
                                        title={item.isActive === false ? 'إظهار المنتج' : 'إخفاء المنتج'}
                                        style={{
                                            background: item.isActive === false ? 'var(--danger)' : 'var(--success)',
                                            color: 'white'
                                        }}
                                    >
                                        {item.isActive === false ? <FaEyeSlash /> : <FaEye />}
                                    </button>
                                    <button onClick={() => handleOpenModal(item)} className="icon-btn edit">
                                        <FaEdit />
                                    </button>
                                    <button onClick={() => handleDelete(item.id)} className="icon-btn delete">
                                        <FaTrash />
                                    </button>
                                </div>
                            </div>
                        </div>
                    ))}
                </div>
            ) : (
                <div className="empty-state">
                    <div className="empty-icon">🖼️</div>
                    <h3>معرضك فارغ</h3>
                    <p>أضف صور عناصرك ليبدأ الزبائن باكتشاف متجرك</p>
                    <button className="btn-primary" onClick={() => handleOpenModal()}>إضافة أول عنصر</button>
                </div>
            )}

            {/* Two-Step Add/Edit Modal */}
            {isModalOpen && (
                <div className="modal-overlay">
                    <div className="modal-content slide-up">
                        <div className="modal-header">
                            <h3>{editingItem ? 'تعديل العنصر' : 'إضافة عنصر جديد'}</h3>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                                <span style={{
                                    fontSize: '0.85rem',
                                    color: 'var(--text-secondary)',
                                    background: 'var(--background-alt)',
                                    padding: '0.25rem 0.75rem',
                                    borderRadius: '12px'
                                }}>
                                    الخطوة {modalStep} من 2
                                </span>
                                <button onClick={handleCloseModal} className="close-btn"><FaTimes /></button>
                            </div>
                        </div>

                        <form onSubmit={handleSaveItem} className="modal-form">
                            {/* Step 1: Required Fields */}
                            {modalStep === 1 && (
                                <div className="step-content">
                                    <div className="form-section visual-section">
                                        <label className="upload-label" style={{ cursor: 'pointer' }}>
                                            <input
                                                type="file"
                                                name="images"
                                                multiple
                                                accept="image/*"
                                                onChange={handleImageChange}
                                                style={{ display: 'none' }}
                                            />
                                            <div className="upload-placeholder">
                                                <FaCamera size={32} />
                                                <span>{imagePreview.length > 0 ? 'إضافة المزيد من الصور' : 'اضغط لإضافة صور'}</span>
                                                <small>يمكنك اختيار عدة صور (الصور أهم جزء في العرض!)</small>
                                            </div>
                                        </label>

                                        {imagePreview.length > 0 && (
                                            <div style={{
                                                display: 'grid',
                                                gridTemplateColumns: 'repeat(auto-fill, minmax(90px, 1fr))',
                                                gap: '0.75rem',
                                                marginTop: '1rem'
                                            }}>
                                                {imagePreview.map((src, i) => (
                                                    <div key={i} style={{ position: 'relative' }}>
                                                        <img src={src} alt="" style={{
                                                            width: '100%',
                                                            height: '90px',
                                                            objectFit: 'cover',
                                                            borderRadius: '10px',
                                                            border: '2px solid var(--border)'
                                                        }} />
                                                        <button
                                                            type="button"
                                                            onClick={() => handleRemoveImage(i)}
                                                            style={{
                                                                position: 'absolute',
                                                                top: '-8px',
                                                                right: '-8px',
                                                                width: '24px',
                                                                height: '24px',
                                                                borderRadius: '50%',
                                                                background: 'var(--danger)',
                                                                color: 'white',
                                                                border: 'none',
                                                                cursor: 'pointer',
                                                                display: 'flex',
                                                                alignItems: 'center',
                                                                justifyContent: 'center',
                                                                fontSize: '14px',
                                                                fontWeight: 'bold'
                                                            }}
                                                        >×</button>
                                                        {i === 0 && (
                                                            <span style={{
                                                                position: 'absolute',
                                                                bottom: '4px',
                                                                left: '4px',
                                                                background: 'var(--primary)',
                                                                color: 'white',
                                                                fontSize: '0.65rem',
                                                                padding: '2px 6px',
                                                                borderRadius: '4px'
                                                            }}>رئيسية</span>
                                                        )}
                                                    </div>
                                                ))}
                                            </div>
                                        )}

                                        <p style={{
                                            fontSize: '0.85rem',
                                            color: 'var(--text-secondary)',
                                            textAlign: 'center',
                                            marginTop: '0.75rem'
                                        }}>
                                            {imagePreview.length} صورة مختارة
                                        </p>
                                    </div>

                                    <div className="form-group">
                                        <label>اسم العنصر <span style={{ color: 'var(--danger)' }}>*</span></label>
                                        <input
                                            type="text"
                                            value={formData.name_ar}
                                            onChange={e => setFormData({ ...formData, name_ar: e.target.value })}
                                            placeholder="مثال: فستان سهرة، طقم كنب..."
                                        />
                                    </div>

                                    <div className="form-row">
                                        <div className="form-group">
                                            <label>الفئة <span style={{ color: 'var(--danger)' }}>*</span></label>
                                            <select
                                                value={formData.mainCategory}
                                                onChange={e => setFormData({ ...formData, mainCategory: e.target.value, subCategory: subCategories[e.target.value][0] })}
                                            >
                                                {mainCategories.map(c => <option key={c} value={c}>{c}</option>)}
                                            </select>
                                        </div>
                                        <div className="form-group">
                                            <label>النوع <span style={{ color: 'var(--danger)' }}>*</span></label>
                                            <select
                                                value={formData.subCategory}
                                                onChange={e => setFormData({ ...formData, subCategory: e.target.value, sizes: [] })} // Auto-reset sizes
                                            >
                                                {subCategories[formData.mainCategory].map(sc => <option key={sc} value={sc}>{sc}</option>)}
                                            </select>
                                        </div>
                                    </div>

                                    <div className="form-group">
                                        <label>الفئة المستهدفة <span style={{ color: 'var(--danger)' }}>*</span></label>
                                        <select
                                            value={formData.audience}
                                            onChange={e => setFormData({ ...formData, audience: e.target.value })}
                                        >
                                            <option value="">— اختر الفئة المستهدفة —</option>
                                            <option value="men">رجال</option>
                                            <option value="women">نساء</option>
                                            <option value="kids">أطفال</option>
                                            <option value="unisex">للجميع</option>
                                        </select>
                                    </div>

                                    <div className="form-group" style={{ opacity: 0.8 }}>
                                        <label style={{ color: 'var(--primary)', fontWeight: '600' }}>
                                            فئة الذكاء الاصطناعي (تلقائي)
                                        </label>
                                        <input
                                            type="text"
                                            value={`${formData.mainCategory}_${formData.subCategory}`}
                                            readOnly
                                            style={{ backgroundColor: 'var(--background-alt)', cursor: 'default' }}
                                        />
                                        <small style={{ color: 'var(--text-secondary)' }}>
                                            هذا الحقل سيساعد محرك البحث بالصور في العثور على منتجك بشكل أسرع وأدق.
                                        </small>
                                    </div>

                                    <div className="modal-footer">
                                        <button type="button" onClick={handleCloseModal} className="btn-secondary">إلغاء</button>
                                        <button type="button" onClick={handleNextStep} className="btn-primary">
                                            التالي <FaArrowLeft style={{ marginRight: '4px' }} />
                                        </button>
                                    </div>
                                </div>
                            )}

                            {/* Step 2: Optional Fields with Progressive Disclosure */}
                            {modalStep === 2 && (
                                <div className="step-content">
                                    <p style={{
                                        background: 'hsla(230, 75%, 56%, 0.08)',
                                        padding: '0.75rem 1rem',
                                        borderRadius: '8px',
                                        marginBottom: '1.5rem',
                                        fontSize: '0.9rem',
                                        color: 'var(--text-secondary)',
                                        display: 'flex',
                                        alignItems: 'center',
                                        gap: '0.5rem'
                                    }}>
                                        <FaInfoCircle />
                                        <span>جميع الحقول أدناه اختيارية — أضفها الآن أو لاحقًا في أي وقت</span>
                                    </p>

                                    {/* Price Section */}
                                    <div className="form-group">
                                        <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                                            السعر
                                            <span style={{
                                                fontSize: '0.75rem',
                                                color: 'var(--text-secondary)',
                                                fontWeight: 'normal',
                                                background: 'var(--background-alt)',
                                                padding: '2px 8px',
                                                borderRadius: '4px'
                                            }}>اختياري</span>
                                        </label>
                                        <div style={{ display: 'flex', gap: '0.5rem', marginBottom: '0.5rem', flexWrap: 'wrap' }}>
                                            {PRICE_TYPES.map(pt => (
                                                <button
                                                    key={pt.value}
                                                    type="button"
                                                    onClick={() => setFormData({ ...formData, priceType: pt.value })}
                                                    style={{
                                                        padding: '0.5rem 1rem',
                                                        borderRadius: '20px',
                                                        border: formData.priceType === pt.value ? '2px solid var(--primary)' : '1px solid var(--border)',
                                                        background: formData.priceType === pt.value ? 'hsla(230, 75%, 56%, 0.1)' : 'transparent',
                                                        color: formData.priceType === pt.value ? 'var(--primary)' : 'var(--text-secondary)',
                                                        cursor: 'pointer',
                                                        fontSize: '0.85rem',
                                                        fontWeight: formData.priceType === pt.value ? '600' : '400',
                                                        transition: 'all 0.2s'
                                                    }}
                                                >
                                                    {pt.label}
                                                </button>
                                            ))}
                                        </div>
                                        {formData.priceType !== 'ask' && (
                                            <input
                                                type="number"
                                                value={formData.price}
                                                onChange={e => setFormData({ ...formData, price: e.target.value })}
                                                placeholder="أدخل السعر بالدينار"
                                                style={{ marginTop: '0.5rem' }}
                                            />
                                        )}
                                        <small style={{ color: 'var(--text-secondary)', display: 'block', marginTop: '0.5rem' }}>
                                            💡 يمكنك ترك السعر فارغًا، وسيتمكن الزبائن من السؤال مباشرة
                                        </small>
                                    </div>

                                    {/* Quantity Section */}
                                    <div className="form-group slide-up">
                                        <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                                            الكمية المتوفرة
                                            <span style={{
                                                fontSize: '0.75rem',
                                                color: 'var(--text-secondary)',
                                                fontWeight: 'normal',
                                                background: 'var(--background-alt)',
                                                padding: '2px 8px',
                                                borderRadius: '4px'
                                            }}>اختياري</span>
                                        </label>
                                        <input
                                            type="number"
                                            value={formData.quantity || ''}
                                            onChange={e => setFormData({ ...formData, quantity: e.target.value })}
                                            placeholder="أدخل الكمية المتاحة (مثال: 10)"
                                            min="0"
                                        />
                                        <small style={{ color: 'var(--text-secondary)', display: 'block', marginTop: '0.5rem' }}>
                                            📦 إذا تركتها فارغة، سيعتبر المنتج "متوفر دائماً". إذا كانت 0، سيظهر كـ "نفدت الكمية".
                                        </small>
                                    </div>

                                    {/* Perfume Volume - Only for Perfumes Category */}
                                    {formData.mainCategory === 'عطور' && (
                                        <div className="form-group slide-up">
                                            <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                                                سعة العبوة (مل)
                                                <span style={{
                                                    fontSize: '0.75rem',
                                                    color: 'var(--text-secondary)',
                                                    fontWeight: 'normal',
                                                    background: 'var(--background-alt)',
                                                    padding: '2px 8px',
                                                    borderRadius: '4px'
                                                }}>اختياري</span>
                                            </label>
                                            <div style={{ display: 'flex', gap: '0.75rem', flexWrap: 'wrap', marginTop: '0.5rem' }}>
                                                {['50', '100', '150', '200'].map(vol => (
                                                    <button
                                                        key={vol}
                                                        type="button"
                                                        onClick={() => setFormData({ ...formData, perfume_volume: vol })}
                                                        style={{
                                                            padding: '0.6rem 1.2rem',
                                                            borderRadius: '12px',
                                                            border: formData.perfume_volume === vol ? '2px solid var(--primary)' : '1px solid var(--border)',
                                                            background: formData.perfume_volume === vol ? 'hsla(230, 75%, 56%, 0.1)' : 'transparent',
                                                            color: formData.perfume_volume === vol ? 'var(--primary)' : 'var(--text-secondary)',
                                                            cursor: 'pointer',
                                                            fontSize: '0.9rem',
                                                            fontWeight: formData.perfume_volume === vol ? '700' : '500',
                                                            transition: 'all 0.2s'
                                                        }}
                                                    >
                                                        {vol} مل
                                                    </button>
                                                ))}
                                            </div>
                                            <small style={{ color: 'var(--text-secondary)', display: 'block', marginTop: '0.75rem' }}>
                                                🧴 اختر حجم العبوة ليظهر للزبائن بوضوح.
                                            </small>
                                        </div>
                                    )}

                                    {/* Colors and Sizes */}
                                    <div className="form-row">
                                        <div className="form-group">
                                            <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                                                الألوان المتوفرة
                                                <span style={{
                                                    fontSize: '0.75rem',
                                                    color: 'var(--text-secondary)',
                                                    fontWeight: 'normal'
                                                }}>اختياري</span>
                                            </label>
                                            <div style={{
                                                display: 'flex',
                                                flexWrap: 'wrap',
                                                gap: '0.5rem',
                                                padding: '0.75rem',
                                                border: '1px solid var(--border)',
                                                borderRadius: '8px',
                                                minHeight: '3rem'
                                            }}>
                                                {AVAILABLE_COLORS.map(color => (
                                                    <button
                                                        key={color.value}
                                                        type="button"
                                                        onClick={() => {
                                                            const currentColors = formData.colors || [];
                                                            if (currentColors.includes(color.value)) {
                                                                setFormData({
                                                                    ...formData,
                                                                    colors: currentColors.filter(c => c !== color.value)
                                                                });
                                                            } else {
                                                                setFormData({
                                                                    ...formData,
                                                                    colors: [...currentColors, color.value]
                                                                });
                                                            }
                                                        }}
                                                        style={{
                                                            padding: '0.4rem 0.9rem',
                                                            borderRadius: '6px',
                                                            border: (formData.colors || []).includes(color.value)
                                                                ? '2px solid var(--primary)'
                                                                : '1px solid var(--border)',
                                                            background: (formData.colors || []).includes(color.value)
                                                                ? 'hsla(230, 75%, 56%, 0.1)'
                                                                : 'transparent',
                                                            color: (formData.colors || []).includes(color.value)
                                                                ? 'var(--primary)'
                                                                : 'var(--text-secondary)',
                                                            cursor: 'pointer',
                                                            fontSize: '0.85rem',
                                                            fontWeight: (formData.colors || []).includes(color.value) ? '600' : '400',
                                                            transition: 'all 0.2s',
                                                            display: 'flex',
                                                            alignItems: 'center',
                                                            gap: '0.4rem'
                                                        }}
                                                    >
                                                        <span style={{
                                                            width: '14px',
                                                            height: '14px',
                                                            borderRadius: '50%',
                                                            backgroundColor: color.hex,
                                                            border: color.value === 'White' ? '1px solid #ddd' : 'none',
                                                            display: 'inline-block'
                                                        }}></span>
                                                        {color.label}
                                                    </button>
                                                ))}
                                            </div>
                                            <small style={{ color: 'var(--text-secondary)', display: 'block', marginTop: '0.5rem' }}>
                                                🎨 اختر الألوان المتوفرة — اضغط لتحديد
                                            </small>
                                        </div>
                                        <div className="form-group">
                                            <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                                                المقاسات المتوفرة
                                                <span style={{
                                                    fontSize: '0.75rem',
                                                    color: 'var(--text-secondary)',
                                                    fontWeight: 'normal'
                                                }}>اختياري</span>
                                            </label>

                                            {(() => {
                                                const availableSizes = getSizesByItemType(formData.subCategory);

                                                // No sizes applicable for this type
                                                if (availableSizes === null) {
                                                    return (
                                                        <div style={{
                                                            padding: '0.75rem',
                                                            background: 'var(--background-alt)',
                                                            borderRadius: '8px',
                                                            color: 'var(--text-secondary)',
                                                            fontSize: '0.9rem',
                                                            fontStyle: 'italic'
                                                        }}>
                                                            المقاس غير مطلوب لهذا النوع من العناصر
                                                        </div>
                                                    );
                                                }

                                                // Multi-select for available sizes
                                                if (availableSizes && availableSizes.length > 0) {
                                                    return (
                                                        <>
                                                            <div style={{
                                                                display: 'flex',
                                                                flexWrap: 'wrap',
                                                                gap: '0.5rem',
                                                                padding: '0.75rem',
                                                                border: '1px solid var(--border)',
                                                                borderRadius: '8px',
                                                                minHeight: '3rem'
                                                            }}>
                                                                {availableSizes.map(size => (
                                                                    <button
                                                                        key={size}
                                                                        type="button"
                                                                        onClick={() => {
                                                                            const currentSizes = formData.sizes || [];
                                                                            if (currentSizes.includes(size)) {
                                                                                setFormData({
                                                                                    ...formData,
                                                                                    sizes: currentSizes.filter(s => s !== size)
                                                                                });
                                                                            } else {
                                                                                setFormData({
                                                                                    ...formData,
                                                                                    sizes: [...currentSizes, size]
                                                                                });
                                                                            }
                                                                        }}
                                                                        style={{
                                                                            padding: '0.4rem 0.9rem',
                                                                            borderRadius: '6px',
                                                                            border: (formData.sizes || []).includes(size)
                                                                                ? '2px solid var(--primary)'
                                                                                : '1px solid var(--border)',
                                                                            background: (formData.sizes || []).includes(size)
                                                                                ? 'hsla(230, 75%, 56%, 0.1)'
                                                                                : 'transparent',
                                                                            color: (formData.sizes || []).includes(size)
                                                                                ? 'var(--primary)'
                                                                                : 'var(--text-secondary)',
                                                                            cursor: 'pointer',
                                                                            fontSize: '0.85rem',
                                                                            fontWeight: (formData.sizes || []).includes(size) ? '600' : '400',
                                                                            transition: 'all 0.2s'
                                                                        }}
                                                                    >
                                                                        {size}
                                                                    </button>
                                                                ))}
                                                            </div>
                                                            <small style={{ color: 'var(--text-secondary)', display: 'block', marginTop: '0.5rem' }}>
                                                                📏 يتم عرض المقاسات الصالحة لهذا النوع فقط — اضغط لتحديد
                                                            </small>
                                                        </>
                                                    );
                                                }

                                                // Fallback: no specific sizes defined
                                                return null;
                                            })()}
                                        </div>
                                    </div>

                                    {/* Short Description */}
                                    <div className="form-group">
                                        <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                                            وصف قصير
                                            <span style={{
                                                fontSize: '0.75rem',
                                                color: 'var(--text-secondary)',
                                                fontWeight: 'normal'
                                            }}>اختياري</span>
                                        </label>
                                        <input
                                            type="text"
                                            value={formData.description_short}
                                            onChange={e => setFormData({ ...formData, description_short: e.target.value })}
                                            placeholder="وصف مختصر في سطر واحد..."
                                            maxLength="100"
                                        />
                                        <small style={{ color: 'var(--text-secondary)', display: 'block', marginTop: '0.25rem' }}>
                                            {formData.description_short.length}/100 حرف
                                        </small>
                                    </div>

                                    {/* Collapsible Advanced Section */}
                                    <div style={{
                                        borderTop: '1px solid var(--border)',
                                        paddingTop: '1.5rem',
                                        marginTop: '1.5rem'
                                    }}>
                                        <button
                                            type="button"
                                            onClick={() => setShowAdvanced(!showAdvanced)}
                                            style={{
                                                width: '100%',
                                                padding: '0.75rem 1rem',
                                                background: showAdvanced ? 'hsla(230, 75%, 56%, 0.05)' : 'transparent',
                                                border: '1px dashed var(--border)',
                                                borderRadius: '8px',
                                                cursor: 'pointer',
                                                display: 'flex',
                                                alignItems: 'center',
                                                justifyContent: 'space-between',
                                                color: 'var(--primary)',
                                                fontSize: '0.9rem',
                                                fontWeight: '500',
                                                transition: 'all 0.2s'
                                            }}
                                        >
                                            <span>✨ تفاصيل إضافية (اختياري)</span>
                                            <span style={{ transform: showAdvanced ? 'rotate(180deg)' : 'rotate(0)', transition: 'transform 0.2s' }}>
                                                ▼
                                            </span>
                                        </button>

                                        {showAdvanced && (
                                            <div style={{
                                                marginTop: '1rem',
                                                padding: '1rem',
                                                background: 'var(--background-alt)',
                                                borderRadius: '8px',
                                                animation: 'fadeIn 0.3s ease-in'
                                            }}>
                                                <div className="form-group">
                                                    <label>الموسم</label>
                                                    <select
                                                        value={formData.season}
                                                        onChange={e => setFormData({ ...formData, season: e.target.value })}
                                                    >
                                                        {SEASONS.map(s => <option key={s.value} value={s.value}>{s.label}</option>)}
                                                    </select>
                                                </div>

                                                <div className="form-group">
                                                    <label>وصف تفصيلي</label>
                                                    <textarea
                                                        value={formData.description}
                                                        onChange={e => setFormData({ ...formData, description: e.target.value })}
                                                        rows="3"
                                                        placeholder="تفاصيل كاملة عن العنصر، المواصفات، المميزات..."
                                                    />
                                                </div>

                                                <div className="form-group">
                                                    <label>ملاحظة التوفر</label>
                                                    <input
                                                        type="text"
                                                        value={formData.availability_note}
                                                        onChange={e => setFormData({ ...formData, availability_note: e.target.value })}
                                                        placeholder="مثال: متوفر بعدة ألوان ومقاسات، يحتاج طلب مسبق..."
                                                    />
                                                </div>

                                                <div className="form-group">
                                                    <label>الوسوم (Tags)</label>
                                                    <input
                                                        type="text"
                                                        value={formData.tags}
                                                        onChange={e => setFormData({ ...formData, tags: e.target.value })}
                                                        placeholder="رياضي، رجالي، أديداس، ملابس... (افصل بفاصلة)"
                                                    />
                                                    <small style={{ color: 'var(--text-secondary)', display: 'block', marginTop: '0.25rem' }}>
                                                        🔍 الوسوم تساعد في تحسين الظهور في البحث
                                                    </small>
                                                </div>
                                            </div>
                                        )}
                                    </div>

                                    <div className="modal-footer">
                                        <button type="button" onClick={() => setModalStep(1)} className="btn-secondary">
                                            <FaArrowRight style={{ marginLeft: '4px' }} /> السابق
                                        </button>
                                        <button type="submit" className="btn-primary" disabled={uploading}>
                                            {uploading ? 'جاري الحفظ...' : <><FaCheck /> حفظ</>}
                                        </button>
                                    </div>
                                </div>
                            )}
                        </form>
                    </div>
                </div>
            )}
        </div>
    );
};

export default ShowcaseManager;
