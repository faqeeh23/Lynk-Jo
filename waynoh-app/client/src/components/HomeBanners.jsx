import React, { useState, useEffect, useRef, useCallback, useMemo } from 'react';
import { buildApiUrl } from '../api';
import { optimizeCloudinaryUrl } from '../utils/cloudinaryImage';
import './HomeBanners.css';

const AUTO_INTERVAL = 4500;

const HomeBanners = () => {
    const [banners, setBanners]     = useState([]);
    const [loading, setLoading]     = useState(true);
    const [current, setCurrent]     = useState(0);
    const [animating, setAnimating] = useState(false);
    const timerRef = useRef(null);

    const [touchStart, setTouchStart] = useState(null);
    const [touchEnd,   setTouchEnd]   = useState(null);
    const minSwipeDistance = 50;

    const onTouchStart = (e) => { setTouchEnd(null); setTouchStart(e.targetTouches[0].clientX); };
    const onTouchMove  = (e) => setTouchEnd(e.targetTouches[0].clientX);
    const onTouchEnd   = () => {
        if (!touchStart || !touchEnd) return;
        const d = touchStart - touchEnd;
        if (d < -minSwipeDistance) handleNav(goNext);
        else if (d > minSwipeDistance) handleNav(goPrev);
    };

    useEffect(() => {
        fetch(buildApiUrl('/api/banners'))
            .then(r => r.ok ? r.json() : { banners: [] })
            .then(d => setBanners(d.banners || []))
            .catch(() => {})
            .finally(() => setLoading(false));
    }, []);

    const goTo   = useCallback((idx) => setCurrent(idx), []);
    const goNext = useCallback(() => setCurrent(p => (p + 1) % banners.length), [banners.length]);
    const goPrev = useCallback(() => setCurrent(p => (p - 1 + banners.length) % banners.length), [banners.length]);

    useEffect(() => {
        if (banners.length <= 1) return;
        timerRef.current = setInterval(goNext, AUTO_INTERVAL);
        return () => clearInterval(timerRef.current);
    }, [banners.length, goNext]);

    const handleNav = (fn) => {
        if (animating) return;
        setAnimating(true);
        clearInterval(timerRef.current);
        fn();
        setTimeout(() => setAnimating(false), 500);
        timerRef.current = setInterval(goNext, AUTO_INTERVAL);
    };

    const activeBanner = banners.length > 0 ? banners[current] : null;
    const bannerSrc = useMemo(
        () => (activeBanner?.image_url ? optimizeCloudinaryUrl(activeBanner.image_url, { width: 960 }) : ''),
        [activeBanner?.image_url]
    );

    if (loading) return <div className="hb-skeleton"><div className="hb-skeleton-pulse" /></div>;
    if (banners.length === 0) return null;

    const banner = activeBanner;
    const hasText = banner.title || banner.description || banner.cta_text;

    return (
        <div className={`hb-wrapper${hasText ? ' hb-has-text' : ''}`}>

            {/* ══ IMAGE SECTION ══ */}
            <div
                className="hb-img-section"
                onTouchStart={onTouchStart}
                onTouchMove={onTouchMove}
                onTouchEnd={onTouchEnd}
            >
                {/* Blurred background — desktop only (fills side gaps from contain) */}
                <img
                    src={bannerSrc}
                    alt=""
                    className="hb-img-bg"
                    aria-hidden="true"
                    decoding="async"
                />
                <img
                    key={current}
                    src={bannerSrc}
                    alt={banner.title || 'بانر'}
                    className="hb-img"
                    loading="eager"
                    fetchPriority="high"
                    decoding="async"
                />

                {/* Desktop-only text overlay */}
                {hasText && (
                    <a
                        href={banner.link_url || undefined}
                        target={banner.link_url ? '_blank' : undefined}
                        rel="noopener noreferrer"
                        className="hb-overlay-desktop"
                        onClick={!banner.link_url ? e => e.preventDefault() : undefined}
                        tabIndex={-1}
                        aria-hidden="true"
                    >
                        <div className="hb-text-desktop">
                            <span className="hb-accent-line" />
                            {banner.title       && <h2 className="hb-title">{banner.title}</h2>}
                            {banner.description && <p  className="hb-desc">{banner.description}</p>}
                            {banner.cta_text    && <span className="hb-cta">{banner.cta_text}</span>}
                        </div>
                    </a>
                )}

                {/* Link overlay for image-only banners */}
                {!hasText && banner.link_url && (
                    <a href={banner.link_url} target="_blank" rel="noopener noreferrer" className="hb-full-link" aria-label="فتح الرابط" />
                )}

                {/* Arrows (tablet+ only via CSS) */}
                {banners.length > 1 && (
                    <>
                        <button className="hb-arrow hb-arrow-prev" onClick={() => handleNav(goPrev)} aria-label="السابق">&#8249;</button>
                        <button className="hb-arrow hb-arrow-next" onClick={() => handleNav(goNext)} aria-label="التالي">&#8250;</button>
                    </>
                )}

                {/* Dots */}
                {banners.length > 1 && (
                    <div className="hb-dots">
                        {banners.map((_, i) => (
                            <button
                                key={i}
                                className={`hb-dot ${i === current ? 'active' : ''}`}
                                onClick={() => handleNav(() => goTo(i))}
                                aria-label={`بانر ${i + 1}`}
                            />
                        ))}
                    </div>
                )}
            </div>

            {/* ══ MOBILE TEXT SECTION — below image ══ */}
            {hasText && (
                <a
                    href={banner.link_url || undefined}
                    target={banner.link_url ? '_blank' : undefined}
                    rel="noopener noreferrer"
                    className="hb-text-mobile"
                    onClick={!banner.link_url ? e => e.preventDefault() : undefined}
                >
                    <div className="hb-text-mobile-inner">
                        {banner.title       && <h2 className="hb-title">{banner.title}</h2>}
                        {banner.description && <p  className="hb-desc">{banner.description}</p>}
                        {banner.cta_text    && <span className="hb-cta">{banner.cta_text}</span>}
                    </div>
                </a>
            )}

        </div>
    );
};

export default HomeBanners;
