import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { auth } from '../firebase';
import { FaStore, FaMapMarkerAlt, FaTag, FaUser, FaHeart, FaCog, FaHistory, FaTrash, FaHeartBroken, FaEdit, FaTimes, FaSave, FaCamera, FaEye, FaEyeSlash, FaLock, FaMinus, FaUserMinus } from 'react-icons/fa';
import './UserProfilePage.css';
import StoreCard from '../components/StoreCard';
import ProductCard from '../components/ProductCard';
import SkeletonCard from '../components/SkeletonCard';
import SkeletonStoreCard from '../components/SkeletonStoreCard';
import Swal from 'sweetalert2';
import { buildApiUrl } from '../api';
import { getFreshToken } from '../session';
import { getApiErrorMessage } from '../utils/apiErrors';
import { removeFromFavorites } from '../services/favoritesApi';
import EnableNotificationsButton from '../components/EnableNotificationsButton';

export default function UserProfilePage({ user }) {
  const [activeTab, setActiveTab] = useState('favorites');
  const [followedStores, setFollowedStores] = useState([]);
  const [favoriteProducts, setFavoriteProducts] = useState([]);
  const [loading, setLoading] = useState(true);

  // Edit Profile State
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [profileForm, setProfileForm] = useState({
    name: '',
    phone: ''
  });

  // Password Change State
  const [isPasswordModalOpen, setIsPasswordModalOpen] = useState(false);
  const [passwordForm, setPasswordForm] = useState({
    currentPassword: '',
    newPassword: '',
    confirmPassword: ''
  });
  const [visibility, setVisibility] = useState({
    current: false,
    new: false,
    confirm: false
  });
  const [strength, setStrength] = useState({ score: 0, label: '', color: '#e2e8f0' });

  useEffect(() => {
    if (user) {
      setProfileForm({
        name: user.name || '',
        phone: user.phone || ''
      });
    }
  }, [user]);

  useEffect(() => {
    const fetchProfileData = async () => {
      if (!user) return;

      try {
        const userId = user.uid || user.localId;

        // Fetch User Details (to get phone number if exists)
        let userRes = await fetch(buildApiUrl(`/users/${userId}`));

        // If user not found (404), try to sync/create them in backend
        if (userRes.status === 404) {
          try {
            await fetch(buildApiUrl('/users/add'), {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                ...(user.token ? { 'Authorization': `Bearer ${user.token}` } : {})
              },
              body: JSON.stringify({
                id: userId,
                name: user.name || user.email,
                email: user.email,
                role: user.position || 'user'
              })
            });
            // Retry fetch after sync
            userRes = await fetch(buildApiUrl(`/users/${userId}`));
          } catch (err) {
            console.warn("Auto-sync user failed:", err);
          }
        }

        if (userRes.ok) {
          const data = await userRes.json();
          const userData = data.user || {};
          setProfileForm(prev => ({
            ...prev,
            name: userData.name || prev.name,
            phone: userData.phone || prev.phone
          }));
        }

        const token = await getFreshToken();
        if (token) {
          const favRes = await fetch(buildApiUrl('/favorites'), {
            headers: { Authorization: `Bearer ${token}` },
          });
          if (favRes.ok) {
            const favData = await favRes.json();
            setFavoriteProducts(favData.favorites || []);
          }
        }

        // Optimizing: Use new Backend Endpoint for Following (Getting stores)
        const followingRes = await fetch(buildApiUrl(`/users/${userId}/following`));
        if (followingRes.ok) {
          const followData = await followingRes.json();
          setFollowedStores(followData.following || []);
        }

      } catch (error) {
        console.error("Error fetching profile data:", error);
      } finally {
        setLoading(false);
      }
    };

    if (user) fetchProfileData();
  }, [user]);

  // --- Handlers ---

  const handleTabChange = (tab) => {
    setActiveTab(tab);
  };

  const handleUnfollowStore = (e, storeId) => {
    e.preventDefault();
    e.stopPropagation();

    Swal.fire({
      title: 'إلغاء المتابعة؟',
      text: "هل أنت متأكد من إلغاء متابعة هذا المتجر؟",
      icon: 'warning',
      showCancelButton: true,
      confirmButtonColor: '#ef4444',
      cancelButtonColor: '#6b7280',
      confirmButtonText: 'نعم، إلغاء',
      cancelButtonText: 'تراجع'
    }).then(async (result) => {
      if (result.isConfirmed) {
        // Optimistic UI Update
        setFollowedStores(prev => prev.filter(store => store.id !== storeId));

        try {
          const userId = user.uid || user.localId;
          // Use API to unfollow
          const response = await fetch(buildApiUrl(`/users/${userId}/following/${storeId}`), {
            method: 'DELETE'
          });

          if (!response.ok) {
            throw new Error('Failed to unfollow store');
          }

          Swal.fire('تم!', 'تم إلغاء المتابعة بنجاح.', 'success');
        } catch (error) {
          console.error("Error unfollowing store:", error);
          // Rollback on error
          setFollowedStores(prev => [...prev, { id: storeId }]);
          Swal.fire('خطأ', 'حدث خطأ أثناء إلغاء المتابعة', 'error');
        }
      }
    });
  };

  const handleRemoveFavorite = async (e, productId) => {
    e.preventDefault();
    e.stopPropagation();

    // Optimistic UI Update
    setFavoriteProducts(prev => prev.filter(p => p.id !== productId));

    // Show Toast
    const Toast = Swal.mixin({
      toast: true,
      position: 'top-end',
      showConfirmButton: false,
      timer: 3000,
      timerProgressBar: true,
    });
    Toast.fire({
      icon: 'success',
      title: 'تم حذف المنتج من المفضلة'
    });

    try {
      const userId = user.uid || user.localId;
      // Use API to remove from favorites
      await removeFromFavorites(userId, productId);
    } catch (error) {
      console.error("Error deleting favorite:", error);
      // Rollback on error
      Swal.fire({
        icon: 'error',
        title: 'خطأ',
        text: 'فشل في حذف المنتج من المفضلة',
        timer: 2000,
        showConfirmButton: false
      });
    }
  };

  const handleProfileUpdate = async (e) => {
    e.preventDefault();
    if (!user) return;

    const userId = user.uid || user.localId;

    try {
      const payload = {};
      if (profileForm.name) payload.name = profileForm.name;
      if (profileForm.phone) payload.phone = profileForm.phone;

      const authToken = await getFreshToken();
      if (!authToken) {
        Swal.fire('تنبيه', 'يرجى تسجيل الدخول', 'warning');
        return;
      }

      const response = await fetch(buildApiUrl(`/users/${userId}`), {
        method: 'PUT',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${authToken}`,
        },
        body: JSON.stringify(payload),
      });

      if (response.ok) {
        setIsEditModalOpen(false);
        Swal.fire({
          icon: 'success',
          title: 'تم الحفظ',
          text: 'تم تحديث بيانات الملف الشخصي بنجاح',
          timer: 2000,
          showConfirmButton: false
        });

        // Update local storage
        const updatedUser = { ...user, name: profileForm.name, phone: profileForm.phone };
        localStorage.setItem('waynoh_session', JSON.stringify(updatedUser));

        // Reset password field in state
        setProfileForm(prev => ({ ...prev, password: '' }));

      } else {
        const data = await response.json().catch(() => ({}));
        throw new Error(getApiErrorMessage(data, 'فشل تحديث الملف الشخصي'));
      }
    } catch (error) {
      console.error("Error updating profile:", error);
      Swal.fire('خطأ', error.message || 'فشل تحديث الملف الشخصي. يرجى المحاولة لاحقاً', 'error');
    }
  };

  const calculateStrength = (pwd) => {
    let score = 0;
    if (!pwd) return { score: 0, label: '', color: '#e2e8f0' };
    if (pwd.length > 5) score++;
    if (/[a-zA-Z]/.test(pwd) && /[0-9]/.test(pwd)) score++;
    if (/[^a-zA-Z0-9]/.test(pwd)) score++;
    if (pwd.length > 8) score++;

    const labels = ['', 'ضعيفة', 'متوسطة', 'قوية', 'ممتازة'];
    const colors = ['#e2e8f0', '#ef4444', '#f59e0b', '#10b981', '#059669'];
    return { score, label: labels[score], color: colors[score] };
  };

  const onPasswordChange = (e) => {
    const { name, value } = e.target;
    setPasswordForm(prev => ({ ...prev, [name]: value }));
    if (name === 'newPassword') {
      setStrength(calculateStrength(value));
    }
  };

  // OTP Reset State
  const [resetStep, setResetStep] = useState(1);
  const [resetCode, setResetCode] = useState('');
  const API_URL = buildApiUrl('');

  const handleSendResetCode = async () => {
    setLoading(true);
    try {
      const res = await fetch(`${API_URL}/auth/forgot-password`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: user.email })
      });
      if (res.ok) {
        Swal.fire({
          icon: 'success',
          title: 'تم الإرسال',
          text: `تم إرسال الرمز إلى ${user.email}`,
          timer: 2000,
          showConfirmButton: false
        });
        setResetStep(2);
      } else {
        const data = await res.json().catch(() => ({}));
        throw new Error(getApiErrorMessage(data, 'فشل إرسال الرمز'));
      }
    } catch (error) {
      Swal.fire('خطأ', error.message || 'فشل في إرسال الرمز', 'error');
    } finally {
      setLoading(false);
    }
  };

  const handleVerifyResetCode = async () => {
    setLoading(true);
    try {
      const res = await fetch(`${API_URL}/auth/verify-code`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: user.email, code: resetCode })
      });
      if (res.ok) {
        setResetStep(3);
      } else {
        const data = await res.json().catch(() => ({}));
        throw new Error(getApiErrorMessage(data, 'الرمز غير صحيح'));
      }
    } catch (error) {
      Swal.fire('خطأ', error.message || 'الرمز غير صحيح', 'error');
    } finally {
      setLoading(false);
    }
  };

  const handlePasswordUpdateLogic = async (e) => {
    e.preventDefault();
    if (passwordForm.newPassword !== passwordForm.confirmPassword) {
      Swal.fire('تنبيه', 'كلمة المرور الجديدة غير متطابقة', 'warning');
      return;
    }

    if (strength.score < 2) {
      Swal.fire('تنبيه', 'كلمة المرور ضعيفة جداً', 'warning');
      return;
    }

    setLoading(true);
    try {
      const res = await fetch(`${API_URL}/auth/reset-password`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: user.email,
          code: resetCode,
          new_password: passwordForm.newPassword
        })
      });

      if (res.ok) {
        setIsPasswordModalOpen(false);
        setPasswordForm({ currentPassword: '', newPassword: '', confirmPassword: '' });
        setResetStep(1);
        setResetCode('');
        setStrength({ score: 0, label: '', color: '#e2e8f0' });
        Swal.fire('تم بنجاح', 'تم تغيير كلمة المرور بنجاح!', 'success');
      } else {
        const data = await res.json().catch(() => ({}));
        throw new Error(getApiErrorMessage(data, 'فشل التحديث'));
      }
    } catch (error) {
      console.error(error);
      Swal.fire('خطأ', error.message || 'فشل تغيير كلمة المرور. يرجى المحاولة لاحقاً', 'error');
    } finally {
      setLoading(false);
    }
  };

  if (!user) return <div className="profile-error">يرجى تسجيل الدخول لعرض الملف الشخصي.</div>;

  return (
    <div className="user-profile-page">
      {/* Header Section */}
      <header className="profile-header">
        <div className="profile-avatar">
          {user.image ? (
            <img src={user.image} alt={user.name} style={{ width: '100%', height: '100%', borderRadius: '50%', objectFit: 'cover' }} />
          ) : (
            <FaUser />
          )}
        </div>
        <div className="profile-info">
          <h1>{user.name || user.email}</h1>
          <p>{user.email}</p>
          <button className="edit-profile-btn" onClick={() => setIsEditModalOpen(true)}>
            <FaEdit /> تعديل الملف الشخصي
          </button>
          
          <div style={{ display: 'flex', gap: '8px', flexWrap: 'wrap', marginTop: '10px' }}>
            {user.position === 'admin' && (
              <Link to="/adminpage" className="edit-profile-btn" style={{ background: '#10b981', color: 'white', border: 'none' }}>
                لوحة الإدارة
              </Link>
            )}
            {user.position === 'store' && (
              <Link to="/storedashboard" className="edit-profile-btn" style={{ background: '#3b82f6', color: 'white', border: 'none' }}>
                لوحة المتجر
              </Link>
            )}
          </div>
        </div>
      </header>

      {/* Tabs Navigation */}
      <div className="profile-tabs">
        <button
          className={`tab-btn ${activeTab === 'favorites' ? 'active' : ''}`}
          onClick={() => handleTabChange('favorites')}
        >
          <FaHeart /> المفضلة
        </button>
        <button
          className={`tab-btn ${activeTab === 'following' ? 'active' : ''}`}
          onClick={() => handleTabChange('following')}
        >
          <FaStore /> المتاجر المتابعة
        </button>

        <button
          className={`tab-btn ${activeTab === 'settings' ? 'active' : ''}`}
          onClick={() => handleTabChange('settings')}
        >
          <FaCog /> الإعدادات
        </button>
      </div>

      {/* Tab Content */}
      <div className="tab-content">

        {/* Favorites Tab */}
        {activeTab === 'favorites' && (
          <section className="tab-section fade-in">
            <div className="section-header-row">
              <h2>المنتجات المفضلة ({favoriteProducts.filter(p => p && p.store_name && p.store_name !== "Unknown Store").length})</h2>
            </div>
            {loading ? (
              <div className="stores-grid">
                {[...Array(4)].map((_, i) => <SkeletonCard key={i} />)}
              </div>
            ) : favoriteProducts.length > 0 ? (
              <div className="stores-grid">
                {favoriteProducts.filter(p => p && p.store_name && p.store_name !== "Unknown Store").map(product => {
                  const store = {
                    id: product.shop_id,
                    name: product.store_name || "Unknown Store",
                    logoUrl: product.store_logo,
                    image_url: product.store_logo // fallback
                  };
                  return (
                    <div key={product.id} className="card-wrapper">
                      <ProductCard
                        product={product}
                        store={store}
                        showRemoveButton={true}
                        onRemove={(e) => handleRemoveFavorite(e, product.id)}
                      />
                    </div>
                  );
                })}
              </div>
            ) : (
              <div className="empty-state">
                <FaHeart className="empty-icon" />
                <p>لا توجد منتجات في المفضلة حالياً.</p>
                <Link to="/search" className="browse-btn">تصفح المنتجات</Link>
              </div>
            )}
          </section>
        )}

        {/* Following Stores Tab */}
        {activeTab === 'following' && (
          <section className="tab-section fade-in">
            <div className="section-header-row">
              <h2>المتاجر التي تتابعها ({followedStores.length})</h2>
            </div>
            {loading ? (
              <div className="stores-grid">
                {[...Array(4)].map((_, i) => <SkeletonStoreCard key={i} />)}
              </div>
            ) : followedStores.length > 0 ? (
              <div className="stores-grid">
                {followedStores.map(store => (
                  <div key={store.id} className="card-wrapper">
                    <StoreCard
                      store={store}
                      showRemoveButton={true}
                      onRemove={(e) => handleUnfollowStore(e, store.id)}
                    />
                  </div>
                ))}
              </div>
            ) : (
              <div className="empty-state">
                <FaStore className="empty-icon" />
                <p>أنت لا تتابع أي متاجر حالياً.</p>
                <Link to="/stores" className="browse-btn">استكشف المتاجر</Link>
              </div>
            )}
          </section>
        )}



        {/* Settings Tab */}
        {activeTab === 'settings' && (
          <section className="tab-section fade-in settings-container">
            <h2>إعدادات الحساب</h2>
            <div className="settings-card">
              <div className="setting-item">
                <div className="setting-info">
                  <strong>الأمان وكلمة المرور</strong>
                  <p>تغيير كلمة المرور الخاصة بك</p>
                </div>
                <button className="setting-action-btn" onClick={() => setIsPasswordModalOpen(true)}>
                  تغيير كلمة المرور
                </button>
              </div>
              <div className="setting-item">
                <div className="setting-info">
                  <strong>معلومات الملف الشخصي</strong>
                  <p>تغيير الاسم ورقم الهاتف</p>
                </div>
                <button className="setting-action-btn outline" onClick={() => setIsEditModalOpen(true)}>
                  تعديل
                </button>
              </div>
              <div className="setting-item">
                <div className="setting-info">
                  <strong>اللغة</strong>
                  <p>العربية (الافتراضي)</p>
                </div>
                <button className="setting-action-btn outline">تغيير</button>
              </div>
              <div className="setting-item">
                <div className="setting-info">
                  <strong>إشعارات التطبيق</strong>
                  <p>تفعيل تنبيهات المتجر والطلبات</p>
                </div>
                <EnableNotificationsButton className="setting-action-btn" style={{ borderColor: 'var(--border-light)' }} />
              </div>
            </div>
          </section>
        )}
      </div>

      {/* Edit Profile Modal */}
      {isEditModalOpen && (
        <div className="modal-overlay" onClick={() => setIsEditModalOpen(false)}>
          <div className="modal-content profile-modal" onClick={e => e.stopPropagation()}>
            <div className="modal-header">
              <h3>تعديل الملف الشخصي</h3>
              <button className="close-btn" onClick={() => setIsEditModalOpen(false)}><FaTimes /></button>
            </div>
            <form onSubmit={handleProfileUpdate} className="profile-form">
              <div className="form-group">
                <label>الاسم الكامل</label>
                <input
                  type="text"
                  value={profileForm.name}
                  onChange={(e) => setProfileForm({ ...profileForm, name: e.target.value })}
                  placeholder="الاسم"
                />
              </div>
              <div className="form-group">
                <label>رقم الهاتف</label>
                <input
                  type="tel"
                  value={profileForm.phone}
                  onChange={(e) => setProfileForm({ ...profileForm, phone: e.target.value })}
                  placeholder="079xxxxxxx"
                />
              </div>
              <div className="modal-actions">
                <button type="button" className="cancel-btn" onClick={() => setIsEditModalOpen(false)}>إلغاء</button>
                <button type="submit" className="save-btn"><FaSave /> حفظ التغييرات</button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Change Password Modal (OTP Flow) */}
      {isPasswordModalOpen && (
        <div className="modal-overlay" onClick={() => { setIsPasswordModalOpen(false); setResetStep(1); }}>
          <div className="modal-content profile-modal" onClick={e => e.stopPropagation()}>
            <div className="modal-header">
              <h3><FaLock style={{ marginLeft: '8px' }} /> تغيير كلمة المرور</h3>
              <button className="close-btn" onClick={() => { setIsPasswordModalOpen(false); setResetStep(1); }}><FaTimes /></button>
            </div>

            <form onSubmit={handlePasswordUpdateLogic} className="profile-form">

              {/* Step 1: Send Code */}
              {resetStep === 1 && (
                <div className="form-group">
                  <p style={{ marginBottom: '1rem', color: '#64748b' }}>سيتم إرسال رمز تحقق إلى بريدك الإلكتروني: <strong>{user.email}</strong></p>
                  <button type="button" className="save-btn" onClick={handleSendResetCode} disabled={loading}>
                    {loading ? 'جاري الإرسال...' : 'إرسال رمز التحقق'}
                  </button>
                </div>
              )}

              {/* Step 2: Verify Code */}
              {resetStep === 2 && (
                <>
                  <div className="form-group">
                    <label>رمز التحقق (6 أرقام)</label>
                    <input
                      type="text"
                      inputMode="numeric"
                      pattern="[0-9]*"
                      maxLength="6"
                      value={resetCode}
                      onChange={(e) => setResetCode(e.target.value)}
                      placeholder="123456"
                      className="code-input-field"
                      style={{ letterSpacing: '4px', textAlign: 'center', fontSize: '1.2rem' }}
                      autoFocus
                      required
                    />
                  </div>
                  <div className="modal-actions">
                    <button type="button" className="cancel-btn" onClick={() => setResetStep(1)}>رجوع</button>
                    <button type="button" className="save-btn" onClick={handleVerifyResetCode} disabled={loading}>
                      {loading ? 'جاري التحقق...' : 'تأكيد الرمز'}
                    </button>
                  </div>
                </>
              )}

              {/* Step 3: Set New Password */}
              {resetStep === 3 && (
                <>
                  <div className="form-group password-field-group">
                    <label>كلمة السر الجديدة</label>
                    <div className="input-with-icon">
                      <input
                        type={visibility.new ? "text" : "password"}
                        name="newPassword"
                        value={passwordForm.newPassword}
                        onChange={onPasswordChange}
                        placeholder="••••••••"
                        required
                        autoFocus
                      />
                      <button
                        type="button"
                        className="visibility-toggle"
                        onClick={() => setVisibility({ ...visibility, new: !visibility.new })}
                        aria-label={visibility.new ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور'}
                      >
                        {visibility.new ? <FaEyeSlash /> : <FaEye />}
                      </button>
                    </div>
                    {passwordForm.newPassword && (
                      <div className="strength-meter-container">
                        <div className="strength-labels">
                          <span>قوة كلمة المرور: <strong>{strength.label}</strong></span>
                        </div>
                        <div className="strength-bar-bg">
                          <div
                            className="strength-bar-fill"
                            style={{ width: `${(strength.score / 4) * 100}%`, backgroundColor: strength.color }}
                          ></div>
                        </div>
                      </div>
                    )}
                  </div>

                  <div className="form-group password-field-group">
                    <label>تأكيد كلمة السر الجديدة</label>
                    <div className="input-with-icon">
                      <input
                        type={visibility.confirm ? "text" : "password"}
                        name="confirmPassword"
                        value={passwordForm.confirmPassword}
                        onChange={onPasswordChange}
                        placeholder="••••••••"
                        required
                      />
                      <button
                        type="button"
                        className="visibility-toggle"
                        onClick={() => setVisibility({ ...visibility, confirm: !visibility.confirm })}
                        aria-label={visibility.confirm ? 'إخفاء تأكيد كلمة المرور' : 'إظهار تأكيد كلمة المرور'}
                      >
                        {visibility.confirm ? <FaEyeSlash /> : <FaEye />}
                      </button>
                    </div>
                  </div>

                  <div className="modal-actions">
                    <button type="button" className="cancel-btn" onClick={() => { setIsPasswordModalOpen(false); setResetStep(1); }}>إلغاء</button>
                    <button type="submit" className="save-btn" disabled={strength.score < 2 || loading}>
                      {loading ? 'جاري التحديث...' : 'حفظ كلمة المرور'}
                    </button>
                  </div>
                </>
              )}

            </form>
          </div>
        </div>
      )}
    </div>
  );
}
