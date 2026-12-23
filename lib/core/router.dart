import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/autologin_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/shell/more_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/customers/customers_list_screen.dart';
import '../features/customers/customer_detail_screen.dart';
import '../features/vehicles/cars_list_screen.dart';
import '../features/vehicles/car_detail_screen.dart';
import '../features/new_job/new_job_screen.dart';
import '../features/estimates/estimates_list_screen.dart';
import '../features/estimates/estimate_detail_screen.dart';
import '../features/estimates/estimate_form_screen.dart';
import '../features/invoices/invoices_list_screen.dart';
import '../features/invoices/invoice_detail_screen.dart';
import '../features/invoices/invoice_form_screen.dart';
import '../features/parts/parts_screen.dart';
import '../features/vendors/vendors_screen.dart';
import '../features/staff/staff_screen.dart';
import '../features/job_types/job_types_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/assistant/assistant_screen.dart';
import '../features/about/about_screen.dart';
import '../features/splash/splash_screen.dart';
import 'providers/auth_provider.dart';

/// Keeps the branded splash on screen for a minimum stretch even when the
/// auth check resolves instantly (e.g. no stored token), so the native
/// splash → Flutter UI handoff never feels like an abrupt flash.
final _splashMinDurationProvider = FutureProvider<void>((ref) => Future.delayed(const Duration(milliseconds: 600)));

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authControllerProvider, (prev, next) {
      if (prev?.value?.id != next.value?.id || (prev?.isLoading ?? true) != next.isLoading) {
        notifyListeners();
      }
    });
    ref.listen(_splashMinDurationProvider, (prev, next) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final splashElapsed = ref.read(_splashMinDurationProvider).hasValue;
      final splashing = state.matchedLocation == '/splash';
      final loggingIn = state.matchedLocation == '/login';
      final autologging = state.matchedLocation.startsWith('/autologin/');

      final ready = !auth.isLoading && splashElapsed;
      if (!ready) return splashing ? null : '/splash';

      final loggedIn = auth.value != null;
      if (splashing) return loggedIn ? '/dashboard' : '/login';
      if (!loggedIn && !loggingIn && !autologging) return '/login';
      if (loggedIn && loggingIn) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/autologin/:email',
        builder: (context, state) => AutologinScreen(
          email: state.pathParameters['email']!,
          passwordHash: state.uri.queryParameters['PasswordHash'] ?? '',
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/dashboard', builder: (c, s) => const DashboardScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/new-job', builder: (c, s) => const NewJobScreen())]),
          // Index 2 — the centered, featured slot in the bottom nav when the
          // company has the AI assistant enabled (see AppShell).
          StatefulShellBranch(routes: [GoRoute(path: '/assistant', builder: (c, s) => const AssistantScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/vehicles',
              builder: (c, s) => const CarsListScreen(),
              routes: [GoRoute(path: ':id', builder: (c, s) => CarDetailScreen(carId: s.pathParameters['id']!))],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/customers',
              builder: (c, s) => const CustomersListScreen(),
              routes: [GoRoute(path: ':id', builder: (c, s) => CustomerDetailScreen(customerId: s.pathParameters['id']!))],
            ),
          ]),
          StatefulShellBranch(routes: [GoRoute(path: '/more', builder: (c, s) => const MoreScreen())]),
        ],
      ),
      GoRoute(
        path: '/estimates',
        builder: (c, s) => const EstimatesListScreen(),
        routes: [
          GoRoute(path: 'new', builder: (c, s) => EstimateFormScreen(customerId: s.uri.queryParameters['customerId'], carId: s.uri.queryParameters['carId'])),
          GoRoute(path: ':id', builder: (c, s) => EstimateDetailScreen(estimateId: s.pathParameters['id']!)),
          GoRoute(path: ':id/edit', builder: (c, s) => EstimateFormScreen(estimateId: s.pathParameters['id'])),
        ],
      ),
      GoRoute(
        path: '/invoices',
        builder: (c, s) => const InvoicesListScreen(),
        routes: [
          GoRoute(path: 'new', builder: (c, s) => InvoiceFormScreen(customerId: s.uri.queryParameters['customerId'], carId: s.uri.queryParameters['carId'])),
          GoRoute(path: ':id', builder: (c, s) => InvoiceDetailScreen(invoiceId: s.pathParameters['id']!)),
          GoRoute(path: ':id/edit', builder: (c, s) => InvoiceFormScreen(invoiceId: s.pathParameters['id'])),
        ],
      ),
      GoRoute(path: '/parts', builder: (c, s) => const PartsScreen()),
      GoRoute(path: '/vendors', builder: (c, s) => const VendorsScreen()),
      GoRoute(path: '/staff', builder: (c, s) => const StaffScreen()),
      GoRoute(path: '/job-types', builder: (c, s) => const JobTypesScreen()),
      GoRoute(path: '/reports', builder: (c, s) => const ReportsScreen()),
      GoRoute(path: '/settings', builder: (c, s) => const SettingsScreen()),
      GoRoute(path: '/about', builder: (c, s) => const AboutScreen()),
    ],
  );
});
