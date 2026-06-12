import React, { useState, useEffect, useCallback } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import {
    FaMapMarkerAlt, FaGlobe, FaChevronLeft, FaChevronRight,
    FaCheckCircle, FaStore, FaImage, FaEdit, FaArrowRight,
    FaCalendarAlt, FaWhatsapp, FaInstagram, FaFacebook, FaLink
} from 'react-icons/fa';
import { useAdmin } from '../../../context/AdminContext';
import Wizard from '../shared/Wizard';
import WorkingHoursInput from '../../WorkingHoursInput';
import Swal from 'sweetalert2';
import { getApiErrorMessage } from '../../../utils/apiErrors';
import PasswordField from '../../PasswordField';
import './StoreFormTab.css';

const EMPTY_FORM = {
    name: '', name_ar: '', phone: '', whatsapp_phone: '',
    instagram_link: '', facebook_link: '', location_url: '',
    storeType: 'physical', workingHours: {}, deliveryCities: [],
    category: 'الملابس', location: '', description: '',
    email: '', password: '', package: 'standard',
    subscription_months: 1,
};

const DEFAULT_CATEGORIES = [
    { id: 'الملابس',           name_ar: 'الملابس' },
    { id: 'العطور',            name_ar: 'العطور' },
    { id: 'مستلزمات التجميل', name_ar: 'مستلزمات التجميل' },
    { id: 'الهدايا',           name_ar: 'الهدايا' },
    { id: 'الحقائب',           name_ar: 'الحقائب' },
    { id: 'الأحذية',           name_ar: 'الأحذية' },
];

const JORDAN_CITIES = ['عمان','الزرقاء','إربد','العقبة','السلط','مادبا','جرش','عجلون','المفرق','الكرك','الطفيلة','معان'];

