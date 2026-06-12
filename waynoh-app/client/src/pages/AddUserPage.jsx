import React, { useState } from 'react';
import AdminLayout from './AdminLayout';
import './AddUserPage.css';
import { buildApiUrl } from '../api';
import { getApiErrorMessage } from '../utils/apiErrors';
import PasswordField from '../components/PasswordField';

const initialState = {
  name: '',
  email: '',
  password: '',
  position: 'user',
};

export default function AddUserPage() {
  const [formState, setFormState] = useState(initialState);
  const [status, setStatus] = useState({ loading: false, error: '', success: '' });
  const [strength, setStrength] = useState(0);

  const onChange = (event) => {
    const { name, value } = event.target;
    setFormState((prev) => ({ ...prev, [name]: value }));

    if (name === 'password') {
      let s = 0;
      if (value.length > 0) {
        if (value.length < 6) s = 1;
        else if (value.length >= 8 && (/[0-9]/.test(value) || /[^A-Za-z0-9]/.test(value))) s = 3;
        else s = 2;
      }
      setStrength(s);
    }
  };

  const onSubmit = async (event) => {
    event.preventDefault();
    setStatus({ loading: true, error: '', success: '' });

    try {
      const payload = {
        name: formState.name.trim(),
        email: formState.email.trim().toLowerCase(),
        password: formState.password.trim(),
        role: formState.position.trim().toLowerCase(),
      };

      console.log('Creating user with payload:', payload);
      const response = await fetch(buildApiUrl('/auth/create-user'), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const data = await response.json().catch(() => ({}));
      console.log('Create user response:', data);

      if (!response.ok || !data.success) {
        throw new Error(getApiErrorMessage(data, 'فشل إنشاء المستخدم. تأكد من البيانات.'));
      }

      setStatus({
        loading: false,
        error: '',
        success: `تم إنشاء المستخدم ${payload.email} في Auth بنجاح.`,
      });
      setFormState((prev) => ({ ...prev, password: '' }));
      setStrength(0);
    } catch (error) {
      setStatus({
        loading: false,
        error: error.message || 'فشل إنشاء المستخدم. تأكد من البيانات.',
        success: '',
      });
    }
  };

  return (
    <AdminLayout activeItem="add-user">
      <section className="add-user-page section">
        <div className="add-user-page__container container">
          <div className="add-user-page__card">
            <p className="add-user-page__eyebrow">إدارة المستخدمين</p>
            <h1 className="add-user-page__title">إضافة مستخدم جديد</h1>
            <p className="add-user-page__subtitle">
              يتم إنشاء المستخدم في Firebase Auth عبر الباك اند.
            </p>

            <form className="add-user-page__form" onSubmit={onSubmit}>
              <label className="add-user-page__field">
                <span className="add-user-page__label">الاسم الكامل</span>
                <input
                  type="text"
                  name="name"
                  placeholder="مثال: أحمد محمد"
                  required
                  value={formState.name}
                  onChange={onChange}
                />
              </label>

              <label className="add-user-page__field">
                <span className="add-user-page__label">البريد الإلكتروني</span>
                <input
                  type="email"
                  name="email"
                  placeholder="name@email.com"
                  autoComplete="email"
                  required
                  value={formState.email}
                  onChange={onChange}
                />
              </label>

              <label className="add-user-page__field">
                <span className="add-user-page__label">كلمة المرور</span>
                <PasswordField
                  id="add-user-password"
                  name="password"
                  placeholder="••••••••"
                  autoComplete="new-password"
                  required
                  value={formState.password}
                  onChange={onChange}
                />
                {formState.password && (
                  <div style={{ marginTop: '8px', display: 'flex', alignItems: 'center', gap: '10px' }}>
                    <div style={{ flex: 1, height: '4px', background: '#e0e0e0', borderRadius: '2px', overflow: 'hidden' }}>
                      <div style={{
                        height: '100%',
                        width: strength === 1 ? '33%' : strength === 2 ? '66%' : '100%',
                        background: strength === 1 ? '#ef4444' : strength === 2 ? '#f59e0b' : '#10b981',
                        transition: 'all 0.3s ease'
                      }} />
                    </div>
                    <span style={{ fontSize: '0.75rem', fontWeight: 'bold', color: strength === 1 ? '#ef4444' : strength === 2 ? '#f59e0b' : '#10b981' }}>
                      {strength === 1 ? 'ضعيفة' : strength === 2 ? 'متوسطة' : 'قوية'}
                    </span>
                  </div>
                )}
              </label>

              <label className="add-user-page__field">
                <span className="add-user-page__label">الدور</span>
                <select name="position" value={formState.position} onChange={onChange}>
                  <option value="admin">admin</option>
                  <option value="user">user</option>
                  <option value="store">store</option>
                </select>
              </label>

              <button type="submit" className="add-user-page__submit" disabled={status.loading}>
                {status.loading ? 'جار الإضافة...' : 'إنشاء المستخدم'}
              </button>

              {status.error && <p className="add-user-page__error">{status.error}</p>}
              {status.success && <p className="add-user-page__success">{status.success}</p>}
            </form>
          </div>
        </div>
      </section>
    </AdminLayout>
  );
}
