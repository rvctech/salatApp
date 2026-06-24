import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class SegmentedControl<T> extends StatelessWidget {
  final T value;
  final List<({T value, String label})> options;
  final ValueChanged<T> onChanged;

  const SegmentedControl({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.white10),
        borderRadius: BorderRadius.circular(12),
        color: AppColors.whiteOpacity3,
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: options.map((o) {
          final selected = o.value == value;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(o.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.gold : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  o.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.night : AppColors.cream65,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
