import React, { useState, useEffect } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { collection, query, where, onSnapshot, orderBy, getDoc, doc } from 'firebase/firestore';
import { onAuthStateChanged } from 'firebase/auth';
import { db, auth } from '../firebase';
import ChatWindow from '../components/ChatWindow';
import { FaUserCircle, FaSearch, FaRegComments, FaChevronLeft, FaTrash, FaSpinner } from 'react-icons/fa';
import { getSession } from '../session';
import { deleteChat as deleteChatApi } from '../services/chatApi';
import './ChatPage.css';

export default function ChatPage() {
    const [chats, setChats] = useState([]);
    const [activeChatId, setActiveChatId] = useState(null);
    const [loading, setLoading] = useState(true);
    const [chatNames, setChatNames] = useState({});
    const [chatAvatars, setChatAvatars] = useState({});
    const [chatStoreIds, setChatStoreIds] = useState({});
    const [searchTerm, setSearchTerm] = useState('');
    const [firebaseUid, setFirebaseUid] = useState(undefined); // undefined = not yet known
    const [deletingChatId, setDeletingChatId] = useState(null);

    const location = useLocation();
    const navigate = useNavigate();
    const currentUser = getSession();
    const userId = currentUser?.uid || currentUser?.localId;
    const storeId = currentUser?.store_id;

    // Wait for Firebase Auth to initialize before starting Firestore listeners
    useEffect(() => {
        const unsubscribe = onAuthStateChanged(auth, (user) => {
            setFirebaseUid(user?.uid ?? null);
        });
        return () => unsubscribe();
    }, []);

    useEffect(() => {
        if (!currentUser) navigate('/loginpage');
    }, [currentUser, navigate]);

    useEffect(() => {
        if (location.state?.chatId) setActiveChatId(location.state.chatId);
    }, [location.state]);

    useEffect(() => {
        // Wait until Firebase Auth state is known AND user is actually authenticated
        if (firebaseUid === undefined) return; // still initializing
        if (!firebaseUid || !userId) return;

        // Align with Firestore rules (request.auth.uid): always include Firebase uid.
        // Also include session ids so legacy chats (localId-only) still match the query.
        const myIds = [...new Set([firebaseUid, userId, storeId].filter(Boolean))];
        const selfIdSet = new Set(myIds);

        // Query without orderBy to avoid needing composite index
        const q = query(
            collection(db, 'chats'),
            where('participants', 'array-contains-any', myIds)
        );

        const unsubscribe = onSnapshot(q, async (snapshot) => {
            const chatList = snapshot.docs.map(d => ({
                id: d.id,
                ...d.data()
            }));
            // Sort client-side instead of composite index
            chatList.sort((a, b) => {
                const timeA = a.updatedAt?.toDate?.() || a.updated_at?.toDate?.() || new Date(0);
                const timeB = b.updatedAt?.toDate?.() || b.updated_at?.toDate?.() || new Date(0);
                return timeB - timeA;
            });
            setChats(chatList);
            setLoading(false);

            const names = {};
            const avatars = {};
            const storeIds = {}; // لحفظ معرف المتجر
            for (const chat of chatList) {
                // Find the other participant(s) who are not me (personal or store)
                const otherParticipantIds = chat.participants.filter((p) => !selfIdSet.has(p));
                const otherId = otherParticipantIds[0]; // Take the first one found

                if (otherId && !chatNames[chat.id] && !names[chat.id]) {
                    try {
                        const userSnap = await getDoc(doc(db, 'users', otherId));
                        if (userSnap.exists()) {
                            const userData = userSnap.data();
                            names[chat.id] = userData.name || 'مستخدم';
                            avatars[chat.id] = userData.photoURL || userData.avatar || null;
                            storeIds[chat.id] = null; // ليس متجراً
                        } else {
                            const storeSnap = await getDoc(doc(db, 'stores', otherId));
                            if (storeSnap.exists()) {
                                const storeData = storeSnap.data();
                                names[chat.id] = storeData.name || 'متجر';
                                avatars[chat.id] = storeData.logoUrl || storeData.logo || storeData.image_url || null;
                                // Remove hash (#) if present in store ID
                                storeIds[chat.id] = otherId.replace(/^#/, '');
                            } else {
                                names[chat.id] = 'مستخدم';
                                avatars[chat.id] = null;
                                storeIds[chat.id] = null;
                            }
                        }
                    } catch (e) {
                        names[chat.id] = 'مستخدم';
                        avatars[chat.id] = null;
                        storeIds[chat.id] = null;
                    }
                }
            }
            setChatNames(prev => ({ ...prev, ...names }));
            setChatAvatars(prev => ({ ...prev, ...avatars }));
            setChatStoreIds(prev => ({ ...prev, ...storeIds }));
        }, (error) => {
            console.error('Chat listener error:', error);
            setLoading(false);
        });

        return () => unsubscribe();
    }, [userId, storeId, firebaseUid]);

    // Close chat pane if the active chat disappeared (e.g. async server delete finished).
    useEffect(() => {
        if (activeChatId && !chats.some((c) => c.id === activeChatId)) {
            setActiveChatId(null);
        }
    }, [chats, activeChatId]);

    const filteredChats = chats.filter(chat =>
        (chatNames[chat.id] || '').toLowerCase().includes(searchTerm.toLowerCase())
    );

    const handleDeleteChat = async (e, chatId) => {
        e.stopPropagation();
        e.preventDefault();
        if (deletingChatId) return;
        if (!window.confirm('هل تريد حذف هذه المحادثة نهائياً؟')) return;
        setDeletingChatId(chatId);
        try {
            const { processing } = await deleteChatApi(chatId);
            if (activeChatId === chatId && !processing) {
                setActiveChatId(null);
            }
            // processing === true: الحذف يكمّل في الخلفية؛ onSnapshot يزيل المحادثة عند الانتهاء.
        } catch (err) {
            window.alert(err?.message || 'تعذّر حذف المحادثة');
        } finally {
            setDeletingChatId(null);
        }
    };

    // ✅ إذا المستخدم مو مسجّل، رجّعه فوراً
    if (!currentUser) {
        return (
            <div className="chat-loading-screen" style={{ textAlign: 'center', padding: '3rem' }}>
                <FaRegComments style={{ fontSize: '3rem', color: '#94a3b8', marginBottom: '1rem' }} />
                <h3 style={{ color: '#475569' }}>يرجى تسجيل الدخول للوصول للرسائل</h3>
                <button
                    onClick={() => navigate('/loginpage')}
                    style={{ marginTop: '1rem', padding: '0.75rem 2rem', background: '#202644', color: 'white', border: 'none', borderRadius: '8px', cursor: 'pointer', fontSize: '1rem', fontWeight: '600' }}
                >
                    تسجيل الدخول
                </button>
            </div>
        );
    }

    if (loading) return (
        <div className="chat-loading-screen">
            <div className="loader-spinner"></div>
            <p>جاري مزامنة رسائلك...</p>
        </div>
    );

    const activeChat = chats.find(c => c.id === activeChatId);
    const selfIdsForChat = new Set([firebaseUid, userId, storeId].filter(Boolean));
    // Prefer store id when the chat lists the store as participant (merchant view).
    const myIdInChat = activeChat?.participants.includes(storeId)
        ? storeId
        : (activeChat?.participants.find((p) => selfIdsForChat.has(p)) ?? userId);
    const otherId = activeChat?.participants.find((p) => !selfIdsForChat.has(p));

    return (
        <div className="chat-page-wrapper">
            <div className="chat-container-inner">
                {/* القائمة الجانبية للمحادثات */}
                <aside className={`chat-sidebar-v2 ${activeChatId ? 'mobile-hidden' : ''}`}>
                    <div className="sidebar-v2-header">
                        <div className="header-top">
                            <h1>الرسائل</h1>
                            <span className="chat-count-badge">{chats.length}</span>
                        </div>
                        {/* تعديل بوكس البحث */}
                        <div className="search-box-v2">
                            <FaSearch className="search-icon-inner" />
                            <input
                                type="text"
                                placeholder="بحث في المحادثات..."
                                value={searchTerm}
                                onChange={(e) => setSearchTerm(e.target.value)}
                            />
                        </div>
                    </div>

                    <div className="chat-list-v2">
                        {filteredChats.length === 0 ? (
                            <div className="empty-chats">
                                <FaRegComments />
                                <p>لا توجد محادثات</p>
                            </div>
                        ) : (
                            filteredChats.map(chat => (
                                <div
                                    key={chat.id}
                                    className={`chat-card-v2 ${activeChatId === chat.id ? 'active' : ''}`}
                                    onClick={() => setActiveChatId(chat.id)}
                                >
                                    <div className="avatar-section">
                                        {chatAvatars[chat.id] ? (
                                            <img
                                                src={chatAvatars[chat.id]}
                                                alt={chatNames[chat.id]}
                                                className="chat-avatar-img"
                                                onError={(e) => { e.target.style.display = 'none'; e.target.nextSibling.style.display = 'block'; }}
                                            />
                                        ) : null}
                                        <FaUserCircle style={{ display: chatAvatars[chat.id] ? 'none' : 'block' }} />
                                    </div>
                                    <div className="chat-info-section">
                                        <div className="chat-row-main">
                                            <span
                                                className="user-name-txt"
                                                onClick={(e) => {
                                                    if (chatStoreIds[chat.id]) {
                                                        e.stopPropagation();
                                                        navigate(`/store/${chatStoreIds[chat.id]}`);
                                                    }
                                                }}
                                                style={{
                                                    cursor: chatStoreIds[chat.id] ? 'pointer' : 'default',
                                                    textDecoration: chatStoreIds[chat.id] ? 'underline' : 'none'
                                                }}
                                            >
                                                {chatNames[chat.id] || '...'}
                                            </span>
                                            <span className="time-txt">
                                                {(chat.updatedAt?.toDate?.()
                                                    ? chat.updatedAt.toDate()
                                                    : null)?.toLocaleTimeString('ar-EG', { hour: '2-digit', minute: '2-digit' }) ?? ''}
                                            </span>
                                        </div>
                                        <div className="chat-row-sub">
                                            <p className="last-msg-txt">{chat.lastMessage || 'بدأ المحادثة'}</p>
                                        </div>
                                    </div>
                                    <div className="chat-card-v2-actions">
                                        <button
                                            type="button"
                                            className="chat-card-v2-delete"
                                            aria-label="حذف المحادثة"
                                            title="حذف المحادثة"
                                            disabled={deletingChatId === chat.id}
                                            onMouseDown={(ev) => {
                                                ev.stopPropagation();
                                                ev.preventDefault();
                                            }}
                                            onClick={(e) => handleDeleteChat(e, chat.id)}
                                        >
                                            {deletingChatId === chat.id ? (
                                                <FaSpinner className="chat-delete-spin" aria-hidden />
                                            ) : (
                                                <FaTrash />
                                            )}
                                        </button>
                                    </div>
                                </div>
                            ))
                        )}
                    </div>
                </aside>

                {/* منطقة عرض الرسائل */}
                <main className={`chat-content-v2 ${!activeChatId ? 'mobile-hidden' : ''}`}>
                    {activeChatId ? (
                        <div className="active-chat-container">
                            <ChatWindow
                                chatId={activeChatId}
                                currentUserId={myIdInChat}
                                receiverId={otherId}
                                storeName={chatNames[activeChatId]}
                                storeId={chatStoreIds[activeChatId]}
                                isEmbedded={true}
                                onClose={() => setActiveChatId(null)}
                                personalId={userId} // Optional: for notification marking if needed
                            />
                        </div>
                    ) : (
                        <div className="welcome-state-v2">
                            <FaRegComments className="welcome-icon" />
                            <h3>ابدأ المحادثة</h3>
                            <p>اختر متجراً أو مستخدماً للتواصل معه</p>
                        </div>
                    )}
                </main>
            </div>
        </div>
    );
}