import React, { useState, useEffect, useContext, useMemo, memo } from 'react';
import { Link } from 'react-router-dom';

import ProductCard from '../components/ProductCard';
import { DataContext } from '../contexts/DataContext';

import {
  FaHeart,
  FaArrowUp,
  FaChevronRight,
  FaChevronLeft,
  FaFire,
  FaClock,
  FaStar,
} from 'react-icons/fa';
import './Home.css';
import StoreCard from '../components/StoreCard';
import SkeletonCard from '../components/SkeletonCard';
import SkeletonStoreCard from '../components/SkeletonStoreCard';
import HomeBanners from '../components/HomeBanners';
import RecommendedStores from '../components/RecommendedStores';
import { buildApiUrl } from '../api';
import useSmartSlider from '../hooks/useSmartSlider';

/* ─────────────────────────────────────────────────────────
   CATEGORY DATA
───────────────────────────────────────────────────────── */
const CATEGORIES = [
  { id: 0, name: 'المتاجر', img: '/categories/all_stores.png', link: '/stores', badge: 'NEW' },
  { id: 1, name: 'نسائي',   img: '/categories/women.jpg',    link: '/search?category=نسائي' },
  { id: 2, name: 'رجالي',   img: '/categories/men.jpg',      link: '/search?category=رجالي' },
  { id: 3, name: 'أطفال',   img: '/categories/kids.jpg',     link: '/search?category=أطفال' },
  { id: 4, name: 'العطور',  img: '/categories/perfume.jpg',  link: '/search?category=عطور' },
  { id: 5, name: 'تجميل',   img: '/categories/beauty.jpg',   link: '/search?category=تجميل' },
];

/* ─────────────────────────────────────────────────────────
   SMALL REUSABLE PIECES
───────────────────────────────────────────────────────── */

/** Luxury section header with gold accent rule */
const SectionHeader = memo(function SectionHeader({ title, badge, icon: Icon, viewAllLink }) {
  return (
    <div className="section-header">
      <h2>
        {Icon && <Icon className="section-icon" />}
        {title}
        {badge && <span className="section-badge">{badge}</span>}
      </h2>
      {viewAllLink && (
        <Link to={viewAllLink} className="view-all-link">عرض الكل</Link>
      )}
    </div>
  );
});

/** Slider with glass nav buttons */
const SliderSection = memo(function SliderSection({ sliderRef, isAtStart, isAtEnd, onPrev, onNext, children, className = 'native-slider' }) {
  return (
    <div className="slider-wrapper">
      <div className={className} ref={sliderRef}>
        {children}
      </div>
      <div className="slider-nav-overlay">
        {!isAtStart && (
          <button className="nav-btn-glass" onClick={onPrev} aria-label="Previous">
            <FaChevronRight size={14} />
          </button>
        )}
        {!isAtEnd && (
          <button className="nav-btn-glass" onClick={onNext} aria-label="Next">
            <FaChevronLeft size={14} />
          </button>
        )}
      </div>
    </div>
  );
});

