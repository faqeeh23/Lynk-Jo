import React, { useState } from 'react';
import { FaUserPlus, FaShieldAlt, FaSpinner } from 'react-icons/fa';
import PasswordField from '../../PasswordField';
import { useAdmin } from '../../../context/AdminContext';
import Swal from 'sweetalert2';

export default function AddUserTab() {
    const { fetchWithAuth, API_BASE } = useAdmin();
    const [userData, setUserData] = useState({ name: '', email: '', password: '', role: 'admin' });
    const [submitting, setSubmitting] = useState(false);
    const [fieldError, setFieldError] = useState('');

    const validate = () => {
        if (!userData.name.trim()) return 'الاسم مطلوب';
        if (!userData.email.trim()) return 'البريد الإلكتروني مطلوب';
        if (userData.password.length < 8) return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
        return '';
    };

    const handleAddUser = async () => {
        const err = validate();
        if (err) { setFieldError(err); return; }
        setFieldError('');
        setSubmitting(true);
        try {
            // Uses /auth/create-user which accepts: name, email, password, role
            const res = await fetchWithAuth(`${API_BASE}/auth/create-user`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    name: userData.name,
                    email: userData.email,
                    password: userData.password,
                    role: userData.role,
                }),
            });
            if (res?.ok) {
                Swal.fire('نجاح ✅', 'تمت إضافة المستخدم بنجاح', 'success');
                setUserData({ name: '', email: '', password: '', role: 'admin' });
            } else {
                let msg = `فشل الطلب (HTTP ${res?.status})`;
                try {
                    const body = await res?.json();
                    msg = body?.detail || body?.message || msg;
                } catch (_) { /* ignore */ }
                setFieldError(msg);
                Swal.fire('خطأ', msg, 'error');
            }
        } catch (e) {
            const msg = 'حدث خطأ في الاتصال بالسيرفر';
            setFieldError(msg);
            Swal.fire('خطأ', msg, 'error');
        } finally {
            setSubmitting(false);
        }
    };

    const field = (label, type, key, placeholder = '') => (
        <div className="add-user-field">
            <label>{label}</label>
            <input
                type={type}
                value={userData[key]}
                placeholder={placeholder}
                onChange={e => setUserData(p => ({ ...p, [key]: e.target.value }))}
                disabled={submitting}
            />
        </div>
    );

    return (
        <div className="add-user-tab">
            <div className="add-user-card glass">
                <div className="add-user-header">
                    <FaShieldAlt className="add-user-icon" />
                    <div>
                        <h2>إضافة مدير نظام جديد</h2>
                        <p>سيتم منح هذا المستخدم صلاحيات الوصول للوحة التحكم</p>
                    </div>
                </div>

                <div className="add-user-form">
                    {field('الاسم الكامل', 'text', 'name', 'مثال: محمد أحمد')}
                    {field('البريد الإلكتروني', 'email', 'email', 'example@domain.com')}
                    <div className="add-user-field">
                        <label htmlFor="admin-add-user-password">كلمة المرور</label>
                        <PasswordField
                            id="admin-add-user-password"
                            name="password"
                            value={userData.password}
                            onChange={(e) => setUserData((p) => ({ ...p, password: e.target.value }))}
                            placeholder="8 أحرف على الأقل"
                            autoComplete="new-password"
                            disabled={submitting}
                        />
                    </div>

                    <div className="add-user-field">
                        <label>الصلاحية</label>
                        <select
                            value={userData.role}
                            onChange={e => setUserData(p => ({ ...p, role: e.target.value }))}
                            disabled={submitting}
                        >
                            <option value="admin">Admin — كامل الصلاحيات</option>
                            <option value="editor">Editor — إدارة المحتوى فقط</option>
                        </select>
                    </div>

                    {fieldError && (
                        <div className="add-user-error">⚠️ {fieldError}</div>
                    )}

                    <button
                        className="add-user-submit-btn"
                        onClick={handleAddUser}
                        disabled={submitting}
                    >
                        {submitting ? (
                            <><FaSpinner className="spin-icon" /> جاري الإضافة...</>
                        ) : (
                            <><FaUserPlus /> إضافة المستخدم</>
                        )}
                    </button>
                </div>
            </div>
        </div>
    );
}
