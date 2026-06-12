/**
 * Hybrid Chat Service
 * 
 * Architecture:
 * - Uses API for: sending messages (validation, rate limiting) and loading history
 * - Uses Firestore onSnapshot for: real-time message listening
 * 
 * This preserves real-time functionality while adding security and cost optimization.
 */

import { db } from '../firebase';
import { collection, query, where, getDocs, onSnapshot, orderBy, limit } from 'firebase/firestore';
import { getOrCreateChat, sendMessage as apiSendMessage } from './chatApi';

// ==========================================
// Constants
// ==========================================
const MAX_MESSAGE_LENGTH = 1000;

// ==========================================
// Input Validation & Sanitization
// (Keep client-side for immediate feedback)
// ==========================================

/**
 * Sanitize message text to prevent XSS attacks
 */
const sanitizeMessage = (text) => {
  if (typeof text !== 'string') return '';

  // Remove HTML tags and scripts
  let sanitized = text
    .replace(/<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>/gi, '')
    .replace(/<iframe\b[^<]*(?:(?!<\/iframe>)<[^<]*)*<\/iframe>/gi, '')
    .replace(/<object\b[^<]*(?:(?!<\/object>)<[^<]*)*<\/object>/gi, '')
    .replace(/<embed\b[^<]*(?:(?!<\/embed>)<[^<]*)*<\/embed>/gi, '')
    .replace(/<[^>]+>/g, '');

  // Remove dangerous protocols
  sanitized = sanitized.replace(/javascript:/gi, '');
  sanitized = sanitized.replace(/data:text\/html/gi, '');

  return sanitized.trim();
};

/**
 * Validate message text
 * Returns { valid: boolean, error: string }
 */
const validateMessage = (text) => {
  if (!text || typeof text !== 'string') {
    return { valid: false, error: 'الرسالة فارغة' };
  }

  const trimmed = text.trim();

  if (trimmed.length === 0) {
    return { valid: false, error: 'لا يمكن إرسال رسالة فارغة' };
  }

  if (trimmed.length > MAX_MESSAGE_LENGTH) {
    return { valid: false, error: `الرسالة طويلة جداً (الحد الأقصى ${MAX_MESSAGE_LENGTH} حرف)` };
  }

  // Check for suspicious patterns
  const suspiciousPatterns = [
    /<script/i,
    /javascript:/i,
    /onerror=/i,
    /onclick=/i,
    /<iframe/i
  ];

  for (const pattern of suspiciousPatterns) {
    if (pattern.test(text)) {
      return { valid: false, error: 'الرسالة تحتوي على محتوى غير مسموح به' };
    }
  }

  return { valid: true, error: null };
};

/**
 * Validate user/chat IDs
 */
const validateId = (id, name = 'ID') => {
  if (id === undefined || id === null) {
    throw new Error(`${name} غير صالح`);
  }

  const idStr = String(id).trim();

  if (idStr.length === 0) {
    throw new Error(`${name} فارغ`);
  }

  if (idStr === 'undefined' || idStr === 'null') {
    throw new Error(`${name} غير محدد`);
  }

  return idStr;
};

// ==========================================
// Public API Functions (Hybrid Approach)
// ==========================================

/**
 * Start or resume a chat between two users
 * USES: API (with caching and validation)
 */
export const startChat = async (currentUserId, otherUserId) => {
  try {
    // Validate IDs
    validateId(currentUserId, 'معرف المستخدم الحالي');
    validateId(otherUserId, 'معرف المستخدم الآخر');

    // Prevent chatting with self
    if (currentUserId === otherUserId) {
      throw new Error('لا يمكنك إنشاء محادثة مع نفسك');
    }

    // Use API (backend handles caching and lookup)
    const chatResult = await getOrCreateChat(currentUserId, otherUserId);
    // API returns {id: "...", participants: [...], ...} — extract the ID
    const chatId = typeof chatResult === 'string' ? chatResult : chatResult?.id;
    if (!chatId) {
      throw new Error('فشل في الحصول على معرف المحادثة');
    }
    return chatId;

  } catch (error) {
    console.error("Error starting chat:", error);
    throw new Error(error.message || 'فشل في بدء المحادثة. يرجى المحاولة مرة أخرى');
  }
};

