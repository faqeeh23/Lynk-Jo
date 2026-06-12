import React, { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import Swal from 'sweetalert2';
import logo from '../assets/Stacked_logo.png';
import './ResetPasswordPage.css'; // New Styles
import { API_BASE_URL } from '../services/api';
import { getApiErrorMessage } from '../utils/apiErrors';
import PasswordField from '../components/PasswordField';

export default function ResetPasswordPage() {
    const navigate = useNavigate();
    const [step, setStep] = useState(1); // 1: Email, 2: Code, 3: Password
    const [email, setEmail] = useState('');
    const [code, setCode] = useState('');
    const [newPassword, setNewPassword] = useState('');
    const [loading, setLoading] = useState(false);

    const API_URL = API_BASE_URL;

    // Step 1: Send Code
    const handleSendCode = async (e) => {
        e.preventDefault();
        setLoading(true);
        try {
            const res = await fetch(`${API_URL}/auth/forgot-password`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ email })
            });
            const data = await res.json().catch(() => ({}));

            if (res.ok) {
                const Toast = Swal.mixin({
                    toast: true,
                    position: 'top-end',
                    showConfirmButton: false,
                    timer: 3000,
                    timerProgressBar: true,
                });
                Toast.fire({ icon: 'success', title: 'تم إرسال الرمز بنجاح' });
                setStep(2);
            } else {
                throw new Error(getApiErrorMessage(data, 'حدث خطأ ما'));
            }
        } catch (error) {
            Swal.fire('خطأ', error.message || 'فشل إرسال الرمز. تأكد من البريد الإلكتروني.', 'error');
        } finally {
            setLoading(false);
        }
    };

    // Step 2: Verify Code
    const handleVerifyCode = async (e) => {
        e.preventDefault();
        setLoading(true);
        try {
            const res = await fetch(`${API_URL}/auth/verify-code`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ email, code })
            });
            const data = await res.json().catch(() => ({}));

            if (res.ok) {
                setStep(3);
            } else {
                throw new Error(getApiErrorMessage(data, 'الرمز غير صحيح'));
            }
        } catch (error) {
            Swal.fire('خطأ', error.message || 'الرمز غير صحيح أو منتهي الصلاحية', 'error');
        } finally {
            setLoading(false);
        }
    };

    // Step 3: Reset Password
    const handleResetPassword = async (e) => {
        e.preventDefault();
        if (newPassword.length < 6) {
            Swal.fire('تنبيه', 'كلمة المرور يجب أن تكون 6 أحرف على الأقل', 'warning');
            return;
        }

        setLoading(true);
        try {
            const res = await fetch(`${API_URL}/auth/reset-password`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ email, code, new_password: newPassword })
            });
            const data = await res.json().catch(() => ({}));

            if (res.ok) {
                await Swal.fire({
                    icon: 'success',
                    title: 'تمت العملية بنجاح!',
                    text: 'تم تغيير كلمة المرور. يمكنك الآن تسجيل الدخول.',
                    confirmButtonText: 'تسجيل الدخول',
                    confirmButtonColor: '#202644'
                });
                navigate('/loginpage');
            } else {
                throw new Error(getApiErrorMessage(data, 'فشل تغيير كلمة المرور'));
            }
        } catch (error) {
            Swal.fire('خطأ', error.message || 'فشل تغيير كلمة المرور. يرجى المحاولة لاحقاً', 'error');
        } finally {
            setLoading(false);
        }
    };

    return (
        <div className="reset-password-page">
            <div className="reset-card fade-in">
                <div className="reset-header">
                    <img src={logo} alt="Lynk" className="reset-logo" />
                    <h1>استعادة الحساب</h1>
                    <p>اتبع الخطوات لاستعادة الوصول إلى حسابك</p>
                </div>

                {/* Step Indicators */}
                <div className="steps-container">
                    <div className={`step-item ${step >= 1 ? 'active' : ''} ${step > 1 ? 'completed' : ''}`}>
                        <div className="step-circle">{step > 1 ? '✓' : '1'}</div>
                        <span className="step-label">البريد</span>
                        <div className="step-line"></div>
                    </div>
                    <div className={`step-item ${step >= 2 ? 'active' : ''} ${step > 2 ? 'completed' : ''}`}>
                        <div className="step-circle">{step > 2 ? '✓' : '2'}</div>
                        <span className="step-label">الرمز</span>
                        <div className="step-line"></div>
                    </div>
                    <div className={`step-item ${step >= 3 ? 'active' : ''}`}>
                        <div className="step-circle">3</div>
                        <span className="step-label">كلمة السر</span>
                        <div className="step-line"></div>
                    </div>
                </div>

                {/* STEP 1: Email Form */}
                {step === 1 && (
                    <form className="reset-form fade-in" onSubmit={handleSendCode}>
                        <div className="form-group">
                            <label>البريد الإلكتروني</label>
                            <input
                                type="email"
                                placeholder="name@example.com"
                                required
                                value={email}
                                onChange={(e) => setEmail(e.target.value)}
                                autoFocus
                            />
                        </div>
                        <button type="submit" className="submit-btn" disabled={loading}>
                            {loading ? 'جاري الإرسال...' : 'إرسال رمز التحقق'}
                        </button>
                    </form>
                )}

                {/* STEP 2: Code Form */}
                {step === 2 && (
                    <form className="reset-form fade-in" onSubmit={handleVerifyCode}>
                        <div className="form-group">
                            <label>أدخل الرمز المكون من 6 أرقام</label>
                            <input
                                type="text"
                                inputMode="numeric"
                                pattern="[0-9]*"
                                placeholder="123456"
                                required
                                maxLength="6"
                                className="code-input"
                                value={code}
                                onChange={(e) => setCode(e.target.value)}
                                autoFocus
                            />
                        </div>
                        <button type="submit" className="submit-btn" disabled={loading}>
                            {loading ? 'جاري التحقق...' : 'تأكيد الرمز'}
                        </button>
                        <button type="button" className="secondary-action-btn" onClick={() => setStep(1)}>
                            تغيير البريد الإلكتروني
                        </button>
                    </form>
                )}

                {/* STEP 3: New Password Form */}
                {step === 3 && (
                    <form className="reset-form fade-in" onSubmit={handleResetPassword}>
                        <div className="form-group">
                            <label htmlFor="reset-new-password">كلمة المرور الجديدة</label>
                            <PasswordField
                                id="reset-new-password"
                                name="newPassword"
                                value={newPassword}
                                onChange={(e) => setNewPassword(e.target.value)}
                                placeholder="••••••••"
                                autoComplete="new-password"
                                required
                                autoFocus
                            />
                        </div>
                        <button type="submit" className="submit-btn" disabled={loading}>
                            {loading ? 'جاري التحديث...' : 'حفظ كلمة المرور'}
                        </button>
                    </form>
                )}

                <div className="back-link-container">
                    <Link to="/loginpage" className="back-link">العودة لتسجيل الدخول</Link>
                </div>
            </div>
        </div>
    );
}
