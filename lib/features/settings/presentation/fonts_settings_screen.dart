import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../application/settings_providers.dart';

/// Fonts settings: one uniform list of bundled fonts. Pick a single font for
/// the whole app, or keep the default Salat Signature pairing (Space Grotesk
/// + Plus Jakarta Sans). Every font is bundled offline; Arabic always uses
/// Amiri.
class FontsSettingsScreen extends ConsumerWidget {
  const FontsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final pair = ref.watch(fontPairProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final display = pair.display;
    final body = pair.body;
    final uniform = pair.isUniform && !pair.isSignature;

    return SalatSubPage(
      title: 'Fonts',
      subtitle: 'Bundled offline · Arabic always uses Amiri',
      child: ListView(
        key: const ValueKey('fonts-screen-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          // ---------------------------------------------------------- Preview
          SalatCard(
            key: const ValueKey('fonts-preview-card'),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'LIVE PREVIEW',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.textMuted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    StatusPill(
                      key: const ValueKey('fonts-preview-style-pill'),
                      label: pair.summary,
                      background: p.goldSoft,
                      foreground: p.goldInk,
                      textStyle: TextStyle(
                        fontFamily: pair.bodyFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: p.goldInk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Fajr 5:12 AM',
                  key: const ValueKey('fonts-preview-display'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: pair.displayFamily,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    letterSpacing: display.tracking,
                    color: p.textPrimary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Prayer times, Qibla & Hijri calendar — calculated on your '
                  'device and always available offline.',
                  key: const ValueKey('fonts-preview-body'),
                  style: TextStyle(
                    fontFamily: pair.bodyFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: p.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: p.divider),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (pair.isSignature) ...[
                      _FontChip(
                        key: const ValueKey('fonts-preview-chip-display'),
                        label: '${display.name} · Display',
                      ),
                      _FontChip(
                        key: const ValueKey('fonts-preview-chip-body'),
                        label: '${body.name} · Body',
                      ),
                    ] else if (uniform)
                      _FontChip(
                        key: const ValueKey('fonts-preview-chip-font'),
                        label: '${display.name} · Whole app',
                      )
                    else ...[
                      // A mixed pair saved by an older build, not yet unified.
                      _FontChip(
                        key: const ValueKey('fonts-preview-chip-display'),
                        label: '${display.name} · Display',
                      ),
                      _FontChip(
                        key: const ValueKey('fonts-preview-chip-body'),
                        label: '${body.name} · Body',
                      ),
                    ],
                    const _FontChip(label: 'Amiri · Arabic'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'مواقيت الصلاة · الفجر ٥:١٢',
                  textDirection: TextDirection.rtl,
                  style: AppTypography.arabic(
                    size: 19,
                    color: p.isDark ? p.gold : p.accent,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // -------------------------------------------------------- Fonts list
          SectionHeader(
            title: 'Fonts',
            subtitle: 'Pick one font for the whole app — or keep the default '
                'Salat Signature pairing',
            trailing: TextButton(
              key: const ValueKey('fonts-reset-button'),
              onPressed: pair.isSignature ? null : controller.applySignatureFont,
              child: const Text('Default'),
            ),
          ),
          _SignatureOptionCard(
            key: const ValueKey('font-option-signature'),
            selected: pair.isSignature,
            onTap: controller.applySignatureFont,
          ),
          for (final font in kUniformFonts)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: _FontOptionCard(
                key: ValueKey('font-option-${font.id}'),
                font: font,
                selected: uniform && pair.displayId == font.id,
                onTap: () => controller.setFont(font.id),
              ),
            ),
          const SizedBox(height: 14),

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
                    'Every font is bundled with the app under the SIL Open Font '
                    'License, so changing it never needs a download or an '
                    'internet connection. The chosen font is used everywhere — '
                    'titles, prayer times, body text and labels. Arabic text '
                    'always stays in Amiri.',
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

class _FontChip extends StatelessWidget {
  const _FontChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: context.fonts.bodyFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: p.textSecondary,
        ),
      ),
    );
  }
}

/// Shared card chrome for a font option row.
class _OptionShell extends StatelessWidget {
  const _OptionShell({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SalatCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      color: selected ? p.nextSurface : p.surface,
      borderColor: selected ? p.nextBorder : p.border,
      child: child,
    );
  }
}

Widget _selectionIcon(BuildContext context, bool selected) {
  final p = context.palette;
  return Icon(
    selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
    size: 21,
    color: selected ? p.accent : p.textMuted.withValues(alpha: 0.55),
  );
}

/// The default Salat Signature option: Space Grotesk display + Plus Jakarta
/// Sans body.
class _SignatureOptionCard extends StatelessWidget {
  const _SignatureOptionCard({
    super.key,
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return _OptionShell(
      selected: selected,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        kSalatSignatureName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    StatusPill(
                      label: 'Default',
                      background: p.goldSoft,
                      foreground: p.goldInk,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      textStyle: TextStyle(
                        fontFamily: context.fonts.bodyFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: p.goldInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _selectionIcon(context, selected),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Space Grotesk + Plus Jakarta Sans',
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.isDark ? p.gold : p.accent,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'The original Salat pairing — geometric display numerals with a '
            'clean humanist body text.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textSecondary,
              fontSize: 12.5,
              height: 1.42,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: p.divider),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  'Fajr 5:12',
                  key: const ValueKey('font-option-sample-signature-display'),
                  style: TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: p.textPrimary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Prayer times · 12:34',
                    key: const ValueKey('font-option-sample-signature-body'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: p.textSecondary,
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

/// One uniform font option: the whole app uses this single typeface.
class _FontOptionCard extends StatelessWidget {
  const _FontOptionCard({
    super.key,
    required this.font,
    required this.selected,
    required this.onTap,
  });

  final AppFont font;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final box = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  font.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  font.category.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.textMuted,
                    fontSize: 10.5,
                    letterSpacing: 0.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _selectionIcon(context, selected),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            font.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textSecondary,
              fontSize: 12.5,
              height: 1.42,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: p.divider),
            ),
            child: Text(
              'Fajr 5:12 AM · Prayer times 123',
              key: ValueKey('font-option-sample-${font.id}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: font.family,
                fontSize: 19,
                fontWeight: FontWeight.w600,
                height: 1.2,
                letterSpacing: font.tracking,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
    return SalatCard(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      color: selected ? p.nextSurface : p.surface,
      borderColor: selected ? p.nextBorder : p.border,
      child: Material(
        color: Colors.transparent,
        child: box,
      ),
    );
  }
}
