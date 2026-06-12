import React, { useState, useEffect } from 'react';
import { FaShoppingBag, FaClock, FaCheckCircle, FaTruck, FaMapMarkerAlt, FaPhone, FaUser, FaFilter, FaCalendarAlt } from 'react-icons/fa';
import { buildApiUrl } from '../../api';
import { getSession, getFreshToken } from '../../session';
import Swal from 'sweetalert2';
import './OrdersManager.css';

const OrdersManager = ({ store }) => {
    const [orders, setOrders] = useState([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState(null);
    const [filter, setFilter] = useState('all');
    const user = getSession();

    // ...

    const fetchOrders = async () => {
        if (!user) {
            setLoading(false);
            return;
        }
        setError(null);
        try {
            const token = await getFreshToken();
            if (!token) {
                setLoading(false);
                return;
            }

            const res = await fetch(buildApiUrl('/orders/store'), {
                headers: {
                    'Authorization': `Bearer ${token}`
                }
            });

            const data = await res.json();
            if (data.success) {
                setOrders(data.orders);
            } else {
                setError(data.error?.message || data.detail || 'فشل تحميل الطلبات');
            }
        } catch (error) {
            console.error('Error fetching orders:', error);
            setError('حدث خطأ في الاتصال بالخادم');
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        fetchOrders();
    }, [user?.uid]);

    const handleUpdateStatus = async (orderId, newStatus) => {
        try {
            const token = await getFreshToken();
            if (!token) return;

            const res = await fetch(buildApiUrl(`/orders/${orderId}/status`), {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': `Bearer ${token}`
                },
                body: JSON.stringify({ status: newStatus })
            });

            if (res.ok) {
                Swal.fire({
                    icon: 'success',
                    title: 'تم تحديث الحالة',
                    timer: 1500,
                    showConfirmButton: false
                });
                fetchOrders();
            } else {
                Swal.fire('خطأ', 'فشل تحديث حالة الطلب', 'error');
            }
        } catch (error) {
            console.error('Error updating status:', error);
            Swal.fire('خطأ', 'فشل تحديث حالة الطلب', 'error');
        }
    };

    const safeOrders = Array.isArray(orders) ? orders : [];
    // Robust filtering: ensure order is an object and has an ID
    const validOrders = safeOrders.filter(o => o && typeof o === 'object' && o.id);
    const filteredOrders = filter === 'all' ? validOrders : validOrders.filter(o => o.status === filter);

    console.log('OrdersManager Render:', { loading, error, ordersCount: orders?.length });

    const getStatusLabel = (status) => {
        if (!status) return 'غير محدد';
        if (typeof status !== 'string') return 'غير معروف';
        switch (status) {
            case 'pending': return 'انتظار';
            case 'confirmed': return 'مؤكد';
            case 'shipped': return 'مشحون';
            case 'delivered': return 'مستلم';
            case 'cancelled': return 'ملغي';
            default: return status;
        }
    };

    const formatDate = (dateString) => {
        if (!dateString) return '';
        try {
            const date = new Date(dateString);
            return new Intl.DateTimeFormat('ar-JO', {
                year: 'numeric',
                month: 'short',
                day: 'numeric',
                hour: '2-digit',
                minute: '2-digit'
            }).format(date);
        } catch (e) {
            return dateString;
        }
    };

    if (loading) return <div className="orders-loading">جاري تحميل الطلبات...</div>;

    if (error) return (
        <div className="orders-error-container" style={{ textAlign: 'center', padding: '2rem', color: '#ef4444' }}>
            <h3>حدث خطأ</h3>
            <p>{error}</p>
            <button onClick={fetchOrders} style={{ marginTop: '1rem', padding: '0.5rem 1rem', cursor: 'pointer' }}>إعادة المحاولة</button>
        </div>
    );

    return (
        <div className="orders-manager-container fade-in">
            <div className="section-header">
                <h2>إدارة الطلبات</h2>
                <p>تابع وحدث حالات طلبات زبائنك</p>
            </div>

            <div className="orders-filters">
                <button className={filter === 'all' ? 'active' : ''} onClick={() => setFilter('all')}>الكل</button>
                <button className={filter === 'pending' ? 'active' : ''} onClick={() => setFilter('pending')}>قيد الانتظار</button>
                <button className={filter === 'confirmed' ? 'active' : ''} onClick={() => setFilter('confirmed')}>مؤكد</button>
                <button className={filter === 'shipped' ? 'active' : ''} onClick={() => setFilter('shipped')}>جاري التوصيل</button>
                <button className={filter === 'delivered' ? 'active' : ''} onClick={() => setFilter('delivered')}>تم التسليم</button>
            </div>

            <div className="orders-grid">
                {filteredOrders.length === 0 ? (
                    <div className="no-orders-store">لا توجد طلبات في هذا القسم</div>
                ) : (
                    filteredOrders.map(order => (
                        <div key={order.id} className="store-order-card">
                            <div className="soc-header">
                                <div className="soc-header-info">
                                    <div className="order-id">#{order?.id ? order.id.slice(-6).toUpperCase() : 'N/A'}</div>
                                    <div className="order-date"><FaCalendarAlt /> {formatDate(order?.created_at)}</div>
                                </div>
                                <div className={`soc-status ${order?.status}`}>{getStatusLabel(order?.status)}</div>
                            </div>

                            <div className="soc-customer">
                                <div className="soc-info-row">
                                    <FaUser /> <span>{order?.shipping_details?.full_name || 'غير متوفر'}</span>
                                </div>
                                <div className="soc-info-row">
                                    <FaPhone /> <span>{order?.shipping_details?.phone_number || 'غير متوفر'}</span>
                                </div>
                                <div className="soc-info-row">
                                    <FaMapMarkerAlt /> <span>
                                        {order?.shipping_details?.governorate || ''} - {order?.shipping_details?.detailed_address || ''}
                                    </span>
                                </div>
                            </div>

                            <div className="soc-items">
                                {(order?.items || []).map((item, idx) => (
                                    <div key={idx} className="soc-item">
                                        <div className="soc-item-main">
                                            <span>{item?.name} ({item?.quantity})</span>
                                            <div className="soc-item-variants">
                                                {item?.color && <span className="variant-badge color">اللون: {item.color}</span>}
                                                {item?.size && <span className="variant-badge size">المقاس: {item.size}</span>}
                                            </div>
                                        </div>
                                        <strong>{item?.price} د.أ</strong>
                                    </div>
                                ))}
                            </div>

                            <div className="soc-footer">
                                <div className="soc-total">
                                    المجموع: <strong>{order?.total_price} د.أ</strong>
                                </div>
                                <div className="soc-actions">
                                    {order?.status === 'pending' && (
                                        <button className="btn-confirm" onClick={() => handleUpdateStatus(order.id, 'confirmed')}>تأكيد</button>
                                    )}
                                    {order?.status === 'confirmed' && (
                                        <button className="btn-ship" onClick={() => handleUpdateStatus(order.id, 'shipped')}>شحن</button>
                                    )}
                                    {order?.status === 'shipped' && (
                                        <button className="btn-deliver" onClick={() => handleUpdateStatus(order.id, 'delivered')}>تسليم</button>
                                    )}
                                    {['pending', 'confirmed'].includes(order?.status) && (
                                        <button className="btn-cancel" onClick={() => handleUpdateStatus(order.id, 'cancelled')}>إلغاء</button>
                                    )}
                                </div>
                            </div>
                        </div>
                    ))
                )}
            </div>
        </div>
    );
};

export default OrdersManager;
