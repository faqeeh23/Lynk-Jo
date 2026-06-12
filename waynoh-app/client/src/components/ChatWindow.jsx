import React, { useState, useEffect, useRef } from 'react';
import {
  collection,
  query,
  orderBy,
  onSnapshot,
  where,
  writeBatch
} from 'firebase/firestore';
import { onAuthStateChanged } from 'firebase/auth';
import { Link, useNavigate } from 'react-router-dom';
import { db, auth } from '../firebase';
import { sendMessage } from '../services/ChatService';
import {
  FaPaperPlane,
  FaTimes,
  FaCircle,
  FaArrowRight,
  FaChevronLeft,
  FaComments,
  FaExclamationTriangle,
  FaCheckCircle
} from 'react-icons/fa';
import './ChatWindow.css';

const MAX_MESSAGE_LENGTH = 1000;

const ChatWindow = ({
  chatId,
  currentUserId,
  receiverId,
  onClose,
  storeName,
  storeId = null,
  isEmbedded = false,
  personalId = null // Added to handle merchants with store IDs
}) => {
  const [messages, setMessages] = useState([]);
  const [newMessage, setNewMessage] = useState('');
  const [isInitialLoad, setIsInitialLoad] = useState(true);
  const [loadError, setLoadError] = useState(null);
  const [sendingMessage, setSendingMessage] = useState(false);
  const [sendError, setSendError] = useState(null);
  const [rateLimitWarning, setRateLimitWarning] = useState(null);
  const [firebaseReady, setFirebaseReady] = useState(false);
  const messagesEndRef = useRef(null);
  const navigate = useNavigate();

  // Wait for Firebase Auth to initialize before starting Firestore listeners
  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, () => {
      setFirebaseReady(true);
    });
    return () => unsubscribe();
  }, []);

  /* =======================
     1. جلب الرسائل
  ======================= */
  useEffect(() => {
    if (!chatId || !firebaseReady) return;

    if ('scrollRestoration' in window.history) {
      window.history.scrollRestoration = 'manual';
    }

    setMessages([]);
    setIsInitialLoad(true);
    setLoadError(null);

    const q = query(
      collection(db, 'chats', chatId, 'messages'),
      orderBy('timestamp', 'asc')
    );

    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        const msgs = snapshot.docs.map(doc => ({
          id: doc.id,
          ...doc.data()
        }));
        setMessages(msgs);
        setIsInitialLoad(false);
        setLoadError(null);
      },
      (err) => {
        console.error('[ChatWindow] Firestore messages error:', err.code, err.message);
        setIsInitialLoad(false);
        if (err.code === 'permission-denied') {
          setLoadError('ليس لديك صلاحية عرض هذه المحادثة');
        } else {
          setLoadError('تعذّر تحميل الرسائل، يرجى إعادة المحاولة');
        }
      }
    );

    return () => unsubscribe();
  }, [chatId, firebaseReady]);

  /* =======================
     2. Auto Scroll
  ======================= */
  useEffect(() => {
    if (messages.length > 0 && messagesEndRef.current) {
      messagesEndRef.current.scrollIntoView({
        behavior: 'smooth',
        block: 'end'
      });
    }
  }, [messages]);

  /* =======================
     3. Mark Notifications Read
  ======================= */
  useEffect(() => {
    if (!chatId || !currentUserId || !firebaseReady) return;

    // We want to mark read for either the current ID (might be store) or personal ID (owner)
    const myIds = [currentUserId];
    if (personalId) myIds.push(personalId);

    const q = query(
      collection(db, 'notifications'),
      where('chatId', '==', chatId),
      where('userId', 'in', myIds),
      where('isRead', '==', false)
    );

    const unsubscribe = onSnapshot(q, (snapshot) => {
      if (!snapshot.empty) {
        const batch = writeBatch(db);
        snapshot.docs.forEach(doc => {
          batch.update(doc.ref, { isRead: true });
        });
        batch.commit().catch(console.error);
      }
    });

    return () => unsubscribe();
  }, [chatId, currentUserId, personalId, firebaseReady]);

  /* =======================
     Send Message
  ======================= */
  const handleSend = async (e) => {
    e.preventDefault();

    const trimmedMessage = newMessage.trim();

    // Clear previous errors
    setSendError(null);
    setRateLimitWarning(null);

    if (!trimmedMessage) {
      setSendError('لا يمكن إرسال رسالة فارغة');
      return;
    }

    if (trimmedMessage.length > MAX_MESSAGE_LENGTH) {
      setSendError(`الرسالة طويلة جداً (الحد الأقصى ${MAX_MESSAGE_LENGTH} حرف)`);
      return;
    }

    const text = newMessage;
    setNewMessage('');
    setSendingMessage(true);

    try {
      await sendMessage(chatId, currentUserId, receiverId, text);
      setSendError(null);
    } catch (err) {
      console.error(err);

      // Handle rate limiting specifically
      if (err.isRateLimit) {
        setRateLimitWarning('تم تجاوز عدد الرسائل المسموح. يرجى الانتظار قليلاً');
        // Auto-clear rate limit warning after the wait time
        if (err.remainingTime) {
          setTimeout(() => {
            setRateLimitWarning(null);
          }, err.remainingTime * 1000);
        }
      } else {
        setSendError('فشل في إرسال الرسالة. يرجى المحاولة مرة أخرى');
      }

      // Restore message to input on error
      setNewMessage(text);
    } finally {
      setSendingMessage(false);
    }
  };

  // Calculate character count and remaining
  const charCount = newMessage.length;
  const charsRemaining = MAX_MESSAGE_LENGTH - charCount;
  const isNearLimit = charsRemaining < 100;
  const isOverLimit = charCount > MAX_MESSAGE_LENGTH;

  return (
    <div className={`chat-window-v2 ${isEmbedded ? 'embedded' : ''}`}>

      {/* Header */}
      <div className="chat-v2-header">
        <div className="chat-v2-info">
          {isEmbedded && (
            <button onClick={onClose} className="back-btn-v2">
              <FaChevronLeft />
            </button>
          )}
          <FaCircle className="online-dot" />
          {storeId ? (
            <span
              className="chat-v2-title"
              onClick={() => navigate(`/store/${storeId}`)}
              style={{ cursor: 'pointer' }}
            >
              {storeName || 'المحادثة'}
            </span>
          ) : (
            <span className="chat-v2-title">
              {storeName || 'المحادثة'}
            </span>
          )}
        </div>

        {!isEmbedded && (
          <button onClick={onClose} className="close-v2-btn">
            <FaTimes />
          </button>
        )}
      </div>

      {/* Messages */}
      <div className="chat-v2-messages">

          {/* Load Error State */}
        {loadError && (
          <div className="empty-chat-state" style={{ color: '#ef4444' }}>
            <FaExclamationTriangle className="empty-icon" />
            <p>{loadError}</p>
          </div>
        )}

        {/* Loading State */}
        {isInitialLoad && !loadError && (
          <div className="empty-chat-state">
            <span className="spinner-small" style={{ margin: '0 auto' }}></span>
          </div>
        )}

        {/* Empty State */}
        {messages.length === 0 && !isInitialLoad && !loadError && (
          <div className="empty-chat-state">
            <FaComments className="empty-icon" />
            <p>ابدأ المحادثة الآن…</p>
          </div>
        )}

        {/* Messages List */}
        {messages.map(msg => {
          const isMe = msg.senderId === currentUserId;
          return (
            <div
              key={msg.id}
              className={`msg-row ${isMe ? 'me' : 'them'}`}
            >
              <div className="msg-bubble-v2">
                  {msg.type === 'product' && msg.productData && (
                  <div className="chat-product-card">
                    <img src={msg.productData.imageUrl} alt={msg.productData.name} className="chat-product-image" loading="lazy" />
                    <div className="chat-product-info">
                      <span className="chat-product-name">{msg.productData.name}</span>
                      <span className="chat-product-price">
                        {msg.productData.price ? `${msg.productData.price} د.أ` : 'اسأل عن السعر'}
                      </span>
                    </div>
                    <Link to={`/product/${msg.productData.id}`} className="view-product-link">
                      عرض التفاصيل
                    </Link>
                  </div>
                )}
                <p>{msg.text}</p>
                <span className="msg-time-v2">
                  {(msg.timestamp || msg.createdAt)?.toDate?.().toLocaleTimeString('ar-EG', {
                    hour: '2-digit',
                    minute: '2-digit'
                  }) || 'الآن'}
                </span>
              </div>
            </div>
          );
        })}

        <div ref={messagesEndRef} />
      </div>

      {/* Error/Warning Messages */}
      {(sendError || rateLimitWarning) && (
        <div className="chat-alerts-container">
          {sendError && (
            <div className="chat-alert chat-alert-error">
              <FaExclamationTriangle />
              <span>{sendError}</span>
            </div>
          )}

          {rateLimitWarning && (
            <div className="chat-alert chat-alert-warning">
              <FaExclamationTriangle />
              <span>{rateLimitWarning}</span>
            </div>
          )}
        </div>
      )}

      {/* Input */}
      <form className="chat-v2-input-form" onSubmit={handleSend}>
        <div className="input-v2-wrapper">
          <input
            type="text"
            value={newMessage}
            onChange={(e) => setNewMessage(e.target.value)}
            placeholder="اكتب رسالتك هنا..."
            disabled={sendingMessage}
            maxLength={MAX_MESSAGE_LENGTH + 50} // Allow typing a bit over to show error
          />

          {/* Character Counter */}
          {charCount > 0 && (
            <span className={`char-counter ${isNearLimit ? 'warning' : ''} ${isOverLimit ? 'error' : ''}`}>
              {charsRemaining < 0 ? `+${Math.abs(charsRemaining)}` : charsRemaining}
            </span>
          )}

          <button
            type="submit"
            disabled={!newMessage.trim() || sendingMessage || isOverLimit}
            className="send-v2-btn"
          >
            {sendingMessage ? (
              <span className="spinner-small"></span>
            ) : (
              <span style={{ fontSize: '20px', fontWeight: 'bold', transform: 'rotate(180deg)', display: 'inline-block' }}>➤</span>
            )}
          </button>
        </div>
      </form>

    </div>
  );
};

export default ChatWindow;
