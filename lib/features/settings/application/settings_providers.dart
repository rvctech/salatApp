import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/typography/app_fonts.dart';
import '../../../shared/models/saved_location.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../prayer_times/domain/prayer_calculation.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

/// Overridden in `main()` with the `SharedPreferences` instance loaded during
/// bootstrap. Tests override it with mocked preferences.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden with a SharedPreferences '
    'instance.',
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(sharedPreferencesProvider));
});

/// The settings the app starts with (loaded synchronously before runApp).
/// Tests override this provider to start with a specific state.
final initialSettingsProvider = Provider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).load();
});

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Owns the live [AppSettings] and writes every change to local storage.
class SettingsController extends Notifier<AppSettings> {
  SettingsRepository get _repository => ref.read(settingsRepositoryProvider);

  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  void _commit(AppSettings next) {
    state = next;
    unawaited(_repository.save(next));
  }

  // ---------------------------------------------------------------- Location

  /// Makes [location] the active location and keeps the previous selection in
  /// the saved list so the user can switch back quickly.
  void setActiveLocation(SavedLocation location) {
    final current = state.activeLocation;
    final saved = <SavedLocation>[
      for (final item in state.savedLocations)
        if (item.id != location.id) item,
    ];
    if (current.id != location.id &&
        current.source != LocationSource.defaultLocation &&
        current.id != 'device-current') {
      saved.removeWhere((item) => item.id == current.id);
      saved.insert(0, current);
    }
    _commit(
      state.copyWith(
        activeLocation: location,
        savedLocations: List.unmodifiable(
          saved.take(kMaxSavedLocations).toList(),
        ),
      ),
    );
  }

  void removeSavedLocation(String id) {
    _commit(
      state.copyWith(
        savedLocations: List.unmodifiable(
          state.savedLocations.where((item) => item.id != id).toList(),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ Calculation

  void setCalculationMethod(String methodId) {
    _commit(
      state.copyWith(
        calculation: state.calculation.copyWith(methodId: methodId),
      ),
    );
  }

  void setAsrMethod(AsrMethod method) {
    _commit(
      state.copyWith(
        calculation: state.calculation.copyWith(asrMethod: method),
      ),
    );
  }

  void setHighLatitudeRule(HighLatitudeRuleOption rule) {
    _commit(
      state.copyWith(
        calculation: state.calculation.copyWith(highLatitudeRule: rule),
      ),
    );
  }

  void setAdjustment(Prayer prayer, int minutes) {
    _commit(
      state.copyWith(
        calculation: state.calculation.copyWith(
          adjustments: state.calculation.adjustments.withAdjustment(
            prayer,
            minutes,
          ),
        ),
      ),
    );
  }

  void resetAdjustments() {
    _commit(
      state.copyWith(
        calculation: state.calculation.copyWith(
          adjustments: const PrayerAdjustments(),
        ),
      ),
    );
  }

  void setShowSunrise(bool value) {
    _commit(state.copyWith(showSunrise: value));
  }

  // ----------------------------------------------------------- Notifications

  void setNotificationsEnabled(bool enabled) {
    _commit(state.copyWith(notificationsEnabled: enabled));
  }

  void setPrayerReminder(Prayer prayer, PrayerReminder reminder) {
    _commit(state.withReminder(prayer, reminder));
  }

  void setAlertSound(AlertSound sound) {
    _commit(state.copyWith(alertSound: sound));
  }

  void setAdhanVoice(AdhanVoice voice) {
    _commit(state.copyWith(adhanVoice: voice));
  }

  /// Sets the alert sound and its adhan voice in one commit (used by the
  /// combined Alert sound list, where each row is one voice+length choice).
  void setAlertSoundAndVoice(AlertSound sound, AdhanVoice voice) {
    _commit(state.copyWith(alertSound: sound, adhanVoice: voice));
  }

  // ------------------------------------------------------- Appearance/Calendar

  void setThemePreference(AppThemePreference preference) {
    _commit(state.copyWith(themePreference: preference));
  }

  /// Sets one font for the whole app: titles, times, body text and labels all
  /// use [fontId]. Unknown ids fall back to the default font.
  void setFont(String fontId) {
    final id = isKnownFontId(fontId) ? fontId : kDefaultDisplayFontId;
    _commit(state.copyWith(displayFontId: id, bodyFontId: id));
  }

  /// Restores the default Salat Signature pairing (Space Grotesk display +
  /// Plus Jakarta Sans body).
  void applySignatureFont() {
    _commit(
      state.copyWith(
        displayFontId: kDefaultDisplayFontId,
        bodyFontId: kDefaultBodyFontId,
      ),
    );
  }

  void setTimeFormat(TimeFormatPreference format) {
    _commit(state.copyWith(timeFormat: format));
  }

  /// Switches the interface language (English or Arabic) immediately.
  void setLanguage(AppLanguage language) {
    _commit(state.copyWith(languageCode: language.code));
  }

  void setWeekStart(WeekStartPreference weekStart) {
    _commit(state.copyWith(weekStart: weekStart));
  }

  void setHijriOffset(int offset) {
    _commit(
      state.copyWith(
        hijriOffset: offset.clamp(kMinHijriOffset, kMaxHijriOffset),
      ),
    );
  }

  // -------------------------------------------------------------- Onboarding

  void completeOnboarding() {
    _commit(state.copyWith(onboardingComplete: true));
  }
}

// --------------------------------------------------------------- Selectors

final activeLocationProvider = Provider<SavedLocation>((ref) {
  return ref.watch(settingsControllerProvider.select((s) => s.activeLocation));
});

final calculationConfigProvider = Provider<PrayerCalculationConfig>((ref) {
  return ref.watch(settingsControllerProvider.select((s) => s.calculation));
});

final use24HourProvider = Provider<bool>((ref) {
  return ref.watch(settingsControllerProvider.select((s) => s.use24Hour));
});

final hijriOffsetProvider = Provider<int>((ref) {
  return ref.watch(settingsControllerProvider.select((s) => s.hijriOffset));
});

final showSunriseProvider = Provider<bool>((ref) {
  return ref.watch(settingsControllerProvider.select((s) => s.showSunrise));
});

final themePreferenceProvider = Provider<AppThemePreference>((ref) {
  return ref.watch(
    settingsControllerProvider.select((s) => s.themePreference),
  );
});

/// Active display/body font pair, validated against the bundled catalog.
final fontPairProvider = Provider<AppFontPair>((ref) {
  final display = ref.watch(
    settingsControllerProvider.select((s) => s.displayFontId),
  );
  final body = ref.watch(settingsControllerProvider.select((s) => s.bodyFontId));
  return AppFontPair.validated(display, body);
});
