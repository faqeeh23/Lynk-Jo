import React, { useState } from 'react';
import Sidebar from './Sidebar';
import TopBar from './TopBar';
import { useAdmin } from '../../../context/AdminContext';
import './AdminLayout.css';

export default function AdminLayout({ children, activeTab, onTabChange }) {
    const [isSidebarOpen, setIsSidebarOpen] = useState(false);
    const { notifications } = useAdmin();

    const tabLabels = {
        'overview': 'نظرة عامة',
        'add-store': 'إضافة متجر',
        'manage-stores': 'إدارة المتاجر',
        'reports': 'البلاغات',
        'manage-products': 'إدارة المنتجات',
        'results': 'نتائج أداء المتاجر',
        'content-manager': 'إدارة المحتوى',
        'home-settings': 'إعدادات الرئيسية',
        'system-logs': 'سجلات النظام',
        'add-user': 'إضافة مستخدم'
    };

    return (
        <div className="admin-layout-container">
            <Sidebar 
                isOpen={isSidebarOpen} 
                onClose={() => setIsSidebarOpen(false)} 
                activeTab={activeTab} 
                onTabChange={onTabChange}
            />
            
            <div className="admin-main-wrapper">
                <TopBar
                    onMenuToggle={() => setIsSidebarOpen(true)}
                    activeTabLabel={tabLabels[activeTab] || 'لوحة التحكم'}
                    notificationsCount={notifications.length}
                />
                
                <main className="admin-page-content">
                    {children}
                </main>
            </div>
        </div>
    );
}
