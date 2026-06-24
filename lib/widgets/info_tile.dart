import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class InfoTile extends StatelessWidget {
  final Widget icon;
  final String label;
  final String value;
  final String? sub;
  final bool gold;

  const InfoTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.sub,
    this.gold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.white8),
        borderRadius: BorderRadius.circular(16),
        color: AppColors.whiteOpacity3,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.white5,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.white8),
            ),
            child: Center(
              child: SizedBox(width: 16, height: 16, child: icon),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: AppColors.cream40,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: gold ? AppColors.gold : AppColors.cream,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (sub != null)
                  Text(
                    sub!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.cream40,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
