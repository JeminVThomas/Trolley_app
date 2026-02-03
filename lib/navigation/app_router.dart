import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:myapp/admin/auth/admin_login_screen.dart';
import 'package:myapp/admin/home/admin_home_screen.dart';
import 'package:myapp/admin/payments/payment_verification_screen.dart';
import 'package:myapp/admin/products/product_management_screen.dart';
import 'package:myapp/auth/auth_service.dart';
import 'package:myapp/features/auth/login_screen.dart';
import 'package:myapp/features/auth/registration_screen.dart';
import 'package:myapp/features/cart/cart_screen.dart';
import 'package:myapp/features/home/home_screen.dart';
import 'package:myapp/features/payment/payment_status_screen.dart';
import 'package:myapp/features/qr_scanner/qr_scanner_screen.dart';
import 'package:myapp/features/store_selection/store_selection_screen.dart';
import 'package:myapp/features/store_selection/store_qr_scanner_screen.dart';

class AppRouter {
  final AuthService _authService;

  AppRouter(this._authService);

  late final GoRouter router = GoRouter(
    routes: <GoRoute>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) {
          return const LoginScreen();
        },
        redirect: (BuildContext context, GoRouterState state) {
          final bool loggedIn = _authService.currentUser != null;
          if (loggedIn) {
            return '/store-selection';
          }
          return null;
        },
      ),
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) {
          return const LoginScreen();
        },
      ),
      GoRoute(
        path: '/register',
        builder: (BuildContext context, GoRouterState state) {
          return const RegistrationScreen();
        },
      ),
      GoRoute(
        path: '/store-selection',
        builder: (BuildContext context, GoRouterState state) {
          return const StoreSelectionScreen();
        },
      ),
      GoRoute(
        path: '/store-qr-scanner',
        builder: (BuildContext context, GoRouterState state) {
          return const StoreQRScannerScreen();
        },
      ),
      GoRoute(
        path: '/home',
        builder: (BuildContext context, GoRouterState state) {
          return const HomeScreen();
        },
      ),
      GoRoute(
        path: '/qr_scanner',
        builder: (BuildContext context, GoRouterState state) {
          return const QRScannerScreen();
        },
      ),
      GoRoute(
        path: '/cart',
        builder: (BuildContext context, GoRouterState state) {
          return const CartScreen();
        },
      ),
      GoRoute(
        path: '/payment_status/:orderId',
        builder: (BuildContext context, GoRouterState state) {
          final orderId = state.pathParameters['orderId']!;
          return PaymentStatusScreen(orderId: orderId);
        },
      ),
      GoRoute(
        path: '/admin/login',
        builder: (BuildContext context, GoRouterState state) {
          return const AdminLoginScreen();
        },
      ),
      GoRoute(
          path: '/admin/home',
          builder: (BuildContext context, GoRouterState state) {
            final Map<String, dynamic> extra =
                state.extra as Map<String, dynamic>;
            return AdminHomeScreen(storeId: extra['storeId']!);
          },
          routes: [
            GoRoute(
              path: 'products',
              builder: (BuildContext context, GoRouterState state) {
                final Map<String, dynamic> extra =
                    state.extra as Map<String, dynamic>;
                return ProductManagementScreen(storeId: extra['storeId']!);
              },
            ),
            GoRoute(
              path: 'payments',
              builder: (BuildContext context, GoRouterState state) {
                final Map<String, dynamic> extra =
                    state.extra as Map<String, dynamic>;
                return PaymentVerificationScreen(storeId: extra['storeId']!);
              },
            ),
          ]),
    ],
    redirect: (BuildContext context, GoRouterState state) async {
      final bool loggedIn = _authService.currentUser != null;
      final bool loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final bool inAdminSection = state.matchedLocation.startsWith('/admin');

      if (!loggedIn && !loggingIn && !inAdminSection) {
        return '/';
      }

      if (loggedIn && loggingIn) {
        return '/store-selection';
      }

      if (inAdminSection && !loggedIn) {
        return '/admin/login';
      }

      if (inAdminSection &&
          loggedIn &&
          state.matchedLocation != '/admin/login') {
        final user = _authService.currentUser!;
        final idTokenResult = await user.getIdTokenResult(true);
        if (idTokenResult.claims?['admin'] != true) {
          return '/'; // Redirect non-admins away from admin section
        }
      }

      return null;
    },
  );
}