export default function StoreFormTab() {
    const location  = useLocation();
    const navigate  = useNavigate();
    const { fetchWithAuth, API_BASE, fetchStores } = useAdmin();

    const editId = new URLSearchParams(location.search).get('editId');
    const isEdit = Boolean(editId);

    const [step,            setStep]            = useState(0);
    const [loading,         setLoading]         = useState(false);
    const [loadingStore,    setLoadingStore]     = useState(false);
    const [storeCategories, setStoreCategories] = useState(DEFAULT_CATEGORIES);
    const [formData,        setFormData]        = useState(EMPTY_FORM);
    const [logoFile,        setLogoFile]        = useState(null);
    const [bannerFile,      setBannerFile]      = useState(null);
    const [existingLogo,    setExistingLogo]    = useState(null);
    const [existingBanner,  setExistingBanner]  = useState(null);

    // ── Load categories ─────────────────────────────────────────────────────
    useEffect(() => {
        fetch(`${API_BASE}/categories/store-types`)
            .then(r => r.ok ? r.json() : null)
            .then(data => { if (Array.isArray(data) && data.length) setStoreCategories(data); })
            .catch(() => {});
    }, [API_BASE]);

    // ── Load store data when editing ────────────────────────────────────────
    const loadStore = useCallback(async () => {
        if (!editId) return;
        setLoadingStore(true);
        try {
            const res = await fetchWithAuth(`${API_BASE}/stores/${editId}`);
            if (!res?.ok) throw new Error('فشل تحميل بيانات المتجر');
            const json = await res.json();
            const s = json.store || json;

            setFormData({
                name:              s.name              || '',
                name_ar:           s.name_ar           || '',
                phone:             s.phone             || '',
                whatsapp_phone:    s.whatsapp_phone    || '',
                instagram_link:    s.instagram_link    || '',
                facebook_link:     s.facebook_link     || '',
                location_url:      s.location_url      || '',
                storeType:         s.store_type        || 'physical',
                workingHours:      s.working_hours     || {},
                deliveryCities:    s.delivery_cities   || [],
                category:          s.category          || 'الملابس',
                location:          s.location          || '',
                description:       s.description       || '',
                email:             s.email             || '',
                password:          '',
                package:           s.package           || 'standard',
                subscription_months: 1,
            });
            setExistingLogo(s.logoUrl   || s.logo_url   || null);
            setExistingBanner(s.bannerUrl || s.banner_url || null);
        } catch (e) {
            Swal.fire('خطأ', e.message, 'error');
        } finally {
            setLoadingStore(false);
        }
    }, [editId, fetchWithAuth, API_BASE]);

    useEffect(() => { loadStore(); }, [loadStore]);

    // ── Helpers ─────────────────────────────────────────────────────────────
    const handleChange = (e) => {
        const { name, value } = e.target;
        setFormData(prev => ({ ...prev, [name]: value }));
    };

    const handleCityToggle = (city) => {
        setFormData(prev => {
            const cities = prev.deliveryCities || [];
            return {
                ...prev,
                deliveryCities: cities.includes(city)
                    ? cities.filter(c => c !== city)
                    : [...cities, city],
            };
        });
    };

    // ── Validation ───────────────────────────────────────────────────────────
    const validateStep = (currentStep) => {
        if (currentStep === 0) {
            if (!formData.name.trim())     return 'يرجى إدخال اسم المتجر بالإنجليزية';
            if (!formData.category)        return 'يرجى اختيار القسم';
        }
        if (currentStep === 1 && formData.storeType === 'physical') {
            if (!formData.location)        return 'يرجى اختيار المدينة الرئيسية';
        }
        if (currentStep === 2 && !isEdit) {
            if (!formData.email.trim())    return 'يرجى إدخال البريد الإلكتروني';
            if (!formData.password.trim()) return 'يرجى إدخال كلمة المرور';
            if (formData.password.length < 6) return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
        }
        if (currentStep === 3 && !isEdit) {
            if (!logoFile)                 return 'يرجى اختيار شعار المتجر (مطلوب)';
        }
        return null;
    };

    const handleNext = () => {
        const error = validateStep(step);
        if (error) { Swal.fire('تنبيه', error, 'warning'); return; }
        setStep(s => s + 1);
    };

    // ── Submit ───────────────────────────────────────────────────────────────
    const handleSubmit = async () => {
        const error = validateStep(step);
        if (error) { Swal.fire('تنبيه', error, 'warning'); return; }

        setLoading(true);
        try {
            const fd = new FormData();

            if (isEdit) {
                // Only send changed / filled fields for update
                const textMap = {
                    name:           formData.name,
                    name_ar:        formData.name_ar,
                    phone:          formData.phone,
                    whatsapp_phone: formData.whatsapp_phone,
                    instagram_link: formData.instagram_link,
                    facebook_link:  formData.facebook_link,
                    location_url:   formData.location_url,
                    description:    formData.description,
                    category:       formData.category,
                    package:        formData.package,
                    store_type:     formData.storeType,
                    governorate:    formData.location,
                };
                Object.entries(textMap).forEach(([k, v]) => { if (v !== undefined && v !== null) fd.append(k, v); });
                fd.append('working_hours',   JSON.stringify(formData.workingHours));
                fd.append('delivery_cities', JSON.stringify(formData.deliveryCities));
                if (formData.subscription_months > 0) fd.append('subscription_months', formData.subscription_months);
                if (logoFile)   fd.append('logo',   logoFile);
                if (bannerFile) fd.append('banner', bannerFile);
            } else {
                // Create: send all fields
                Object.keys(formData).forEach(key => {
                    if (key === 'workingHours')    { fd.append('working_hours',   JSON.stringify(formData[key])); return; }
                    if (key === 'deliveryCities')  { fd.append('delivery_cities', JSON.stringify(formData[key])); return; }
                    if (key === 'storeType')        { fd.append('store_type', formData[key]); return; }
                    if (key === 'subscription_months') return; // not used on create
                    fd.append(key, formData[key]);
                });
                fd.append('image', logoFile);
                if (bannerFile) fd.append('banner', bannerFile);
            }

            const url    = isEdit ? `${API_BASE}/stores/${editId}` : `${API_BASE}/stores`;
            const method = isEdit ? 'PUT' : 'POST';
            const res    = await fetchWithAuth(url, { method, body: fd });

            if (!res) return;

            if (res.ok) {
                Swal.fire({
                    icon: 'success',
                    title: isEdit ? 'تم التحديث' : 'تم الإنشاء',
                    text:  isEdit ? 'تم حفظ التعديلات بنجاح!' : 'تم إنشاء المتجر بنجاح!',
                    timer: 2000, showConfirmButton: false,
                });
                fetchStores();
                if (isEdit) {
                    navigate('/adminpage?tab=manage-stores');
                } else {
                    setStep(0);
                    setFormData(EMPTY_FORM);
                    setLogoFile(null);
                    setBannerFile(null);
                }
            } else {
                const err = await res.json().catch(() => ({}));
                throw new Error(getApiErrorMessage(err, 'فشل الحفظ'));
            }
        } catch (e) {
            Swal.fire('خطأ', e.message, 'error');
        } finally {
            setLoading(false);
        }
    };

    // ── Steps config ─────────────────────────────────────────────────────────
    const steps = [
        { title: 'معلومات عامة' },
        { title: 'الموقع والدوام' },
        { title: isEdit ? 'الباقة والاشتراك' : 'الحساب والباقة' },
        { title: 'الصور والإنهاء' },
    ];

    if (loadingStore) {
        return (
            <div className="store-form-tab">
                <div className="loading-store-msg">
                    <div className="spinner" />
                    جاري تحميل بيانات المتجر...
                </div>
            </div>
        );
    }

    // ── Render ───────────────────────────────────────────────────────────────
    return (
        <div className="store-form-tab">
            {/* Edit Mode Banner */}
            {isEdit && (
                <div className="edit-mode-banner">
                    <FaEdit className="edit-icon" />
                    <div>
                        <span className="edit-label">وضع التعديل</span>
                        <span className="edit-store-name">{formData.name_ar || formData.name}</span>
                    </div>
                    <button className="back-btn" onClick={() => navigate('/adminpage?tab=manage-stores')}>
                        <FaArrowRight /> العودة للقائمة
                    </button>
                </div>
            )}

            <Wizard steps={steps} currentStep={step} onStepClick={setStep}>
                <div className="wizard-step-content">

                    {/* ── Step 0: General Info ─────────────────────────────── */}
                    {step === 0 && (
                        <div className="form-grid">
                            <div className="form-group">
                                <label>اسم المتجر (English) <span className="req">*</span></label>
                                <input name="name" value={formData.name} onChange={handleChange} placeholder="Store Name" />
                            </div>
                            <div className="form-group">
                                <label>اسم المتجر (بالعربي)</label>
                                <input name="name_ar" value={formData.name_ar} onChange={handleChange} placeholder="اسم المتجر" />
                            </div>
                            <div className="form-group">
                                <label>القسم <span className="req">*</span></label>
                                <select name="category" value={formData.category} onChange={handleChange}>
                                    {storeCategories.map(c => (
                                        <option key={c.id} value={c.name_ar}>{c.name_ar}</option>
                                    ))}
                                </select>
                            </div>
                            <div className="form-group">
                                <label>رقم الهاتف</label>
                                <input name="phone" value={formData.phone} onChange={handleChange} placeholder="079xxxxxxx" />
                            </div>
                            <div className="form-group">
                                <label><FaWhatsapp style={{color:'#25D366'}} /> واتساب</label>
                                <input name="whatsapp_phone" value={formData.whatsapp_phone} onChange={handleChange} placeholder="079xxxxxxx" />
                            </div>
                            <div className="form-group">
                                <label><FaInstagram style={{color:'#E1306C'}} /> إنستغرام</label>
                                <input name="instagram_link" value={formData.instagram_link} onChange={handleChange} placeholder="https://instagram.com/..." />
                            </div>
                            <div className="form-group">
                                <label><FaFacebook style={{color:'#1877F2'}} /> فيسبوك</label>
                                <input name="facebook_link" value={formData.facebook_link} onChange={handleChange} placeholder="https://facebook.com/..." />
                            </div>
                            {formData.storeType === 'physical' && (
                            <div className="form-group">
                                <label><FaLink /> رابط Google Maps</label>
                                <input name="location_url" value={formData.location_url} onChange={handleChange} placeholder="https://maps.google.com/..." />
                            </div>
                            )}
                            <div className="form-group full-width">
                                <label>وصف المتجر</label>
                                <textarea name="description" value={formData.description} onChange={handleChange} placeholder="اكتب وصفاً قصيراً وجذاباً للمتجر..." rows={3} />
                            </div>
                        </div>
                    )}

                    {/* ── Step 1: Location & Hours ──────────────────────────── */}
                    {step === 1 && (
                        <div className="form-grid">
                            <div className="form-group full-width">
                                <label>نوع المتجر</label>
                                <div className="type-selector">
                                    <div className={`type-card ${formData.storeType === 'physical' ? 'active' : ''}`} onClick={() => setFormData(p => ({...p, storeType: 'physical'}))}>
                                        <FaMapMarkerAlt /> <span>محل تجاري</span>
                                    </div>
                                    <div className={`type-card ${formData.storeType === 'online' ? 'active' : ''}`} onClick={() => setFormData(p => ({...p, storeType: 'online'}))}>
                                        <FaGlobe /> <span>صفحة أونلاين</span>
                                    </div>
                                </div>
                            </div>

                            <div className="form-group">
                                <label>
                                    المدينة الرئيسية
                                    {formData.storeType === 'physical'
                                        ? <span className="req"> *</span>
                                        : <span className="optional"> (اختياري للمتجر الأونلاين)</span>
                                    }
                                </label>
                                <select name="location" value={formData.location} onChange={handleChange}>
                                    <option value="">اختر المدينة</option>
                                    {JORDAN_CITIES.map(c => <option key={c} value={c}>{c}</option>)}
                                </select>
                            </div>

                            <div className="form-group full-width">
                                {formData.storeType === 'physical' ? (
                                    <WorkingHoursInput
                                        value={formData.workingHours}
                                        onChange={val => setFormData(p => ({...p, workingHours: val}))}
                                    />
                                ) : (
                                    <div className="cities-selector">
                                        <label>مدن التوصيل</label>
                                        <div className="cities-grid">
                                            {JORDAN_CITIES.map(c => (
                                                <button
                                                    key={c}
                                                    type="button"
                                                    className={`city-tag ${formData.deliveryCities.includes(c) ? 'active' : ''}`}
                                                    onClick={() => handleCityToggle(c)}
                                                >
                                                    {c}
                                                </button>
                                            ))}
                                        </div>
                                    </div>
                                )}
                            </div>
                        </div>
                    )}

                    {/* ── Step 2: Account / Package ────────────────────────── */}
                    {step === 2 && (
                        <div className="form-grid">
                            {!isEdit && (
                                <>
                                    <div className="form-group">
                                        <label>البريد الإلكتروني <span className="req">*</span></label>
                                        <input type="email" name="email" value={formData.email} onChange={handleChange} placeholder="store@example.com" />
                                    </div>
                                    <div className="form-group">
                                        <label htmlFor="store-form-password">كلمة المرور <span className="req">*</span></label>
                                        <PasswordField
                                            id="store-form-password"
                                            name="password"
                                            value={formData.password}
                                            onChange={handleChange}
                                            placeholder="••••••••"
                                            autoComplete="new-password"
                                            required
                                        />
                                    </div>
                                </>
                            )}

                            {isEdit && (
                                <div className="form-group full-width">
                                    <label><FaCalendarAlt /> تمديد الاشتراك (أشهر)</label>
                                    <div className="months-selector">
                                        {[1, 3, 6, 12].map(m => (
                                            <div
                                                key={m}
                                                className={`month-card ${formData.subscription_months === m ? 'active' : ''}`}
                                                onClick={() => setFormData(p => ({...p, subscription_months: m}))}
                                            >
                                                <span className="months-num">{m}</span>
                                                <span className="months-label">{m === 1 ? 'شهر' : m === 12 ? 'سنة' : 'أشهر'}</span>
                                            </div>
                                        ))}
                                    </div>
                                    <p className="hint">اختر "1 شهر" إذا لم تريد تمديد الاشتراك الآن</p>
                                </div>
                            )}

                            <div className="form-group full-width">
                                <label>حزمة الاشتراك</label>
                                <div className="package-selector">
                                    {['standard', 'pro', 'premium'].map(pkg => (
                                        <div
                                            key={pkg}
                                            className={`pkg-card ${formData.package === pkg ? 'active' : ''}`}
                                            onClick={() => setFormData(p => ({...p, package: pkg}))}
                                        >
                                            <span className="pkg-name">{pkg.toUpperCase()}</span>
                                            {formData.package === pkg && <FaCheckCircle className="check" />}
                                        </div>
                                    ))}
                                </div>
                            </div>
                        </div>
                    )}

                    {/* ── Step 3: Images ───────────────────────────────────── */}
                    {step === 3 && (
                        <div className="form-grid">
                            <div className="form-group">
                                <label>
                                    شعار المتجر (Logo)
                                    {!isEdit && <span className="req"> *</span>}
                                    {isEdit && <span className="optional"> (اختياري - اترك فارغاً للإبقاء على الحالي)</span>}
                                </label>
                                {isEdit && existingLogo && !logoFile && (
                                    <div className="current-image-preview">
                                        <img src={existingLogo} alt="الشعار الحالي" />
                                        <span>الشعار الحالي</span>
                                    </div>
                                )}
                                <div className="upload-box" onClick={() => document.getElementById('logo-up').click()}>
                                    {logoFile
                                        ? <><FaCheckCircle style={{color:'#27ae60'}}/> <span className="file-name">{logoFile.name}</span></>
                                        : <><FaImage /> <span>{isEdit ? 'تغيير الشعار' : 'اختر شعار (مطلوب)'}</span></>
                                    }
                                    <input id="logo-up" type="file" accept="image/*" hidden onChange={e => setLogoFile(e.target.files[0])} />
                                </div>
                            </div>

                            <div className="form-group">
                                <label>
                                    صورة الغلاف (Banner)
                                    <span className="optional"> (اختياري)</span>
                                </label>
                                {isEdit && existingBanner && !bannerFile && (
                                    <div className="current-image-preview wide">
                                        <img src={existingBanner} alt="الغلاف الحالي" />
                                        <span>الغلاف الحالي</span>
                                    </div>
                                )}
                                <div className="upload-box" onClick={() => document.getElementById('banner-up').click()}>
                                    {bannerFile
                                        ? <><FaCheckCircle style={{color:'#27ae60'}}/> <span className="file-name">{bannerFile.name}</span></>
                                        : <><FaImage /> <span>اختر غلاف</span></>
                                    }
                                    <input id="banner-up" type="file" accept="image/*" hidden onChange={e => setBannerFile(e.target.files[0])} />
                                </div>
                            </div>

                            <div className="summary-card full-width">
                                <FaStore />
                                <div>
                                    <h4>{isEdit ? 'جاهز لحفظ التعديلات؟' : 'جاهز للبدء؟'}</h4>
                                    <p>
                                        {isEdit
                                            ? `سيتم تحديث بيانات متجر "${formData.name_ar || formData.name}".`
                                            : `سيتم إنشاء متجر باسم "${formData.name_ar || formData.name}" وإرسال بيانات دخول للبريد الإلكتروني.`
                                        }
                                    </p>
                                </div>
                            </div>
                        </div>
                    )}
                </div>

                {/* ── Wizard Actions ─────────────────────────────────────── */}
                <div className="wizard-actions">
                    {step > 0 && (
                        <button className="nav-btn prev" onClick={() => setStep(s => s - 1)}>
                            <FaChevronRight /> السابق
                        </button>
                    )}
                    {step < steps.length - 1 ? (
                        <button className="nav-btn next" onClick={handleNext}>
                            التالي <FaChevronLeft />
                        </button>
                    ) : (
                        <button className="nav-btn submit" onClick={handleSubmit} disabled={loading}>
                            {loading
                                ? 'جاري الحفظ...'
                                : isEdit ? 'حفظ التعديلات' : 'إنشاء المتجر وحفظ البيانات'
                            }
                        </button>
                    )}
                </div>
            </Wizard>
        </div>
    );
}
