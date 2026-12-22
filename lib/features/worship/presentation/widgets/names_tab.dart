import '../../../../core/l10n/app_language.dart';
import '../../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/salat_card.dart';
import '../../../prayer_times/application/prayer_providers.dart';
import '../../domain/divine_name.dart';

/// 99 Names of Allah: a "Name of the day" card, search by name, meaning,
/// number or Arabic text, and the full list in order.
class NamesTab extends ConsumerStatefulWidget {
  const NamesTab({super.key});

  @override
  ConsumerState<NamesTab> createState() => _NamesTabState();
}

class _NamesTabState extends ConsumerState<NamesTab> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _showAll = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final today = ref.watch(todayInLocationProvider);
    final nameOfDay = divineNameForDate(today);
    final trimmed = _query.trim();
    final searching = trimmed.isNotEmpty;
    final filtered = [
      for (final name in kDivineNames)
        if (name.matches(trimmed)) name,
    ];
    final visible = (searching || _showAll)
        ? filtered
        : filtered.take(kDivineNamesPreviewCount).toList();

    return ListView(
      key: const ValueKey('names-tab-scroll'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        // ----------------------------------------------------- Name of the day
        SalatCard(
          key: const ValueKey('names-name-of-day'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          borderColor: p.gold.withValues(alpha: 0.45),
          color: p.gold.withValues(alpha: p.isDark ? 0.08 : 0.16),
          child: Column(
            children: [
              Text(
                'NAME OF THE DAY · ${nameOfDay.id}/99',
                key: const ValueKey('names-name-of-day-label'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.isDark ? p.gold : p.goldInk,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                nameOfDay.arabic,
                key: const ValueKey('names-name-of-day-arabic'),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: AppTypography.arabic(
                  size: 30,
                  color: p.textPrimary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${nameOfDay.transliteration} · ${nameOfDay.meaning}',
                key: const ValueKey('names-name-of-day-meaning'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: p.isDark ? p.gold : p.accent,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ------------------------------------------------------ 99 Names card
        SalatCard(
          key: const ValueKey('names-card'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: Icons.auto_awesome_rounded,
                    color: p.gold,
                    background: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.18),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '99 Names of Allah',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'أَسْمَاءُ ٱللَّٰهِ ٱلْحُسْنَىٰ',
                          textDirection: TextDirection.rtl,
                          style: AppTypography.arabic(
                            size: 15,
                            color: p.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill(
                    key: const ValueKey('names-count'),
                    label: searching
                        ? '${filtered.length} names'
                        : '${kDivineNames.length} names',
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
              TextField(
                key: const ValueKey('names-search-field'),
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  color: p.textPrimary,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: tr('Search by name, meaning, or number…'),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: tr('Clear search'),
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: _clearSearch,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No names match “$trimmed”.',
                    key: const ValueKey('names-empty'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: p.textSecondary,
                      fontSize: 13.5,
                    ),
                  ),
                )
              else
                for (final name in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _NameRow(
                      key: ValueKey('name-card-${name.id}'),
                      name: name,
                    ),
                  ),
              if (!searching && filtered.length > kDivineNamesPreviewCount) ...[
                const SizedBox(height: 4),
                OutlinedButton(
                  key: const ValueKey('names-show-all'),
                  onPressed: () => setState(() => _showAll = !_showAll),
                  child: Text(_showAll ? 'Show less' : 'Show all 99 names'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NameRow extends StatelessWidget {
  const _NameRow({super.key, required this.name});

  final DivineName name;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              shape: BoxShape.circle,
              border: Border.all(color: p.border),
            ),
            child: Text(
              '${name.id}',
              style: TextStyle(
                fontFamily: context.fonts.displayFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.transliteration,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: p.isDark ? p.gold : p.accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name.meaning,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            name.arabic,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: AppTypography.arabic(
              size: 23,
              color: p.textPrimary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
