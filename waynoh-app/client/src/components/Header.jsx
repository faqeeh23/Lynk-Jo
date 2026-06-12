import React, { useState, useEffect, useRef } from 'react';
import { getCartCount } from '../utils/cartUtils';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import { 
  FaBars, FaTimes, FaHome, FaStore, FaSearch, FaCamera, FaUserShield, 
  FaChartLine, FaUser, FaBell, FaCommentDots, FaSignOutAlt, 
  FaShoppingBag, FaPercent, FaGlobe, FaChevronDown, FaHeart, FaChevronLeft,
  FaFire, FaStar
} from 'react-icons/fa';
import logo from '../assets/Horizontal_logo.png';
import { STRINGS } from './strings';
import './Header.css';
import EnableNotificationsButton from './EnableNotificationsButton';

export default function Header({ user, onLogout }) {
  const [isMenuOpen, setIsMenuOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const [cartCount, setCartCount] = useState(0);
  const [searchQuery, setSearchQuery] = useState('');
  const [unreadCount, setUnreadCount] = useState(0);
  const [notifications, setNotifications] = useState([]);
  const [isNotificationsOpen, setIsNotificationsOpen] = useState(false);
  const [isUserProfileOpen, setIsUserProfileOpen] = useState(false);
  const [showAnnouncement, setShowAnnouncement] = useState(true);
  
  const notificationRef = useRef(null);
  const userProfileRef = useRef(null);
  const headerRef = useRef(null);
  const location = useLocation();
  const navigate = useNavigate();

  const lang = 'ar';
  const content = STRINGS[lang];

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 16);
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  // Keep --header-height CSS variable in sync so mobile dropdowns
  // always attach exactly to the bottom of the full header (incl. announcement bar)
  useEffect(() => {
    if (!headerRef.current) return;
    const update = () => {
      document.documentElement.style.setProperty(
        '--header-height',
        `${headerRef.current.offsetHeight}px`
      );
    };
    update();
    const ro = new ResizeObserver(update);
    ro.observe(headerRef.current);
    return () => ro.disconnect();
  }, []);

  useEffect(() => {
    const updateCount = () => setCartCount(getCartCount());
    updateCount();
    window.addEventListener('cart-updated', updateCount);
    return () => window.removeEventListener('cart-updated', updateCount);
  }, []);

  useEffect(() => {
    function handleClickOutside(event) {
      if (notificationRef.current && !notificationRef.current.contains(event.target)) {
        setIsNotificationsOpen(false);
      }
      if (userProfileRef.current && !userProfileRef.current.contains(event.target)) {
        setIsUserProfileOpen(false);
      }
    }
    document.addEventListener("mousedown", handleClickOutside);
    return () => document.removeEventListener("mousedown", handleClickOutside);
  }, []);

  useEffect(() => {
    if (!user) return;

    let unsubscribe = null;
    let mounted = true;

    (async () => {
      try {
        // Dynamically import Firestore and the app `db` only when needed
        const [firestore, firebaseApp] = await Promise.all([
          import('firebase/firestore'),
          import('../firebase')
        ]);

        const { collection, query, where, onSnapshot, doc, getDoc } = firestore;
        const { db } = firebaseApp;

        const userId = user.uid || user.localId;
        if (!userId) return;

        const myIds = [userId];
        if (user.store_id) myIds.push(user.store_id);

        const q = query(
          collection(db, 'notifications'),
          where('userId', 'in', myIds),
          where('isRead', '==', false)
        );

        unsubscribe = onSnapshot(q, async (snapshot) => {
          const notifs = await Promise.all(
            snapshot.docs.map(async (docSnap) => {
              const data = docSnap.data();
              let storeName = data.storeName || data.store_name;
              if (!storeName && (data.storeId || data.store_id)) {
                try {
                  const storeDocRef = await getDoc(doc(db, 'stores', data.storeId || data.store_id));
                  if (storeDocRef.exists()) storeName = storeDocRef.data().name;
                } catch (err) { }
              }
              return { id: docSnap.id, ...data, storeName };
            })
          );

          if (!mounted) return;
          setNotifications(notifs);
          setUnreadCount(notifs.length);
        });
      } catch (err) {
        console.warn('⚠️ Notifications listener failed to initialize:', err);
      }
    })();

    return () => {
      mounted = false;
      if (typeof unsubscribe === 'function') unsubscribe();
    };
  }, [user]);

  const toggleMenu = () => setIsMenuOpen(!isMenuOpen);
  const closeMenu = () => setIsMenuOpen(false);

  const handleSearch = (e) => {
    e.preventDefault();
    if(searchQuery.trim()) {
        navigate(`/search?query=${encodeURIComponent(searchQuery.trim())}`);
        closeMenu();
    }
  }

  const categoryData = [
    {
      name: 'نسائي',
      link: '/search?category=نسائي',
      img: '/categories/women.jpg',
      subs: [
        { name: 'فستان', img: '/categories/women/فستان.jpg', link: '/search?category=فستان&audience=women' },
        { name: 'تيشيرت', img: '/categories/women/تيشيرت نسائي.jpg', link: '/search?category=تيشيرت&audience=women' },
        { name: 'بنطلون', img: '/categories/women/بنطال نسائي.jpg', link: '/search?category=بنطلون&audience=women' },
        { name: 'هودي', img: '/categories/women/هودي نسائي.jpg', link: '/search?category=هودي&audience=women' },
        { name: 'جاكيت', img: '/categories/women/جاكيت نسائي.jpg', link: '/search?category=جاكيت&audience=women' },
        { name: 'قميص', img: '/categories/women/قميص نسائي.jpg', link: '/search?category=قميص&audience=women' },
        { name: 'معطف', img: '/categories/women/معطف نسائي.jpg', link: '/search?category=معطف&audience=women' },
        { name: 'حذاء رياضي', img: '/categories/women/حذاء رياضي نسائي.jpg', link: '/search?category=حذاء+رياضي&audience=women' },
        { name: 'حذاء كلاسيكي', img: '/categories/women/حذاء كلاسيكي نسائي.jpg', link: '/search?category=حذاء+كلاسيكي&audience=women' },
        { name: 'حذاء عالي', img: '/categories/women/حذاء عالي نسائي.jpg', link: '/search?category=حذاء+عالي&audience=women' },
        { name: 'حقيبة', img: '/categories/women/حقيبه نسائيه.jpg', link: '/search?category=حقيبة&audience=women' },
        { name: 'ساعة', img: '/categories/women/ساعة نسائيه.jpg', link: '/search?category=ساعة&audience=women' },
        { name: 'نظارة', img: '/categories/women/نظاره شمسية نسائيه.jpg', link: '/search?category=نظارة&audience=women' },
        { name: 'خاتم', img: '/categories/women/خاتم نسائي.jpg', link: '/search?category=خاتم&audience=women' },
        { name: 'حزام', img: '/categories/women/حزام نسائي.jpg', link: '/search?category=حزام&audience=women' },
      ]
    },
    {
      name: 'رجالي',
      link: '/search?category=رجالي',
      img: '/categories/men.jpg',
      subs: [
        { name: 'تيشيرت', img: '/categories/men/تيشيرت.jpg', link: '/search?category=تيشيرت&audience=men' },
        { name: 'بنطلون', img: '/categories/men/بنطلون.jpg', link: '/search?category=بنطلون&audience=men' },
        { name: 'هودي', img: '/categories/men/هودي.jpg', link: '/search?category=هودي&audience=men' },
        { name: 'جاكيت', img: '/categories/men/جاكيت.jpg', link: '/search?category=جاكيت&audience=men' },
        { name: 'قميص', img: '/categories/men/قميص.jpg', link: '/search?category=قميص&audience=men' },
        { name: 'شورت', img: '/categories/men/شورت.jpg', link: '/search?category=شورت&audience=men' },
        { name: 'معطف', img: '/categories/men/معطف.jpg', link: '/search?category=معطف&audience=men' },
        { name: 'حذاء رياضي', img: '/categories/men/حذاء رياضي.jpg', link: '/search?category=حذاء+رياضي&audience=men' },
        { name: 'حذاء كلاسيكي', img: '/categories/men/حذاء كلاسيكي.jpg', link: '/search?category=حذاء+كلاسيكي&audience=men' },
        { name: 'حقيبة', img: '/categories/men/حقيبة.jpg', link: '/search?category=حقيبة&audience=men' },
        { name: 'ساعة', img: '/categories/men/ساعه.jpg', link: '/search?category=ساعة&audience=men' },
        { name: 'نظارة', img: '/categories/men/نضاره.jpg', link: '/search?category=نظارة&audience=men' },
        { name: 'خاتم', img: '/categories/men/خاتم.jpg', link: '/search?category=خاتم&audience=men' },
        { name: 'حزام', img: '/categories/men/حزام.jpg', link: '/search?category=حزام&audience=men' },
      ]
    },
    {
      name: 'أطفال',
      link: '/search?category=أطفال',
      img: '/categories/kids.jpg',
      subs: [
        { name: 'بنطلون', img: '/categories/kids.jpg', link: '/search?category=بنطلون&audience=kids' },
        { name: 'جاكيت', img: '/categories/kids.jpg', link: '/search?category=جاكيت&audience=kids' },
        { name: 'شورت', img: '/categories/kids.jpg', link: '/search?category=شورت&audience=kids' },
      ]
    },
    {
      name: 'العطور',
      link: '/search?category=عطور',
      img: '/categories/perfume.jpg',
      subs: [
        { name: 'عطر نسائي', img: '/categories/perfume.jpg', link: '/search?category=عطور&audience=women' },
        { name: 'عطر رجالي', img: '/categories/perfume.jpg', link: '/search?category=عطور&audience=men' },
        { name: 'عطر مختلط', img: '/categories/perfume.jpg', link: '/search?category=عطور&audience=unisex' },
      ]
    },
    {
      name: 'تجميل',
      link: '/search?category=تجميل',
      img: '/categories/beauty.jpg',
      subs: [
        { name: 'مكياج', img: '/categories/beauty.jpg', link: '/search?category=مكياج' },
        { name: 'عناية بالبشرة', img: '/categories/beauty.jpg', link: '/search?category=عناية+بالبشرة' },
        { name: 'عناية بالشعر', img: '/categories/beauty.jpg', link: '/search?category=عناية+بالشعر' },
      ]
    },
  ];

  return (
    <>
    <header ref={headerRef} className={`header-root ${scrolled ? 'scrolled' : ''}`} dir="rtl">
      {/* Announcement Bar */}
      {showAnnouncement && (
        <div className="header-announcement">
          <span className="header-announcement-text">
            {content.announcement || '🚚 شحن مجاني للطلبات الأكثر من 200 ريال!'}
          </span>
          <button 
            onClick={() => setShowAnnouncement(false)} 
            className="header-announcement-close"
          >
            <FaTimes />
          </button>
        </div>
      )}

      {/* Top Main Row */}
      <div className="header-main">
        {/* Right side: Menu Toggle & Logo */}
        <div className="header-right">
            <button
             className="header-icon-item header-menu-toggle"
             onClick={toggleMenu}
             aria-label={isMenuOpen ? 'إغلاق القائمة' : 'فتح القائمة'}
             aria-expanded={isMenuOpen}
             aria-controls="header-mobile-menu"
            >
              <FaBars size={22} />
            </button>
           <Link to="/" className="header-logo">
              <img src={logo} alt="Lynk" className="header-logo-img" />
           </Link>
        </div>

        {/* Center: Search Bar */}
        <div className="header-search-wrapper">
           <form onSubmit={handleSearch} className="header-search-form">
              <input 
                type="text" 
                placeholder="ابحث عن منتج، ماركة..." 
                className="header-search-input"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
              />
                <button type="submit" className="header-search-btn" aria-label="بحث">
                  <FaSearch size={16} />
                </button>
                <Link
                 to="/image-search"
                 className="header-camera-btn"
                 title="البحث بالصور"
                 aria-label="البحث بالصور"
                >
                  <FaCamera size={16} />
                </Link>
           </form>
        </div>

        {/* Left side: Icons */}
        <div className="header-icons">
          <div className="header-icon-item header-lang hidden-mobile">
             <span className="header-lang-text">AR</span>
             <FaGlobe size={16} />
          </div>

          {!user ? (
            <Link to="/loginpage" className="header-icon-item">
               <FaUser size={18} />
            </Link>
          ) : (
            <div className="header-user-wrapper" ref={userProfileRef}>
              <button
                onClick={() => setIsUserProfileOpen(!isUserProfileOpen)}
                className="header-icon-item"
                aria-haspopup="true"
                aria-expanded={isUserProfileOpen}
                aria-controls="header-user-dropdown"
                aria-label="قائمة المستخدم"
              >
                <FaUser size={18} />
              </button>
              
              {isUserProfileOpen && (
                <div id="header-user-dropdown" className="header-dropdown-menu">
                   <div className="header-dropdown-header">
                       <strong>مرحباً!</strong>
                   </div>
                   <div className="header-dropdown-list">
                       <Link to="/profile" className="header-dropdown-link" onClick={() => setIsUserProfileOpen(false)}>حسابي</Link>
                       {user.position === 'admin' && (
                         <Link to="/adminpage" className="header-dropdown-link" onClick={() => setIsUserProfileOpen(false)}>لوحة تحكم الإدارة</Link>
                       )}
                       {user.position === 'store' && (
                         <Link to="/storedashboard" className="header-dropdown-link" onClick={() => setIsUserProfileOpen(false)}>لوحة تحكم المتجر</Link>
                       )}
                       <button onClick={() => { onLogout(); setIsUserProfileOpen(false); }} className="header-dropdown-link text-danger" style={{width: '100%', fontFamily: 'inherit'}}>تسجيل الخروج</button>
                   </div>
                </div>
              )}
            </div>
          )}

          <Link to="/profile?tab=favorites" className="header-icon-item hidden-mobile">
             <FaHeart size={18} />
          </Link>

          {/* Notifications Dropdown */}
          {user && (
            <div className="header-notification-wrapper" ref={notificationRef}>
              {/* Small helper to enable push notifications (uses FCM) */}
              <EnableNotificationsButton className="header-enable-notifs hidden-mobile" user={user} />
              <button
                onClick={() => setIsNotificationsOpen(!isNotificationsOpen)}
                className="header-icon-item"
                aria-label="الإشعارات"
                aria-expanded={isNotificationsOpen}
                aria-controls="header-notification-dropdown"
              >
                <FaBell size={18} />
                {unreadCount > 0 && (
                  <span className="header-badge header-badge-red">
                    {unreadCount > 9 ? '9+' : unreadCount}
                  </span>
                )}
              </button>
              
              {isNotificationsOpen && (
                <div id="header-notification-dropdown" className="header-notification-dropdown">
                    <div className="header-notification-title">الإشعارات</div>
                    <div className="header-notification-list">
                        {notifications.length > 0 ? (
                          notifications.slice(0, 5).map(node => (
                            <div key={node.id} className="header-notification-item">
                                {node.message || node.title || 'رسالة جديدة'}
                            </div>
                          ))
                        ) : (
                          <div className="header-notification-empty">لا توجد إشعارات</div>
                        )}
                    </div>
                </div>
              )}
            </div>
          )}

            {/* Mobile search toggle (appears when scrolled) */}
            <Link to="/search" className="header-icon-item header-search-toggle" aria-label="بحث" title="بحث">
               <FaSearch size={18} />
            </Link>

          {/* Cart Icon */}
          <Link to="/cart" className="header-icon-item">
             <FaShoppingBag size={19} />
             {cartCount > 0 && (
               <span className="header-badge header-badge-white">
                 {cartCount}
               </span>
             )}
          </Link>
        </div>
      </div>

      {/* Nav Bar (Desktop) */}
      <nav className="header-nav">
         <div className="header-nav-inner">
            <ul className="header-nav-list">
               <li className="header-nav-item header-nav-stores">
                  <Link to="/stores" className="header-nav-stores-link">
                    <FaStore /> المتاجر <FaChevronDown size={10} />
                  </Link>

                  {/* Mega Menu */}
                  <div className="header-mega-menu">
                     <div className="header-mega-inner">
                        <div className="header-mega-sidebar">
                           <h4 className="header-mega-sidebar-title">اكتشف</h4>
                           <Link to="/search?sort=bestsellers" className="header-mega-sidebar-link active"><FaFire /> الأكثر مبيعاً</Link>
                           <Link to="/deals" className="header-mega-sidebar-link"><FaPercent /> العروض والتخفيضات</Link>
                           <Link to="/search?sort=newest" className="header-mega-sidebar-link"><FaStar /> وصل حديثاً</Link>
                           <Link to="/stores" className="header-mega-sidebar-link"><FaStore /> جميع المتاجر</Link>
                        </div>

                        <div className="header-mega-content">
                           <p className="header-mega-content-title">الأقسام المميزة</p>
                           <div className="header-mega-grid">
                              {[
                                { name: "أزياء نسائية", img: "/categories/women.jpg", link: "/search?category=نسائي" },
                                { name: "أزياء رجالية", img: "/categories/men.jpg", link: "/search?category=رجالي" },
                                { name: "أحذية فاخرة", img: "/categories/women/حذاء كلاسيكي نسائي.jpg", link: "/search?category=حذاء+كلاسيكي" },
                                { name: "حقائب ماركة", img: "/categories/women/حقيبه نسائيه.jpg", link: "/search?category=حقيبة" },
                                { name: "إكسسوارات", img: "/categories/women/ساعة نسائيه.jpg", link: "/search?category=ساعة" },
                                { name: "فساتين سهرة", img: "/categories/women/فستان.jpg", link: "/search?category=فستان" },
                                { name: "ملابس أطفال", img: "/categories/kids.jpg", link: "/search?category=أطفال" },
                                { name: "عطور فاخرة", img: "/categories/perfume.jpg", link: "/search?category=عطور" },
                              ].map((item, idx) => (
                                <Link key={idx} to={item.link} className="header-mega-item">
                                   <div className="header-mega-item-img">
                                      <img src={item.img} alt={item.name} loading="lazy" />
                                   </div>
                                   <span className="header-mega-item-name">{item.name}</span>
                                </Link>
                              ))}
                           </div>
                        </div>
                     </div>
                  </div>
               </li>

               {categoryData.map((cat, i) => (
                 <li key={i} className={`header-nav-item ${cat.subs?.length > 0 ? 'header-nav-stores' : ''}`}>
                   {cat.subs?.length > 0 ? (
                     <Link to={cat.link} className="header-nav-stores-link">
                       {cat.name} <FaChevronDown size={10} />
                     </Link>
                   ) : (
                     <Link to={cat.link} className="header-nav-link">
                       {cat.name}
                     </Link>
                   )}
                   
                   {cat.subs?.length > 0 && (
                     <div className="header-mega-menu">
                       <div className="header-mega-inner">
                          <div className="header-mega-sidebar">
                             <h4 className="header-mega-sidebar-title">{cat.name}</h4>
                             <Link to={cat.link} className="header-mega-sidebar-link active"><FaStore /> جميع المنتجات</Link>
                             <Link to={`${cat.link}&sort=newest`} className="header-mega-sidebar-link"><FaStar /> مضاف حديثاً</Link>
                             <Link to={`${cat.link}&sort=bestsellers`} className="header-mega-sidebar-link"><FaFire /> الأكثر مبيعاً</Link>
                             <Link to="/deals" className="header-mega-sidebar-link"><FaPercent /> عروض {cat.name}</Link>
                          </div>
                          
                          <div className="header-mega-content">
                             <p className="header-mega-content-title">تصفح {cat.name}</p>
                             <div className="header-mega-grid">
                                {cat.subs.map((sub, idx) => (
                                   <Link key={idx} to={sub.link} className="header-mega-item">
                                      <div className="header-mega-item-img">
                                         <img src={sub.img} alt={sub.name} loading="lazy" />
                                      </div>
                                      <span className="header-mega-item-name">{sub.name}</span>
                                   </Link>
                                ))}
                             </div>
                          </div>
                       </div>
                     </div>
                   )}
                 </li>
               ))}

               {user?.position === 'admin' && (
                 <li className="header-nav-item">
                   <Link to="/adminpage" className="header-nav-link header-nav-admin">
                     <FaUserShield /> {content.header.adminPanel}
                   </Link>
                 </li>
               )}
            </ul>
         </div>
      </nav>
    </header>
    
      {/* Mobile Menu Overlay */}
      {isMenuOpen && (
        <div className="header-mobile-overlay" onClick={closeMenu}></div>
      )}
      <div id="header-mobile-menu" className={`header-mobile-menu ${isMenuOpen ? 'open' : ''}`} aria-hidden={!isMenuOpen} dir="rtl">
        <div className="header-mobile-top">
          <span className="header-mobile-title">القائمة</span>
          <button onClick={closeMenu} className="header-mobile-close" aria-label="إغلاق القائمة"><FaTimes size={20} /></button>
        </div>
        <div className="header-mobile-links">
          <Link to="/" onClick={closeMenu} className="header-mobile-link touch-target"><FaHome /> الرئيسية</Link>
          <Link to="/stores" onClick={closeMenu} className="header-mobile-link touch-target"><FaStore /> المتاجر</Link>
          <Link to="/deals" onClick={closeMenu} className="header-mobile-link touch-target"><FaPercent /> العروض</Link>
          <hr className="header-mobile-divider" />
          {categoryData.map((nav, i) => (
            <Link key={i} to={nav.link} onClick={closeMenu} className="header-mobile-link secondary touch-target">{nav.name}</Link>
          ))}
          <hr className="header-mobile-divider" />
          {user ? (
            <>
              {user.position === 'admin' && (
                <Link to="/adminpage" onClick={closeMenu} className="header-mobile-link touch-target">
                  <FaUserShield /> لوحة تحكم الإدارة
                </Link>
              )}
              {user.position === 'store' && (
                <Link to="/storedashboard" onClick={closeMenu} className="header-mobile-link touch-target">
                  <FaStore /> لوحة تحكم المتجر
                </Link>
              )}
              <button onClick={() => { onLogout(); closeMenu(); }} className="header-mobile-link logout touch-target"><FaSignOutAlt /> تسجيل الخروج</button>
            </>
          ) : (
            <Link to="/loginpage" onClick={closeMenu} className="header-mobile-link login touch-target">تسجيل الدخول</Link>
          )}
        </div>
      </div>
    </>
  );
}