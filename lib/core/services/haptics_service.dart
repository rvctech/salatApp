import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Haptic feedback boundary so vibration can be verified in tests. The real
/// implementation uses Flutter's built-in [HapticFeedback] (no plugin needed).
abstract interface class HapticsService {
  /// Light tick for button presses and dhikr counting.
  Future<void> selection();

  /// Stronger double pulse when the Qibla compass is aligned.
  Future<void> qiblaAligned();

  /// Celebratory pulse when a dhikr target is reached.
  Future<void> dhikrTarget();

  /// Confirmation pulse for prayer-related actions.
  Future<void> prayerAlert();
}

class SystemHapticsService implements HapticsService {
  const SystemHapticsService();

  @override
  Future<void> selection() => HapticFeedback.selectionClick();

  @override
  Future<void> qiblaAligned() async {
    try {
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 110));
      await HapticFeedback.mediumImpact();
    } catch (_) {
      // Devices without a vibrator simply ignore the request.
    }
  }

  @override
  Future<void> dhikrTarget() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {
      // Ignore.
    }
  }

  @override
  Future<void> prayerAlert() async {
    try {
      await HapticFeedback.mediumImpact();
    } catch (_) {
      // Ignore.
    }
  }
}

final hapticsServiceProvider = Provider<HapticsService>((ref) {
  return const SystemHapticsService();
});
