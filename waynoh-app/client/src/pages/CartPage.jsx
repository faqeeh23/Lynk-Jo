import React, { useState, useEffect } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { FaTrash, FaMinus, FaPlus, FaStore, FaArrowRight, FaShoppingBag } from 'react-icons/fa';
import { getCart, removeFromCart, updateQuantity } from '../utils/cartUtils';
import CheckoutModal from '../components/CheckoutModal';
import './CartPage.css';

const CartPage = () => {
    const [cartItems, setCartItems] = useState([]);
    const [groupedItems, setGroupedItems] = useState({});
    const [isCheckoutOpen, setIsCheckoutOpen] = useState(false);
    const [checkoutStore, setCheckoutStore] = useState(null);
    const navigate = useNavigate();

    useEffect(() => {
        loadCart();
        window.addEventListener('cart-updated', loadCart);
        return () => window.removeEventListener('cart-updated', loadCart);
    }, []);

    const loadCart = () => {
        const items = getCart();
        setCartItems(items);

        // Group by shop_id
        const grouped = items.reduce((acc, item) => {
            if (!acc[item.shop_id]) {
                acc[item.shop_id] = {
                    shop_id: item.shop_id,
                    shop_name: item.shop_name,
                    items: []
                };
            }
            acc[item.shop_id].items.push(item);
            return acc;
        }, {});
        setGroupedItems(grouped);
    };

    const handleRemove = (itemId) => {
        removeFromCart(itemId);
    };

    const handleQuantityChange = (itemId, newQty) => {
        updateQuantity(itemId, newQty);
    };

    const handleCheckout = (storeData) => {
        setCheckoutStore(storeData);
        setIsCheckoutOpen(true);
    };

    if (cartItems.length === 0) {
        return (
            <div className="empty-cart-container">
                <FaShoppingBag size={80} color="#cbd5e1" />
                <h2>سلة المشتريات فارغة</h2>
                <p>لم تقم بإضافة أي منتجات للسلة بعد.</p>
                <Link to="/" className="continue-shopping-btn">تسوق الآن</Link>
            </div>
        );
    }

    return (
        <div className="cart-page-container">
            <div className="cart-header">
                <h1>سلة المشتريات ({cartItems.length})</h1>
                <Link to="/" className="back-link"><FaArrowRight /> متابعة التسوق</Link>
            </div>

            <div className="cart-groups">
                {Object.values(groupedItems).map(group => (
                    <div key={group.shop_id} className="store-cart-group">
                        <div className="store-header">
                            <FaStore />
                            <h3>{group.shop_name || 'اسم المتجر غير متوفر'}</h3>
                        </div>

                        <div className="cart-items-list">
                            {group.items.map(item => (
                                <div key={item.id} className="cart-item">
                                    <img src={item.image} alt={item.name} className="cart-item-image" loading="lazy" />
                                    <div className="cart-item-details">
                                        <h4>{item.name}</h4>
                                        <div className="cart-item-meta">
                                            {item.color && <span>اللون: {item.color}</span>}
                                            {item.size && <span>المقاس: {item.size}</span>}
                                        </div>
                                        <div className="cart-item-price">
                                            {item.price} د.أ
                                        </div>
                                    </div>
                                    <div className="cart-item-actions">
                                        <div className="qty-controls">
                                            <button onClick={() => handleQuantityChange(item.id, item.quantity - 1)}><FaMinus /></button>
                                            <span>{item.quantity}</span>
                                            <button onClick={() => handleQuantityChange(item.id, item.quantity + 1)}><FaPlus /></button>
                                        </div>
                                        <button className="remove-btn" onClick={() => handleRemove(item.id)}>
                                            <FaTrash />
                                        </button>
                                    </div>
                                </div>
                            ))}
                        </div>

                        <div className="store-footer">
                            <div className="store-total">
                                المجموع: <strong>
                                    {group.items.reduce((sum, item) => sum + (item.price * item.quantity), 0).toFixed(2)} د.أ
                                </strong>
                            </div>
                            <button className="checkout-store-btn" onClick={() => handleCheckout(group)}>
                                إتمام الطلب من هذا المتجر
                            </button>
                        </div>
                    </div>
                ))}
            </div>

            {isCheckoutOpen && checkoutStore && (
                <CheckoutModal
                    isOpen={isCheckoutOpen}
                    onClose={() => setIsCheckoutOpen(false)}
                    storeItems={checkoutStore.items}
                    storeId={checkoutStore.shop_id}
                />
            )}
        </div>
    );
};

export default CartPage;
