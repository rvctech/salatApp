import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/prayer_order.dart';
import '../../../widgets/icons/prayer_icons.dart';

enum CardStatus { idle, next, current, soon }

class PrayerCard extends StatelessWidget {
  final PrayerItem item;
  final String time;
  final CardStatus status;
  final int index;

  const PrayerCard({
    super.key,
    required this.item,
    required this.time,
    required this.status,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final iconBuilder = prayerIconMap[item.key] ?? prayerIconMap['Dhuhr']!;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: _borderColor),
        borderRadius: BorderRadius.circular(16),
        gradient: _cardGradient,
        boxShadow: _cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: _tileGradient,
                  border: _tileBorder,
                ),
                child: Center(child: iconBuilder(size: 24, color: _iconColor)),
              ),
              if (status != CardStatus.idle) _Badge(status: status),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.cream,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.arabic,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.cream55,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            time,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: status == CardStatus.next
                  ? AppColors.gold
                  : AppColors.cream90,
            ),
          ),
        ],
      ),
    );
  }

  Color get _iconColor {
    switch (status) {
      case CardStatus.next:
        return AppColors.gold;
      case CardStatus.current:
        return const Color(0xFFB2DFDB);
      case CardStatus.soon:
        return AppColors.goldSoft;
      case CardStatus.idle:
        return AppColors.cream70;
    }
  }

  Gradient get _tileGradient {
    switch (status) {
      case CardStatus.next:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gold25, Color(0x0DE9C97F)],
        );
      case CardStatus.current:
        return LinearGradient(
          colors: [
            const Color(0xFF1D8A82).withValues(alpha: 0.15),
            Colors.transparent,
          ],
        );
      case CardStatus.soon:
        return LinearGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.1),
            Colors.transparent,
          ],
        );
      case CardStatus.idle:
        return const LinearGradient(
          colors: [AppColors.whiteOpacity4, Colors.transparent],
        );
    }
  }

  BoxBorder? get _tileBorder {
    switch (status) {
      case CardStatus.next:
        return Border.all(color: AppColors.gold25);
      case CardStatus.current:
        return Border.all(color: const Color(0x4D1D8A82));
      case CardStatus.soon:
        return Border.all(color: AppColors.gold25);
      case CardStatus.idle:
        return Border.all(color: AppColors.white8);
    }
  }

  Color get _borderColor {
    switch (status) {
      case CardStatus.next:
        return const Color(0x73E9C97F);
      case CardStatus.current:
        return const Color(0x591D8A82);
      case CardStatus.soon:
        return const Color(0x40E9C97F);
      case CardStatus.idle:
        return AppColors.white8;
    }
  }

  Gradient? get _cardGradient {
    switch (status) {
      case CardStatus.next:
        return const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0x1FE9C97F), Colors.transparent],
        );
      case CardStatus.current:
        return LinearGradient(
          colors: [
            const Color(0xFF1D8A82).withValues(alpha: 0.06),
            Colors.transparent,
          ],
        );
      case CardStatus.soon:
        return LinearGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.04),
            Colors.transparent,
          ],
        );
      case CardStatus.idle:
        return null;
    }
  }

  List<BoxShadow>? get _cardShadow {
    if (status == CardStatus.next) {
      return [
        BoxShadow(
          color: const Color(0x80E9C97F),
          blurRadius: 40,
          offset: const Offset(0, 0),
        ),
      ];
    }
    return null;
  }
}

class _Badge extends StatelessWidget {
  final CardStatus status;

  const _Badge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (String text, Color bg, Color fg) = switch (status) {
      CardStatus.next => (AppStrings.next, AppColors.gold, AppColors.night),
      CardStatus.current => ('NOW', const Color(0xE61D8A82), AppColors.night),
      CardStatus.soon => ('SOON', AppColors.gold25, AppColors.gold),
      _ => ('', Colors.transparent, Colors.transparent),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: status == CardStatus.soon
            ? Border.all(color: AppColors.gold25)
            : null,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
          color: fg,
        ),
      ),
    );
  }
}
