import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/app/app.dart';
import 'package:salat/app/theme/app_fonts.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/core/l10n/app_language.dart';
import 'package:salat/core/providers/core_providers.dart';
import 'package:salat/core/services/connectivity_service.dart';
import 'package:salat/core/services/haptics_service.dart';
import 'package:salat/core/services/share_service.dart';
import 'package:salat/core/services/sound_service.dart';
import 'package:salat/features/location/application/location_controller.dart';
import 'package:salat/features/location/data/city_repository.dart';
import 'package:salat/features/location/data/location_service.dart';
import 'package:salat/features/notifications/application/notification_scheduler.dart';
import 'package:salat/features/notifications/data/notification_service.dart';
import 'package:salat/features/notifications/domain/reminder_plan.dart';
import 'package:salat/features/prayer_times/application/prayer_providers.dart';
import 'package:salat/features/prayer_times/data/prayer_cache_store.dart';
import 'package:salat/features/qibla/application/qibla_providers.dart';
import 'package:salat/features/qibla/data/compass_service.dart';
import 'package:salat/features/settings/application/settings_providers.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:salat/shared/widgets/localized_text.dart' as lt;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// Fixed "now" used across widget tests: Tuesday 22 December 2026, 09:00 in
/// Nairobi (06:00 UTC). The next prayer is Dhuhr.
final DateTime kTestNow = DateTime.utc(2026, 12, 22, 6, 0);

class FakeNotificationService implements NotificationService {
  FakeNotificationService({
    this.permissionGranted = true,
    this.systemEnabled = true,
    this.exactAlarms = true,
  });

  bool permissionGranted;
  bool systemEnabled;
  bool exactAlarms;

  bool _initialized = false;
  int initializeCalls = 0;
  int permissionRequests = 0;
  int exactAlarmRequests = 0;
  int replaceCalls = 0;
  int openSettingsCalls = 0;
  int testNotifications = 0;
  ReminderStyle? lastTestStyle;
  AlertSound? lastTestSound;
  AdhanVoice? lastTestAdhanVoice;
  AdhanVoice lastAdhanVoice = AdhanVoice.classic;
  AlertSound lastAlertSound = AlertSound.ping;
  List<AlertSound> scheduleSounds = [];
  List<PlannedReminder> lastPlan = const [];

  @override
  bool get isInitialized => _initialized;

  @override
  Future<void> initialize() async {
    initializeCalls++;
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (permissionGranted) {
      _initialized = true;
      systemEnabled = true;
    }
    return permissionGranted;
  }

  @override
  Future<bool> areNotificationsEnabled() async => systemEnabled;

  @override
  Future<bool> canScheduleExactAlarms() async => exactAlarms;

  @override
  Future<bool> requestExactAlarmsPermission() async {
    exactAlarmRequests++;
    if (permissionGranted) exactAlarms = true;
    return exactAlarms;
  }

  @override
  Future<void> replaceSchedule(
    List<PlannedReminder> reminders, {
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  }) async {
    replaceCalls++;
    lastAlertSound = sound;
    lastAdhanVoice = adhanVoice;
    scheduleSounds.add(sound);
    lastPlan = List.of(reminders);
  }

  @override
  Future<void> cancelAllPending() async {
    lastPlan = const [];
  }

  @override
  Future<bool> showTestNotification({
    required ReminderStyle style,
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  }) async {
    testNotifications++;
    lastTestStyle = style;
    lastTestSound = sound;
    lastTestAdhanVoice = adhanVoice;
    return true;
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCalls++;
    return true;
  }
}

class FakeCompassService implements CompassService {
  FakeCompassService({
    this.availability = CompassAvailabilityStatus.available,
    this.permissionResult = CompassAvailabilityStatus.available,
  });

