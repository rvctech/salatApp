import 'package:flutter/material.dart';
import '../../../core/constants/prayer_order.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/utils/prayer_status.dart';
import 'prayer_card.dart';

class PrayerGrid extends StatelessWidget {
  final List<PrayerItem> items;
  final Map<String, String> timings;
  final StatusItem nextSalah;
  final StatusItem prevSalah;
  final StatusItem nextEvent;
  final String tz;
  final bool h12;

  const PrayerGrid({
    super.key,
    required this.items,
    required this.timings,
    required this.nextSalah,
    required this.prevSalah,
    required this.nextEvent,
    required this.tz,
    required this.h12,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 0.85,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (context, idx) {
            final item = items[idx];
            final hm = parseHM(timings[item.key] ?? '00:00');
            final time = formatHM(hm.h, hm.m, h12);
            CardStatus status;
            if (item.key == nextSalah.key) {
              status = CardStatus.next;
            } else if (item.key == prevSalah.key && item.key != 'Sunrise') {
              status = CardStatus.current;
            } else if (item.key == 'Sunrise' && nextEvent.key == 'Sunrise') {
              status = CardStatus.soon;
            } else {
              status = CardStatus.idle;
            }
            return PrayerCard(
              item: item,
              time: time,
              status: status,
              index: idx,
            );
          },
        );
      },
    );
  }
}
