import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../core/l10n/app_language.dart';
import '../../../shared/widgets/localized_text.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../application/settings_providers.dart';

/// Interface language: English or Arabic (right-to-left). Both catalogues are
/// bundled with the app, so switching is instant and works fully offline.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final selected = ref.watch(
      settingsControllerProvider.select((s) => s.language),
    );
    final controller = ref.read(settingsControllerProvider.notifier);

    return SalatSubPage(
      title: 'Language',
      subtitle: 'English and Arabic · both work fully offline',
      child: ListView(
        key: const ValueKey('language-screen-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          // ------------------------------------------------------ Live preview
          Container(
            key: const ValueKey('language-preview-card'),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [p.heroStart, p.heroEnd],
              ),
              border: Border.all(color: p.gold.withValues(alpha: 0.32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'LIVE PREVIEW',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.heroText.withValues(alpha: 0.72),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    StatusPill(
                      key: const ValueKey('language-preview-pill'),
                      label: selected.nativeName,
                      background: p.goldSoft,
                      foreground: p.goldInk,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  selected.isArabic
                      ? 'مواقيت الصلاة والقبلة والتقويم الهجري'
                      : 'Prayer times, Qibla & Hijri calendar',
                  key: const ValueKey('language-preview-sample'),
                  textDirection: selected.isArabic
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: selected.isArabic
                        ? kArabicFontFamily
                        : context.fonts.displayFamily,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color: p.heroText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  selected.isArabic
                      ? 'يعمل كامل التطبيق دون اتصال بالإنترنت.'
                      : 'The whole app works without an internet connection.',
                  textDirection: selected.isArabic
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: selected.isArabic
                        ? kArabicFontFamily
                        : context.fonts.bodyFamily,
                    fontSize: 13,
                    height: 1.45,
                    color: p.heroText.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // -------------------------------------------------------- Languages
          const SectionHeader(
            title: 'Interface language',
            subtitle: 'Tap a language to switch the whole app instantly',
          ),
          for (final language in AppLanguage.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _LanguageCard(
                key: ValueKey('language-option-${language.code}'),
                language: language,
                selected: selected == language,
                onTap: () => controller.setLanguage(language),
              ),
            ),
          const SizedBox(height: 10),

          SalatCard(
            padding: const EdgeInsets.all(14),
            borderRadius: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, size: 17, color: p.textMuted),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Both languages are bundled with the app under the SIL Open '
                    'Font License, so switching never needs an internet '
                    'connection. Arabic switches the layout to right-to-left '
                    'and sets Arabic text in Amiri; prayer times, the Qibla, '
                    'the calendar, reminders and the Worship tab work the same '
                    'in either language.',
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

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    super.key,
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final isAr = language.isArabic;
    return SalatCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
      color: selected ? p.nextSurface : p.surface,
      borderColor: selected ? p.nextBorder : p.border,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              isAr ? 'ع' : 'A',
              style: TextStyle(
                fontFamily: isAr ? kArabicFontFamily : context.fonts.displayFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: p.accent,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  language.nativeName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAr
                      ? 'Arabic · Right to left'
                      : 'English · Left to right',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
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
            size: 22,
            color: selected
                ? p.accent
                : p.textMuted.withValues(alpha: 0.55),
          ),
        ],
      ),
    );
  }
}