  CompassAvailabilityStatus availability;
  CompassAvailabilityStatus permissionResult;
  int checkCalls = 0;
  int permissionCalls = 0;
  int disposeCalls = 0;
  int setLocationCalls = 0;
  double? lastLatitude;
  double? lastLongitude;
  StreamController<CompassReading>? _controller;
  bool throwOnHeadings = false;

  /// Pushes a reading to the active headings stream (if someone listens).
  void emit(CompassReading reading) {
    _controller?.add(reading);
  }

  void emitError(Object error) {
    _controller?.addError(error);
  }

  @override
  Future<CompassAvailabilityStatus> checkAvailability() async {
    checkCalls++;
    return availability;
  }

  @override
  Future<CompassAvailabilityStatus> requestPermission() async {
    permissionCalls++;
    availability = permissionResult;
    return permissionResult;
  }

  @override
  Stream<CompassReading> headings() {
    if (throwOnHeadings) throw StateError('sensor start failed');
    final controller = StreamController<CompassReading>.broadcast();
    _controller = controller;
    return controller.stream;
  }

  @override
  void setLocation({required double latitude, required double longitude}) {
    setLocationCalls++;
    lastLatitude = latitude;
    lastLongitude = longitude;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await _controller?.close();
  }
}

class FakeShareService implements ShareService {
  FakeShareService({this.result = true});

  bool result;
  int calls = 0;
  String? lastText;
  String? lastSubject;

  @override
  Future<bool> shareText({required String text, String? subject}) async {
    calls++;
    lastText = text;
    lastSubject = subject;
    return result;
  }
}

class FakeSoundService implements SoundService {
  AdhanVoice lastAdhanVoice = AdhanVoice.classic;
  int pingCalls = 0;
  int chimeCalls = 0;
  int adhanShortCalls = 0;
  int adhanFullCalls = 0;
  int stopAdhanCalls = 0;
  int disposeCalls = 0;

  /// Every call in order, e.g. `['ping', 'chime', 'adhanFull']`.
  final List<String> calls = [];

  @override
  Future<void> playPing() async {
    pingCalls++;
    calls.add('ping');
  }

  @override
  Future<void> playChime() async {
    chimeCalls++;
    calls.add('chime');
  }

  @override
  Future<void> playAdhanShort({AdhanVoice voice = AdhanVoice.classic}) async {
    adhanShortCalls++;
    lastAdhanVoice = voice;
    calls.add('adhanShort:${voice.id}');
  }

  @override
  Future<void> playAdhanFull({AdhanVoice voice = AdhanVoice.classic}) async {
    adhanFullCalls++;
    lastAdhanVoice = voice;
    calls.add('adhanFull:${voice.id}');
  }

  @override
  Future<void> stopAdhan() async {
    stopAdhanCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

class FakeHapticsService implements HapticsService {
  int selectionCalls = 0;
  int qiblaAlignedCalls = 0;
  int dhikrTargetCalls = 0;
  int prayerAlertCalls = 0;

  @override
  Future<void> selection() async {
    selectionCalls++;
  }

  @override
  Future<void> qiblaAligned() async {
    qiblaAlignedCalls++;
  }

  @override
  Future<void> dhikrTarget() async {
    dhikrTargetCalls++;
  }

  @override
  Future<void> prayerAlert() async {
    prayerAlertCalls++;
  }
}

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({this.online = true});

  bool online;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> watchOnline() async* {
    yield online;
  }
}

class FakeLocationService implements LocationService {
  FakeLocationService({this.fix, this.error, this.permission = AppLocationPermission.granted});

  DeviceLocationFix? fix;
  Object? error;
  AppLocationPermission permission;
  int fixCalls = 0;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;

  @override
  Future<AppLocationPermission> checkPermission() async => permission;

  @override
  Future<AppLocationPermission> requestPermission() async => permission;

  @override
  Future<bool> isServiceEnabled() async => true;

