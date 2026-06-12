import React, { useState } from 'react';
import { FaTimes, FaShoppingBag, FaTruck, FaMapMarkerAlt, FaPhone, FaUser, FaClipboardList } from 'react-icons/fa';
import Swal from 'sweetalert2';
import { buildApiUrl } from '../api';
import { clearCartStore } from '../utils/cartUtils';
import { getFreshToken } from '../session';
import { getApiErrorMessage } from '../utils/apiErrors';
import './CheckoutModal.css';

const CheckoutModal = ({ isOpen, onClose, product, store, selectedColor, selectedSize, storeItems, storeId, orderQuantity = 1 }) => {
    const [formData, setFormData] = useState({
        full_name: '',
        phone_number: '',
        governorate: '',
        detailed_address: '',
        notes: ''
    });
    const [loading, setLoading] = useState(false);

    if (!isOpen) return null;
    if (!product && (!storeItems || storeItems.length === 0)) return null;

    // Calculate totals helper
    const calculateItemPrice = (item) => {
        const base = Number(item.price);
        const discount = Number(item.discount_percent || 0);
        return discount > 0 ? base * (1 - discount / 100) : base;
    };

    const orderItems = storeItems || [{
        product_id: product?.id,
        name: product?.name_ar,
        price: Number(product?.price) || 0,
        image: product?.images?.[0] || product?.image_url,
        color: selectedColor,
        size: selectedSize,
        quantity: orderQuantity || 1
    }];

    const targetStoreId = storeId || product?.shop_id;
    const totalPrice = orderItems.reduce((sum, item) => {
        const price = Number(item.price);
        const discount = Number(item.discount_percent || 0);
        const finalPrice = discount > 0 ? price * (1 - discount / 100) : price;
        return sum + (finalPrice * item.quantity);
    }, 0);

    const jordanCities = [
        "عمان", "الزرقاء", "إربد", "عجلون",
        "جرش", "المفرق", "السلط", "مادبا", "الكرك",
        "الطفيلة", "معان", "العقبة"
    ];

    const handleSubmit = async (e) => {
        e.preventDefault();
        setLoading(true);

        if (totalPrice <= 0) {
            Swal.fire('خطأ', 'لا يمكن طلب منتجات بدون سعر', 'error');
            setLoading(false);
            return;
        }

        try {
            // Get fresh token (auto-refreshes if expired)
            const token = await getFreshToken();

            if (!token) {
                Swal.fire('تنبيه', 'يرجى تسجيل الدخول أولاً', 'warning');
                onClose();
                return;
            }

            const orderData = {
                shop_id: targetStoreId,
                total_price: totalPrice,
                shipping_details: {
                    full_name: formData.full_name,
                    phone_number: formData.phone_number,
                    governorate: formData.governorate,
                    detailed_address: formData.detailed_address
                },
                items: orderItems.map(item => {
                    const price = Number(item.price);
                    const discount = Number(item.discount_percent || 0);
                    const finalPrice = discount > 0 ? price * (1 - discount / 100) : price;
                    return {
                        product_id: item.product_id,
                        name: item.name,
                        price: finalPrice,
                        quantity: item.quantity,
                        color: item.color,
                        size: item.size,
                        image: item.image
                    };
                }),
                notes: formData.notes
            };

            console.log('[ORDER] Sending order:', orderData);

            if (!orderData.shop_id) {
                Swal.fire('خطأ', 'لم يتم العثور على معرّف المتجر', 'error');
                setLoading(false);
                return;
            }

            const res = await fetch(buildApiUrl('/orders'), {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': `Bearer ${token}`
                },
                body: JSON.stringify(orderData)
            });

            let data;
            try {
                data = await res.json();
            } catch {
                throw new Error(`خطأ في السيرفر (${res.status})`);
            }

            console.log('[ORDER] Response:', res.status, data);

            if (!res.ok || data?.success === false) {
                console.error('[ORDER] Error response:', res.status, JSON.stringify(data));
                throw new Error(getApiErrorMessage(data, 'فشل في إتمام الطلب'));
            }

            if (data.success) {
                if (storeItems) {
                    clearCartStore(targetStoreId);
                }

                Swal.fire({
                    icon: 'success',
                    title: '✅ تم إرسال طلبك بنجاح!',
                    html: `
                        <div style="text-align: center; direction: rtl;">
                            <p style="font-size: 16px; margin-bottom: 8px;">رقم الطلب: <strong>${data.order_id || ''}</strong></p>
                            <p style="color: #666;">تم إرسال إشعار لصاحب المتجر وسيتواصل معك قريباً لتأكيد الطلب.</p>
                        </div>
                    `,
                    confirmButtonText: 'تم',
                    confirmButtonColor: '#202644'
                });
                setFormData({ full_name: '', phone_number: '', governorate: '', detailed_address: '', notes: '' });
                onClose();
            } else {
                throw new Error(getApiErrorMessage(data, 'فشل في إتمام الطلب'));
            }
        } catch (error) {
            console.error('[ORDER] Error:', error);
            Swal.fire('خطأ', error.message || 'حدث خطأ أثناء إتمام الطلب. يرجى المحاولة لاحقاً', 'error');
        } finally {
            setLoading(false);
        }
    };

    return (
        <div className="checkout-modal-overlay" onClick={onClose}>
            <div className="checkout-modal-content" onClick={e => e.stopPropagation()}>
                <div className="checkout-modal-header">
                    <h3><FaShoppingBag /> إتمام الطلب</h3>
                    <button className="close-btn" onClick={onClose}><FaTimes /></button>
                </div>

                <div className="checkout-product-summary">
                    {orderItems.length === 1 ? (
                        <>
                            <img src={orderItems[0].image} alt={orderItems[0].name} loading="lazy" />
                            <div className="ps-info">
                                <h4>{orderItems[0].name}</h4>
                                <p>{calculateItemPrice(orderItems[0]).toFixed(2)} د.أ</p>
                                <div className="ps-options">
                                    {orderItems[0].color && <span className="ps-badge">اللون: {orderItems[0].color}</span>}
                                    {orderItems[0].size && <span className="ps-badge">المقاس: {orderItems[0].size}</span>}
                                </div>
                            </div>
                        </>
                    ) : (
                        <div className="multi-item-summary">
                            <h4>ملخص الطلب ({orderItems.length} منتجات)</h4>
                            <div className="mini-items-list">
                                {orderItems.map((item, idx) => (
                                    <div key={idx} className="mini-item">
                                        <span>{item.quantity}x {item.name}</span>
                                        <span>{(calculateItemPrice(item) * item.quantity).toFixed(2)} د.أ</span>
                                    </div>
                                ))}
                            </div>
                            <div className="total-row">
                                <strong>المجموع الكلي:</strong>
                                <strong>{totalPrice.toFixed(2)} د.أ</strong>
                            </div>
                        </div>
                    )}
                </div>

                <form onSubmit={handleSubmit} className="checkout-form">
                    <div className="form-section-title"><FaUser /> معلومات المستلم</div>
                    <div className="form-row">
                        <div className="form-group">
                            <label>الاسم الكامل</label>
                            <input
                                type="text"
                                value={formData.full_name}
                                onChange={e => setFormData({ ...formData, full_name: e.target.value })}
                                required
                            />
                        </div>
                        <div className="form-group">
                            <label>رقم الهاتف</label>
                            <input
                                type="tel"
                                value={formData.phone_number}
                                onChange={e => setFormData({ ...formData, phone_number: e.target.value })}
                                required
                            />
                        </div>
                    </div>

                    <div className="form-section-title"><FaTruck /> عنوان التوصيل</div>
                    <div className="form-group">
                        <label>المحافظة</label>
                        <select
                            value={formData.governorate}
                            onChange={e => setFormData({ ...formData, governorate: e.target.value })}
                            required
                        >
                            <option value="">اختر المحافظة...</option>
                            {jordanCities.map(c => <option key={c} value={c}>{c}</option>)}
                        </select>
                    </div>
                    <div className="form-group">
                        <label>العنوان بالتفصيل</label>
                        <textarea
                            rows="2"
                            value={formData.detailed_address}
                            onChange={e => setFormData({ ...formData, detailed_address: e.target.value })}
                            placeholder="اسم الشارع، رقم البناية..."
                            required
                        ></textarea>
                    </div>

                    <div className="form-group">
                        <label><FaClipboardList /> ملاحظات إضافية (اختياري)</label>
                        <textarea
                            rows="2"
                            value={formData.notes}
                            onChange={e => setFormData({ ...formData, notes: e.target.value })}
                        ></textarea>
                    </div>

                    <button type="submit" className="place-order-btn" disabled={loading}>
                        {loading ? 'جاري المعالجة...' : 'تأكيد الطلب'}
                    </button>
                </form>
            </div>
        </div>
    );
};

export default CheckoutModal;
