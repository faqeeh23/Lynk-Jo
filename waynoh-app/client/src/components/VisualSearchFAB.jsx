import React from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { FaCamera } from 'react-icons/fa';
import './VisualSearchFAB.css';

const VisualSearchFAB = () => {
    const navigate = useNavigate();
    const location = useLocation();

    // Check if we're on a product details page
    const isProductPage = location.pathname.startsWith('/product/');

    return (
        <button
            className={`visual-search-fab ${isProductPage ? 'fab-on-product-page' : ''}`}
            onClick={() => navigate('/image-search')}
            aria-label="ابحث بصورة"
        >
            <div className="fab-content">
                <FaCamera className="fab-icon" />
                <span className="fab-text">ابحث بلقطة</span>
            </div>
            <div className="fab-glow"></div>
        </button>
    );
};

export default VisualSearchFAB;

