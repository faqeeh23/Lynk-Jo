import React, { useState, useMemo } from 'react';
import { FaClock, FaWhatsapp, FaInstagram, FaFacebook, FaSave, FaCamera, FaMapMarkerAlt, FaCheckCircle } from 'react-icons/fa';
import Swal from 'sweetalert2';
import { buildApiUrl } from '../../api';
import { useNavigate } from 'react-router-dom';

// Jordan Governorates
const GOVERNORATES = [
    { value: '', label: 'اختر المحافظة...' },
    { value: 'amman', label: 'عمّان' },
    { value: 'irbid', label: 'إربد' },
    { value: 'zarqa', label: 'الزرقاء' },
    { value: 'balqa', label: 'البلقاء' },
    { value: 'mafraq', label: 'المفرق' },
    { value: 'karak', label: 'الكرك' },
    { value: 'tafilah', label: 'الطفيلة' },
    { value: 'maan', label: 'معان' },
    { value: 'aqaba', label: 'العقبة' },
    { value: 'jerash', label: 'جرش' },
    { value: 'ajloun', label: 'عجلون' },
    { value: 'madaba', label: 'مادبا' },
];

const StoreProfileEditor = ({ store, onUpdate }) => {
    const navigate = useNavigate();
    const [formData, setFormData] = useState({
        name: store.name || '',
        description: store.description || '',
        phone: store.phone || '',
        whatsapp_phone: store.whatsapp_phone || '',
        instagram_link: store.instagram_link || '',
        facebook_link: store.facebook_link || '',
        location_url: store.location_url || '',
        governorate: store.governorate || '',
        area: store.area || '',
        store_type: store.store_type || 'physical'
    });
    const [logoFile, setLogoFile] = useState(null);
    const [bannerFile, setBannerFile] = useState(null);
    const [logoPreview, setLogoPreview] = useState(store.logoUrl);
    const [bannerPreview, setBannerPreview] = useState(store.bannerUrl);
    const [saving, setSaving] = useState(false);

    // Profile Completeness Calculation
    const completeness = useMemo(() => {
        const checks = [
            { label: 'اسم المتجر', complete: !!formData.name },
            { label: 'المحافظة', complete: !!formData.governorate },
            { label: 'الوصف', complete: !!formData.description },
            { label: 'صورة الشعار', complete: !!logoPreview },
            { label: 'صورة الغلاف', complete: !!bannerPreview },
            { label: 'رقم التواصل', complete: !!(formData.whatsapp_phone || formData.phone) },
            { label: 'نوع النشاط', complete: !!formData.store_type },
        ];
        const completed = checks.filter(c => c.complete).length;
        return { checks, percent: Math.round((completed / checks.length) * 100) };
    }, [formData, logoPreview, bannerPreview]);

    const handleChange = (e) => {
        setFormData({ ...formData, [e.target.name]: e.target.value });
    };

    const handleFileChange = (e, type) => {
        const file = e.target.files[0];
        if (file) {
            if (type === 'logo') {
                setLogoFile(file);
                setLogoPreview(URL.createObjectURL(file));
            } else {
                setBannerFile(file);
                setBannerPreview(URL.createObjectURL(file));
            }
        }
    };

    const handleSave = async (e) => {
        e.preventDefault();

        // Validate governorate
        if (!formData.governorate) {
            Swal.fire('تنبيه', 'يرجى اختيار المحافظة', 'warning');
            return;
        }

        setSaving(true);

        try {
            const data = new FormData();
            Object.keys(formData).forEach(key => {
                if (formData[key]) data.append(key, formData[key]);
            });

            if (logoFile) data.append('logo', logoFile);
            if (bannerFile) data.append('banner', bannerFile);

            // ✅ إرسال Auth Token مع الطلب
            const headers = {};
            try {
                const { getAuth } = await import('firebase/auth');
                const auth = getAuth();
                if (auth.currentUser) {
                    const token = await auth.currentUser.getIdToken(true);
                    headers['Authorization'] = `Bearer ${token}`;
                }
            } catch (e) { /* continue without token */ }

            const response = await fetch(buildApiUrl(`/stores/${store.id}`), {
                method: 'PUT',
                body: data,
                headers
            });

            if (response.ok) {
                Swal.fire({
                    icon: 'success',
                    title: 'تم الحفظ',
                    text: 'تم تحديث معلومات المتجر بنجاح',
                    timer: 1500,
                    showConfirmButton: false
                });
                if (onUpdate) onUpdate();
            } else {
                throw new Error('Failed to update');
            }
        } catch (error) {
            Swal.fire('خطأ', 'حدثت مشكلة أثناء الحفظ', 'error');
            console.error(error);
        } finally {
            setSaving(false);
        }
    };

    return (
        <div className="profile-editor fade-in">
            <div className="section-header">
                <h2>إعدادات المتجر</h2>
                <p>أكمل ملفك ليظهر متجرك بشكل أفضل في نتائج البحث.</p>
            </div>

            {/* Profile Completeness Indicator */}
            <div className="completeness-card" style={{
                background: 'var(--surface)',
                padding: '1.25rem',
                borderRadius: 'var(--radius)',
                marginBottom: '1.5rem',
                border: '1px solid var(--border)'
            }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem' }}>
                    <span style={{ fontWeight: 600 }}>اكتمال الملف</span>
                    <span style={{
                        background: completeness.percent === 100 ? 'var(--success)' : 'var(--primary)',
                        color: 'white',
                        padding: '0.25rem 0.75rem',
                        borderRadius: '20px',
                        fontSize: '0.9rem',
                        fontWeight: 600
                    }}>{completeness.percent}%</span>
                </div>
                <div style={{ height: '8px', background: 'var(--background-alt)', borderRadius: '4px', overflow: 'hidden' }}>
                    <div style={{
                        width: `${completeness.percent}%`,
                        height: '100%',
                        background: completeness.percent === 100 ? 'var(--success)' : 'linear-gradient(90deg, var(--primary), var(--secondary))',
                        transition: 'width 0.5s ease'
                    }} />
                </div>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem', marginTop: '0.75rem' }}>
                    {completeness.checks.map((check, i) => (
                        <span key={i} style={{
                            display: 'flex', alignItems: 'center', gap: '0.25rem',
                            fontSize: '0.8rem', color: check.complete ? 'var(--success)' : 'var(--text-secondary)'
                        }}>
                            {check.complete ? <FaCheckCircle /> : '○'} {check.label}
                        </span>
                    ))}
                </div>
            </div>

            <form onSubmit={handleSave} className="profile-grid">
                <div className="profile-card basic-info">
                    <h3>المعلومات الأساسية</h3>

                    {/* Banner Upload */}
                    <div className="banner-upload-section" style={{
                        backgroundImage: `url(${bannerPreview || '/placeholder-banner.jpg'})`,
                        backgroundSize: 'cover',
                        backgroundPosition: 'center',
                        height: '150px',
                        borderRadius: '12px',
                        position: 'relative',
                        marginBottom: '2rem',
                        border: '2px dashed #cbd5e1'
                    }}>
                        <label htmlFor="banner-upload" style={{
                            position: 'absolute', bottom: '10px', right: '10px',
                            background: 'rgba(0,0,0,0.6)', color: 'white',
                            padding: '8px 12px', borderRadius: '8px', cursor: 'pointer',
                            display: 'flex', alignItems: 'center', gap: '5px'
                        }}>
                            <FaCamera /> تغيير الغلاف
                        </label>
                        <input type="file" id="banner-upload" hidden onChange={(e) => handleFileChange(e, 'banner')} accept="image/*" />
                    </div>

                    <div style={{ display: 'flex', gap: '1.5rem', marginBottom: '1.5rem' }}>
                        {/* Logo Upload */}
                        <div className="logo-upload-section" style={{ position: 'relative' }}>
                            <div style={{
                                width: '100px', height: '100px', borderRadius: '50%',
                                overflow: 'hidden', border: '4px solid white',
                                boxShadow: '0 4px 6px rgba(0,0,0,0.1)', marginTop: '-50px',
                                background: '#f8fafc'
                            }}>
                                <img src={logoPreview || '/placeholder-logo.png'} alt="Logo" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                            </div>
                            <label htmlFor="logo-upload" style={{
                                position: 'absolute', bottom: '0', right: '0',
                                background: '#202644', color: 'white',
                                width: '32px', height: '32px', borderRadius: '50%',
                                display: 'flex', alignItems: 'center', justifyContent: 'center',
                                cursor: 'pointer', border: '2px solid white'
                            }}>
                                <FaCamera size={14} />
                            </label>
                            <input type="file" id="logo-upload" hidden onChange={(e) => handleFileChange(e, 'logo')} accept="image/*" />
                        </div>

                        <div style={{ flex: 1 }}>
                            <div className="form-group">
                                <label>اسم المتجر</label>
                                <input
                                    type="text"
                                    name="name"
                                    value={formData.name}
                                    onChange={handleChange}
                                    placeholder="اسم المتجر"
                                />
                            </div>
                        </div>
                    </div>

                    {/* Store Type Selection */}
                    <div className="form-group" style={{ marginBottom: '1.5rem' }}>
                        <label>نوع النشاط</label>
                        <div style={{ display: 'flex', gap: '1rem', marginTop: '0.5rem' }}>
                            <button
                                type="button"
                                onClick={() => setFormData({ ...formData, store_type: 'physical' })}
                                style={{
                                    flex: 1,
                                    padding: '0.75rem',
                                    borderRadius: '12px',
                                    border: formData.store_type === 'physical' ? '2px solid var(--primary)' : '1px solid var(--border)',
                                    background: formData.store_type === 'physical' ? 'hsla(230, 75%, 56%, 0.1)' : 'transparent',
                                    color: formData.store_type === 'physical' ? 'var(--primary)' : 'var(--text-secondary)',
                                    cursor: 'pointer',
                                    fontWeight: 600,
                                    transition: 'all 0.2s',
                                    display: 'flex',
                                    flexDirection: 'column',
                                    alignItems: 'center',
                                    gap: '4px'
                                }}
                            >
                                <span style={{ fontSize: '1.2rem' }}>🏪</span>
                                محل تجاري
                            </button>
                            <button
                                type="button"
                                onClick={() => setFormData({ ...formData, store_type: 'online' })}
                                style={{
                                    flex: 1,
                                    padding: '0.75rem',
                                    borderRadius: '12px',
                                    border: formData.store_type === 'online' ? '2px solid var(--primary)' : '1px solid var(--border)',
                                    background: formData.store_type === 'online' ? 'hsla(230, 75%, 56%, 0.1)' : 'transparent',
                                    color: formData.store_type === 'online' ? 'var(--primary)' : 'var(--text-secondary)',
                                    cursor: 'pointer',
                                    fontWeight: 600,
                                    transition: 'all 0.2s',
                                    display: 'flex',
                                    flexDirection: 'column',
                                    alignItems: 'center',
                                    gap: '4px'
                                }}
                            >
                                <span style={{ fontSize: '1.2rem' }}>🌐</span>
                                صفحة أونلاين
                            </button>
                        </div>
                    </div>

                    {/* Location Fields - Governorate & Area */}
                    <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem', marginBottom: '1rem' }}>
                        <div className="form-group">
                            <label>المحافظة <span style={{ color: 'var(--danger)' }}>*</span></label>
                            <select
                                name="governorate"
                                value={formData.governorate}
                                onChange={handleChange}
                                required
                                style={{ width: '100%' }}
                            >
                                {GOVERNORATES.map(g => (
                                    <option key={g.value} value={g.value}>{g.label}</option>
                                ))}
                            </select>
                        </div>
                        <div className="form-group">
                            <label>المنطقة / الحي (اختياري)</label>
                            <input
                                type="text"
                                name="area"
                                value={formData.area}
                                onChange={handleChange}
                                placeholder="مثال: الصويفية، وسط البلد..."
                            />
                        </div>
                    </div>

                    <div className="form-group">
                        <label>نبذة عن المتجر</label>
                        <textarea
                            name="description"
                            value={formData.description}
                            onChange={handleChange}
                            rows="4"
                            placeholder="اكتب وصفاً جذاباً لمتجرك..."
                        />
                    </div>

                    <div className="social-links">
                        <h4>روابط التواصل</h4>
                        <div className="input-with-icon">
                            <FaWhatsapp className="icon whatsapp" />
                            <input
                                type="text"
                                name="whatsapp_phone"
                                value={formData.whatsapp_phone}
                                onChange={handleChange}
                                placeholder="رقم الواتساب (مثال: 9627xxxxx)"
                            />
                        </div>
                        <div className="input-with-icon">
                            <FaInstagram className="icon instagram" />
                            <input
                                type="text"
                                name="instagram_link"
                                value={formData.instagram_link}
                                onChange={handleChange}
                                placeholder="رابط انستجرام"
                            />
                        </div>
                        <div className="input-with-icon">
                            <FaFacebook className="icon facebook" />
                            <input
                                type="text"
                                name="facebook_link"
                                value={formData.facebook_link}
                                onChange={handleChange}
                                placeholder="رابط فيسبوك"
                            />
                        </div>
                        {formData.store_type !== 'online' && (
                            <div className="input-with-icon">
                                <FaMapMarkerAlt className="icon" style={{ color: '#ea4335' }} />
                                <input
                                    type="text"
                                    name="location_url"
                                    value={formData.location_url}
                                    onChange={handleChange}
                                    placeholder="رابط الموقع (Google Maps)"
                                />
                            </div>
                        )}
                    </div>

                    <button disabled={saving} className="btn-primary full-width">
                        {saving ? 'جاري الحفظ...' : <><FaSave /> حفظ التغييرات</>}
                    </button>
                    <p className="note" style={{ marginTop: '1rem', color: '#666', fontSize: '0.9rem' }}>* التغييرات تنعكس فوراً على صفحة متجرك.</p>
                </div>


                <div className="profile-card hours-card">
                    {formData.store_type !== 'online' && (
                        <>
                            <h3><FaClock /> أوقات الدوام</h3>
                            <p>حدد الأوقات التي يكون فيها متجرك مفتوحاً لاستقبال الزبائن.</p>
                            <button type="button" className="btn-secondary" onClick={() => navigate('/store-hours')}>
                                تعديل أوقات الدوام
                            </button>

                            <div className="divider"></div>
                        </>
                    )}

                    <h3>العروض والخصومات</h3>
                    <p>أضف عروضاً خاصة لجذب المزيد من الزبائن.</p>
                    <button type="button" className="btn-secondary" onClick={() => navigate('/store-offers')}>
                        إدارة العروض
                    </button>
                </div>
            </form>
        </div>
    );
};

export default StoreProfileEditor;

