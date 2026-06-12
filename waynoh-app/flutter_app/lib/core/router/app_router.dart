// lib/core/router/app_router.dart
// Clean Architecture: Separated router configuration from main.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

// Auth & Route Guards
import '../providers/auth_state_provider.dart';
import 'route_guards.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

// Screen imports
import '../../features/layout/main_layout.dart';
import '../../features/home/home_screen.dart';
import '../../features/store/stores_list_screen.dart';
import '../../features/store/store_detail_screen.dart';
import '../../features/product/product_detail_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/search/smart_search_screen.dart';
import '../../features/categories/category_products_screen.dart';
import '../../features/categories/category_tree_screen.dart';
import '../../features/products/all_products_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/chat/conversation_list_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/merchant/products/merchant_products_screen.dart';
import '../../features/merchant/products/add_product_screen.dart';
import '../../features/merchant/products/edit_product_screen.dart';
import '../../features/merchant/products/bulk_upload_screen.dart';
import '../../features/merchant/merchant_dashboard_screen.dart';
import '../../features/merchant/merchant_offers_screen.dart';
import '../../features/merchant/delivery/delivery_fees_screen.dart';
import '../../features/merchant/orders/merchant_orders_screen.dart';
import '../../features/merchant/orders/order_details_screen.dart';
import '../../features/merchant/merchant_messages_screen.dart';
import '../../features/merchant/merchant_settings_screen.dart';
import '../../features/merchant/merchant_subscription_screen.dart';
import '../../features/merchant/merchant_create_store_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/visual_search/visual_search_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/store/following_stores_screen.dart';
import '../../features/orders/my_orders_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/cart/cart_screen.dart';
import '../../features/checkout/checkout_screen.dart';
import '../../features/orders/order_details_screen.dart' as user_order;
import '../../features/orders/order_receipt_screen.dart';
import '../../features/profile/saved_addresses_screen.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/admin/admin_banners_screen.dart';
import '../../features/admin/admin_stats_screen.dart';
import '../../features/admin/admin_featured_stores_screen.dart';
import '../../features/admin/admin_home_config_screen.dart';
import '../../features/admin/admin_stores_screen.dart';
import '../../features/admin/admin_add_store_screen.dart';
import '../../features/admin/admin_notifications_screen.dart';
import '../../features/admin/admin_store_approvals_screen.dart';
import '../../features/admin/admin_subscriptions_screen.dart';
import '../../features/support/support_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/legal_pages.dart';
import '../../features/admin/admin_audit_log_screen.dart';
import '../../features/admin/admin_coupon_compensation_screen.dart';
import '../../features/discounts/discounts_screen.dart';

// Global navigation keys for nested navigation
final rootNavigatorKey = GlobalKey<NavigatorState>();

// ═══════════════════════════════════════════════════════════════════════
// GOROUTER REFRESH STREAM
// ═══════════════════════════════════════════════════════════════════════

/// Helper class للاستماع لتغييرات Auth State وتحديث Router
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (dynamic _) => notifyListeners(),
        );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════
// ROUTER PROVIDER WITH AUTH GUARDS
// ═══════════════════════════════════════════════════════════════════════

