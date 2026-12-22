import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/salat_background.dart';
import 'widgets/dhikr_tab.dart';
import 'widgets/duas_tab.dart';
import 'widgets/names_tab.dart';
import 'widgets/tracker_tab.dart';

/// Sections of the Worship tab (mirrors the reference site's Tracker, Dhikr,
/// Duas and Names tabs).
enum WorshipTab { tracker, dhikr, duas, names }

/// Worship tab: Prayer Tracker, Dhikr Counter, Daily Duas and the 99 Names of
/// Allah — all bundled offline and stored on the device.
class WorshipScreen extends ConsumerStatefulWidget {
  const WorshipScreen({super.key});

  @override
  ConsumerState<WorshipScreen> createState() => _WorshipScreenState();
}

class _WorshipScreenState extends ConsumerState<WorshipScreen> {
  WorshipTab _tab = WorshipTab.tracker;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return SalatBackground(
      child: Column(
        key: const ValueKey('worship-screen'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Worship',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Prayer tracker · Dhikr · Duas · 99 Names — on this device',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.mosque_rounded,
                  size: 24,
                  color: p.gold,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _WorshipTabBar(
              selected: _tab,
              onChanged: (tab) => setState(() => _tab = tab),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: switch (_tab) {
              WorshipTab.tracker => const TrackerTab(),
              WorshipTab.dhikr => const DhikrTab(),
              WorshipTab.duas => const DuasTab(),
              WorshipTab.names => const NamesTab(),
            },
          ),
        ],
      ),
    );
  }
}

class _WorshipTabBar extends StatelessWidget {
  const _WorshipTabBar({required this.selected, required this.onChanged});

  final WorshipTab selected;
  final ValueChanged<WorshipTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('worship-tab-bar'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          for (final tab in WorshipTab.values)
            Expanded(
              child: Material(
                color: tab == selected ? p.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('worship-tab-${tab.name}'),
                  onTap: () => onChanged(tab),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Center(
                      child: Text(
                        switch (tab) {
                          WorshipTab.tracker => 'Tracker',
                          WorshipTab.dhikr => 'Dhikr',
                          WorshipTab.duas => 'Duas',
                          WorshipTab.names => 'Names',
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: tab == selected
                              ? p.onPrimary
                              : p.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