/* ─────────────────────────────────────────────────────────
   HOME PAGE
───────────────────────────────────────────────────────── */
export default function Home() {
    const { 
      stores: allStores, 
      setGlobalStores, 
      products: allProducts, 
      setProducts,
      mainCategories,
      isPrefetched
    } = useContext(DataContext);

    const [loading, setLoading]                 = useState(true);
    const [showScrollTop, setShowScrollTop]     = useState(false);
    const [recentlyViewed, setRecentlyViewed]   = useState([]);
    const [trendingStores, setTrendingStores]   = useState([]);
    const [trendingLoading, setTrendingLoading] = useState(true);
    const [homeConfig, setHomeConfig]           = useState(null);

    /* Slider refs */
    const categoriesSlider    = useSmartSlider();
    const newArrivalsSlider   = useSmartSlider();
    const trendingSlider      = useSmartSlider();
    const topFavsSlider       = useSmartSlider();
    const recentlyViewedSlider = useSmartSlider();

    /* ── Data fetching ── */
    useEffect(() => {
        // Local loading state for things not in DataContext
        const loadHomeExtras = async () => {
            try {
                const [trendRes, configRes] = await Promise.all([
                    fetch(buildApiUrl('/stores/trending?limit=6')),
                    fetch(buildApiUrl('/home-config')),
                ]);
                if (trendRes.ok) {
                    const j = await trendRes.json();
                    setTrendingStores(j.stores || []);
                }
                if (configRes.ok) {
                    const j = await configRes.json();
                    setHomeConfig(j.sections || {});
                }
            } catch (e) {
                console.error('Home extras fetch error:', e);
            } finally {
                setTrendingLoading(false);
            }
        };

        loadHomeExtras();

        try {
            setRecentlyViewed(JSON.parse(localStorage.getItem('recentlyViewed') || '[]'));
        } catch (e) {/**/}
    }, []);

    // Sync loading state with DataContext prefetch
    useEffect(() => {
        if (isPrefetched) {
            setLoading(false);
        }
    }, [isPrefetched]);

    /* ── Scroll ── */
    useEffect(() => {
        const onScroll = () => setShowScrollTop(window.scrollY > 400);
        window.addEventListener('scroll', onScroll, { passive: true });
        return () => window.removeEventListener('scroll', onScroll);
    }, []);

    /* ── Derived data ── */
    const uniqueRecentlyViewed = useMemo(() => {
        const unique = Array.from(new Map(recentlyViewed.map(p => [p.id, p])).values());
        return unique.filter(p => allStores.some(s => s.id === p.shop_id && !s.deleted));
    }, [recentlyViewed, allStores]);

    const topFavs = useMemo(
        () =>
            [...allProducts]
                .filter(p => allStores.some(s => s.id === p.shop_id))
                .sort((a, b) => (b.favoritesCount || 0) - (a.favoritesCount || 0))
                .slice(0, 10),
        [allProducts, allStores]
    );

    const newArrivals = useMemo(() => {
        const valid = allProducts.filter(p => allStores.some(s => s.id === p.shop_id));
        const ts = (p) => {
            const t = Date.parse(p.updated_at || p.created_at || '');
            return Number.isFinite(t) ? t : 0;
        };
        return [...valid]
            .sort((a, b) => ts(b) - ts(a) || String(b.id || '').localeCompare(String(a.id || '')))
            .slice(0, 15)
            .map(p => ({ ...p, is_new: true }));
    }, [allProducts, allStores]);

    /* Keep slider scroll-state in sync */
    useEffect(() => { newArrivalsSlider.checkScroll(); }, [newArrivals, loading]);
    useEffect(() => { trendingSlider.checkScroll(); },   [trendingStores, trendingLoading]);
    useEffect(() => { topFavsSlider.checkScroll(); },    [topFavs, loading]);
    useEffect(() => { recentlyViewedSlider.checkScroll(); }, [recentlyViewed, loading]);

    /* ── Helpers ── */
    const isEnabled = (key) => {
        if (!homeConfig) return true;
        return homeConfig[key]?.enabled !== false;
    };

    const getOrder = (key) => homeConfig?.[key]?.order ?? 99;

    const sections = ['categories', 'new_arrivals', 'trending', 'featured_stores', 'recommended_stores']
        .filter(isEnabled)
        .sort((a, b) => getOrder(a) - getOrder(b));

    /* ════════════════════════════════════════════
       RENDER SECTIONS
    ════════════════════════════════════════════ */
    const renderSection = (key) => {
        switch (key) {

            /* ── Categories + Hero Banner ── */
            case 'categories':
                return (
                    <section className="home-categories-section" key="categories">
                        {/* Hero Banner */}
                        <HomeBanners />

                        {/* Category circles */}
                        <div className="category-circles-wrapper">
                            <div className="category-circles-track" ref={categoriesSlider.ref}>
                                {/* ✅ Hardcoded "All Stores" remains as the entry point */}
                                <Link to="/stores" className="cat-circle-item">
                                    <div className="cat-circle-img-wrap">
                                        <img src="/categories/all_stores.png" alt="المتاجر" className="cat-circle-img" loading="lazy" />
                                        <span className="cat-circle-badge">NEW</span>
                                    </div>
                                    <span className="cat-circle-label">المتاجر</span>
                                </Link>

                                {loading ? (
                                    // Skeletons while loading
                                    Array(5).fill(0).map((_, i) => (
                                        <div key={`cat-sk-${i}`} className="cat-circle-item">
                                            <div className="cat-circle-img-wrap skeleton-pulse" style={{ background: '#eee' }}></div>
                                            <div className="skeleton-pulse" style={{ height: '10px', width: '50px', marginTop: '8px', borderRadius: '4px' }}></div>
                                        </div>
                                    ))
                                ) : (
                                    mainCategories.map(cat => (
                                        <Link key={cat.id} to={`/search?category=${cat.name_ar}`} className="cat-circle-item">
                                            <div className="cat-circle-img-wrap">
                                                <img 
                                                    src={cat.icon_url || 'https://ui-avatars.com/api/?name=' + cat.name_en} 
                                                    alt={cat.name_ar} 
                                                    className="cat-circle-img" 
                                                    loading="lazy" 
                                                />
                                            </div>
                                            <span className="cat-circle-label">{cat.name_ar}</span>
                                        </Link>
                                    ))
                                )}
                            </div>

                            {/* Nav arrows on hover (desktop only) */}
                            <button
                                className="cat-nav-btn cat-nav-prev"
                                onClick={() => categoriesSlider.scroll('next')}
                                aria-label="التالي"
                            >
                                <FaChevronRight size={11} />
                            </button>
                            <button
                                className="cat-nav-btn cat-nav-next"
                                onClick={() => categoriesSlider.scroll('prev')}
                                aria-label="السابق"
                            >
                                <FaChevronLeft size={11} />
                            </button>
                        </div>

                        {/* Recommended stores row */}
                        <RecommendedStores />
                    </section>
                );

      /* ── New Arrivals ── */
      case 'new_arrivals':
        return (
          <section className="featured-section new-arrivals" key="new_arrivals">
            <SectionHeader
              title="وصل حديثاً"
              badge="جديد"
              icon={FaStar}
              viewAllLink="/search?sort=newest"
            />
            <SliderSection
              sliderRef={newArrivalsSlider.ref}
              isAtStart={newArrivalsSlider.isAtStart}
              isAtEnd={newArrivalsSlider.isAtEnd}
              onPrev={() => newArrivalsSlider.scroll('prev')}
              onNext={() => newArrivalsSlider.scroll('next')}
            >
              {loading
                ? Array(6).fill(0).map((_, i) => (
                    <div key={`sk-new-${i}`} className="horizontal-item">
                      <SkeletonCard />
                    </div>
                  ))
                : newArrivals.length > 0
                  ? newArrivals.map((product, idx) => {
                      const store = allStores.find(s => s.id === product.shop_id);
                      return (
                        <div key={product.id} className="horizontal-item">
                          <ProductCard product={product} store={store} index={idx} />
                        </div>
                      );
                    })
                  : <div className="no-data">لا توجد منتجات حالياً</div>
              }
            </SliderSection>
          </section>
        );

      /* ── Trending Stores ── */
      case 'trending':
        return (
          <section className="trending-section" key="trending">
            <SectionHeader
              title="الأكثر رواجاً"
              badge="محدث الآن"
              icon={FaFire}
              viewAllLink="/stores"
            />
            <SliderSection
              sliderRef={trendingSlider.ref}
              isAtStart={trendingSlider.isAtStart}
              isAtEnd={trendingSlider.isAtEnd}
              onPrev={() => trendingSlider.scroll('prev')}
              onNext={() => trendingSlider.scroll('next')}
              className="trending-scroll"
            >
              {trendingLoading
                ? Array(4).fill(0).map((_, i) => (
                    <div key={`sk-trend-${i}`} className="trending-item">
                      <SkeletonStoreCard />
                    </div>
                  ))
                : trendingStores.length > 0
                  ? trendingStores.map(store => (
                      <div key={store.id} className="trending-item">
                        <StoreCard store={store} />
                      </div>
                    ))
                  : <div className="no-data">لا توجد متاجر نشطة حالياً</div>
              }
            </SliderSection>
          </section>
        );

      /* ── Most Liked Products ── */
      case 'featured_stores':
        return (
          <section className="featured-section" key="featured_stores">
            <SectionHeader
              title="الأكثر إعجاباً"
              badge={null}
              icon={FaHeart}
              viewAllLink="/search?sort=popular"
            />
            <SliderSection
              sliderRef={topFavsSlider.ref}
              isAtStart={topFavsSlider.isAtStart}
              isAtEnd={topFavsSlider.isAtEnd}
              onPrev={() => topFavsSlider.scroll('prev')}
              onNext={() => topFavsSlider.scroll('next')}
            >
              {loading
                ? Array(6).fill(0).map((_, i) => (
                    <div key={`sk-fav-${i}`} className="horizontal-item">
                      <SkeletonCard />
                    </div>
                  ))
                : topFavs.length > 0
                  ? topFavs.map((product, idx) => {
                      const store = allStores.find(s => s.id === product.shop_id);
                      return (
                        <div key={product.id} className="horizontal-item">
                          <ProductCard product={product} store={store} index={idx} />
                        </div>
                      );
                    })
                  : <div className="no-data">لا توجد منتجات مميزة حالياً</div>
              }
            </SliderSection>
          </section>
        );

      case 'recommended_stores':
        return null; // Rendered inside the categories section

      default:
        return null;
    }
  };

  /* ── Recently Viewed ── */
  const recentlyViewedSection = uniqueRecentlyViewed.length > 0 && (
    <section className="featured-section recently-viewed" key="recently_viewed">
      <SectionHeader
        title="شاهدتها مؤخراً"
        icon={FaClock}
        viewAllLink={null}
      />
      <SliderSection
        sliderRef={recentlyViewedSlider.ref}
        isAtStart={recentlyViewedSlider.isAtStart}
        isAtEnd={recentlyViewedSlider.isAtEnd}
        onPrev={() => recentlyViewedSlider.scroll('prev')}
        onNext={() => recentlyViewedSlider.scroll('next')}
      >
        {uniqueRecentlyViewed.map((product, idx) => {
          const store = allStores.find(s => s.id === product.shop_id);
          return (
            <div key={product.id} className="horizontal-item">
              <ProductCard product={product} store={store} index={idx} />
            </div>
          );
        })}
      </SliderSection>
    </section>
  );

  /* ════════════════════════════════════════════
     MAIN RENDER
  ════════════════════════════════════════════ */
  return (
    <div className="home-page">

      {sections.map(key => renderSection(key))}

      {recentlyViewedSection}

      {/* Scroll-to-top */}
      <button
        className={`scroll-top-btn ${showScrollTop ? 'visible' : ''}`}
        onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}
        aria-label="العودة للأعلى"
      >
        <FaArrowUp />
      </button>
    </div>
  );
}
