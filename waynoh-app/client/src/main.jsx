import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import './style/NewStyle.css'
import './styles/responsive.css'
import App from './App.jsx'

import ErrorBoundary from './components/ErrorBoundary.jsx'

// Register service worker only in production to avoid caching issues in dev
if (typeof navigator !== 'undefined' && 'serviceWorker' in navigator && import.meta.env.PROD) {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register('/service-worker.js')
      .then(reg => {
        console.log('ServiceWorker registered:', reg.scope);
        
        // Check for updates
        reg.onupdatefound = () => {
          const installingWorker = reg.installing;
          if (installingWorker) {
            installingWorker.onstatechange = () => {
              if (installingWorker.state === 'installed' && navigator.serviceWorker.controller) {
                // New version found! Refresh the page to apply it
                console.log('New version available. Refreshing...');
                window.location.reload();
              }
            };
          }
        };
      })
      .catch(err => console.warn('ServiceWorker registration failed:', err));
  });
} else if (typeof navigator !== 'undefined' && 'serviceWorker' in navigator) {
  // In dev mode, unregister any existing service workers to avoid stale caches
  navigator.serviceWorker.getRegistrations().then(regs => {
    regs.forEach(reg => reg.unregister());
  });
}

// Global error listener to handle chunk loading failures (last line of defense)
window.addEventListener('error', (e) => {
  if (e.message?.includes('Loading chunk') || e.message?.includes('Failed to fetch dynamically imported module')) {
    console.warn('Chunk loading failed, triggering reload...');
    window.location.reload();
  }
}, true);

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <ErrorBoundary>
      <App />
    </ErrorBoundary>
  </StrictMode>,
)
