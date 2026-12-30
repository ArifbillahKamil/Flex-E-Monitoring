import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/notification/application/notification_controller.dart';
import 'design_system.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final alerts = ref.watch(notificationControllerProvider);
    final operator = user?.role == UserRole.operator;
    final destinations = [
      operator ? '/fleet' : '/home',
      '/map',
      '/history',
      '/settings',
    ];
    final index = destinations.indexOf(path);
    final showBack =
        path.startsWith('/unit/') ||
        path.startsWith('/trip/') ||
        path.startsWith('/sensor-history/') ||
        path == '/sensor-test' ||
        path == '/notifications' ||
        path == '/management';
    ref.listen(notificationControllerProvider, (previous, next) {
      if (next.isNotEmpty && next.first != previous?.firstOrNull) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${next.first.name} • Energi kritis (simulasi)'),
            action: SnackBarAction(
              label: 'Lihat',
              onPressed: () => context.push('/unit/${next.first.deviceId}'),
            ),
          ),
        );
      }
    });
    return Scaffold(
      body: SoftBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
                child: Row(
                  children: [
                    if (showBack)
                      IconButton(
                        tooltip: 'Kembali',
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(destinations.first);
                          }
                        },
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      const BrandMark(),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .75),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        operator ? 'OPERATOR' : 'TEKNISI',
                        style: const TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.3,
                          color: AppColors.blue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Notifikasi',
                      onPressed: () => context.push('/notifications'),
                      icon: Badge(
                        isLabelVisible: alerts.isNotEmpty,
                        label: Text('${alerts.length}'),
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: [
                    const Icon(
                      Icons.science_outlined,
                      size: 12,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        path == '/sensor-test' ||
                                path.startsWith('/sensor-history/')
                            ? 'DATA SENSOR ELEKTRO'
                            : 'MODE PROTOTIPE • DATA SIMULASI',
                        style: const TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: NavigationBar(
              height: 68,
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFE5E9FF),
              selectedIndex: index < 0 ? 0 : index,
              onDestinationSelected: (selected) =>
                  context.go(destinations[selected]),
              destinations: [
                NavigationDestination(
                  icon: Icon(
                    operator ? Icons.grid_view_outlined : Icons.home_outlined,
                  ),
                  selectedIcon: Icon(
                    operator ? Icons.grid_view_rounded : Icons.home_rounded,
                  ),
                  label: operator ? 'Armada' : 'Beranda',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.map_outlined),
                  selectedIcon: Icon(Icons.map_rounded),
                  label: 'Peta',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.history_rounded),
                  label: 'Riwayat',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Akun',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
