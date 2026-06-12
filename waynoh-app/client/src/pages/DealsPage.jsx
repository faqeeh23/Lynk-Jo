import React, { useState, useEffect, useMemo, useCallback } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
    FaArrowRight,
    FaArrowLeft,
    FaSearch,
    FaTag,
    FaPercent,
    FaFire,
} from 'react-icons/fa';
import { buildApiUrl } from '../api';
import './DealsPage.css';

const PAGE_SIZE = 40;

export default function DealsPage() {
    const navigate = useNavigate();
    const [stores, setStores] = useState([]);
    const [total, setTotal] = useState(0);
    const [loading, setLoading] = useState(true);
    const [loadingMore, setLoadingMore] = useState(false);
    const [offset, setOffset] = useState(0);
    const [searchTerm, setSearchTerm] = useState('');

    // Fetch stores with deals from API
    const fetchDeals = useCallback(async (currentOffset = 0, append = false) => {
        try {
            if (!append) setLoading(true);
            else setLoadingMore(true);

            const params = new URLSearchParams({
                limit: String(PAGE_SIZE),
                offset: String(currentOffset),
            });

            const url = buildApiUrl(`/products/deals?${params.toString()}`);
            const res = await fetch(url);
            if (res.ok) {
                const data = await res.json();
                const fetchedStores = data.stores || [];
                if (append) {
                    setStores(prev => [...prev, ...fetchedStores]);
                } else {
                    setStores(fetchedStores);
                }
                setTotal(data.total || 0);
            }
        } catch (err) {
            console.error('Error fetching deals:', err);
        } finally {
            setLoading(false);
            setLoadingMore(false);
        }
    }, []);

    useEffect(() => {
        setOffset(0);
        fetchDeals(0);
    }, [fetchDeals]);

    const handleLoadMore = () => {
        const newOffset = offset + PAGE_SIZE;
        setOffset(newOffset);
        fetchDeals(newOffset, true);
    };

    // Filter by search
    const filteredStores = useMemo(() => {
        if (!searchTerm.trim()) return stores;
        const term = searchTerm.trim().toLowerCase();
        return stores.filter(s => {
            const name = (s.name_ar || s.name || '').toLowerCase();
            const nameEn = (s.name || '').toLowerCase();
            return name.includes(term) || nameEn.includes(term);
        });
    }, [stores, searchTerm]);

    const hasMore = stores.length < total;

    const handleStoreClick = (storeId) => {
        navigate(`/shop/${storeId}?deals=true`);
    };

    return (
        <div className="deals-page">
            {/* Hero Section - Orange Gradient */}
            <div className="deals-hero">
                <div className="deals-hero-bg-shapes">
                    <div className="hero-circle c1" />
                    <div className="hero-circle c2" />
                    <div className="hero-circle c3" />
                </div>
                <div className="deals-hero-content">
                    <Link to="/" className="deals-back-btn">
                        <FaArrowRight />
                    </Link>
                    <div className="deals-hero-badge">
                        <FaFire /> عروض حصرية من المتاجر
                    </div>
                    <h1>تخفيضات المتاجر 🔥</h1>
                    <p>اسعار افضل من اي مكان</p>

                    {/* Search Bar */}
                    <div className="deals-search-wrapper">
                        <FaSearch className="deals-search-icon" />
                        <input
                            type="text"
                            placeholder="ابحث عن متجر..."
                            value={searchTerm}
                            onChange={(e) => setSearchTerm(e.target.value)}
                            className="deals-search-input"
                            id="deals-search"
                        />
                    </div>
                </div>
            </div>

            {/* Content */}
            <div className="deals-content">
                {loading ? (
                    <div className="deals-list">
                        {Array(4).fill(0).map((_, i) => (
                            <div key={`sk-${i}`} className="deal-card-skeleton">
                                <div className="dcs-right">
                                    <div className="dcs-circle" />
                                    <div className="dcs-line w60" />
                                    <div className="dcs-line w40" />
                                </div>
                                <div className="dcs-left">
                                    <div className="dcs-image" />
                                </div>
                            </div>
                        ))}
                    </div>
                ) : filteredStores.length === 0 ? (
                    <div className="deals-empty">
                        <div className="deals-empty-icon">🏷️</div>
                        <h3>{searchTerm ? 'لا توجد نتائج' : 'لا توجد عروض حالياً'}</h3>
                        <p>{searchTerm ? 'جرّب البحث بكلمة أخرى' : 'لا يوجد متاجر عندها عروض الآن، عد لاحقاً!'}</p>
                    </div>
                ) : (
                    <>
                        <div className="deals-list">
                            {filteredStores.map((store) => (
                                <DealStoreCard
                                    key={store.id}
                                    store={store}
                                    onClick={() => handleStoreClick(store.id)}
                                />
                            ))}
                        </div>

                        {hasMore && !searchTerm && (
                            <div className="deals-load-more">
                                <button
                                    className="deals-load-more-btn"
                                    onClick={handleLoadMore}
                                    disabled={loadingMore}
                                    id="deals-load-more"
                                >
                                    {loadingMore ? 'جاري التحميل...' : 'عرض المزيد'}
                                </button>
                            </div>
                        )}
                    </>
                )}
            </div>
        </div>
    );
}

/* ─── Deal Store Card Component ─── */
function DealStoreCard({ store, onClick }) {
    const logoImage =
        store.logoUrl ||
        store.logo ||
        store.logo_url ||
        store.image_url ||
        'https://placehold.co/80x80/202644/ffffff?text=Logo';

    const nameAr = store.name_ar || store.name || '';
    const dealCount = store.deal_count || 0;
    const maxDiscount = store.max_discount || 0;
    const featured = store.featured_product;

    const featuredImage = featured?.image || 'https://placehold.co/200x200/f8fafc/94a3b8?text=منتج';
    const featuredPrice = featured?.price || 0;
    const featuredDiscountedPrice = featured?.discounted_price || 0;

    return (
        <div className="deal-store-card" onClick={onClick}>
            {/* Discount Badge */}
            <div className="deal-discount-badge">
                <span className="deal-discount-value">{Math.round(maxDiscount)}%</span>
            </div>

            {/* Card Content - Two Sections */}
            <div className="deal-card-body">
                {/* Right Side: Store Info */}
                <div className="deal-card-right">
                    <div className="deal-store-logo">
                        <img src={logoImage} alt={nameAr} loading="lazy" />
                    </div>
                    <h3 className="deal-store-name">{nameAr}</h3>
                    <span className="deal-count-label">
                        <FaTag /> {dealCount} عرض {dealCount > 1 ? 'متاح' : 'فقط'}
                    </span>

                    {featured && featuredDiscountedPrice > 0 && (
                        <div className="deal-price-block">
                            <span className="deal-new-price">{featuredDiscountedPrice.toFixed(2)} <small>د.أ</small></span>
                            {featuredPrice > 0 && featuredPrice !== featuredDiscountedPrice && (
                                <span className="deal-old-price">{featuredPrice.toFixed(2)} د.أ</span>
                            )}
                        </div>
                    )}
                </div>

                {/* Left Side: Featured Product Image */}
                <div className="deal-card-left">
                    <div className="deal-product-image">
                        <img src={featuredImage} alt="عرض" loading="lazy" />
                    </div>
                </div>
            </div>

            {/* CTA Button */}
            <button className="deal-cta-btn" onClick={(e) => { e.stopPropagation(); onClick(); }}>
                عرض وتصفح عروض {nameAr} <FaArrowLeft className="deal-cta-arrow" />
            </button>
        </div>
    );
}