  @override
  Future<DeviceLocationFix> getCurrentFix() async {
    fixCalls++;
    final failure = error;
    if (failure != null) throw failure;
    return fix!;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}

const Map<String, String> kFixtureCountries = {
  'KE': 'Kenya',
  'GB': 'United Kingdom',
  'SA': 'Saudi Arabia',
};

const List<List<Object?>> kFixtureCities = [
  ['Nairobi', 'Nairobi', 'KE', 'Nairobi County', -1.2921, 36.8219, 'Africa/Nairobi', 4397073, <String>[]],
  ['Mombasa', 'Mombasa', 'KE', 'Mombasa County', -4.0435, 39.6682, 'Africa/Nairobi', 1208333, <String>[]],
  ['Kisumu', 'Kisumu', 'KE', 'Kisumu County', -0.0917, 34.7680, 'Africa/Nairobi', 1155574, <String>[]],
  ['Nakuru', 'Nakuru', 'KE', 'Nakuru County', -0.3031, 36.0800, 'Africa/Nairobi', 570674, <String>[]],
  ['London', 'London', 'GB', 'England', 51.5074, -0.1278, 'Europe/London', 8961989, <String>[]],
  ['Makkah', 'Makkah', 'SA', 'Makkah Province', 21.4225, 39.8262, 'Asia/Riyadh', 1323624, <String>['Mecca']],
];

Uint8List fixtureCityBytes() {
  final payload = jsonEncode({
    'countries': kFixtureCountries,
    'cities': kFixtureCities,
  });
  return Uint8List.fromList(gzip.encode(utf8.encode(payload)));
}

bool _fontsLoaded = false;

/// Registers the bundled app fonts with the test engine so text metrics
/// match production instead of the default square-glyph test font.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  TestWidgetsFlutterBinding.ensureInitialized();
  // Load every bundled Latin family listed in the catalog (default + all
  // selectable theme fonts), plus Amiri for Arabic.
  for (final font in kAppFonts) {
    final loader = FontLoader(font.family);
    for (final weight in font.weights) {
      loader.addFont(rootBundle.load('${font.assetPrefix}-$weight.ttf'));
    }
    await loader.load();
  }
  final arabic = FontLoader('Amiri')
    ..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
  await arabic.load();
  _fontsLoaded = true;
}

CityRepository fixtureCityRepository({bool failing = false}) {
  final bytes = fixtureCityBytes();
  return CityRepository(
    assetLoader: (key) async {
      if (failing) throw StateError('asset unavailable');
      return ByteData.sublistView(bytes);
    },
  );
}

/// Everything a widget test may want to poke at after pumping the app.
class AppHarness {
  AppHarness({
    required this.notifications,
    required this.compass,
    required this.share,
    required this.sound,
    required this.haptics,
    required this.connectivity,
    required this.locationService,
    required this.preferences,
    required this.settings,
  });

  final FakeNotificationService notifications;
  final FakeCompassService compass;
  final FakeShareService share;
  final FakeSoundService sound;
  final FakeHapticsService haptics;
  final FakeConnectivityService connectivity;
  final FakeLocationService locationService;
  final SharedPreferences preferences;

  /// The settings the app started with (mutations live in the controller).
  final AppSettings settings;

  /// Settings with onboarding done and the default Nairobi location.
  static AppSettings readySettings({AppSettings? base}) {
    return (base ?? const AppSettings()).copyWith(
      onboardingComplete: true,
      activeLocation: SavedLocation.nairobiDefault,
    );
  }
}

/// Creates mocked platform state and provider overrides for one widget test.
///
/// Call [pumpApp] afterwards. Timers from the real clock are avoided by
/// overriding [nowProvider] with [kTestNow].
class AppHarnessController {
  AppHarnessController({
    this.initialRoute = '/home',
    AppSettings? settings,
    bool ready = true,
    this.online = true,
    DateTime? now,
    FakeNotificationService? notifications,
    FakeCompassService? compass,
    FakeShareService? share,
    FakeSoundService? sound,
    FakeHapticsService? haptics,
    FakeLocationService? locationService,
    CityRepository? cityRepository,
    this.initialPreferences = const {},
    this.surfaceSize = const Size(400, 900),
  }) : _settings = ready
           ? (settings ?? const AppSettings()).copyWith(onboardingComplete: true)
           : (settings ?? const AppSettings()),
       _notifications = notifications ?? FakeNotificationService(),
       _compass = compass ?? FakeCompassService(),
       _share = share ?? FakeShareService(),
       _sound = sound ?? FakeSoundService(),
       _haptics = haptics ?? FakeHapticsService(),
       _now = now ?? kTestNow,
       _locationService = locationService ?? FakeLocationService(),
       _cityRepository = cityRepository ?? fixtureCityRepository();

