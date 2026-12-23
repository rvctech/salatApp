import 'localized_text.dart';

import '../../app/theme/app_colors.dart';

/// Full-screen background with a subtle gradient and soft gold/teal glows.
class SalatBackground extends StatelessWidget {
  const SalatBackground({
    super.key,
    required this.child,
    this.safeArea = true,
    this.showGlow = true,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget child;
  final bool safeArea;
  final bool showGlow;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Cap content width on wide screens so lists/cards stay readable on
    // tablets and landscape instead of stretching edge to edge. The
    // background gradient and glows still fill the whole surface.
    final capped = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 680) return child;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: child,
          ),
        );
      },
    );
    final content = safeArea ? SafeArea(child: capped) : capped;
    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.background, p.background, p.backgroundAlt],
            stops: const [0, 0.45, 1],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (showGlow) ...[
              Positioned(
                top: -140,
                right: -110,
                child: IgnorePointer(
                  child: Container(
                    width: 340,
                    height: 340,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          p.gold.withValues(alpha: p.isDark ? 0.13 : 0.16),
                          p.gold.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -180,
                left: -140,
                child: IgnorePointer(
                  child: Container(
                    width: 380,
                    height: 380,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
                          p.accent.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
            content,
          ],
        ),
      ),
    );
  }
}
