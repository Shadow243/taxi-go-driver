import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/otp_screen.dart';
import '../../features/auth/setup_vehicle_screen.dart';
import '../../features/home/main_shell.dart';
import '../../features/rides/ride_request_screen.dart';
import '../../features/rides/ride_active_screen.dart';
import '../../features/settings/settings_screen.dart'
    show SettingsScreen, ProfileScreen;
import '../../features/splash/splash_screen.dart';

// Bridge auth state to GoRouter
class _RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  _RouterNotifier(this._ref) {
    _ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final auth = _ref.read(authProvider);
    final loc  = state.matchedLocation;

    // While auth is not yet resolved stay on splash
    if (!auth.isInitialized) {
      return loc == '/splash' ? null : '/splash';
    }

    final publicRoutes = ['/login', '/otp', '/splash'];

    if (!auth.isAuthenticated && !publicRoutes.contains(loc)) return '/login';
    if (auth.isAuthenticated  && publicRoutes.contains(loc))  return '/home';
    return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (ctx, state) => _fade(state, const DriverSplashScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (ctx, state) => _fade(state, const LoginScreen()),
      ),
      GoRoute(
        path: '/otp',
        pageBuilder: (ctx, state) => _slide(state, const OtpScreen()),
      ),
      GoRoute(
        path: '/setup-vehicle',
        pageBuilder: (ctx, state) =>
            _slide(state, const SetupVehicleScreen()),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (ctx, state) =>
            _fade(state, const MainShell()),
      ),
      GoRoute(
        path: '/ride-request',
        pageBuilder: (ctx, state) =>
            _slideUp(state, const RideRequestScreen()),
      ),
      GoRoute(
        path: '/ride-active',
        pageBuilder: (ctx, state) =>
            _fade(state, const RideActiveScreen()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (ctx, state) =>
            _slide(state, const SettingsScreen()),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (ctx, state) =>
            _slide(state, const ProfileScreen()),
      ),
    ],
  );
});

// ─── Transition helpers ───────────────────────────────────────────────────────

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey, child: child,
      transitionDuration: const Duration(milliseconds: 280),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    );

CustomTransitionPage<void> _slide(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey, child: child,
      transitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(
                begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );

CustomTransitionPage<void> _slideUp(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey, child: child,
      transitionDuration: const Duration(milliseconds: 350),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(
                begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
