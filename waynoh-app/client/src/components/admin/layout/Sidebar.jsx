import React from 'react';
import { 
    FaChartPie, FaStore, FaPlus, FaFlag, FaBox, 
    FaChartLine, FaBullhorn, FaCog, FaClipboardList, 
    FaUsers, FaTimes, FaTags
} from 'react-icons/fa';
import './Sidebar.css';

export default function Sidebar({ isOpen, onClose, activeTab, onTabChange }) {
    const menuItems = [
        { id: 'overview', label: 'نظرة عامة', icon: FaChartPie },
        { id: 'add-store', label: 'إضافة متجر', icon: FaPlus },
        { id: 'manage-stores', label: 'إدارة المتاجر', icon: FaStore },
        { id: 'reports', label: 'البلاغات', icon: FaFlag },
        { id: 'manage-products', label: 'إدارة المنتجات', icon: FaBox },
        { id: 'results', label: 'نتائج المتاجر', icon: FaChartLine },
        { id: 'content-manager', label: 'إدارة المحتوى', icon: FaBullhorn },
        { id: 'home-settings', label: 'إعدادات الرئيسية', icon: FaCog },
        { id: 'system-logs', label: 'سجلات النظام', icon: FaClipboardList },
        { id: 'add-user', label: 'إضافة مستخدم', icon: FaUsers },
        { id: 'categories', label: 'أقسام المتاجر', icon: FaTags },
    ];

    return (
        <>
            {/* Sidebar Overlay for Mobile */}
            {isOpen && <div className="admin-sidebar-overlay" onClick={onClose} />}
            
            <aside className={`admin-sidebar ${isOpen ? 'open' : ''}`}>
                <div className="sidebar-header">
                    <div className="sidebar-logo">
                        <div className="logo-icon">W</div>
                        <span>لوحة التحكم</span>
                    </div>
                    <button className="mobile-close-btn" onClick={onClose}>
                        <FaTimes />
                    </button>
                </div>

                <nav className="sidebar-nav">
                    <ul>
                        {menuItems.map((item) => {
                            const Icon = item.icon;
                            return (
                                <li 
                                    key={item.id}
                                    className={activeTab === item.id ? 'active' : ''}
                                    onClick={() => {
                                        onTabChange(item.id);
                                        onClose();
                                    }}
                                >
                                    <Icon className="menu-icon" />
                                    <span>{item.label}</span>
                                    {activeTab === item.id && <div className="active-indicator" />}
                                </li>
                            );
                        })}
                    </ul>
                </nav>

                <div className="sidebar-footer">
                    <div className="user-mini-profile">
                        <div className="avatar">A</div>
                        <div className="info">
                            <span className="name">المدير العام</span>
                            <span className="role">Admin</span>
                        </div>
                    </div>
                </div>
            </aside>
        </>
    );
}
