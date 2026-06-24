import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../widgets/icons/app_icons.dart';

class WelcomeView extends StatelessWidget {
  final bool busy;
  final String? hint;
  final VoidCallback onLocate;
  final VoidCallback onSearch;
  final bool isPermissionDenied;

  const WelcomeView({
    super.key,
    required this.busy,
    this.hint,
    required this.onLocate,
    required this.onSearch,
    this.isPermissionDenied = false,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 80),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.gold25, Color(0x0DE9C97F)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.gold25),
            ),
            child: Center(child: AppIcons.logo(size: 44)),
          ),
          const SizedBox(height: 24),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppColors.gold, AppColors.goldSoft, AppColors.gold],
            ).createShader(bounds),
            child: Text.rich(
              TextSpan(
                text: 'Salat ',
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cream,
                ),
                children: [
                  TextSpan(
                    text: 'Times',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            AppStrings.appNameAr,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontSize: 24,
              color: AppColors.gold80,
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              AppStrings.welcomeSubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.cream55,
              ),
            ),
          ),
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isPermissionDenied)
                  GestureDetector(
                    onTap: busy ? null : onLocate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.gold, AppColors.goldSoft],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold25,
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (busy)
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.night,
                              ),
                            )
                          else
                            AppIcons.locate(size: 20, color: AppColors.night),
                          const SizedBox(width: 8),
                          Text(
                            busy
                                ? AppStrings.detectingLocation
                                : AppStrings.useMyLocation,
                            style: const TextStyle(
                              fontSize: 15,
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
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.white15),
                        borderRadius: BorderRadius.circular(16),
                        color: AppColors.white5,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.open_in_new,
                              size: 20, color: AppColors.cream),
                          const SizedBox(width: 8),
                          const Text(
                            'Open Settings',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.cream,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: onSearch,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.white15),
                      borderRadius: BorderRadius.circular(16),
                      color: AppColors.white5,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcons.search(size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          AppStrings.searchCity,
                          style: TextStyle(
                            fontSize: 15,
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
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              busy
                  ? AppStrings.fetchingTimes
                  : (hint ?? AppStrings.privacyNote),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.cream45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
