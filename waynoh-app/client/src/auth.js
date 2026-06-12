/**
 * Secure Authentication Utilities
 * 
 * Security Fixes:
 * - Removed localStorage token storage (XSS vulnerability)
 * - Tokens now stored in HttpOnly cookies via backend
 * - Fixed account enumeration in password reset
 * - Added proper error handling
 */

import { 
  signInWithEmailAndPassword, 
  GoogleAuthProvider, 
  signInWithPopup, 
  sendPasswordResetEmail,
  signOut as firebaseSignOut
} from 'firebase/auth';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { auth, db } from './firebase';
import { setSession, getSession, clearSession } from './session';

// ==========================================
// Email/Password Login
// ==========================================

export const loginWithEmail = async (email, password) => {
  try {
    const userCredential = await signInWithEmailAndPassword(auth, email.trim(), password);
    const user = userCredential.user;
    const userDocSnap = await getDoc(doc(db, "users", user.uid));

    const position = userDocSnap.exists() ? (userDocSnap.data().position || 'user') : 'user';
    const token = await user.getIdToken();

    const sessionData = {
      uid: user.uid,
      email: user.email,
      name: userDocSnap.data()?.name || '',
      position: position,
      token
    };

    await setSession(sessionData);
    return { success: true, user: sessionData, position };
    
  } catch (error) {
    console.error('Login error:', error);
    return { 
      success: false, 
      error: 'البريد الإلكتروني أو كلمة المرور غير صحيحة' 
    };
  }
};

// ==========================================
// Google OAuth Login
// ==========================================

export const loginWithGoogle = async () => {
  try {
    const result = await signInWithPopup(auth, new GoogleAuthProvider());
    const user = result.user;
    const userDocRef = doc(db, "users", user.uid);
    const userDocSnap = await getDoc(userDocRef);

    const userData = userDocSnap.exists() ? userDocSnap.data() : {
      uid: user.uid,
      name: user.displayName,
      email: user.email,
      role: 'user',
      position: 'user',
      createdAt: new Date().toISOString()
    };

    if (!userData.position) {
      userData.position = userData.role || 'user';
    }

    await setDoc(userDocRef, userData, { merge: true });

    const token = await user.getIdToken();
    const sessionData = {
      uid: user.uid,
      email: user.email,
      name: userData.name,
      position: userData.position || 'user',
      token
    };

    await setSession(sessionData);
    return { success: true, user: sessionData, position: sessionData.position };
    
  } catch (error) {
    console.error('Google login error:', error);
    return { 
      success: false, 
      error: 'فشل تسجيل الدخول عبر Google' 
    };
  }
};

// ==========================================
// Password Reset (FIXED: No Account Enumeration)
// ==========================================

/**
 * Send password reset email
 * Security Fix: Returns same response regardless of email existence
 * to prevent account enumeration attacks
 */
export const sendPasswordReset = async (email) => {
  try {
    const actionCodeSettings = {
      url: window.location.origin + '/login',
      handleCodeInApp: false
    };
    
    // Always attempt to send (Firebase handles non-existent emails silently)
    await sendPasswordResetEmail(auth, email.trim(), actionCodeSettings);
    
    // ✅ SECURITY: Always return success message (no email confirmation)
    return {
      success: true,
      message: 'إذا كان البريد الإلكتروني مسجلاً لدينا، ستصلك رسالة إعادة تعيين كلمة المرور.\n(يرجى التحقق من مجلد الرسائل غير المرغوب فيها Spam)'
    };
    
  } catch (error) {
    console.error('Password reset error:', error);
    
    // ✅ SECURITY: Don't expose if email exists or not
    return {
      success: true,  // Return success even on error
      message: 'إذا كان البريد الإلكتروني مسجلاً لدينا، ستصلك رسالة إعادة تعيين كلمة المرور.'
    };
  }
};

// ==========================================
// Logout
// ==========================================

export const logout = async () => {
  try {
    await firebaseSignOut(auth);
    await clearSession();
    return { success: true };
  } catch (error) {
    console.error('Logout error:', error);
    return { success: false, error: error.message };
  }
};

// ==========================================
// Check Authentication Status
// ==========================================

export const isAuthenticated = () => {
  const session = getSession();
  return session && session.uid;
};

export const getUserRole = () => {
  const session = getSession();
  return session?.position || 'user';
};
