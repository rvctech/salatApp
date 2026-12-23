import '../../../../core/l10n/app_language.dart';
import '../../../../shared/widgets/localized_text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/salat_card.dart';
import '../../application/worship_providers.dart';
import '../../domain/dhikr.dart';

/// Dhikr Counter: six phrases, persistent per-phrase count and target, a
/// large tap button, today's total and a gentle chime when a target is reached.
class DhikrTab extends ConsumerStatefulWidget {
  const DhikrTab({super.key});

  @override
  ConsumerState<DhikrTab> createState() => _DhikrTabState();
}

class _DhikrTabState extends ConsumerState<DhikrTab> {
  final TextEditingController _customTarget = TextEditingController();
  String? _targetError;

  @override
  void dispose() {
    _customTarget.dispose();
    super.dispose();
  }

  void _applyCustomTarget() {
    final raw = _customTarget.text.trim().replaceAll(',', '');
    final value = int.tryParse(raw);
    if (value == null || value < kDhikrMinTarget || value > kDhikrMaxTarget) {
      setState(() => _targetError = 'Enter a number from 1 to 100,000');
      return;
    }
    ref.read(dhikrProvider.notifier).setTarget(value);
    setState(() => _targetError = null);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final state = ref.watch(dhikrProvider);
    final controller = ref.read(dhikrProvider.notifier);
    final complete = state.isComplete;

    return ListView(
      key: const ValueKey('dhikr-tab-scroll'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        SalatCard(
          key: const ValueKey('dhikr-card'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: Icons.repeat_rounded,
                    color: p.gold,
                    background: p.gold.withValues(
                      alpha: p.isDark ? 0.15 : 0.18,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'Dhikr Counter',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  StatusPill(
                    key: const ValueKey('dhikr-today-total'),
                    label: '${formatNumber(state.todayTotal)} today',
                    background: p.surfaceAlt,
                    foreground: p.textSecondary,
                    textStyle: TextStyle(
                      fontFamily: context.fonts.bodyFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final item in kDhikrItems)
                    _PillChip(
                      key: ValueKey('dhikr-chip-${item.id}'),
                      label: item.transliteration,
                      selected: item.id == state.selected.id,
                      onTap: () {
                        controller.select(item);
                        setState(() {
                          _targetError = null;
                          _customTarget.clear();
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                state.selected.arabic,
                key: const ValueKey('dhikr-arabic'),
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: AppTypography.arabic(
                  size: 32,
                  color: p.textPrimary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${state.selected.transliteration} · target '
                '${formatNumber(state.target)}',
                key: const ValueKey('dhikr-subtitle'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: p.textSecondary,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 14),
              // ------------------------------------------------- target panel
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceAlt.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TARGET',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: p.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final target in kDhikrTargetOptions)
                          _PillChip(
                            key: ValueKey('dhikr-target-$target'),
                            label: formatNumber(target),
                            selected: state.target == target,
                            onTap: () {
                              controller.setTarget(target);
                              setState(() {
                                _targetError = null;
                                _customTarget.clear();
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('dhikr-custom-target'),
                            controller: _customTarget,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            onSubmitted: (_) => _applyCustomTarget(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 14,
                              color: p.textPrimary,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: tr('Custom, e.g. 7000'),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _PillAction(
                          key: const ValueKey('dhikr-set-target'),
                          label: 'Set',
                          filled: true,
                          onTap: _applyCustomTarget,
                        ),
                      ],
                    ),
                    if (_targetError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _targetError!,
                        key: const ValueKey('dhikr-target-error'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.danger,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'Count is saved per dhikr — close the app and continue '
                      'later.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // -------------------------------------------------- count button
              Center(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('dhikr-tap-${state.count}'),
                  tween: Tween<double>(
                    begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0.965,
                    end: 1,
                  ),
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Semantics(
                    button: true,
                    label: complete
                        ? 'Count, currently ${state.count}, target reached'
                        : 'Count, currently ${state.count} of ${state.target}',
                    child: Material(
                      color: complete
                          ? p.success.withValues(alpha: p.isDark ? 0.16 : 0.14)
                          : p.primary.withValues(alpha: p.isDark ? 0.16 : 0.14),
                      shape: CircleBorder(
                        side: BorderSide(
                          color: complete ? p.success : p.primary,
                          width: 2.6,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('dhikr-count-button'),
                        customBorder: const CircleBorder(),
                        onTap: controller.increment,
                        child: SizedBox(
                          width: 188,
                          height: 188,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                formatNumber(state.count),
                                key: const ValueKey('dhikr-count'),
                                style: TextStyle(
                                  fontFamily: context.fonts.displayFamily,
                                  fontSize: 56,
                                  fontWeight: FontWeight.w700,
                                  height: 1.05,
                                  color: complete
                                      ? p.success
                                      : (p.isDark ? p.gold : p.accent),
                                  fontFeatures: AppTypography.tabularFigures,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                ),
                                child: Text(
                                  complete
                                      ? 'target ${formatNumber(state.target)}'
                                            '${state.extra > 0 ? ' · +${formatNumber(state.extra)} extra' : ''}'
                                      : 'of ${formatNumber(state.target)} · tap',
                                  key: const ValueKey('dhikr-count-caption'),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: complete
                                        ? p.success
                                        : p.textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: state.progress,
                    end: state.progress,
                  ),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  builder: (context, value, _) => LinearProgressIndicator(
                    key: const ValueKey('dhikr-progress'),
                    value: value.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: p.surfaceAlt,
                    color: complete ? p.success : p.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PillAction(
                    key: const ValueKey('dhikr-decrement'),
                    label: '−1',
                    enabled: state.count > 0,
                    onTap: controller.decrement,
                  ),
                  const SizedBox(width: 8),
                  _PillAction(
                    key: const ValueKey('dhikr-reset'),
                    label: 'Reset',
                    onTap: controller.reset,
                  ),
                ],
              ),
              if (complete) ...[
                const SizedBox(height: 12),
                Text(
                  state.extra > 0
                      ? 'Target reached — may it be accepted. '
                            '+${formatNumber(state.extra)} beyond target.'
                      : 'Target reached — may it be accepted.',
                  key: const ValueKey('dhikr-complete-message'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: p.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PillChip extends StatelessWidget {
  const _PillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? p.primary.withValues(alpha: p.isDark ? 0.2 : 0.16)
          : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? p.primary : p.border,
          width: selected ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected
                  ? (p.isDark ? p.gold : p.accent)
                  : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PillAction extends StatelessWidget {
  const _PillAction({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: filled
          ? (enabled ? p.primary : p.surfaceAlt)
          : (enabled ? p.surfaceAlt : p.surfaceAlt.withValues(alpha: 0.4)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: filled && enabled ? p.primary : p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: filled
                  ? (enabled ? p.onPrimary : p.textMuted)
                  : (enabled ? p.textPrimary : p.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}
