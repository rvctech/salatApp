import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../application/settings_providers.dart';
import '../domain/app_settings.dart';

/// Colour themes from the Salat reference site (Teal Night, Light, Midnight
/// Blue, Desert Sand, Royal Purple, Emerald Dawn, Ocean Blue, Rose Gold,
/// Frost) plus System. Selecting a theme re-themes the whole app immediately.
class ThemesScreen extends ConsumerWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final selected = ref.watch(themePreferenceProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final colourThemes = [
      for (final option in AppThemePreference.values)
        if (!option.isSystem) option,
    ];
    final systemIsDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final effective = selected.resolve(systemIsDark: systemIsDark);

    return SalatSubPage(
      title: 'Themes',
      subtitle: 'Nine colour themes · applied instantly across the app',
      child: ListView(
        key: const ValueKey('themes-screen-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          // ------------------------------------------------------ Live preview
          _LivePreview(
            themeName: effective.label,
            theme: SalatPalettes.resolve(
              effective.name,
              fallbackDark: systemIsDark,
            ),
          ),
          const SizedBox(height: 20),

          // ----------------------------------------------------------- System
          SectionHeader(
            title: 'Automatic',
            subtitle: 'Let Salat match your device appearance',
          ),
          _SystemCard(
            selected: selected.isSystem,
            onTap: () =>
                controller.setThemePreference(AppThemePreference.system),
          ),
          const SizedBox(height: 20),

          // ---------------------------------------------------- Colour themes
          SectionHeader(
            title: 'Colour themes',
            subtitle: 'Tap a swatch to apply it across the whole app',
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final cardWidth = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final option in colourThemes)
                    SizedBox(
                      width: cardWidth,
                      child: _ThemeCard(
                        option: option,
                        palette: SalatPalettes.resolve(
                          option.name,
                          fallbackDark: systemIsDark,
                        ),
                        selected: selected == option,
                        onTap: () => controller.setThemePreference(option),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          SalatCard(
            padding: const EdgeInsets.all(14),
            borderRadius: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.tune_rounded, size: 17, color: p.textMuted),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Themes recolour the whole app — backgrounds, cards, '
                    'buttons, highlights and the next-prayer card. Your font '
                    'choice, calculation settings, saved locations and '
                    'reminders are kept. System follows your device: Teal '
                    'Night in dark mode and Light in light mode.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LivePreview extends StatelessWidget {
  const _LivePreview({required this.themeName, required this.theme});

  final String themeName;
  final SalatPalette theme;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fonts = context.fonts;
    return Container(
      key: const ValueKey('themes-preview-card'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.heroStart, p.heroEnd],
        ),
        border: Border.all(color: p.gold.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.30 : 0.16),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'LIVE PREVIEW',
                  style: TextStyle(
                    fontFamily: fonts.bodyFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: p.heroMuted,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.heroAccent.withValues(alpha: 0.4)),
                ),
                child: Text(
                  themeName,
                  key: const ValueKey('themes-preview-name'),
                  style: TextStyle(
                    fontFamily: fonts.bodyFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.heroAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Fajr 5:12 AM',
            style: TextStyle(
              fontFamily: fonts.displayFamily,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.08,
              color: p.heroText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Prayer times, Qibla & Hijri calendar — offline on your device.',
            style: TextStyle(
              fontFamily: fonts.bodyFamily,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: p.heroMuted,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _SwatchDot(color: p.gold, size: 12),
              const SizedBox(width: 6),
              _SwatchDot(color: p.accent, size: 12),
              const SizedBox(width: 6),
              _SwatchDot(color: p.primary, size: 12),
              const Spacer(),
              Icon(Icons.nights_stay_rounded, size: 14, color: p.heroMuted),
              const SizedBox(width: 5),
              Text(
                p.isDark ? 'Dark theme' : 'Light theme',
                key: const ValueKey('themes-preview-brightness'),
                style: TextStyle(
                  fontFamily: fonts.bodyFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: p.heroMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  const _SwatchDot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black.withValues(alpha: 0.18)),
      ),
    );
  }
}

class _SystemCard extends StatelessWidget {
  const _SystemCard({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final option = AppThemePreference.system;
    return Material(
      color: selected ? p.nextSurface : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? p.nextBorder : p.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('theme-option-system'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: p.border),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF8F6F0),
                      Color(0xFFE8E4DA),
                      Color(0xFF04211F),
                      Color(0xFF04161C),
                    ],
                    stops: [0, 0.38, 0.62, 1],
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: p.surface.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                      border: Border.all(color: p.border),
                    ),
                    child: Icon(
                      Icons.brightness_auto_rounded,
                      size: 17,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'System',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      option.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: p.textMuted,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 21,
                color: selected ? p.accent : p.textMuted.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.option,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreference option;
  final SalatPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final fonts = context.fonts;
    return Material(
      color: selected ? p.nextSurface : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? p.nextBorder : p.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('theme-option-${option.name}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Miniature of the theme in its own colours.
              Container(
                height: 88,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [palette.background, palette.backgroundAlt],
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned(
                      right: -22,
                      top: -26,
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              palette.accent.withValues(alpha: 0.38),
                              palette.accent.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Fajr 5:12',
                            key: ValueKey('theme-swatch-title-${option.name}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: fonts.displayFamily,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            'Prayer times',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: fonts.bodyFamily,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: palette.textSecondary,
                            ),
                          ),
                          Row(
                            children: [
                              _SwatchDot(color: palette.gold, size: 9),
                              const SizedBox(width: 4),
                              _SwatchDot(color: palette.accent, size: 9),
                              const SizedBox(width: 4),
                              _SwatchDot(color: palette.primary, size: 9),
                              const Spacer(),
                              Container(
                                width: 26,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: palette.primary,
                                  borderRadius: BorderRadius.circular(999),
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
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 19,
                    color: selected
                        ? p.accent
                        : p.textMuted.withValues(alpha: 0.55),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                option.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: p.textMuted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
