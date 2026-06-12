import React, { useState, useEffect, Suspense, lazy } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate, useLocation } from 'react-router-dom';

import Header from './components/Header';
import Footer from './components/Footer';
import BottomNav from './components/BottomNav';
import VisualSearchFAB from './components/VisualSearchFAB';
import ScrollToTop from './components/ScrollToTop';
import ErrorBoundary from './components/ErrorBoundary';
import { getSession } from './session';
import { DataProvider } from './contexts/DataContext';

// Lazy Load Pages
const Home = lazy(() => import('./pages/Home'));
const LoginPage = lazy(() => import('./pages/LoginPage'));
const AdminPage = lazy(() => import('./pages/AdminPage'));
const SearchPage = lazy(() => import('./pages/SearchPage'));
const AddUserPage = lazy(() => import('./pages/AddUserPage'));
const SignupPage = lazy(() => import('./pages/SignupPage'));
const StoreDashboard = lazy(() => import('./pages/StoreDashboard'));
const StoreOffers = lazy(() => import('./pages/StoreOffers'));
const StoreHours = lazy(() => import('./pages/StoreHours'));
const ImageSearchPage = lazy(() => import('./pages/ImageSearchPage'));
const StoresPage = lazy(() => import('./pages/StoresPage'));
const ProductDetailsPage = lazy(() => import('./pages/ProductDetailsPage'));
const StorePage = lazy(() => import('./pages/StorePage'));
const UserProfilePage = lazy(() => import('./pages/UserProfilePage'));
const ChatPage = lazy(() => import('./pages/ChatPage'));
const AboutUs = lazy(() => import('./pages/AboutUs'));
const ResetPasswordPage = lazy(() => import('./pages/ResetPasswordPage'));
const MyOrdersPage = lazy(() => import('./pages/MyOrdersPage'));
const FAQPage = lazy(() => import('./pages/FAQPage'));
const PrivacyPolicyPage = lazy(() => import('./pages/PrivacyPolicyPage'));
const CartPage = lazy(() => import('./pages/CartPage'));
const DealsPage = lazy(() => import('./pages/DealsPage'));

// Modern Loading Fallback with branding
const PageLoader = () => (
  <div className="page-loader-container">
    <div className="loader-content">
      <div className="loader-logo">
        <img src="/lynk-logo.png" alt="Lynk" className="loader-logo-img" />
      </div>
      <div className="loader-spinner">
        <div className="spinner-ring"></div>
      </div>
      <p className="loader-text">جاري التحميل...</p>
    </div>
    <style>{`
      .page-loader-container {
        display: flex;
        justify-content: center;
        align-items: center;
        height: 70vh;
        background: linear-gradient(180deg, #f8fafc 0%, #f1f5f9 100%);
      }
      .loader-content {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 1.5rem;
      }
      .loader-logo-img {
        height: 48px;
        opacity: 0.9;
        animation: logoFloat 2s ease-in-out infinite;
      }
      .loader-spinner {
        position: relative;
        width: 44px;
        height: 44px;
      }
      .spinner-ring {
        width: 100%;
        height: 100%;
        border: 3px solid #e2e8f0;
        border-top-color: #202644;
        border-radius: 50%;
        animation: spin 0.9s cubic-bezier(0.4, 0, 0.2, 1) infinite;
      }
      .loader-text {
        color: #64748b;
        font-size: 0.9rem;
        font-family: 'Cairo', sans-serif;
        font-weight: 500;
      }
      @keyframes spin {
        to { transform: rotate(360deg); }
      }
      @keyframes logoFloat {
        0%, 100% { transform: translateY(0); }
        50% { transform: translateY(-4px); }
      }
    `}</style>
  </div>
);

// Routes where the global header/footer/bottom-nav should be hidden
const DASHBOARD_PATHS = ['/storedashboard', '/store-offers', '/store-hours'];
// Routes where only the BottomNav + FAB are hidden (Header stays)
const NO_BOTTOMNAV_PATHS = ['/product/'];

function AppShell({ user, onLogin, onLogout }) {
  const location = useLocation();
  const isDashboard   = DASHBOARD_PATHS.some(p => location.pathname.startsWith(p));
  const hideBottomNav = isDashboard || NO_BOTTOMNAV_PATHS.some(p => location.pathname.startsWith(p));

  return (
    <>
      {!isDashboard && <Header user={user} onLogout={onLogout} />}
      <main className={isDashboard ? 'main main--dashboard' : 'main'}>
        <Suspense fallback={<PageLoader />}>
          <Routes>
            <Route path="/" element={<Home />} />

            <Route path="/search" element={<SearchPage />} />
            <Route path="/image-search" element={<ImageSearchPage />} />
            <Route path="/stores" element={<StoresPage />} />
            <Route path="/deals" element={<DealsPage />} />

            <Route path="/shop/:id" element={<StorePage />} />
            <Route path="/store/:id" element={<StorePage />} />
            <Route path="/chat" element={<ChatPage />} />

            <Route path="/profile" element={<UserProfilePage user={user} />} />
            <Route path="/cart" element={<CartPage />} />
            <Route path="/my-orders" element={user ? <MyOrdersPage /> : <Navigate to="/loginpage" replace />} />

            <Route path="/product/:id" element={<ProductDetailsPage />} />

            <Route path="/loginpage" element={<LoginPage onLogin={onLogin} />} />

            {/* Protect Admin Page: Redirect to home if not admin */}
            <Route path="/adminpage" element={
              user ? <AdminPage /> : <Navigate to="/loginpage" replace />
            } />
            <Route path="/about" element={<AboutUs />} />
            <Route path="/storedashboard" element={
              user && user.position === 'store' ? <StoreDashboard user={user} /> : <Navigate to="/" replace />
            } />
            <Route path="/store-offers" element={
              user && user.position === 'store' ? <StoreOffers user={user} /> : <Navigate to="/" replace />
            } />
            <Route path="/store-hours" element={
              user && user.position === 'store' ? <StoreHours /> : <Navigate to="/" replace />
            } />

            <Route path="/adduserpage" element={<AddUserPage />} />
            <Route path="/signup" element={<SignupPage />} />
            <Route path="/reset-password" element={<ResetPasswordPage />} />
            <Route path="/faq" element={<FAQPage />} />
            <Route path="/privacy" element={<PrivacyPolicyPage />} />
          </Routes>
        </Suspense>
      </main>
      {!isDashboard && <Footer />}
      {!hideBottomNav && <VisualSearchFAB />}
      {!hideBottomNav && <BottomNav user={user} />}
    </>
  );
}

function App() {
  // Initialize user state from localStorage to persist session
  const [user, setUser] = useState(() => {
    const session = getSession();
    console.log('Initial user from session:', session);
    return session;
  });

  useEffect(() => {
    // Listen for session changes from other tabs
    const handleSessionChange = () => {
      const newSession = getSession();
      console.log('Session changed to:', newSession);
      setUser(newSession);
    };
    window.addEventListener('session-changed', handleSessionChange);
    return () => window.removeEventListener('session-changed', handleSessionChange);
  }, []);

  const handleLogin = (userData) => {
    console.log('Login with userData:', userData);
    setUser(userData);
  };

  const handleLogout = () => {
    console.log('User logged out');
    setUser(null);
    localStorage.removeItem('waynoh_session');
  };

  return (
    <ErrorBoundary>
      <DataProvider>
        <Router>
          <ScrollToTop />
          <AppShell user={user} onLogin={handleLogin} onLogout={handleLogout} />
        </Router>
      </DataProvider>
    </ErrorBoundary>
  );
}

export default App;