  String initialRoute;
  final AppSettings _settings;
  final bool online;
  final DateTime _now;
  final FakeNotificationService _notifications;
  final FakeCompassService _compass;
  final FakeShareService _share;
  final FakeSoundService _sound;
  final FakeHapticsService _haptics;
  final FakeLocationService _locationService;
  final CityRepository _cityRepository;
  final Size surfaceSize;

  /// Values seeded into the mocked SharedPreferences before the app starts
  /// (e.g. tracker or dhikr data for a returning user).
  final Map<String, Object> initialPreferences;

  SharedPreferences? _prefs;
  AppHarness? _harness;

  AppHarness get harness => _harness!;
  SharedPreferences get preferences => _prefs!;

  /// Settings actually used for the run. When the `SALAT_LANG` environment
  /// variable is `ar`, the Arabic interface is forced for every widget test so
  /// Arabic layout/overflow and leftover-English strings can be collected in
  /// one pass (`SALAT_COLLECT=1`).
  AppSettings get _effectiveSettings {
    final forced = Platform.environment['SALAT_LANG'];
    if (forced == null || forced.isEmpty) return _settings;
    return _settings.copyWith(languageCode: forced);
  }

  Future<AppHarness> _prepare() async {
    SharedPreferences.setMockInitialValues(Map<String, Object>.of(initialPreferences));
    _prefs = await SharedPreferences.getInstance();
    _harness = AppHarness(
      notifications: _notifications,
      compass: _compass,
      share: _share,
      sound: _sound,
      haptics: _haptics,
      connectivity: FakeConnectivityService(online: online),
      locationService: _locationService,
      preferences: _prefs!,
      settings: _effectiveSettings,
    );
    return _harness!;
  }

  /// Pumps [SalatApp] inside a [ProviderScope] with the fake services.
  static final Set<String> _collected = {};

  static void _maybeCollectStrings() {
    if (Platform.environment['SALAT_COLLECT'] != '1') return;
    untranslatedCollector ??= (text) {
      if (_collected.add(text)) {
        Directory('build/collected').createSync(recursive: true);
        File('build/collected/untranslated_$pid.txt').writeAsStringSync(
          '${text.replaceAll('\n', r'\n')}\n',
          mode: FileMode.append,
        );
      }
    };
  }

  Future<AppHarness> pump(WidgetTester tester, {int frames = 12}) async {
    tzdata.initializeTimeZones();
    await loadAppFonts();
    _maybeCollectStrings();
    final harness = await _prepare();
    tester.view.physicalSize = surfaceSize * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // Tests run with the default target platform (Android), which is what
    // the notification settings screen checks for exact-alarm controls.

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          initialRouteProvider.overrideWithValue(initialRoute),
          sharedPreferencesProvider.overrideWithValue(_prefs!),
          initialSettingsProvider.overrideWithValue(_effectiveSettings),
          prayerCacheStoreProvider.overrideWithValue(InMemoryPrayerCacheStore()),
          notificationServiceProvider.overrideWithValue(_notifications),
          clockProvider.overrideWithValue(() => _now),
          nowProvider.overrideWithValue(_now),
          soundServiceProvider.overrideWithValue(_sound),
          hapticsServiceProvider.overrideWithValue(_haptics),
          onlineStatusProvider.overrideWith(
            (ref) => Stream<bool>.multi((controller) {
              controller.add(online);
            }),
          ),
          compassServiceProvider.overrideWithValue(_compass),
          shareServiceProvider.overrideWithValue(_share),
          locationServiceProvider.overrideWithValue(_locationService),
          cityRepositoryProvider.overrideWithValue(_cityRepository),
          appVersionProvider.overrideWith((ref) async => '1.0.0 (1)'),
        ],
        child: const SalatApp(),
      ),
    );
    await settle(tester, frames: frames);
    return harness;
  }
}


