import React, { useEffect, useState } from 'react';
import { FaPlus, FaTrash, FaCloudUploadAlt, FaImage, FaSpinner, FaLink } from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import Swal from 'sweetalert2';
import './Tabs.css';

export default function HomeSettingsTab() {
    const { banners, fetchWithAuth, API_BASE, fetchBanners, tabLoading, errors, setBanners } = useAdmin();
    const [selectedFile, setSelectedFile] = useState(null);
    const [bannerTitle, setBannerTitle] = useState('');
    const [bannerLink, setBannerLink] = useState('');
    const [uploading, setUploading] = useState(false);
    const [preview, setPreview] = useState(null);

    useEffect(() => { fetchBanners(); }, [fetchBanners]);

    const handleFileChange = (e) => {
        const file = e.target.files[0];
        if (!file) return;
        setSelectedFile(file);
        setPreview(URL.createObjectURL(file));
    };

    const handleBannerUpload = async () => {
        if (!selectedFile) { Swal.fire('تنبيه', 'يرجى اختيار صورة أولاً', 'warning'); return; }
        if (!bannerTitle.trim()) { Swal.fire('تنبيه', 'عنوان البانر مطلوب', 'warning'); return; }
        setUploading(true);
        try {
            const fd = new FormData();
            fd.append('image', selectedFile);
            fd.append('title', bannerTitle.trim());
            if (bannerLink.trim()) fd.append('link', bannerLink.trim());

            const res = await fetchWithAuth(`${API_BASE}/admin/banners`, { method: 'POST', body: fd });
            if (res?.ok) {
                Swal.fire('نجاح ✅', 'تمت إضافة البانر بنجاح', 'success');
                setSelectedFile(null);
                setBannerTitle('');
                setBannerLink('');
                setPreview(null);
                fetchBanners();
            } else {
                let msg = `فشل الرفع (HTTP ${res?.status})`;
                try { const b = await res?.json(); msg = b?.detail || b?.message || msg; } catch (_) {}
                Swal.fire('خطأ', msg, 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال بالسيرفر', 'error');
        } finally {
            setUploading(false);
        }
    };

    const handleDeleteBanner = async (banner, idx) => {
        const result = await Swal.fire({
            title: 'حذف البانر',
            text: 'هذا الإجراء لا يمكن التراجع عنه. هل أنت متأكد؟',
            icon: 'warning',
            showCancelButton: true,
            confirmButtonText: 'حذف',
            cancelButtonText: 'إلغاء',
            confirmButtonColor: '#ef4444',
        });
        if (!result.isConfirmed) return;
        const bannerId = banner.id || banner.banner_id;
        try {
            const res = await fetchWithAuth(`${API_BASE}/admin/banners/${bannerId}`, { method: 'DELETE' });
            if (res?.ok) {
                setBanners(prev => prev.filter((_, i) => i !== idx));
                Swal.fire('تم', 'تم حذف البانر', 'success');
            } else {
                Swal.fire('خطأ', `تعذر حذف البانر (${res?.status})`, 'error');
            }
        } catch {
            Swal.fire('خطأ', 'حدث خطأ في الاتصال', 'error');
        }
    };

    return (
        <div className="home-settings-tab">
            {/* ── Upload Section ── */}
            <div className="settings-section glass">
                <h3><FaImage /> رفع بانر جديد</h3>

                <div className="banner-form-grid">
                    <div className="banner-upload-zone">
                        <label className="file-input-label" htmlFor="banner-file-input">
                            {preview ? (
                                <img src={preview} alt="preview" className="banner-preview-img" />
                            ) : (
                                <div className="upload-placeholder">
                                    <FaCloudUploadAlt className="upload-icon" />
                                    <span>اضغط لاختيار صورة</span>
                                    <small>PNG, JPG, WEBP — بحد أقصى 5 ميجا</small>
                                </div>
                            )}
                        </label>
                        <input
                            id="banner-file-input"
                            type="file"
                            accept="image/*"
                            style={{ display: 'none' }}
                            onChange={handleFileChange}
                        />
                    </div>

                    <div className="banner-meta-fields">
                        <div className="banner-field">
                            <label>عنوان البانر <span className="required">*</span></label>
                            <input
                                type="text"
                                value={bannerTitle}
                                onChange={e => setBannerTitle(e.target.value)}
                                placeholder="مثال: تخفيضات الصيف"
                            />
                        </div>
                        <div className="banner-field">
                            <label><FaLink /> رابط عند النقر (اختياري)</label>
                            <input
                                type="url"
                                value={bannerLink}
                                onChange={e => setBannerLink(e.target.value)}
                                placeholder="https://..."
                            />
                        </div>
                        <button
                            className="q-btn ai banner-upload-btn"
                            onClick={handleBannerUpload}
                            disabled={uploading || !selectedFile}
                        >
                            {uploading ? <><FaSpinner className="spin-icon" /> جاري الرفع...</> : <><FaPlus /> رفع البانر</>}
                        </button>
                    </div>
                </div>
            </div>

            {/* ── Banners List ── */}
            <div className="settings-section glass" style={{ marginTop: '1.5rem' }}>
                <h3><FaImage /> البانرات الحالية ({banners.length})</h3>

                {tabLoading?.banners ? (
                    <div className="tab-loading-state"><FaSpinner className="spin-icon" /> جاري التحميل...</div>
                ) : errors?.banners ? (
                    <div className="tab-error-state">⚠️ {errors.banners} <button className="retry-btn" onClick={fetchBanners}>إعادة</button></div>
                ) : banners.length === 0 ? (
                    <div className="empty-state-msg">لا توجد بانرات حالياً — ارفع بانراً جديداً أعلاه</div>
                ) : (
                    <div className="banners-grid">
                        {banners.map((b, idx) => (
                            <div key={b.id || idx} className="banner-card">
                                <img
                                    src={b.image_url || b.url || 'https://placehold.co/400x140/e2e8f0/94a3b8?text=Banner'}
                                    alt={b.title || 'banner'}
                                />
                                {b.title && <div className="banner-title-chip">{b.title}</div>}
                                <button
                                    className="delete-overlay"
                                    title="حذف البانر"
                                    onClick={() => handleDeleteBanner(b, idx)}
                                >
                                    <FaTrash />
                                </button>
                            </div>
                        ))}
                    </div>
                )}
            </div>
        </div>
    );
}
