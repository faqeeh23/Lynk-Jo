import { initializeApp } from 'firebase/app';
import { getAnalytics, isSupported } from 'firebase/analytics';
import { getFirestore, enableMultiTabIndexedDbPersistence } from 'firebase/firestore';
import { getAuth } from 'firebase/auth';
import { initializeAppCheck, ReCaptchaV3Provider } from 'firebase/app-check';

// ==========================================
// Secure Firebase Configuration
// ==========================================
// Load config from environment variables (NOT hardcoded)
const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY,
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID,
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID,
  appId: import.meta.env.VITE_FIREBASE_APP_ID,
  measurementId: import.meta.env.VITE_FIREBASE_MEASUREMENT_ID,
};

// Validate that required config is present
const requiredKeys = ['apiKey', 'authDomain', 'projectId', 'storageBucket', 'appId'];
const missingKeys = requiredKeys.filter(key => !firebaseConfig[key]);

if (missingKeys.length > 0) {
  console.error('Missing Firebase configuration:', missingKeys);
  throw new Error(`Missing Firebase config: ${missingKeys.join(', ')}. Check your .env file.`);
}

// Initialize Firebase
const app = initializeApp(firebaseConfig);
const db = getFirestore(app);
const auth = getAuth(app);

// Enable Offline Persistence for PWA support
if (typeof window !== 'undefined') {
  enableMultiTabIndexedDbPersistence(db).catch((err) => {
    if (err.code === 'failed-precondition') {
      // Multiple tabs open, persistence can only be enabled in one tab at a time.
      console.warn('Firestore persistence failed: failed-precondition');
    } else if (err.code === 'unimplemented') {
      // The current browser does not support all of the features required to enable persistence
      console.warn('Firestore persistence failed: unimplemented');
    }
  });
}

// ==========================================
// Firebase App Check (Protection against API abuse)
// ==========================================
if (import.meta.env.PROD && import.meta.env.VITE_RECAPTCHA_SITE_KEY) {
  try {
    initializeAppCheck(app, {
      provider: new ReCaptchaV3Provider(import.meta.env.VITE_RECAPTCHA_SITE_KEY),
      isTokenAutoRefreshEnabled: true
    });
    console.log('✅ Firebase App Check initialized');
  } catch (error) {
    console.warn('⚠️ App Check initialization failed:', error);
  }
}

// ==========================================
// Analytics (Only in production)
// ==========================================
let analytics = null;
if (typeof window !== 'undefined' && import.meta.env.PROD) {
  isSupported().then((supported) => {
    if (supported) {
      analytics = getAnalytics(app);
      console.log('✅ Firebase Analytics initialized');
    }
  }).catch(err => {
    console.warn('⚠️ Analytics not supported:', err);
  });
}

// ==========================================
// REMOVED: Anonymous Authentication
// ==========================================
// Security Fix: Anonymous auth can be abused for spam/fake accounts
// If you need anonymous browsing, implement it selectively with proper controls
// 
// OLD CODE (INSECURE):
// onAuthStateChanged(auth, (user) => {
//   if (!user) {
//     signInAnonymously(auth).catch(...);  // ❌ Creates unlimited accounts
//   }
// });

// ==========================================
// Export Firebase Services
// ==========================================
export { app, db, auth, analytics };
