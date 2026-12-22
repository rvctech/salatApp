import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regression tests for release-build resource shrinking.
///
/// flutter_local_notifications resolves the status icon and the alert sounds
/// by NAME at runtime (`getIdentifier`), so Android's resource shrinker strips
/// them from release APKs unless a `tools:keep` rule exists. That made
/// notification initialisation fail with `invalid_icon` in release builds and
/// made Prayer reminders show "Notifications are blocked in system settings"
/// even after permission was granted. These tests make sure the keep rule and
/// the resources it protects stay in place.
void main() {
  const keepFile = 'android/app/src/main/res/raw/keep.xml';

  test('release resource shrinker keep rule exists for notification resources', () {
    final file = File(keepFile);
    expect(file.existsSync(), isTrue, reason: '$keepFile must exist');
    final xml = file.readAsStringSync();
    expect(xml, contains('xmlns:tools="http://schemas.android.com/tools"'));
    expect(xml, contains('tools:keep='));
    for (final resource in [
      '@drawable/ic_stat_salat',
      '@raw/ping',
      '@raw/adhan_short',
      '@raw/adhan_full',
    ]) {
      expect(xml, contains(resource), reason: '$resource must be kept');
    }
  });

  test('every kept notification resource exists in the Android source set', () {
    expect(
      File('android/app/src/main/res/drawable/ic_stat_salat.xml').existsSync(),
      isTrue,
    );
    for (final sound in ['ping.wav', 'adhan_short.mp3', 'adhan_full.mp3']) {
      final file = File('android/app/src/main/res/raw/$sound');
      expect(file.existsSync(), isTrue, reason: sound);
      expect(file.lengthSync(), greaterThan(1000), reason: sound);
    }
  });

  test('the notification service still uses the kept icon and raw sound names', () {
    final source = File(
      'lib/features/notifications/data/notification_service.dart',
    ).readAsStringSync();
    final constants = File('lib/core/constants/app_constants.dart')
        .readAsStringSync();
    expect(source, contains("AndroidInitializationSettings('ic_stat_salat')"));
    expect(constants, contains("kRawSoundPing = 'ping'"));
    expect(constants, contains("kRawSoundAdhanShort = 'adhan_short'"));
    expect(constants, contains("kRawSoundAdhanFull = 'adhan_full'"));
    // The keep rule must match the constants above.
    final keep = File(keepFile).readAsStringSync();
    for (final match in RegExp(
      r"kRawSound\w+ = '(\w+)'",
    ).allMatches(constants)) {
      expect(keep, contains('@raw/${match.group(1)}'));
    }
  });
}
