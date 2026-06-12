import React, { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { signInWithEmailAndPassword, GoogleAuthProvider, signInWithPopup, sendPasswordResetEmail } from 'firebase/auth';
import { auth } from '../firebase';
import { setSession } from '../session.js';
import { syncUserFromFirebase, getUser } from '../services/usersApi';
import { API_BASE_URL } from '../services/api';
import './LoginPage.css';
import logo from '../assets/Stacked_logo.png';
import Swal from 'sweetalert2';
import PasswordField from '../components/PasswordField';

/**
 * Ensure Firebase custom claims (role, store_id, admin) are in sync
 * with the backend by pinging /auth/me. If the backend had to sync
 * claims it revokes the current refresh token — so we force a
 * `getIdToken(true)` to pick up the new claims immediately.
 *
 * Returns the fresh ID token string.
 */
const ensureFreshClaimsToken = async (firebaseUser, initialToken) => {
  try {
    const res = await fetch(`${API_BASE_URL}/auth/me`, {
      headers: { Authorization: `Bearer ${initialToken}` },
    });
    if (res.ok) {
      const data = await res.json();
      if (data && data._claims_updated) {
        // Backend just set/updated the claims and revoked the old
        // refresh token. Force-refresh so Firestore sees new claims.
        try {
          return await firebaseUser.getIdToken(true);
        } catch {
          // revoked token may force re-auth; fall through
        }
      }
    }
  } catch (err) {
    console.warn('[AUTH] Claim sync ping failed:', err);
  }
  return initialToken;
};

export default function LoginPage({ onLogin }) {
  const navigate = useNavigate();
  const [formState, setFormState] = useState({ email: '', password: '' });
  const [status, setStatus] = useState({ loading: false, error: '' });

  const onChange = (e) => setFormState({ ...formState, [e.target.name]: e.target.value });

  const onSubmit = async (event) => {
    event.preventDefault();
    setStatus({ loading: true, error: '' });
    try {
      const userCredential = await signInWithEmailAndPassword(auth, formState.email.trim(), formState.password);
      const user = userCredential.user;

      // Sync user via API (creates if doesn't exist, returns existing data if it does)
      const syncResult = await syncUserFromFirebase(user.uid, user.email, user.displayName);
      const userData = syncResult.user;

      // Get position from API response (fallback to role if position missing)
      const position = userData.position || userData.role || 'user';
      const store_id = userData.store_id || null;

      let token = await user.getIdToken();
      // Make sure merchants/admins have their custom claims
      // (needed for Firestore chat/notification rules).
      token = await ensureFreshClaimsToken(user, token);
      const sessionData = {
        uid: user.uid,
        email: user.email,
        name: userData.name || '',
        position: position,
        store_id: store_id,
        token
      };

      await setSession(sessionData);
      if (onLogin) onLogin(sessionData);
      navigate(position === 'admin' ? '/adminpage' : position === 'store' ? '/storedashboard' : '/');
    } catch (error) {
      console.error("Login Error:", error);
      setStatus({
        loading: false,
        error: 'فشل تسجيل الدخول. يرجى التحقق من البيانات والمحاولة مرة أخرى.'
      });
    }
  };

  const handleGoogleAuth = async () => {
    setStatus({ loading: true, error: '' });
    try {
      const result = await signInWithPopup(auth, new GoogleAuthProvider());
      const user = result.user;

      // Sync user via API
      const syncResult = await syncUserFromFirebase(
        user.uid,
        user.email,
        user.displayName,
        user.displayName
      );

      let userData = syncResult.user;

      // Update image if Google provides one and we don't have it
      userData.image = user.photoURL || userData.image || '';

      // Ensure position is set
      userData.position = userData.position || userData.role || 'user';

      let token = await user.getIdToken();
      token = await ensureFreshClaimsToken(user, token);
      const sessionData = {
        uid: user.uid,
        email: user.email,
        name: userData.name,
        image: userData.image, // Add to session
        position: userData.position || userData.role || 'user',
        store_id: userData.store_id || null,
        token
      };
      await setSession(sessionData);
      if (onLogin) onLogin(sessionData);

      const position = userData.position || userData.role || 'user';
      navigate(position === 'admin' ? '/adminpage' : position === 'store' ? '/storedashboard' : '/');
    } catch (error) {
      setStatus({ loading: false, error: 'فشل تسجيل الدخول عبر Google.' });
    }
  };

  const handleForgotPassword = async () => {
    const { value: email } = await Swal.fire({
      title: 'نسيت كلمة المرور؟',
      text: 'أدخل بريدك الإلكتروني لاستلام رابط إعادة تعيين كلمة المرور',
      input: 'email',
      inputPlaceholder: 'name@example.com',
      showCancelButton: true,
      confirmButtonText: 'إرسال',
      cancelButtonText: 'إلغاء',
      confirmButtonColor: '#202644',
      inputValidator: (value) => {
        if (!value) {
          return 'يرجى كتابة البريد الإلكتروني!';
        }
      }
    });

    if (email) {
      try {
        await sendPasswordResetEmail(auth, email);
        Swal.fire(
          'تم الإرسال!',
          'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.\n(يرجى التحقق من مجلد الرسائل غير المرغوب فيها Spam إذا لم تجده في البريد الوارد)',
          'success'
        );
      } catch (error) {
        console.error(error);
        Swal.fire(
          'خطأ',
          'حدث خطأ أثناء محاولة إرسال الرابط. تأكد من صحة البريد الإلكتروني.',
          'error'
        );
      }
    }
  };

  return (
    <div className="login-page">
      <div className="login-split-layout">
        <div className="login-side-image">
          <h2>تسوق ذكي مع Lynk</h2>
          <p>اكتشف آلاف المنتجات بلمسة واحدة ومن مكانك</p>
        </div>

        <div className="login-main-section">
          <div className="login-form-box">
            <div className="login-logo"><img src={logo} alt="Lynk" /></div>
            <div className="login-header-text">
              <h1>تسجيل الدخول</h1>
              <p>مرحباً بعودتك! سجل دخولك للمتابعة</p>
            </div>

            <button type="button" className="google-auth-button" onClick={handleGoogleAuth} disabled={status.loading}>
              <img src="https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg" alt="G" width="16" />
              المتابعة باستخدام Google
            </button>

            <div className="auth-divider">أو</div>

            <form className="login-page__form" onSubmit={onSubmit}>
              <div className="login-page__field">
                <label htmlFor="login-email" className="login-page__label">البريد الإلكتروني</label>
                <input
                  type="email"
                  id="login-email"
                  name="email"
                  autoComplete="email"
                  placeholder="name@email.com"
                  required
                  onChange={onChange}
                />
              </div>

              <div className="login-page__field">
                <label htmlFor="login-password" className="login-page__label">كلمة المرور</label>
                <PasswordField
                  id="login-password"
                  name="password"
                  value={formState.password}
                  onChange={onChange}
                  autoComplete="current-password"
                  placeholder="••••••••"
                  required
                />
              </div>

              <div className="login-page__row">
                <label className="login-page__remember">
                  <input
                    type="checkbox"
                    id="login-remember"
                    name="remember"
                    autoComplete="off"
                  /> تذكرني
                </label>
                <Link to="/reset-password" className="login-page__link--forgot">نسيت كلمة المرور؟</Link>
              </div>

              {status.error && <p style={{ color: 'red', fontSize: '0.8rem', textAlign: 'center' }}>{status.error}</p>}
              <button type="submit" className="login-page__submit" disabled={status.loading}>
                {status.loading ? 'جارٍ التحقق...' : 'دخول'}
              </button>
            </form>

            <p className="login-page__footer">
              لا تملك حسابًا !
              <Link to="/signup" className="link-btn">سجل الآن</Link>
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}