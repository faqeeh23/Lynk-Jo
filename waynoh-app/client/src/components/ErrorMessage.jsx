import React from 'react';
import { FaExclamationTriangle, FaRedo, FaWifi } from 'react-icons/fa';
import './ErrorMessage.css';

/**
 * Reusable Error Message Component
 * Usage: <ErrorMessage message="Something went wrong" onRetry={() => refetch()} />
 */
const ErrorMessage = ({
    message = 'حدث خطأ غير متوقع',
    type = 'error', // 'error' | 'warning' | 'network'
    onRetry,
    showIcon = true,
    className = ''
}) => {
    const icons = {
        error: FaExclamationTriangle,
        warning: FaExclamationTriangle,
        network: FaWifi
    };

    const Icon = icons[type] || FaExclamationTriangle;

    return (
        <div className={`error-message error-message--${type} ${className}`}>
            {showIcon && (
                <div className="error-message__icon">
                    <Icon />
                </div>
            )}

            <div className="error-message__content">
                <p className="error-message__text">{message}</p>

                {onRetry && (
                    <button
                        className="error-message__retry btn btn-outline"
                        onClick={onRetry}
                    >
                        <FaRedo />
                        إعادة المحاولة
                    </button>
                )}
            </div>
        </div>
    );
};

export default ErrorMessage;