/**
 * Send a message in a chat
 * USES: API (with validation, rate limiting, and notifications)
 */
export const sendMessage = async (chatId, senderId, receiverId, text, type = 'text', productData = null) => {
  try {
    // Validate IDs
    validateId(chatId, 'معرف المحادثة');
    validateId(senderId, 'معرف المرسل');
    validateId(receiverId, 'معرف المستقبل');

    // Client-side validation for immediate feedback
    if (type === 'text') {
      const validation = validateMessage(text);
      if (!validation.valid) {
        throw new Error(validation.error);
      }
    }

    // Sanitize message text (client-side for immediate feedback)
    const sanitizedText = text ? sanitizeMessage(text) : (type === 'product' ? 'بشاركك منتج' : '');

    // Use API (backend handles rate limiting, notifications, etc.)
    const result = await apiSendMessage(chatId, senderId, receiverId, sanitizedText, type, productData);

    return result;

  } catch (error) {
    console.error("Error sending message:", error);

    // Handle rate limit errors
    if (error.isRateLimit) {
      throw error;
    }

    throw new Error(error.message || 'فشل في إرسال الرسالة. يرجى المحاولة مرة أخرى');
  }
};

/**
 * Subscribe to real-time messages in a chat
 * USES: Firestore onSnapshot (for real-time updates)
 * 
 * This is the ONLY Firestore direct access we keep for real-time functionality.
 * REST API cannot provide real-time updates.
 * 
 * @param {string} chatId - Chat ID to listen to
 * @param {function} onMessagesUpdate - Callback with messages array
 * @param {function} onError - Error callback
 * @returns {function} Unsubscribe function
 */
export const subscribeToMessages = (chatId, onMessagesUpdate, onError) => {
  try {
    validateId(chatId, 'معرف المحادثة');

    const messagesRef = collection(db, 'chats', chatId, 'messages');
    const q = query(
      messagesRef,
      orderBy('timestamp', 'desc'),
      limit(50) // Limit initial load
    );

    // Real-time listener - this is what keeps chat instant! ⚡
    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        const messages = [];
        snapshot.forEach((doc) => {
          messages.push({
            id: doc.id,
            ...doc.data(),
            // Convert Firestore timestamp to JS Date
            timestamp: doc.data().timestamp?.toDate() || new Date()
          });
        });

        // Reverse to get chronological order (oldest first)
        onMessagesUpdate(messages.reverse());
      },
      (error) => {
        console.error('Error in messages listener:', error);
        if (onError) {
          onError(error);
        }
      }
    );

    return unsubscribe;

  } catch (error) {
    console.error('Error setting up messages listener:', error);
    if (onError) {
      onError(error);
    }
    return () => { }; // Return no-op unsubscribe
  }
};

/**
 * Get user's chats (for chat list)
 * USES: Firestore with potential API migration later
 * 
 * Note: This could be migrated to API with caching,
 * but for now we keep it as is for simplicity.
 */
export const getUserChats = async (userId) => {
  try {
    validateId(userId, 'معرف المستخدم');

    const q = query(
      collection(db, 'chats'),
      where('participants', 'array-contains', userId)
    );

    const snapshot = await getDocs(q);
    const chats = [];

    snapshot.forEach((doc) => {
      chats.push({
        id: doc.id,
        ...doc.data(),
        createdAt: doc.data().createdAt?.toDate() || new Date(),
        updatedAt: doc.data().updatedAt?.toDate() || new Date()
      });
    });

    // Sort by most recent
    chats.sort((a, b) => b.updatedAt - a.updatedAt);

    return chats;

  } catch (error) {
    console.error('Error getting user chats:', error);
    throw new Error('فشل في جلب المحادثات');
  }
};

// Export validation helpers for use in components
export { validateMessage, sanitizeMessage, MAX_MESSAGE_LENGTH };