/// The style of the text rendered by [finder]. Works whether the finder
/// resolves to the app's localized `Text` wrapper or the Material `Text` that
/// it renders (e.g. `find.text` always matches the Material widget).
TextStyle? renderedTextStyle(WidgetTester tester, Finder finder) {
  final widget = tester.widget(finder);
  if (widget is Text) return widget.style;
  if (widget is lt.Text) return widget.style;
  throw StateError('Finder did not resolve to a Text widget: $widget');
}

/// Pumps frames until async providers and animations settle.
///
/// Uses explicit pumps rather than [WidgetTester.pumpAndSettle] so a single
/// repeating animation (progress indicator, ticker) never times out the test.
Future<void> settle(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// Unmounts the app so timers/subscriptions are disposed before the test ends.
Future<void> disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
}

/// Finds the first vertical [Scrollable], skipping horizontal ones such as
/// page views and segmented controls.
Finder verticalScrollable({Finder? within}) {
  final all = find.byType(Scrollable);
  final candidates = within == null
      ? all
      : find.descendant(of: within, matching: all);
  for (final element in candidates.evaluate()) {
    final widget = element.widget as Scrollable;
    if (widget.axisDirection == AxisDirection.down ||
        widget.axisDirection == AxisDirection.up) {
      return find.byWidget(widget);
    }
  }
  return candidates.first;
}

/// Drags the vertical scrollable until the target widget is built and visible.
Future<void> scrollTo(
  WidgetTester tester,
  Finder target, {
  Finder? scrollable,
  Finder? within,
  double delta = 320,
  int maxScrolls = 30,
}) async {
  final scrollFinder = scrollable ?? verticalScrollable(within: within);
  for (var i = 0; i < maxScrolls; i++) {
    if (target.evaluate().isNotEmpty) {
      await tester.ensureVisible(target.first);
      await tester.pump(const Duration(milliseconds: 50));
      return;
    }
    if (scrollFinder.evaluate().isEmpty) break;
    final state = tester.state<ScrollableState>(scrollFinder.first);
    final position = state.position;
    // Scroll down (content moves up) until the end is reached, then give up.
    if (position.pixels >= position.maxScrollExtent) break;
    await tester.drag(scrollFinder.first, Offset(0, -delta), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
  }
  // One last attempt in case it appeared on the final drag.
  if (target.evaluate().isNotEmpty) {
    await tester.ensureVisible(target.first);
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Scrolls the vertical scrollable back to the top.
Future<void> scrollToTop(
  WidgetTester tester, {
  Finder? scrollable,
  Finder? within,
  int maxScrolls = 30,
}) async {
  final scrollFinder = scrollable ?? verticalScrollable(within: within);
  for (var i = 0; i < maxScrolls; i++) {
    if (scrollFinder.evaluate().isEmpty) break;
    final state = tester.state<ScrollableState>(scrollFinder.first);
    final position = state.position;
    if (position.pixels <= 0) break;
    await tester.drag(scrollFinder.first, const Offset(0, 500), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Taps a widget after scrolling it into view.
Future<void> tapAt(WidgetTester tester, Finder finder, {Finder? scrollable}) async {
  await scrollTo(tester, finder, scrollable: scrollable);
  await tester.tap(finder.first);
  await settle(tester);
}
