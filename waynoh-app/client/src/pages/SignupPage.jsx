import React, { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { createUserWithEmailAndPassword, updateProfile, signInWithPopup, GoogleAuthProvider, signOut } from 'firebase/auth';
import { auth } from '../firebase';
import { setSession } from '../session.js';
import { syncUserFromFirebase } from '../services/usersApi';
import { FcGoogle } from 'react-icons/fc';
import './SignupPage.css';
import logo from '../assets/Stacked_logo.png';
import Swal from 'sweetalert2';
import { buildApiUrl } from '../api';
import PasswordField from '../components/PasswordField';

const initialState = { name: '', email: '', password: '', confirmPassword: '', city: '' };
const jordanCities = ["عمان", "إربد", "الزرقاء", "العقبة", "المفرق", "جرش", "عجلون", "مادبا", "الكرك", "الطفيلة", "معان", "السلط"];

export default function SignupPage({ onLogin }) {
  const navigate = useNavigate();
  const [formState, setFormState] = useState(initialState);
  const [status, setStatus] = useState({ loading: false, error: '', success: '' });

  const onChange = (e) => {
    const { name, value } = e.target;
    setFormState(prev => ({ ...prev, [name]: value }));
  };

  const handleGoogleSignIn = async () => {
    setStatus({ loading: true, error: '', success: '' });
    const provider = new GoogleAuthProvider();
    try {
      const result = await signInWithPopup(auth, provider);
      const user = result.user;

      // Check if user already exists via API
      const syncResult = await syncUserFromFirebase(
        user.uid,
        user.email,
        user.displayName,
        user.displayName
      );

      // إذا الحساب موجود مسبقًا (exists: true), sign out and show warning
      if (syncResult.exists) {
        await signOut(auth);
        setStatus({ loading: false, error: '', success: '' });
        await Swal.fire({ icon: 'warning', title: 'هذا الحساب موجود بالفعل', text: 'استخدم صفحة تسجيل الدخول لتسجيل الدخول إلى حسابك.', confirmButtonText: 'حسناً' });
        return;
      }

      // New user was created by the API
      const userData = syncResult.user;

      const token = await user.getIdToken();
      // محاولة المزامنة
      try {
        await fetch(buildApiUrl('/auth/google'), {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
          body: JSON.stringify({ ...userData, id_token: token }),
        });
      } catch (e) { console.warn("Backend sync skipped"); }

      const sessionData = { ...userData, token };
      await setSession(sessionData);
      if (onLogin) onLogin(sessionData);

      Swal.fire({ icon: 'success', title: 'تم الدخول بنجاح', timer: 1500, showConfirmButton: false });
      navigate('/');
    } catch (error) {
      setStatus({ loading: false, error: 'فشل التسجيل بواسطة جوجل' });
    }
  };

  const onSubmit = async (e) => {
    e.preventDefault();
    const { name, email, password, confirmPassword, city } = formState;

    if (!name.trim() || !email.trim() || !password || !confirmPassword || !city) {
      setStatus({ loading: false, error: 'يرجى ملء جميع الحقول', success: '' });
      return;
    }
    if (password !== confirmPassword) {
      setStatus({ loading: false, error: 'كلمة المرور وتأكيدها غير متطابقتين', success: '' });
      return;
    }
    if (password.length < 8) {
      setStatus({ loading: false, error: 'كلمة المرور يجب أن تكون 8 أحرف على الأقل', success: '' });
      return;
    }

    setStatus({ loading: true, error: '', success: '' });

    try {
      // الخطوة 1: إرسال رمز التحقق للبريد الإلكتروني
      const codeRes = await fetch(buildApiUrl('/auth/send-verification-code'), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email }),
      });
      if (!codeRes.ok) {
        const err = await codeRes.json().catch(() => ({}));
        throw new Error(err.detail || 'فشل إرسال رمز التحقق');
      }

      setStatus({ loading: false, error: '', success: '' });

      // الخطوة 2: طلب إدخال رمز التحقق
      const { value: code, isConfirmed } = await Swal.fire({
        title: 'تحقق من بريدك الإلكتروني',
        html: `<p style="direction:rtl;margin-bottom:8px">أرسلنا رمز التحقق إلى <strong>${email}</strong></p>`,
        input: 'text',
        inputPlaceholder: 'أدخل الرمز المكون من 6 أرقام',
        confirmButtonText: 'تأكيد',
        confirmButtonColor: '#202644',
        showCancelButton: true,
        cancelButtonText: 'إلغاء',
        inputAttributes: { maxlength: '6', autocomplete: 'one-time-code', style: 'text-align:center;font-size:1.3rem;letter-spacing:6px' },
        inputValidator: (v) => (!v || v.length !== 6) ? 'أدخل رمزاً مكوناً من 6 أرقام' : null,
      });

      if (!isConfirmed || !code) {
        setStatus({ loading: false, error: '', success: '' });
        return;
      }

      setStatus({ loading: true, error: '', success: '' });

      // الخطوة 3: التحقق من الرمز
      const verifyRes = await fetch(buildApiUrl('/auth/verify-email-code'), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, code }),
      });
      if (!verifyRes.ok) {
        const err = await verifyRes.json().catch(() => ({}));
        throw new Error(err.detail || 'رمز التحقق غير صحيح أو منتهي الصلاحية');
      }

      // الخطوة 4: إنشاء الحساب في Firebase
      const credential = await createUserWithEmailAndPassword(auth, email, password);
      const user = credential.user;

      // الخطوة 5: تحديث اسم المستخدم
      await updateProfile(user, { displayName: name });

      // الخطوة 6: مزامنة المستخدم مع الـ backend
      await syncUserFromFirebase(user.uid, email, name, name);

      // الخطوة 7: حفظ المدينة
      const token = await user.getIdToken();
      try {
        await fetch(buildApiUrl(`/users/${user.uid}`), {
          method: 'PUT',
          headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
          body: JSON.stringify({ city }),
        });
      } catch (e) { console.warn('City update skipped:', e); }

      // الخطوة 8: إرسال بريد الترحيب
      try {
        await fetch(buildApiUrl('/auth/google'), {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
          body: JSON.stringify({ email, name }),
        });
      } catch (e) { console.warn('Welcome email skipped'); }

      // الخطوة 9: حفظ الجلسة والتوجيه
      const sessionData = { uid: user.uid, id: user.uid, name, email, city, token };
      await setSession(sessionData);
      if (onLogin) onLogin(sessionData);

      Swal.fire({ icon: 'success', title: 'تم التسجيل بنجاح! 🎉', timer: 1800, showConfirmButton: false });
      navigate('/');

    } catch (error) {
      let errorMessage = error.message || 'حدثت مشكلة أثناء التسجيل';
      if (error.code === 'auth/email-already-in-use') errorMessage = 'هذا البريد الإلكتروني مسجل بالفعل';
      else if (error.code === 'auth/weak-password') errorMessage = 'كلمة المرور ضعيفة جداً';
      else if (error.code === 'auth/invalid-email') errorMessage = 'البريد الإلكتروني غير صالح';
      setStatus({ loading: false, error: errorMessage, success: '' });
    }
  };

  return (
    <div className="signup-web-container">
      <div className="signup-split-layout">
        <div className="signup-main-section">
          <div className="signup-form-box">
            <img src={logo} alt="Lynk" className="signup-mini-logo" />
            <div className="signup-header-text">
              <h1>إنشاء حساب جديد</h1>
              <p>انضم إلى مجتمع Lynk اليوم</p>
            </div>

            <button type="button" className="google-signup-btn" onClick={handleGoogleSignIn}>
              <FcGoogle size={22} />
              <span>التسجيل بواسطة Google</span>
            </button>

            <div className="signup-separator"><span>أو يدويًا</span></div>

            <form onSubmit={onSubmit}>
              <div className="input-row-flex">
                <div className="input-field">
                  <label htmlFor="signup-name">الاسم الكامل</label>
                  <input
                    type="text"
                    id="signup-name"
                    name="name"
                    autoComplete="name"
                    placeholder="أحمد حسين"
                    required
                    onChange={onChange}
                  />
                </div>
                <div className="input-field">
                  <label htmlFor="signup-city">المدينة</label>
                  <select
                    id="signup-city"
                    name="city"
                    autoComplete="address-level2"
                    required
                    value={formState.city}
                    onChange={onChange}
                  >
                    <option value="" disabled>اختر</option>
                    {jordanCities.map(c => <option key={c} value={c}>{c}</option>)}
                  </select>
                </div>
              </div>

              <div className="input-field">
                <label htmlFor="signup-email">البريد الإلكتروني</label>
                <input
                  type="email"
                  id="signup-email"
                  name="email"
                  autoComplete="email"
                  placeholder="name@email.com"
                  required
                  onChange={onChange}
                />
              </div>

              <div className="input-row-flex">
                <div className="input-field">
                  <label htmlFor="signup-password">كلمة المرور</label>
                  <PasswordField
                    id="signup-password"
                    name="password"
                    value={formState.password}
                    onChange={onChange}
                    autoComplete="new-password"
                    placeholder="••••••••"
                    required
                  />
                </div>
                <div className="input-field">
                  <label htmlFor="signup-confirm-password">تأكيد الكلمة</label>
                  <PasswordField
                    id="signup-confirm-password"
                    name="confirmPassword"
                    value={formState.confirmPassword}
                    onChange={onChange}
                    autoComplete="new-password"
                    placeholder="••••••••"
                    required
                  />
                </div>
              </div>

              <button type="submit" className="signup-page__submit" disabled={status.loading}>
                {status.loading ? 'جارِ المعالجة...' : 'إنشاء الحساب'}
              </button>

              {status.error && <p className="signup-page__error">{status.error}</p>}
              {status.success && <p className="signup-page__success">{status.success}</p>}
            </form>

            <p className="signup-bottom-text" style={{ textAlign: 'center', marginTop: '15px' }}>
              لديك حساب بالفعل؟ <Link to="/loginpage" style={{ color: '#202644', fontWeight: 'bold' }}>تسجيل الدخول</Link>
            </p>
          </div>
        </div>

        <div className="signup-visual-section">
          <div className="visual-overlay">
            <div className="overlay-content">
              <h2 style={{ fontSize: '28px' }}>ابدأ رحلة التسوق الذكي مع Lynk</h2>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}