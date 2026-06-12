import React, { useState, useEffect } from 'react';
import { FaShoppingBag, FaClock, FaCheckCircle, FaTruck, FaTimesCircle, FaMapMarkerAlt, FaPhone } from 'react-icons/fa';
import { buildApiUrl } from '../api';
import { getSession, getFreshToken } from '../session';
import './MyOrdersPage.css';

const MyOrdersPage = () => {
    const [orders, setOrders] = useState([]);
    const [loading, setLoading] = useState(true);
    const user = getSession();

    useEffect(() => {
        const fetchOrders = async () => {
            if (!user) return;
            try {
                // Get fresh token (auto-refreshes if expired)
                const token = await getFreshToken();
                if (!token) return;

                const res = await fetch(buildApiUrl('/orders/my'), {
                    headers: {
                        'Authorization': `Bearer ${token}`
                    }
                });

                const data = await res.json();
                if (data.success) {
                    setOrders(data.orders);
                }
            } catch (error) {
                console.error('Error fetching orders:', error);
            } finally {
                setLoading(false);
            }
        };

        fetchOrders();
    }, [user?.uid]);

    const getStatusIcon = (status) => {
        switch (status) {
            case 'pending': return <FaClock className="status-icon pending" />;
            case 'confirmed': return <FaCheckCircle className="status-icon confirmed" />;
            case 'shipped': return <FaTruck className="status-icon shipped" />;
            case 'delivered': return <FaCheckCircle className="status-icon delivered" />;
            case 'cancelled': return <FaTimesCircle className="status-icon cancelled" />;
            default: return <FaClock className="status-icon" />;
        }
    };

    const getStatusLabel = (status) => {
        switch (status) {
            case 'pending': return 'قيد الانتظار';
            case 'confirmed': return 'تم التأكيد';
            case 'shipped': return 'جاري التوصيل';
            case 'delivered': return 'تم التسليم';
            case 'cancelled': return 'ملغي';
            default: return status;
        }
    };

    if (loading) return <div className="orders-loading">جاري تحميل طلباتك...</div>;

    return (
        <div className="my-orders-container">
            <div className="orders-header">
                <h1><FaShoppingBag /> طلباتي</h1>
                <p>تابع حالة طلباتك من المحلات</p>
            </div>

            {orders.length === 0 ? (
                <div className="no-orders">
                    <FaShoppingBag />
                    <p>لا يوجد لديك طلبات حالياً</p>
                    <button onClick={() => window.location.href = '/search'} className="start-shopping-btn">ابدأ التسوق الآن</button>
                </div>
            ) : (
                <div className="orders-list">
                    {orders.map(order => {
                        const steps = ['pending', 'confirmed', 'shipped', 'delivered'];
                        const stepLabels = ['قيد الانتظار', 'تم التأكيد', 'جاري الشحن', 'تم التسليم'];
                        const stepIcons = ['🕐', '✅', '🚚', '📦'];
                        const isCancelled = order.status === 'cancelled';
                        const currentStep = isCancelled ? -1 : steps.indexOf(order.status);

                        return (
                            <div key={order.id} className="order-card">
                                <div className="order-card-header">
                                    <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                                        <span className="order-id" style={{
                                            background: '#f1f5f9',
                                            padding: '4px 10px',
                                            borderRadius: '8px',
                                            fontSize: '0.85rem',
                                            fontWeight: '700',
                                            color: '#475569',
                                            fontFamily: 'monospace'
                                        }}>#{order.id?.slice(-6).toUpperCase()}</span>
                                        <span className="order-date">{new Date(order.created_at).toLocaleDateString('ar-EG', { year: 'numeric', month: 'long', day: 'numeric' })}</span>
                                    </div>
                                    <div className={`status-badge ${order.status}`} style={{
                                        padding: '6px 16px',
                                        borderRadius: '20px',
                                        fontWeight: '700',
                                        fontSize: '0.9rem',
                                        ...(order.status === 'pending' ? { background: '#fef3c7', color: '#92400e' } :
                                            order.status === 'confirmed' ? { background: '#dbeafe', color: '#1e40af' } :
                                                order.status === 'shipped' ? { background: '#e0e7ff', color: '#3730a3' } :
                                                    order.status === 'delivered' ? { background: '#dcfce7', color: '#166534' } :
                                                        order.status === 'cancelled' ? { background: '#fee2e2', color: '#991b1b' } :
                                                            { background: '#f1f5f9', color: '#475569' })
                                    }}>
                                        {getStatusIcon(order.status)}
                                        <span style={{ marginRight: '6px' }}>{getStatusLabel(order.status)}</span>
                                    </div>
                                </div>

                                {/* Order Progress Tracker */}
                                {!isCancelled && (
                                    <div style={{
                                        padding: '20px 16px',
                                        background: '#f8fafc',
                                        borderRadius: '12px',
                                        margin: '12px 0'
                                    }}>
                                        <div style={{
                                            display: 'flex',
                                            alignItems: 'center',
                                            justifyContent: 'space-between',
                                            position: 'relative'
                                        }}>
                                            {/* Progress Line */}
                                            <div style={{
                                                position: 'absolute',
                                                top: '20px',
                                                left: '10%',
                                                right: '10%',
                                                height: '3px',
                                                background: '#e2e8f0',
                                                borderRadius: '2px',
                                                zIndex: 0
                                            }}>
                                                <div style={{
                                                    width: `${Math.max(0, (currentStep / (steps.length - 1)) * 100)}%`,
                                                    height: '100%',
                                                    background: 'linear-gradient(90deg, #202644, #10b981)',
                                                    borderRadius: '2px',
                                                    transition: 'width 0.5s ease'
                                                }} />
                                            </div>
                                            {steps.map((step, idx) => (
                                                <div key={step} style={{
                                                    display: 'flex',
                                                    flexDirection: 'column',
                                                    alignItems: 'center',
                                                    gap: '8px',
                                                    zIndex: 1,
                                                    flex: 1
                                                }}>
                                                    <div style={{
                                                        width: '40px',
                                                        height: '40px',
                                                        borderRadius: '50%',
                                                        display: 'flex',
                                                        alignItems: 'center',
                                                        justifyContent: 'center',
                                                        fontSize: '1.2rem',
                                                        background: idx <= currentStep
                                                            ? 'linear-gradient(135deg, #202644, #3b5998)'
                                                            : 'white',
                                                        color: idx <= currentStep ? 'white' : '#94a3b8',
                                                        border: idx <= currentStep
                                                            ? '3px solid #202644'
                                                            : '3px solid #e2e8f0',
                                                        boxShadow: idx === currentStep
                                                            ? '0 0 0 4px rgba(32, 38, 68, 0.2)'
                                                            : 'none',
                                                        transition: 'all 0.3s ease'
                                                    }}>
                                                        {stepIcons[idx]}
                                                    </div>
                                                    <span style={{
                                                        fontSize: '0.75rem',
                                                        fontWeight: idx <= currentStep ? '700' : '500',
                                                        color: idx <= currentStep ? '#1e293b' : '#94a3b8',
                                                        textAlign: 'center'
                                                    }}>{stepLabels[idx]}</span>
                                                </div>
                                            ))}
                                        </div>
                                    </div>
                                )}

                                {isCancelled && (
                                    <div style={{
                                        padding: '12px 16px',
                                        background: '#fef2f2',
                                        borderRadius: '10px',
                                        margin: '12px 0',
                                        textAlign: 'center',
                                        color: '#dc2626',
                                        fontWeight: '600',
                                        fontSize: '0.95rem'
                                    }}>
                                        ❌ تم إلغاء هذا الطلب
                                    </div>
                                )}

                                <div className="order-items">
                                    {order.items.map((item, idx) => (
                                        <div key={idx} className="order-item">
                                            <img src={item.image} alt={item.name} loading="lazy" />
                                            <div className="item-info">
                                                <h4>{item.name}</h4>
                                                <p>{Number(item.price).toFixed(2)} د.أ × {item.quantity}</p>
                                                <div className="item-variants">
                                                    {item.color && <span className="variant-badge">اللون: {item.color}</span>}
                                                    {item.size && <span className="variant-badge">المقاس: {item.size}</span>}
                                                </div>
                                            </div>
                                        </div>
                                    ))}
                                </div>

                                <div className="order-footer">
                                    <div className="order-total">
                                        <span>المجموع الكلي:</span>
                                        <strong>{Number(order.total_price).toFixed(2)} د.أ</strong>
                                    </div>
                                    <div className="shipping-info-summary">
                                        <p><FaMapMarkerAlt /> {order.shipping_details?.governorate} - {order.shipping_details?.detailed_address}</p>
                                    </div>
                                </div>
                            </div>
                        );
                    })}
                </div>
            )}
        </div>
    );
};

export default MyOrdersPage;
