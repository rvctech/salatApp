import 'dart:async';

import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/salat_background.dart';
import '../../../shared/widgets/salat_mark.dart';
import '../../settings/application/settings_providers.dart';

/// Branded splash that routes first-time users to onboarding and returning
/// users to Home. The delay is deliberately short — everything is already
/// loaded before the first frame.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 850), _continue);
  }

  void _continue() {
    if (!mounted) return;
    final settings = ref.read(settingsControllerProvider);
    context.go(settings.onboardingComplete ? '/home' : '/onboarding');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return SalatBackground(
      showGlow: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.94 + 0.06 * value,
            child: child,
          ),
        ),
        child: Column(
          key: const ValueKey('splash-screen'),
          children: [
            const Spacer(flex: 3),
            const SalatMark(size: 108),
            const SizedBox(height: 24),
            Text(
              kAppName,
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 46,
                color: p.textPrimary,
                letterSpacing: -1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'مواقيت الصلاة',
              textDirection: TextDirection.rtl,
              style: AppTypography.arabic(
                size: 30,
                color: p.gold,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              kAppTagline,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.textSecondary,
                letterSpacing: 0.1,
              ),
            ),
            const Spacer(flex: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline_rounded, size: 15, color: p.textMuted),
                const SizedBox(width: 6),
                Text(
                  'Works offline · No account needed',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.textMuted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
          ],
        ),
      ),
    );
  }
}
