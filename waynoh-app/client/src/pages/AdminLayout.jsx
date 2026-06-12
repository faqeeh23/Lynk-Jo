import React from 'react';
import { Link } from 'react-router-dom';
import { FaStore, FaPlus, FaCog, FaUsers } from 'react-icons/fa';
import './AdminPage.css';

export default function AdminLayout({ children, activeItem, basePath = '/adminpage' }) {
  return (
    <div className="admin-page">
      <aside className="admin-sidebar">
        <h2>لوحة التحكم</h2>
        <nav>
          <ul>
            <li className={activeItem === 'add-store' ? 'active' : ''}>
              <Link to={`${basePath}?tab=add-store`}>
                <FaPlus /> <span>إضافة متجر</span>
              </Link>
            </li>
            <li className={activeItem === 'manage-stores' ? 'active' : ''}>
              <Link to={`${basePath}?tab=manage-stores`}>
                <FaStore /> <span>إدارة المتاجر</span>
              </Link>
            </li>
            <li className={activeItem === 'add-user' ? 'active' : ''}>
              <Link to="/adduserpage">
                <FaUsers /> <span>إضافة مستخدم</span>
              </Link>
            </li>
            <li className={activeItem === 'settings' ? 'active' : ''}>
              <FaCog /> <span>الإعدادات</span>
            </li>
          </ul>
        </nav>
      </aside>

      <main className="admin-content">{children}</main>
    </div>
  );
}
