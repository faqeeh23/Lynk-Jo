# API Architecture Decision Log

## Critical: Hybrid Chat Architecture

### Problem
REST API is **request-response only** and cannot provide real-time updates. If we migrate chat entirely to API, users won't see new messages until they manually refresh the page.

### Solution: Hybrid Approach ✅

Use **both** API and Firestore SDK for chat functionality:

#### Use API For:
1. **Sending Messages** (`POST /api/chats/{id}/messages`)
   - Server-side validation & sanitization
   - Rate limiting (anti-spam protection)
   - Automatic notification creation
   
2. **Loading Message History** (`GET /api/chats/{id}/messages`)
   - Initial load when opening chat
   - Pagination for old messages

#### Keep Firestore SDK For:
1. **Real-time Message Listening** (`onSnapshot`)
   ```javascript
   // This MUST stay client-side for real-time
   useEffect(() => {
     const unsubscribe = onSnapshot(
       query(
         collection(db, `chats/${chatId}/messages`),
         orderBy('timestamp', 'desc'),
         limit(50)
       ),
       (snapshot) => {
         // Instantly receive new messages ⚡
         const messages = snapshot.docs.map(doc => ({
           id: doc.id,
           ...doc.to_dict()
         }));
         setMessages(messages);
       }
     );
     return () => unsubscribe();
   }, [chatId]);
   ```

### Architecture Diagram

```
┌─────────────────────────────────────────────────┐
│ Chat Component                                   │
│                                                  │
│  ┌─────────────────┐        ┌─────────────────┐│
│  │ Send Message    │───────►│ API (POST)      ││ ← Validation, Rate Limit
│  │ (user clicks)   │        │ /chats/messages ││
│  └─────────────────┘        └─────────────────┘│
│                                                  │
│  ┌─────────────────┐        ┌─────────────────┐│
│  │ Load History    │───────►│ API (GET)       ││ ← Pagination
│  │ (on mount)      │        │ /chats/messages ││
│  └─────────────────┘        └─────────────────┘│
│                                                  │
│  ┌─────────────────┐        ┌─────────────────┐│
│  │ Listen New Msgs │───────►│ Firestore       ││ ← Real-time! ⚡
│  │ (onSnapshot)    │        │ onSnapshot      ││
│  └─────────────────┘        └─────────────────┘│
└─────────────────────────────────────────────────┘
```

### Cost Impact

**Firestore Reads (Chat):**
- Before: ~40K reads/month (all operations)
- After: ~10K reads/month (listeners only)
- **Savings: 75%** while keeping real-time

**Why it's acceptable:**
- Real-time listeners are essential for UX
- Cost is minimal (~$0.60/month)
- Major savings come from other features (reviews, favorites, profiles)

### Alternative Considered: WebSockets

We could use WebSockets instead of Firestore listeners, but:
- ❌ Requires separate WebSocket server
- ❌ More complex infrastructure
- ❌ Need to manage connections, reconnections
- ✅ Firestore already handles this perfectly

**Decision:** Keep Firestore listeners for now. Consider WebSockets only if cost becomes prohibitive.

---

## Follow Status: Optional Real-time

`useFollowStatus.js` currently uses `onSnapshot` for real-time follow count updates.

### Options:

1. **Keep Real-time** (current)
   - User sees follower count update instantly
   - Cost: Minimal (~$0.10/month)

2. **Switch to API**
   - Fetch on page load only
   - Update optimistically on user action
   - Savings: ~90%

**Recommendation:** Switch to API. Follow count doesn't need to be real-time.

---

## General Rule

**Use Firestore listeners (`onSnapshot`) ONLY for:**
- ✅ Chat messages
- ✅ Real-time notifications
- ✅ Live collaborative features

**Use API for everything else:**
- ✅ Reviews
- ✅ Favorites
- ✅ User profiles
- ✅ Store data
- ✅ Product listings
- ✅ Follow counts

---

## Date
**Created:** 2026-02-09  
**Last Updated:** 2026-02-09  
**Author:** Backend Architecture Team
