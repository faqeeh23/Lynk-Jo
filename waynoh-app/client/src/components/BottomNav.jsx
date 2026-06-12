import React from 'react';
import { Link, useLocation } from 'react-router-dom';
import { FaHome, FaSearch, FaStore, FaUser, FaCommentDots } from 'react-icons/fa';
import './BottomNav.css';

const BottomNav = ({ user }) => {
  const location = useLocation();
  
  // Enhanced active state logic to handle sub-pages
  const isActive = (path) => {
    const current = location.pathname;
    if (path === '/') return current === '/';
    if (path === '/search') return current === '/search' || current === '/image-search' || current.startsWith('/product/');
    if (path === '/stores') return current === '/stores' || current.startsWith('/shop/');
    if (path === '/profile') {
      return current === '/profile' || current === '/loginpage' || current === '/signup' || current === '/storedashboard' || current === '/adminpage';
    }
    if (path === '/chat') return current.startsWith('/chat');
    return current === path;
  };

  // Determine where the "Account" tab links to
  const accountLink = user ? '/profile' : '/loginpage';

  return (
    <div className="bottom-nav">
      <Link to="/" className={`nav-item ${isActive('/') ? 'active' : ''}`} aria-label="الرئيسية">
        <FaHome /> <span>الرئيسية</span>
      </Link>
      <Link to="/search" className={`nav-item ${isActive('/search') ? 'active' : ''}`} aria-label="بحث">
        <FaSearch /> <span>بحث</span>
      </Link>
      <Link to="/stores" className={`nav-item ${isActive('/stores') ? 'active' : ''}`} aria-label="المتاجر">
        <FaStore /> <span>المتاجر</span>
      </Link>
      <Link to="/chat" className={`nav-item ${isActive('/chat') ? 'active' : ''}`} aria-label="الرسائل">
        <FaCommentDots /> <span>الرسائل</span>
      </Link>
      <Link to={accountLink} className={`nav-item ${isActive('/profile') ? 'active' : ''}`} aria-label="حسابي">
        <FaUser /> <span>حسابي</span>
      </Link>
    </div>
  );
};

export default BottomNav;