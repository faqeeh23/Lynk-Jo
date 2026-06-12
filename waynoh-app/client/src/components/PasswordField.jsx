import React, { useId, useState } from 'react';
import { FaEye, FaEyeSlash } from 'react-icons/fa';
import './PasswordField.css';

/**
 * حقل كلمة مرور مع زر إظهار/إخفاء — للاستخدام في كل النماذج.
 */
export default function PasswordField({
  id,
  name,
  value,
  onChange,
  placeholder,
  autoComplete = 'current-password',
  required = false,
  disabled = false,
  className = '',
  inputClassName = '',
  autoFocus = false,
  ...rest
}) {
  const [visible, setVisible] = useState(false);
  const uid = useId();
  const inputId = id || `pw-${uid}`;

  return (
    <div className={`password-field-wrap ${className}`.trim()}>
      <input
        id={inputId}
        type={visible ? 'text' : 'password'}
        name={name}
        value={value}
        onChange={onChange}
        placeholder={placeholder}
        autoComplete={autoComplete}
        required={required}
        disabled={disabled}
        autoFocus={autoFocus}
        className={`password-field-input ${inputClassName}`.trim()}
        {...rest}
      />
      <button
        type="button"
        className="password-field-toggle"
        onClick={() => setVisible((v) => !v)}
        aria-label={visible ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور'}
        tabIndex={0}
        disabled={disabled}
      >
        {visible ? <FaEyeSlash aria-hidden /> : <FaEye aria-hidden />}
      </button>
    </div>
  );
}
