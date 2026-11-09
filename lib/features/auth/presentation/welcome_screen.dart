import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SoftBackground(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandMark(large: true),
                  const SizedBox(height: 8),
                  const Text(
                    'MONITORING ARMADA LISTRIK',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 36),
                  Container(
                    height: 240,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(36),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFC7D3FC),
                          Color(0xFFE8E1FF),
                          Color(0xFFBAEDE0),
                        ],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          right: 24,
                          top: 22,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .85),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Text(
                              'ENERGI TERPANTAU',
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1,
                                color: AppColors.blue,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.electric_moped_rounded,
                          size: 158,
                          color: AppColors.ink,
                        ),
                        Positioned(
                          left: 20,
                          bottom: 20,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.battery_charging_full_rounded,
                                  color: AppColors.mint,
                                  size: 20,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Siap melaju',
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    'Setiap perjalanan,\nlebih terpantau.',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Pantau energi, posisi, dan jangkauan armada dalam satu genggaman. Mendukung teknisi di setiap perjalanan.',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.muted,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 28),
                  GradientButton(
                    label: 'Mulai sekarang',
                    onPressed: () => context.go('/login'),
                  ),
                  const SizedBox(height: 20),
                  const InfoBanner(
                    message:
                        'Prototipe interaktif • Data simulasi lokal\nKhusus teknisi dan operator internal.',
                    icon: Icons.science_outlined,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
