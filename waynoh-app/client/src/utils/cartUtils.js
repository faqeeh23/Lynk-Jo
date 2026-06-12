import { getSession } from '../session';

const getCartKey = () => {
    const session = getSession();
    // Use user ID if available, otherwise fallback to guest key
    const userId = session?.localId || session?.user?.uid;
    return userId ? `waynoh_cart_${userId}` : 'waynoh_cart_guest';
};

export const getCart = () => {
    try {
        const cart = localStorage.getItem(getCartKey());
        return cart ? JSON.parse(cart) : [];
    } catch (e) {
        return [];
    }
};

export const addToCart = (product, color, size, quantity = 1) => {
    const cart = getCart();

    // Create a unique identifier for the item combination
    const newItem = {
        id: `${product.id}-${color || 'default'}-${size || 'default'}`,
        product_id: product.id,
        name: product.name_ar,
        price: Number(product.price),
        image: product.image_url || (product.images && product.images[0]),
        shop_id: product.shop_id,
        shop_name: product.store_name, // Should be passed if available
        color: color,
        size: size,
        quantity: quantity,
        max_quantity: product.quantity !== undefined && product.quantity !== null ? Number(product.quantity) : null,
        added_at: new Date().toISOString()
    };

    // Check if item already exists
    const existingItemIndex = cart.findIndex(item => item.id === newItem.id);

    if (existingItemIndex > -1) {
        const existingItem = cart[existingItemIndex];
        const newTotal = existingItem.quantity + quantity;

        if (existingItem.max_quantity !== null && newTotal > existingItem.max_quantity) {
            // Don't increase beyond max
            // Optionally dispatch a warning event or just cap it?
            // For now, let's just cap it or do nothing.
            // Better to return early or throw error, but for simple UX let's cap.
            cart[existingItemIndex].quantity = existingItem.max_quantity;
        } else {
            cart[existingItemIndex].quantity += quantity;
        }
    } else {
        // Check if initial quantity exceeds max
        if (newItem.max_quantity !== null && newItem.quantity > newItem.max_quantity) {
            newItem.quantity = newItem.max_quantity;
        }
        cart.push(newItem);
    }

    localStorage.setItem(getCartKey(), JSON.stringify(cart));
    window.dispatchEvent(new Event('cart-updated')); // Notify listeners
    return cart;
};

export const removeFromCart = (itemId) => {
    const cart = getCart();
    const updatedCart = cart.filter(item => item.id !== itemId);
    localStorage.setItem(getCartKey(), JSON.stringify(updatedCart));
    window.dispatchEvent(new Event('cart-updated'));
    return updatedCart;
};

export const updateQuantity = (itemId, newQuantity) => {
    const cart = getCart();
    const itemIndex = cart.findIndex(item => item.id === itemId);

    if (itemIndex > -1) {
        if (newQuantity <= 0) {
            cart.splice(itemIndex, 1);
        } else {
            const item = cart[itemIndex];
            if (item.max_quantity !== null && newQuantity > item.max_quantity) {
                cart[itemIndex].quantity = item.max_quantity;
                // Dispatch warning event if needed
            } else {
                cart[itemIndex].quantity = newQuantity;
            }
        }
        localStorage.setItem(getCartKey(), JSON.stringify(cart));
        window.dispatchEvent(new Event('cart-updated'));
    }
    return cart;
};

export const clearCartStore = (shopId) => {
    const cart = getCart();
    const updatedCart = cart.filter(item => item.shop_id !== shopId);
    localStorage.setItem(getCartKey(), JSON.stringify(updatedCart));
    window.dispatchEvent(new Event('cart-updated'));
    return updatedCart;
};

export const getCartCount = () => {
    const cart = getCart();
    return cart.reduce((total, item) => total + item.quantity, 0);
};

// Listen for session changes (login/logout) to update cart view
if (typeof window !== 'undefined') {
    window.addEventListener('session-changed', () => {
        // Trigger cart update so UI refreshes with new user's cart
        window.dispatchEvent(new Event('cart-updated'));
    });
}
