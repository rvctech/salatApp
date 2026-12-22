import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_constants.dart';

/// Shares text through the platform share sheet. Abstracted so tests can
/// capture shared content without touching platform channels.
abstract interface class ShareService {
  Future<bool> shareText({required String text, String? subject});
}

class SharePlusService implements ShareService {
  const SharePlusService();

  @override
  Future<bool> shareText({required String text, String? subject}) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: text, subject: subject),
      );
      return result.status != ShareResultStatus.unavailable;
    } catch (_) {
      return false;
    }
  }
}

final shareServiceProvider = Provider<ShareService>((ref) {
  return const SharePlusService();
});

/// App version string such as `1.0.0 (1)`, falling back to the compile-time
/// constant when platform info is unavailable (for example in tests).
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    final build = info.buildNumber;
    return build.isEmpty ? info.version : '${info.version} ($build)';
  } catch (_) {
    return kAppVersionFallback;
  }
});
