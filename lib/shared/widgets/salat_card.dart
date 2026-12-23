import 'localized_text.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

/// Rounded, softly bordered card used across the app (the Flutter equivalent
/// of the reference site's glass panels).
class SalatCard extends StatelessWidget {
  const SalatCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.color,
    this.gradient,
    this.borderColor,
    this.borderRadius = AppRadius.xl,
    this.onTap,
    this.width,
    this.boxShadow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final double? width;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(borderRadius);
    final decoration = BoxDecoration(
      color: gradient == null ? (color ?? p.surface) : null,
      gradient: gradient,
      borderRadius: radius,
      border: Border.all(color: borderColor ?? p.border),
      // Light themes get a whisper of elevation instead of relying on a
      // border alone; dark themes stay flat as before.
      boxShadow:
          boxShadow ??
          (p.isDark || gradient != null
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ]),
    );

    final content = Padding(padding: padding, child: child);

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: decoration,
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: onTap == null
                ? content
                : InkWell(
                    onTap: onTap,
                    borderRadius: radius,
                    splashColor: p.primary.withValues(alpha: 0.08),
                    highlightColor: p.primary.withValues(alpha: 0.04),
                    child: content,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Rounded square icon badge used in card headers (e.g. the Worship tabs).
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    required this.background,
    this.size = 38,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }
}

/// Small rounded label used for statuses, badges and tags.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.icon,
    this.foreground,
    this.background,
    this.border,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.textStyle,
  });

  final String label;
  final IconData? icon;
  final Color? foreground;
  final Color? background;
  final Color? border;
  final EdgeInsetsGeometry padding;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = foreground ?? p.goldInk;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background ?? p.goldSoft,
        borderRadius: BorderRadius.circular(999),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  textStyle ??
                  TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: fg,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section title with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 0, 4, 10),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
