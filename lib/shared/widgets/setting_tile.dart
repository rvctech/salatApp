import 'localized_text.dart';

import '../../app/theme/app_colors.dart';

/// Row used for settings entries inside grouped cards.
class SettingTile extends StatelessWidget {
  const SettingTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.iconBackground,
    this.titleColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? iconBackground;
  final Color? titleColor;
  final EdgeInsetsGeometry padding;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final fg = iconColor ?? p.accent;
    final row = Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBackground ?? fg.withValues(alpha: p.isDark ? 0.16 : 0.11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 21, color: fg),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: titleColor ?? p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ] else if (onTap != null && showChevron) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 22),
          ],
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      splashColor: p.primary.withValues(alpha: 0.07),
      highlightColor: p.primary.withValues(alpha: 0.04),
      child: row,
    );
  }
}

/// Thin divider intended for use between [SettingTile] rows.
class SettingDivider extends StatelessWidget {
  const SettingDivider({super.key, this.indent = 69});

  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Divider(height: 1, thickness: 1, color: context.palette.divider),
    );
  }
}
