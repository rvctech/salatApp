import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../widgets/icons/app_icons.dart';

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSearch;
  final bool locating;
  final bool isPermissionDenied;

  const ErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onSearch,
    this.locating = false,
    this.isPermissionDenied = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0x1AEF5350),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0x4DEF5350)),
              ),
              child: const Icon(
                Icons.error_outline,
                color: Color(0xFFEF9A9A),
                size: 32,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              AppStrings.couldNotLoad,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.cream,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.cream55,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!isPermissionDenied)
                  GestureDetector(
                    onTap: locating ? null : onRetry,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.gold, AppColors.goldSoft],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (locating)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.night,
                              ),
                            )
                          else
                            AppIcons.locate(size: 20, color: AppColors.night),
                          const SizedBox(width: 8),
                          const Text(
                            AppStrings.tryAgain,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.night,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (isPermissionDenied)
                  GestureDetector(
                    onTap: Geolocator.openAppSettings,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.white15),
                        borderRadius: BorderRadius.circular(16),
                        color: AppColors.white5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.open_in_new,
                              size: 18, color: AppColors.cream),
                          const SizedBox(width: 8),
                          const Text(
                            'Open Settings',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.cream,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                if (!isPermissionDenied)
                  GestureDetector(
                    onTap: onSearch,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.white15),
                        borderRadius: BorderRadius.circular(16),
                        color: AppColors.white5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcons.search(size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            AppStrings.searchCity,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.cream,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
