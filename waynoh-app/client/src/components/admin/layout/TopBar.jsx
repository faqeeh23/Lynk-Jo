import React from 'react';
import { FaBars, FaBell, FaSearch, FaUserCircle } from 'react-icons/fa';
import './TopBar.css';

export default function TopBar({ onMenuToggle, activeTabLabel, notificationsCount, onNotificationsClick }) {
    return (
        <header className="admin-top-bar">
            <div className="top-bar-right">
                <button className="hamburger-btn" onClick={onMenuToggle}>
                    <FaBars />
                </button>
                <h1 className="active-tab-title">{activeTabLabel}</h1>
            </div>

            <div className="top-bar-left">
                <div className="top-bar-actions">
                    <button className="icon-btn search-trigger">
                        <FaSearch />
                    </button>
                    
                    <button className="icon-btn notification-btn" onClick={onNotificationsClick}>
                        <FaBell />
                        {notificationsCount > 0 && <span className="notif-badge">{notificationsCount}</span>}
                    </button>

                    <div className="user-profile-trigger">
                        <span className="user-name">الأدمن</span>
                        <FaUserCircle className="user-avatar-icon" />
                    </div>
                </div>
            </div>
        </header>
    );
}
