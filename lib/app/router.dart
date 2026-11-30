import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/flatmaates_logo.dart';
import '../features/auth/presentation/auth_providers.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/expense_detection/presentation/detected_candidates_screen.dart';
import '../features/expense_detection/presentation/notification_detection_settings_screen.dart';
import '../features/flat/presentation/create_flat_screen.dart';
import '../features/flat/presentation/flat_detail_screen.dart';
import '../features/flat/presentation/flat_invite_screen.dart';
import '../features/flat/presentation/flats_list_screen.dart';
import '../features/flat/presentation/join_flat_screen.dart';
import '../features/flat_dashboard/presentation/flat_dashboard_screen.dart';
import '../features/flat_dashboard/presentation/flat_entry_screen.dart';
import '../features/members/presentation/flat_members_screen.dart';
import '../features/notifications/presentation/notification_settings_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/personal_ledger/presentation/create_personal_repayment_screen.dart';
import '../features/personal_ledger/presentation/create_personal_transaction_screen.dart';
import '../features/personal_ledger/presentation/personal_ledger_screen.dart';
import '../features/presence/presentation/flat_presence_screen.dart';
import '../features/settlements/presentation/create_settlement_screen.dart';
import '../features/settlements/presentation/flat_balances_screen.dart';
import '../features/settlements/presentation/settlement_history_screen.dart';
import '../features/statements/domain/monthly_statement_models.dart';
import '../features/statements/presentation/monthly_statement_detail_screen.dart';
import '../features/statements/presentation/monthly_statements_screen.dart';

/// Application route paths.
final class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/';
  static const String flats = '/flats';
  static const String createFlat = '/flats/create';
  static const String joinFlat = '/flats/join';
  static const String notifications = '/notifications';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Global [GoRouter] provider for FlatMaates with auth-guarded redirects.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen(authStateStreamProvider, (_, _) {
    refreshNotifier.refresh();
  });

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authAsync = ref.read(authStateStreamProvider);
      final location = state.matchedLocation;

      if (authAsync.isLoading && !authAsync.hasValue) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final user = authAsync.value;
      final isAuthRoute =
          location == AppRoutes.login || location == AppRoutes.register;
      final isOAuthCallback = location == '/login-callback';

      if (user == null) {
        if (isOAuthCallback) {
          return AppRoutes.login;
        }
        return isAuthRoute ? null : AppRoutes.login;
      }

      if (location == AppRoutes.splash || isAuthRoute || isOAuthCallback) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const FlatEntryScreen(),
      ),
      GoRoute(
        path: '/flats/:flatId/dashboard',
        name: 'flatDashboard',
        builder: (context, state) => FlatDashboardScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.flats,
        name: 'flats',
        builder: (context, state) => const FlatsListScreen(),
      ),
      GoRoute(
        path: AppRoutes.createFlat,
        name: 'createFlat',
        builder: (context, state) => const CreateFlatScreen(),
      ),
      GoRoute(
        path: AppRoutes.joinFlat,
        name: 'joinFlat',
        builder: (context, state) => const JoinFlatScreen(),
      ),
      GoRoute(
        path: '/flats/:flatId',
        name: 'flatDetail',
        builder: (context, state) => FlatDetailScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/members',
        name: 'flatMembers',
        builder: (context, state) => FlatMembersScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/invite',
        name: 'flatInvite',
        builder: (context, state) => FlatInviteScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/presence',
        name: 'flatPresence',
        builder: (context, state) => FlatPresenceScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/balances',
        name: 'flatBalances',
        builder: (context, state) => FlatBalancesScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/settlements',
        name: 'flatSettlements',
        builder: (context, state) => SettlementHistoryScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/settlements/new',
        name: 'createSettlement',
        builder: (context, state) {
          final amountRaw = state.uri.queryParameters['amountPaise'];
          return CreateSettlementScreen(
            flatId: state.pathParameters['flatId']!,
            initialToMemberId: state.uri.queryParameters['toMemberId'],
            initialAmountPaise: amountRaw == null ? null : int.tryParse(amountRaw),
          );
        },
      ),
      GoRoute(
        path: '/flats/:flatId/statements',
        name: 'flatStatements',
        builder: (context, state) => MonthlyStatementsScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/statements/:billingMonth',
        name: 'flatStatementDetail',
        builder: (context, state) {
          final rawMonth = state.pathParameters['billingMonth']!;
          final parsed = BillingMonth.parse(rawMonth);
          final month = parsed.valueOrNull ??
              BillingMonth.fromDate(DateTime.now().toUtc());
          return MonthlyStatementDetailScreen(
            flatId: state.pathParameters['flatId']!,
            billingMonth: month,
          );
        },
      ),
      GoRoute(
        path: '/flats/:flatId/personal-ledger',
        name: 'personalLedger',
        builder: (context, state) => PersonalLedgerScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/personal-ledger/new',
        name: 'createPersonalTransaction',
        builder: (context, state) => CreatePersonalTransactionScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/notifications/settings',
        name: 'notificationSettings',
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/detection/settings',
        name: 'detectionSettings',
        builder: (context, state) =>
            const NotificationDetectionSettingsScreen(),
      ),
      GoRoute(
        path: '/detection/candidates',
        name: 'detectedCandidates',
        builder: (context, state) => const DetectedCandidatesScreen(),
      ),
      GoRoute(
        path: '/flats/:flatId/personal-ledger/repay',
        name: 'createPersonalRepayment',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return CreatePersonalRepaymentScreen(
            flatId: state.pathParameters['flatId']!,
            debtorMemberId: (extra?['debtorMemberId'] as String?) ?? '',
            creditorMemberId: (extra?['creditorMemberId'] as String?) ?? '',
            outstandingPaise: (extra?['outstandingPaise'] as int?) ?? 0,
          );
        },
      ),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FlatMaatesLogo(size: 88),
            const SizedBox(height: 16),
            Text(
              'FlatMaates',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
