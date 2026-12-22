import '../../../../core/l10n/app_language.dart';
import '../../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/salat_card.dart';
import '../../domain/dua.dart';

/// Daily Duas: 15 duas filtered by occasion and free-text search. All content
/// is bundled offline.
class DuasTab extends ConsumerStatefulWidget {
  const DuasTab({super.key});

  @override
  ConsumerState<DuasTab> createState() => _DuasTabState();
}

class _DuasTabState extends ConsumerState<DuasTab> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String _occasion = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<DuaItem> get _filtered => [
    for (final dua in kDuas)
      if ((_occasion == 'All' || dua.categories.contains(_occasion)) &&
          dua.matches(_query))
        dua,
  ];

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final filtered = _filtered;
    final occasions = ['All', ...kDuaOccasions];
    final trimmedQuery = _query.trim();

    return ListView(
      key: const ValueKey('duas-tab-scroll'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        SalatCard(
          key: const ValueKey('duas-card'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: Icons.menu_book_rounded,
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
                          'Daily Duas',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Morning · Evening · After Prayer · Daily Life',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill(
                    key: const ValueKey('duas-count'),
                    label: '${filtered.length} duas',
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
                  for (final occasion in occasions)
                    _FilterChip(
                      key: ValueKey(
                        'dua-filter-${occasion.toLowerCase().replaceAll(' ', '-')}',
                      ),
                      label: occasion,
                      selected: _occasion == occasion,
                      onTap: () => setState(() => _occasion = occasion),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('dua-search-field'),
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  color: p.textPrimary,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: tr('Search duas…'),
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
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          SalatCard(
            key: const ValueKey('duas-empty'),
            padding: const EdgeInsets.all(18),
            child: Text(
              'No duas match “$trimmedQuery”.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.textSecondary,
                fontSize: 13.5,
              ),
            ),
          )
        else
          for (final dua in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DuaCard(key: ValueKey('dua-card-${dua.id}'), dua: dua),
            ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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

class _DuaCard extends StatelessWidget {
  const _DuaCard({super.key, required this.dua});

  final DuaItem dua;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return SalatCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final category in dua.categories)
                StatusPill(
                  label: category.toUpperCase(),
                  background: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.2),
                  foreground: p.isDark ? p.gold : p.goldInk,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  textStyle: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: p.isDark ? p.gold : p.goldInk,
                  ),
                ),
              if (dua.repeat != null)
                StatusPill(
                  label: dua.repeat!.toUpperCase(),
                  background: p.surfaceAlt,
                  foreground: p.textSecondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  textStyle: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: p.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            dua.arabic,
            key: ValueKey('dua-arabic-${dua.id}'),
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: AppTypography.arabic(
              size: 22,
              color: p.textPrimary,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            dua.transliteration,
            style: TextStyle(
              fontFamily: context.fonts.bodyFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontStyle: FontStyle.italic,
              color: p.isDark ? p.gold : p.goldInk,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            dua.translation,
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            dua.reference,
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.textMuted,
              fontSize: 11,
              letterSpacing: 0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
