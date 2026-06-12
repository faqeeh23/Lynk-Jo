import React from 'react';
import './StatCard.css';

export default function StatCard({ title, value, icon: Icon, trend, colorClass }) {
    return (
        <div className={`admin-stat-card ${colorClass}`}>
            <div className="stat-icon-wrapper">
                <Icon size={24} />
            </div>
            <div className="stat-content">
                <span className="stat-title">{title}</span>
                <div className="stat-value">{value}</div>
                {trend && (
                    <div className="stat-trend">
                        {trend}
                    </div>
                )}
            </div>
            <div className="stat-blob"></div>
        </div>
    );
}
