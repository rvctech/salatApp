/// App-wide constants.
library;

const String kAppName = 'Salat';
const String kAppTagline = 'Prayer times, Qibla & Hijri calendar';
const String kAppVersionFallback = '1.0.0';

/// Coordinates of the Kaaba in Makkah (used for Qibla direction only).
const double kKaabaLatitude = 21.422487;
const double kKaabaLongitude = 39.826206;

/// Mean Earth radius in metres (haversine distance).
const double kEarthRadiusMeters = 6371000;

/// Number of days of prayer reminders scheduled ahead.
///
/// Kept at 10 days so the worst case (5 prayers × 10 days = 50 pending
/// notifications) stays safely below iOS's 64 pending-notification limit.
const int kNotificationHorizonDays = 10;

/// Safety margin: reminders that would fire within this window while
/// scheduling are skipped (they would be late or duplicate an immediate one).
const Duration kNotificationScheduleLead = Duration(seconds: 5);

/// Max number of saved (non-active) locations.
const int kMaxSavedLocations = 8;

/// Upper bound on cached prayer-day rows before old entries are pruned.
const int kPrayerCacheMaxRows = 4000;

/// Smallest and largest supported Hijri date adjustment in days.
const int kMinHijriOffset = -2;
const int kMaxHijriOffset = 2;

/// Notification IDs for transient notifications (never collide with
/// scheduled reminder IDs, which stay below 10 million).
const int kTestNotificationId = 2000000001;
const int kNotificationIdOffset = 0;

/// Android notification channel IDs. Channel settings are immutable once
/// created, so each reminder style — and each alert sound — gets its own
/// channel. The ping/adhan channels use versioned ids so installs from older
/// builds pick up the new custom sounds.
const String kChannelPing = 'salat_reminders_ping_v1';
const String kChannelAdhan = 'salat_reminders_adhan_v1';
const String kChannelVibrate = 'salat_reminders_vibrate';
const String kChannelSilent = 'salat_reminders_silent';

/// Raw resource names (`android/app/src/main/res/raw/<name>`).
const String kRawSoundPing = 'ping';
const String kRawSoundAdhanShort = 'adhan_short';
const String kRawSoundAdhanFull = 'adhan_full';

/// Sound file names bundled in the iOS app (see `ios/Runner/`).
const String kIosSoundPing = 'ping.wav';
const String kIosSoundAdhanShort = 'adhan_short.caf';
const String kIosSoundAdhanFull = 'adhan_full.caf';

/// Reciter/recording used for both the short and full adhan alert sounds.
///
/// The [classic] voice keeps the original file names (`adhan_short` /
/// `adhan_full`) so existing installs and channels are unaffected. Every
/// voice gets its own Android channel per length because channel sound
/// settings are immutable once a channel is created.
enum AdhanVoice {
  classic(
    'classic',
    'Classic',
    'The original Salat recording.',
    shortAsset: 'sounds/adhan_short.mp3',
    fullAsset: 'sounds/adhan_full.mp3',
    rawShort: kRawSoundAdhanShort,
    rawFull: kRawSoundAdhanFull,
    iosShort: kIosSoundAdhanShort,
    iosFull: kIosSoundAdhanFull,
  ),
  beautiful(
    'beautiful',
    'Beautiful Adhan',
    'A sung, melodic adhan (CC0 recording).',
    shortAsset: 'sounds/adhan_beautiful_short.mp3',
    fullAsset: 'sounds/adhan_beautiful_full.mp3',
    rawShort: 'adhan_beautiful_short',
    rawFull: 'adhan_beautiful_full',
    iosShort: 'adhan_beautiful_short.caf',
    iosFull: 'adhan_beautiful_full.caf',
  ),
  sabah(
    'sabah',
    'Sabah Fakhry',
    'The traditional public-domain recording — slow and stately.',
    shortAsset: 'sounds/adhan_sabah_short.mp3',
    fullAsset: 'sounds/adhan_sabah_full.mp3',
    rawShort: 'adhan_sabah_short',
    rawFull: 'adhan_sabah_full',
    iosShort: 'adhan_sabah_short.caf',
    iosFull: 'adhan_sabah_full.caf',
  );

  const AdhanVoice(
    this.id,
    this.label,
    this.description, {
    required this.shortAsset,
    required this.fullAsset,
    required this.rawShort,
    required this.rawFull,
    required this.iosShort,
    required this.iosFull,
  });

  /// Stable identifier persisted in settings.
  final String id;
  final String label;
  final String description;

  /// Bundled asset path played for in-app previews of the short clip.
  final String shortAsset;

  /// Bundled asset path played for in-app previews of the full adhan.
  final String fullAsset;

  /// Android raw resource name for the short clip / full adhan.
  final String rawShort;
  final String rawFull;

  /// iOS bundle file name for the short clip / full adhan.
  final String iosShort;
  final String iosFull;

  /// Android channel id for this voice (one per length: channel sound
  /// settings are immutable after creation).
  String channelId({required bool full}) =>
      'salat_reminders_adhan_${id}_${full ? 'full' : 'short'}_v1';

  static AdhanVoice fromId(String? id) => values.firstWhere(
    (voice) => voice.id == id,
    orElse: () => AdhanVoice.classic,
  );
}

/// Source attribution shown in About and the city picker.
const String kGeoNamesAttribution =
    'City data from GeoNames (https://www.geonames.org/), licensed under '
    'CC BY 4.0. Bundled offline; no city search requests leave your device.';

const String kEngineAttribution =
    'Prayer times are computed on-device with the open-source '
    'prayer_time_plus engine.';

const String kFontsAttribution =
    'Plus Jakarta Sans, Space Grotesk, Amiri, Inter, Poppins, Montserrat, '
    'Oswald, Playfair Display, Lato, Raleway, Nunito, Rubik, Bebas Neue, '
    'Playpen Sans and Patrick Hand are bundled under the SIL Open Font '
    'License 1.1.';