/// Router provider with Auth Guards and Redirect Logic
final routerProvider = Provider<GoRouter>((ref) {
  // Watch auth state for automatic redirects
  final authState = ref.watch(authStateProvider);
  final isLoggedIn = ref.watch(isLoggedInProvider);
  final userRole = ref.watch(userRoleProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    debugLogDiagnostics: true, // Enable during development
    observers: [
      FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
    ],

    // ═══════════════════════════════════════════════════════════════════
    // REFRESH LISTENABLE - Auto-refresh on auth state changes
    // ═══════════════════════════════════════════════════════════════════
    refreshListenable: authState.hasValue
        ? GoRouterRefreshStream(Stream.value(authState.value))
        : null,

    // ═══════════════════════════════════════════════════════════════════
    // REDIRECT LOGIC - Auth Guards
    // ═══════════════════════════════════════════════════════════════════
    redirect: (context, state) {
      final currentPath = state.uri.path;

      // استخدام RouteGuards.checkAccess للتحقق من الصلاحيات
      final redirectPath = RouteGuards.checkAccess(
        path: currentPath,
        isLoggedIn: isLoggedIn,
        userRole: userRole,
      );

      // إذا كان redirectPath != null، يعني هناك حاجة لإعادة التوجيه
      return redirectPath;
    },

    routes: [
      // =======================================================================
      // Shell Route for Persistent Bottom Navigation
      // =======================================================================
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainLayout(navigationShell: navigationShell);
        },
        branches: [
          // 1. Home Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),

          // 2. Categories Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/categories',
                builder: (context, state) => const CategoryTreeScreen(),
              ),
            ],
          ),

          // 3. Stores Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stores',
                builder: (context, state) => const StoresListScreen(),
                routes: [
                  GoRoute(
                    path: 'detail/:id',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return StoreDetailScreen(
                          key: ValueKey('store_$id'), storeId: id);
                    },
                  ),
                ],
              ),
            ],
          ),

          // 4. Messages Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/messages',
                builder: (context, state) => const ConversationListScreen(),
                routes: [
                  GoRoute(
                    path: 'chat/:id',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      final extra = state.extra as Map<String, dynamic>?;
                      return ChatScreen(
                        chatId: id,
                        title: extra?['title'],
                        avatar: extra?['avatar'],
                        recipientId: extra?['recipientId'],
                        senderIdOverride: extra?['senderIdOverride'],
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 5. Account/Profile Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // =======================================================================
      // Onboarding (Full Screen - Outside Shell)
      // =======================================================================
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),

      // =======================================================================
      // Auth Routes (Full Screen - Outside Shell)
      // =======================================================================
      GoRoute(
        path: '/login',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // =======================================================================
      // Standalone Routes (Full Screen with Hidden Bottom Bar)
      // =======================================================================
      GoRoute(
        path: '/store/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return StoreDetailScreen(key: ValueKey('store_$id'), storeId: id);
        },
      ),
      GoRoute(
        path: '/product/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ProductDetailScreen(productId: id);
        },
      ),
      GoRoute(
        path: '/favorites',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/following',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FollowingStoresScreen(),
      ),
      GoRoute(
        path: '/my-orders',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MyOrdersScreen(),
      ),
      GoRoute(
        path: '/saved-addresses',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SavedAddressesScreen(),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/discounts',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DiscountsScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/support',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: '/about',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AboutUsScreen(),
      ),
      GoRoute(
        path: '/privacy',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/terms',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: '/visual-search',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const VisualSearchScreen(),
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final query = state.uri.queryParameters['q'];
          return SmartSearchScreen(initialQuery: query);
        },
      ),
      GoRoute(
        name: 'category',
        path: '/category/:name',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final name = state.pathParameters['name'] ?? '';
          final audience = state.uri.queryParameters['audience'];
          return CategoryProductsScreen(categoryName: name, audience: audience);
        },
      ),
      GoRoute(
        path: '/products',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AllProductsScreen(),
      ),
      GoRoute(
        path: '/cart',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/orders',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MyOrdersScreen(),
      ),
      GoRoute(
        path: '/orders/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return user_order.OrderDetailsScreen(orderId: orderId);
        },
      ),
      GoRoute(
        path: '/orders/:id/receipt',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          if (extra == null || extra['order'] == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('تعذّر تحميل بيانات الفاتورة')),
            );
          }
          return OrderReceiptScreen(order: extra['order']);
        },
      ),
      GoRoute(
        path: '/chat/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra as Map<String, dynamic>?;
          return ChatScreen(
            chatId: id,
            title: extra?['storeName'] ?? extra?['title'] ?? 'محادثة',
            avatar: extra?['storeImage'] ?? extra?['avatar'],
            recipientId: extra?['recipientId'],
            senderIdOverride: extra?['senderIdOverride'],
          );
        },
      ),

      // =======================================================================
      // Merchant Routes (Nested Structure)
      // =======================================================================
      GoRoute(
        path: '/merchant',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MerchantDashboardScreen(),
        routes: [
          GoRoute(
            path: 'products',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const MerchantProductsScreen(),
            routes: [
              GoRoute(
                path: 'add',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const AddProductScreen(),
              ),
              GoRoute(
                path: 'bulk-upload',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const BulkUploadScreen(),
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return EditProductScreen(productId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'orders',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const MerchantOrdersScreen(),
            routes: [
              GoRoute(
                path: ':id',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return OrderDetailsScreen(orderId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'offers',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const MerchantOffersScreen(),
          ),
          GoRoute(
            path: 'messages',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const MerchantMessagesScreen(),
          ),
          GoRoute(
            path: 'settings',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const MerchantSettingsScreen(),
          ),
          GoRoute(
            path: 'delivery-fees',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const DeliveryFeesScreen(),
          ),
          GoRoute(
            path: 'subscription',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const MerchantSubscriptionScreen(),
          ),
          GoRoute(
            path: 'create-store',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const MerchantCreateStoreScreen(),
          ),
        ],
      ),

      // =======================================================================
      // Admin Routes (Protected)
      // =======================================================================
      // Admin Dashboard - Main landing page
      GoRoute(
        path: '/admin',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/banners',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminBannersScreen(),
      ),
      GoRoute(
        path: '/admin/stats',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminStatsScreen(),
      ),
      GoRoute(
        path: '/admin/featured-stores',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminFeaturedStoresScreen(),
      ),
      GoRoute(
        path: '/admin/home-config',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminHomeConfigScreen(),
      ),
      GoRoute(
        path: '/admin/stores',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminStoresScreen(),
      ),
      GoRoute(
        path: '/admin/stores/add',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminAddStoreScreen(),
      ),
      GoRoute(
        path: '/admin/notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminNotificationsScreen(),
      ),
      GoRoute(
        path: '/admin/store-approvals',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminStoreApprovalsScreen(),
      ),
      GoRoute(
        path: '/admin/subscriptions',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminSubscriptionsScreen(),
      ),
      GoRoute(
        path: '/admin/audit-log',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminAuditLogScreen(),
      ),
      GoRoute(
        path: '/admin/coupon-compensation',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminCouponCompensationScreen(),
      ),
      // =======================================================================
      // SPLASH SCREEN - First screen shown on app launch
      // =======================================================================
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
    ],
  );
});
