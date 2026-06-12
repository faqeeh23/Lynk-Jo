# JWT Authentication - Production Integration Guide

## 🎯 التحسينات المضافة (Based on Expert Feedback)

### ✅ 1. حل مشكلة الـ "Flash" (Splash Screen Pattern)
### ✅ 2. تخزين بيانات المستخدم (User Persistence)
### ✅ 3. التوافق مع Backend Python (snake_case)

---

## 🚀 التكامل الكامل (Step-by-Step)

### الخطوة 1: إضافة Splash Check Screen إلى Router

```dart
// lib/core/router/app_router.dart

import '../../features/auth/splash_check_screen.dart';

final router = GoRouter(
  initialLocation: '/splash', // ⚠️ البدء من Splash وليس '/'
  routes: [
    // Splash - نقطة البداية
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashCheckScreen(),
    ),

    // Home (Protected)
    GoRoute(
      path: '/',
      redirect: (context, state) {
        final container = ProviderScope.containerOf(context);
        final isLoggedIn = container.read(isLoggedInProvider);
        
        if (!isLoggedIn) return '/login';
        return null;
      },
      builder: (context, state) => const HomeScreen(),
    ),

    // Login  
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),

    // ... باقي المسارات
  ],
);
```

### الخطوة 2: تحديث Auth Provider باستخدام /auth/me

```dart
// lib/core/providers/jwt_auth_provider.dart

// في checkLoginStatus() استبدل الـ placeholder بـ:

Future<void> checkLoginStatus() async {
  try {
    state = const AuthLoading();
    final hasToken = await _tokenStorage.hasValidToken();

    if (hasToken) {
      // استدعاء /auth/me للحصول على بيانات المستخدم
      final userData = await _authService.getCurrentUser();
      final user = User.fromJson(userData);

      debugPrint('✅ User authenticated: ${user.email}');
      state = Authenticated(user);
    } else {
      state = const Unauthenticated();
    }
  } catch (e) {
    // Token invalid - logout
    await _tokenStorage.deleteTokens();
    state = const Unauthenticated();
  }
}
```

### الخطوة 3: إضافة /auth/me في Backend (Python)

```python
# backend-api/routers/auth.py

from fastapi import Depends, HTTPException
from .dependencies import require_authenticated  # JWT verification

@router.get("/auth/me")
async def get_current_user(user_id: str = Depends(require_authenticated)):
    """Get current authenticated user data"""
    
    # Fetch user from database
    user_doc = db.collection("users").document(user_id).get()
    
    if not user_doc.exists:
        raise HTTPException(status_code=404, detail="User not found")
    
    user_data = user_doc.to_dict()
    
    return {
        "id": user_id,
        "email": user_data.get("email"),
        "name": user_data.get("name"),
        "role": user_data.get("role", "user"),
        "phone": user_data.get("phone"),
        # ... other fields
    }
```

### الخطوة 4: استخدام بيانات المستخدم في UI

```dart
// في أي شاشة (Profile, Drawer, etc.)

class ProfileScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const CircularProgressIndicator();
    }

    return Column(
      children: [
        Text(user.name ?? 'مستخدم'),
        Text(user.email),
        if (user.photoUrl != null)
          CircleAvatar(
            backgroundImage: NetworkImage(user.photoUrl!),
          ),
      ],
    );
  }
}
```

---

## ⚠️ نقاط حرجة (CRITICAL)

### 1. تنسيق الأسماء (Naming Convention)

| Frontend (Dart) | Backend (Python) | ✅ الصحيح |
|----------------|------------------|-----------|
| `refreshToken` | `refresh_token` | ❌ خطأ |
| `refresh_token` | `refresh_token` | ✅ صحيح |
| `accessToken` | `access_token` | ❌ خطأ |
| `access_token` | `access_token` | ✅ صحيح |

**الحل**: استخدم snake_case في جميع API calls!

```dart
// ✅ صحيح
data: {'refresh_token': token}

// ❌ خطأ
data: {'refreshToken': token}
```

### 2. Initial Route في main.dart

```dart
// ❌ خطأ - سيسبب Flash
initialLocation: '/'

// ✅ صحيح - يبدأ من Splash
initialLocation: '/splash'
```

### 3. Auth Check Timing

```dart
// ❌ خطأ - في constructor
AuthNotifier(...) : super(...) {
  _checkAuthStatus(); // سيتم التنفيذ قبل أن يكون UI جاهز
}

// ✅ صحيح - Manual من SplashCheckScreen
void initState() {
  Future.microtask(() => 
    ref.read(authProvider.notifier).checkLoginStatus()
  );
}
```

---

## � Checklist قبل Production

- [ ] `/splash` هو initialLocation في Router
- [ ] `/auth/me` endpoint موجود في Backend
- [ ] جميع API calls تستخدم snake_case
- [ ] `SplashCheckScreen` مُضاف للـ routes
- [ ] تم اختبار Auto-login بعد إعادة تشغيل التطبيق
- [ ] تم اختبار Token refresh عند 401
- [ ] تم اختبار Logout عند فشل Refresh

---

## � النتيجة النهائية

```
App Start → `/splash` → SplashCheckScreen
  ↓
checkLoginStatus()
  ↓
Has Token? → Call /auth/me
  ├─ Success → Authenticated → Navigate to `/`
  └─ Fail → Unauthenticated → Navigate to `/login`

No Token? → Unauthenticated → Navigate to `/login`
```

**لا يوجد Flash، لا يوجد تكرار للـ Navigation، تجربة مستخدم سلسة! ✨**
