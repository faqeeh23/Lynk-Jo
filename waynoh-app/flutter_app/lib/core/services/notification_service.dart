import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import '../config/app_config.dart';
import '../../firebase_options.dart';
import '../../shared/widgets/in_app_notification_overlay.dart';

/// Top-level handler for FCM background isolate.
/// Must be registered exactly once from [main] via
/// [FirebaseMessaging.onBackgroundMessage] (not from [NotificationService.init]),
/// otherwise hot restart / plugin state can log duplicate-background-isolate warnings.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') {
      debugPrint('[FCM background] Firebase init: $e');
    }
  } catch (e) {
    if (!e.toString().contains('duplicate-app')) {
      debugPrint('[FCM background] Firebase init: $e');
    }
  }
  debugPrint('Handling a background message: ${message.messageId}');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  GlobalKey<NavigatorState>? _navigatorKey;

  /// Set the navigator key from the router setup so notifications can navigate
  void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  Future<void> init() async {
    if (_isInitialized) return;

    // Skip notification initialization on web (firebase_messaging and
    // flutter_local_notifications are not supported on Flutter web)
    if (kIsWeb) {
      debugPrint('⚠️ Notifications skipped on web platform');
      return;
    }
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('User granted permission');
    } else {
      debugPrint('User declined or has not accepted permission');
      return;
    }

    // 2. Setup Local Notifications (for foreground)
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _handleNotificationTap(response.payload);
      },
    );

    // Foreground Message Handler (background isolate: see [firebaseMessagingBackgroundHandler] in main.dart)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Got a message whilst in the foreground!');
      debugPrint('Message data: ${message.data}');

      if (message.notification != null) {
        debugPrint(
            'Message also contained a notification: ${message.notification}');
        _showLocalNotification(message);

        // Also show in-app toast banner
        _showInAppBanner(message);
      }
    });

    // Get Token & Sync (fails on devices without Google Play services — degrade gracefully)
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        debugPrint('FCM Token: $token');
        await _syncTokenToServer(token);
      }
    } catch (e) {
      debugPrint('[FCM] getToken unavailable (often no GMS / emulator): $e');
    }

    // Listen for token refresh
    _messaging.onTokenRefresh.listen((newToken) {
      _syncTokenToServer(newToken);
    }, onError: (e) => debugPrint('[FCM] onTokenRefresh error: $e'));

    _isInitialized = true;
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      // Encode all data fields as JSON payload for smart tap handling
      final payloadMap = <String, String>{
        'type': message.data['type']?.toString() ?? '',
        'chatId': message.data['chatId']?.toString() ?? message.data['chat_id']?.toString() ?? '',
        'orderId': message.data['orderId']?.toString() ?? message.data['order_id']?.toString() ?? '',
        'productId': message.data['productId']?.toString() ?? message.data['product_id']?.toString() ?? '',
        'storeId': message.data['storeId']?.toString() ?? message.data['store_id']?.toString() ?? '',
      };

      await _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            channelDescription:
                'This channel is used for important notifications.',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: jsonEncode(payloadMap),
      );
    }
  }

  /// Show in-app toast banner for foreground notifications
  void _showInAppBanner(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    InAppNotificationOverlay.show(
      title: notification.title ?? 'إشعار جديد',
      body: notification.body ?? '',
      onTap: () {
        // Build a fake payload and handle tap
        final payloadMap = <String, String>{
          'type': message.data['type']?.toString() ?? '',
          'chatId': message.data['chatId']?.toString() ?? message.data['chat_id']?.toString() ?? '',
          'orderId': message.data['orderId']?.toString() ?? message.data['order_id']?.toString() ?? '',
          'productId': message.data['productId']?.toString() ?? message.data['product_id']?.toString() ?? '',
          'storeId': message.data['storeId']?.toString() ?? message.data['store_id']?.toString() ?? '',
        };
        _handleNotificationTap(jsonEncode(payloadMap));
      },
    );
  }

  /// Smart notification tap handler — navigates based on type
  void _handleNotificationTap(String? payload) {
    debugPrint('[NOTIF] Notification tapped: $payload');
    if (payload == null || payload.isEmpty) return;
    if (_navigatorKey?.currentContext == null) return;

    final context = _navigatorKey!.currentContext!;
    final router = GoRouter.of(context);

    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final type = data['type']?.toString() ?? '';
      final chatId = data['chatId']?.toString() ?? '';
      final orderId = data['orderId']?.toString() ?? '';
      final productId = data['productId']?.toString() ?? '';
      final storeId = data['storeId']?.toString() ?? '';

      switch (type) {
        case 'chat':
        case 'message':
          if (chatId.isNotEmpty) {
            router.push('/chat/$chatId');
          }
          break;

        case 'order':
        case 'order_status':
        case 'new_order':
          if (orderId.isNotEmpty) {
            router.push('/orders/$orderId');
          } else {
            router.push('/orders');
          }
          break;

        case 'product':
          if (productId.isNotEmpty) {
            router.push('/product/$productId');
          }
          break;

        case 'store':
          if (storeId.isNotEmpty) {
            router.push('/store/$storeId');
          }
          break;

        case 'promo':
          router.go('/');
          break;

        default:
          // Fallback: try chatId for legacy compatibility
          if (chatId.isNotEmpty) {
            router.push('/chat/$chatId');
          } else {
            router.push('/notifications');
          }
      }
    } catch (e) {
      // Legacy payload (plain chatId string)
      debugPrint('[NOTIF] Legacy payload, treating as chatId: $payload');
      router.push('/chat/$payload');
    }
  }

  Future<void> syncToken() async {
    if (kIsWeb) return; // Not supported on web
    String? token = await _messaging.getToken();
    if (token != null) {
      await _syncTokenToServer(token);
    }
  }

  Future<void> _syncTokenToServer(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Logged-in user: sync via backend API
        debugPrint("[FCM] Syncing token for user: ${user.uid}");
        final idToken = await user.getIdToken();
        final dio = Dio(BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          headers: {'Authorization': 'Bearer $idToken'},
        ));
        await dio.put(
          '/users/${user.uid}/fcm-token',
          data: {'token': token},
        );
        debugPrint("✅ [FCM] Token synced successfully for logged-in user");
      } else {
        // Guest user: save token directly to Firestore device_tokens collection
        debugPrint("[FCM] Guest user — saving token directly to Firestore");
        await FirebaseFirestore.instance
            .collection('device_tokens')
            .doc(token)
            .set({
          'token': token,
          'updated_at': FieldValue.serverTimestamp(),
          'created_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        debugPrint("✅ [FCM] Guest token saved to Firestore device_tokens");
      }
    } catch (e) {
      debugPrint("❌ [FCM] Failed to sync token: $e");
    }
  }
}

final notificationService = NotificationService();
