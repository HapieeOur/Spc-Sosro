import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/providers/auth_provider.dart';
import 'package:spc_sosro/screens/admin/activity_log_screen.dart';
import 'package:spc_sosro/screens/admin/admin_dashboard_screen.dart';
import 'package:spc_sosro/screens/admin/admin_shell.dart';
import 'package:spc_sosro/screens/admin/all_transactions_screen.dart';
import 'package:spc_sosro/screens/admin/correction_screen.dart';
import 'package:spc_sosro/screens/admin/locations_screen.dart';
import 'package:spc_sosro/screens/admin/pallets_screen.dart';
import 'package:spc_sosro/screens/admin/products_screen.dart';
import 'package:spc_sosro/screens/admin/qr_generator_screen.dart';
import 'package:spc_sosro/screens/admin/reports_screen.dart';
import 'package:spc_sosro/screens/admin/settings_screen.dart';
import 'package:spc_sosro/screens/admin/users_screen.dart';
import 'package:spc_sosro/screens/auth/login_screen.dart';
import 'package:spc_sosro/screens/auth/register_screen.dart';
import 'package:spc_sosro/screens/shared/profile_screen.dart';
import 'package:spc_sosro/screens/splash_screen.dart';
import 'package:spc_sosro/screens/user/transaction_detail_screen.dart';
import 'package:spc_sosro/screens/user/transaction_form_screen.dart';
import 'package:spc_sosro/screens/user/transaction_history_screen.dart';
import 'package:spc_sosro/screens/user/user_dashboard_screen.dart';
import 'package:spc_sosro/screens/user/user_shell.dart';

final splashCompletedProvider = StateProvider<bool>((ref) => false);

class AppRouterNotifier extends ChangeNotifier {
  final Ref _ref;

  AppRouterNotifier(this._ref) {
    _ref.listen(authControllerProvider, (_, _) {
      notifyListeners();
    });
    _ref.listen(splashCompletedProvider, (_, _) {
      notifyListeners();
    });
  }
}

final routerNotifierProvider = Provider<AppRouterNotifier>((ref) {
  return AppRouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: (context, state) {
      final isSplashCompleted = ref.read(splashCompletedProvider);
      final authState = ref.read(authControllerProvider);
      final isOnLogin = state.matchedLocation == '/login';
      final isOnRegister = state.matchedLocation == '/register';
      final isOnSplash = state.matchedLocation == '/splash';

      // 1. Selama splash / loading screen awal belum selesai ditampilkan:
      if (!isSplashCompleted) {
        return isOnSplash ? null : '/splash';
      }

      // 2. Jika sudah terautentikasi (AuthStateAuthenticated):
      if (authState is AuthStateAuthenticated) {
        final profile = authState.profile;
        final isAdmin = profile.role == AppRole.admin;
        final isOnAuthScreen = isOnLogin || isOnRegister || isOnSplash;

        if (isOnAuthScreen) {
          return isAdmin ? '/admin/dashboard' : '/user/dashboard';
        }

        // Pembatasan akses jika operator mencoba masuk ke route admin
        if (!isAdmin && state.matchedLocation.startsWith('/admin')) {
          return '/user/dashboard';
        }

        return null;
      }

      // 3. Jika belum terautentikasi (signed out, denied / belum di-acc, error, atau loading timeout):
      if (isOnLogin || isOnRegister) return null;
      return '/login';
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      GoRoute(
        path: '/user/transaction/new',
        builder: (context, state) {
          final typeStr = state.uri.queryParameters['type'];
          final type = typeStr == 'out'
              ? TransactionType.stockOut
              : TransactionType.stockIn;
          return TransactionFormScreen(type: type);
        },
      ),
      GoRoute(
        path: '/user/transaction/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return TransactionDetailScreen(transactionId: id);
        },
      ),
      GoRoute(
        path: '/admin/transaction/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return TransactionDetailScreen(transactionId: id);
        },
      ),
      ShellRoute(
        builder: (context, state, child) => UserShell(child: child),
        routes: [
          GoRoute(
            path: '/user/dashboard',
            builder: (context, state) => const UserDashboardScreen(),
          ),
          GoRoute(
            path: '/user/history',
            builder: (context, state) {
              final typeStr = state.uri.queryParameters['type'];
              TransactionType? initialType;
              if (typeStr == 'in') initialType = TransactionType.stockIn;
              if (typeStr == 'out') initialType = TransactionType.stockOut;
              return TransactionHistoryScreen(initialType: initialType);
            },
          ),
          GoRoute(
            path: '/user/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),

      // Route Admin (dalam shell navigation bar)
      ShellRoute(
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (context, state) => const UsersScreen(),
          ),
          GoRoute(
            path: '/admin/products',
            builder: (context, state) => const ProductsScreen(),
          ),
          GoRoute(
            path: '/admin/locations',
            builder: (context, state) => const LocationsScreen(),
          ),
          GoRoute(
            path: '/admin/pallets',
            builder: (context, state) => const PalletsScreen(),
          ),
          GoRoute(
            path: '/admin/qr-generator',
            builder: (context, state) => const QrGeneratorScreen(),
          ),
          GoRoute(
            path: '/admin/transactions',
            builder: (context, state) {
              final typeStr = state.uri.queryParameters['type'];
              final initialType = typeStr == 'in'
                  ? TransactionType.stockIn
                  : typeStr == 'out'
                  ? TransactionType.stockOut
                  : null;
              return AllTransactionsScreen(initialType: initialType);
            },
          ),
          GoRoute(
            path: '/admin/reports',
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: '/admin/corrections',
            builder: (context, state) => const CorrectionScreen(),
          ),
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/admin/activity',
            builder: (context, state) => const ActivityLogScreen(),
          ),
          GoRoute(
            path: '/admin/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
});
