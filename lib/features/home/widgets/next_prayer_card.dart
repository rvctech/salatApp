import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/prayer_status.dart';
import '../../../widgets/icons/prayer_icons.dart';

class NextPrayerCard extends StatelessWidget {
  final StatusItem next;
  final String formattedTime;
  final ({int h, int m, int s}) remaining;
  final double progress;

  const NextPrayerCard({
    super.key,
    required this.next,
    required this.formattedTime,
    required this.remaining,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final iconBuilder = prayerIconMap[next.key] ?? prayerIconMap['Dhuhr']!;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.gold25),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Stack(
            children: [
              Positioned(
                right: -96,
                top: -96,
                child: Container(
                  width: 288,
                  height: 288,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0x47E9C97F),
                        Colors.transparent,
                      ],
                      stops: [0, 0.65],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.gold25,
                                Color(0x0DE9C97F),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.gold25),
                          ),
                          child: Center(
                              child: iconBuilder(size: 36)),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              AppStrings.upNext,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 3,
                                color: AppColors.gold80,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              next.name,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.cream,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  next.arabic,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.cream75,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  '\u2022',
                                  style:
                                      TextStyle(color: AppColors.cream30),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'at $formattedTime',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.cream60,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Unit(value: remaining.h, label: 'Hours'),
                        const _Colon(),
                        _Unit(value: remaining.m, label: 'Min'),
                        const _Colon(),
                        _Unit(value: remaining.s, label: 'Sec'),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Time until ${next.name}',
                              style: const TextStyle(
                                fontSize: 11,
                                letterSpacing: 1.2,
                                color: AppColors.cream40,
                              ),
                            ),
                            Text(
                              '${(progress * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.cream40,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            height: 8,
                            color: AppColors.white8,
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: max(0.02, min(1.0, progress)),
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [AppColors.gold70, AppColors.gold],
                                  ),
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(99)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Unit extends StatelessWidget {
  final int value;
  final String label;

  const _Unit({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final v = value.toString().padLeft(2, '0');
    return Column(
      children: [
        Text(
          v,
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: AppColors.cream,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: AppColors.cream40,
          ),
        ),
      ],
    );
  }
}

class _Colon extends StatelessWidget {
  const _Colon();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.gold70,
        ),
      ),
    );
  }
}
