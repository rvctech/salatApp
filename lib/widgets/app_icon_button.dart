import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class AppIconButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback onTap;
  final String? label;

  const AppIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: label != null
            ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
            : const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.white8),
          borderRadius: BorderRadius.circular(24),
          color: label != null ? AppColors.white5 : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 16, height: 16, child: icon),
            if (label != null) ...[
              const SizedBox(width: 8),
              Text(
                label!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.cream80,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
