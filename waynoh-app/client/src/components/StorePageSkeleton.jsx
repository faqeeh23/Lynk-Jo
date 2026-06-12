import React from 'react';
import './StorePageSkeleton.css';

const StorePageSkeleton = () => {
    return (
        <div className="store-skeleton-page">
            {/* Banner Skeleton */}
            <div className="skeleton-banner skeleton-pulse"></div>

            {/* Header Container Skeleton */}
            <div className="skeleton-header-container">
                <div className="skeleton-header-main">
                    {/* Logo Skeleton */}
                    <div className="skeleton-logo-wrapper skeleton-pulse"></div>

                    {/* Store Info Skeleton */}
                    <div className="skeleton-main-info">
                        <div className="skeleton-title skeleton-pulse"></div>
                        <div className="skeleton-tagline skeleton-pulse"></div>

                        <div className="skeleton-status-row">
                            <div className="skeleton-badge skeleton-pulse"></div>
                            <div className="skeleton-badge skeleton-pulse"></div>
                            <div className="skeleton-badge skeleton-pulse"></div>
                        </div>
                    </div>
                </div>

                {/* Action Buttons Skeleton */}
                <div className="skeleton-action-hub">
                    <div className="skeleton-btn-primary skeleton-pulse"></div>
                    <div className="skeleton-btn-icon skeleton-pulse"></div>
                    <div className="skeleton-btn-icon skeleton-pulse"></div>
                    <div className="skeleton-btn-icon skeleton-pulse"></div>
                </div>
            </div>

            {/* Content Layout Skeleton */}
            <div className="skeleton-content-layout">
                <div className="skeleton-main-feed">
                    <div className="skeleton-section-header">
                        <div className="skeleton-section-title skeleton-pulse"></div>
                    </div>

                    {/* Products Grid Skeleton */}
                    <div className="skeleton-products-grid">
                        {[1, 2, 3, 4, 5, 6].map((i) => (
                            <div key={i} className="skeleton-product-card">
                                <div className="skeleton-product-image skeleton-pulse"></div>
                                <div className="skeleton-product-content">
                                    <div className="skeleton-product-title skeleton-pulse"></div>
                                    <div className="skeleton-product-price skeleton-pulse"></div>
                                </div>
                            </div>
                        ))}
                    </div>
                </div>

                {/* Sidebar Skeleton */}
                <div className="skeleton-sidebar">
                    <div className="skeleton-sidebar-card">
                        <div className="skeleton-card-title skeleton-pulse"></div>
                        <div className="skeleton-hours-list">
                            {[1, 2, 3, 4, 5, 6, 7].map((i) => (
                                <div key={i} className="skeleton-hour-row skeleton-pulse"></div>
                            ))}
                        </div>
                    </div>
                </div>
            </div>
        </div>
    );
};

export default StorePageSkeleton;
