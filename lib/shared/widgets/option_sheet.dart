import '../../core/l10n/app_language.dart';
import 'localized_text.dart';

import '../../app/theme/app_colors.dart';

/// One selectable row in [showOptionSheet].
class OptionSheetItem<T> {
  const OptionSheetItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.badge,
    this.keyName,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  /// Optional small pill shown next to the label (e.g. "Default").
  final String? badge;
  final String? keyName;
}

/// Modal bottom sheet presenting a single-choice list. Returns the chosen
/// value, or null if dismissed.
Future<T?> showOptionSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<OptionSheetItem<T>> options,
  required T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final p = sheetContext.palette;
      final theme = Theme.of(sheetContext);
      final media = MediaQuery.of(sheetContext);
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.82),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            2,
            18,
            16 + media.viewInsets.bottom + media.padding.bottom * 0.4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Close'),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, right: 8),
                  child: Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final option in options)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _OptionTile<T>(
                            option: option,
                            selected: option.value == selected,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _OptionTile<T> extends StatelessWidget {
  const _OptionTile({required this.option, required this.selected});

  final OptionSheetItem<T> option;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final option = this.option;
    return Material(
      color: selected ? p.nextSurface : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? p.nextBorder : p.border,
          width: selected ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: option.keyName == null
            ? null
            : ValueKey('option-${option.keyName}'),
        onTap: () => Navigator.of(context).pop(option.value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (option.icon != null) ...[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(option.icon, size: 20, color: p.accent),
                ),
                const SizedBox(width: 11),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            option.label,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        if (option.badge != null) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.goldSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              option.badge!,
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: p.goldInk,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (option.subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        option.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textSecondary,
                          fontSize: 12.5,
                          height: 1.42,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 21,
                color: selected ? p.accent : p.textMuted.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
