import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/fleet/presentation/fleet_dashboard_screen.dart';
import '../../features/fleet/presentation/unit_detail_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/history/presentation/sensor_history_screen.dart';
import '../../features/history/presentation/trip_detail_screen.dart';
import '../../features/management/presentation/settings_screen.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/notification/presentation/notifications_screen.dart';
import '../../features/session/presentation/technician_screen.dart';
import '../../features/telemetry/presentation/solar_sensor_screen.dart';
import '../../shared/widgets/app_shell.dart';
import 'role_guard.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) => RoleGuard.redirect(
      ref.read(authControllerProvider).user,
      state.uri.path,
    ),
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const TechnicianScreen(),
          ),
          GoRoute(
            path: '/fleet',
            builder: (context, state) => const FleetDashboardScreen(),
          ),
          GoRoute(
            path: '/sensor-test',
            builder: (context, state) => const SolarSensorScreen(),
          ),
          GoRoute(
            path: '/map',
            builder: (context, state) =>
                MapScreen(deviceId: state.uri.queryParameters['unit']),
          ),
          GoRoute(
            path: '/history',
            builder: (context, state) => const HistoryScreen(),
          ),
          GoRoute(
            path: '/sensor-history/bench',
            builder: (context, state) =>
                const SensorHistoryScreen(benchTest: true),
          ),
          GoRoute(
            path: '/sensor-history/live',
            builder: (context, state) =>
                const SensorHistoryScreen(benchTest: false),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/management',
            builder: (context, state) => const SettingsScreen(management: true),
          ),
          GoRoute(
            path: '/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
          GoRoute(
            path: '/unit/:deviceId',
            builder: (context, state) =>
                UnitDetailScreen(deviceId: state.pathParameters['deviceId']!),
          ),
          GoRoute(
            path: '/trip/:tripId',
            builder: (context, state) =>
                TripDetailScreen(tripId: state.pathParameters['tripId']!),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/'),
          child: const Text('Kembali ke beranda'),
        ),
      ),
    ),
  );
  ref.listen(authControllerProvider, (previous, next) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});
