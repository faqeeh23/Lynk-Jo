import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { buildApiUrl } from '../api';
import './RecommendedStores.css';

const RecommendedStores = () => {
    const [stores, setStores] = useState([]);
    const [loading, setLoading] = useState(true);

    useEffect(() => {
        const fetchRecommended = async () => {
            try {
                const res = await fetch(buildApiUrl('/api/recommended-stores'));
                if (res.ok) {
                    const data = await res.json();
                    setStores(data.stores || []);
                }
            } catch (e) {
                console.error("Error fetching recommended stores:", e);
            } finally {
                setLoading(false);
            }
        };
        fetchRecommended();
    }, []);

    if (loading) return (
        <div className="recommended-stores-skeleton">
            {Array(5).fill(0).map((_, i) => (
                <div key={i} className="rec-skeleton-item"></div>
            ))}
        </div>
    );

    if (stores.length === 0) return null;

    return (
        <section className="recommended-stores-section">
            <div className="section-header-compact">
                <h3>متاجر نوصي بها</h3>
            </div>
            <div className="rec-stores-list">
                {stores.map(store => (
                    <Link key={store.id} to={`/store/${store.id}`} className="rec-store-card">
                        <div className="rec-store-logo">
                            <img src={store.logo} alt={store.name} loading="lazy" onError={(e) => e.target.src = '/default-store.png'} />
                        </div>
                        <span className="rec-store-name">{store.name_ar || store.name}</span>
                    </Link>
                ))}
            </div>
        </section>
    );
};

export default RecommendedStores;
