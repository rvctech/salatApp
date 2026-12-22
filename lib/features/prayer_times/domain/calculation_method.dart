import 'package:prayer_time_plus/prayer_time_plus.dart' as ptp;

/// A prayer-time calculation convention exposed in Settings.
///
/// The actual astronomical engine lives behind [PrayerCalculator]; this list
/// only describes the documented conventions so the UI can explain them.
class CalculationMethodOption {
  const CalculationMethodOption({
    required this.id,
    required this.name,
    required this.organization,
    required this.fajrIshaSummary,
    required this.description,
    required this.preset,
  });

  /// Stable identifier persisted in settings and included in cache keys.
  final String id;
  final String name;
  final String organization;

  /// Short summary shown in the picker, e.g. `Fajr 18° · Isha 17°`.
  final String fajrIshaSummary;
  final String description;
  final ptp.CalculationMethod preset;
}

/// Provisional default for the Kenya launch: Muslim World League (18°/17°).
const String kDefaultCalculationMethodId = 'mwl';

const List<CalculationMethodOption> kCalculationMethods = [
  CalculationMethodOption(
    id: 'mwl',
    name: 'Muslim World League',
    organization: 'Muslim World League (MWL)',
    fajrIshaSummary: 'Fajr 18° · Isha 17°',
    description:
        'Widely used around the world, including East Africa. Fajr is when '
        'the sun is 18° below the horizon and Isha at 17°. Provisional default '
        'for the Kenya launch; confirm the preferred local convention before '
        'release.',
    preset: ptp.CalculationMethod.muslimWorldLeague,
  ),
  CalculationMethodOption(
    id: 'egypt',
    name: 'Egyptian General Authority',
    organization: 'Egyptian General Authority of Survey',
    fajrIshaSummary: 'Fajr 19.5° · Isha 17.5°',
    description:
        'Used in Egypt and parts of Africa and the Middle East. Fajr 19.5°, '
        'Isha 17.5°.',
    preset: ptp.CalculationMethod.egyptian,
  ),
  CalculationMethodOption(
    id: 'karachi',
    name: 'University of Karachi',
    organization: 'University of Islamic Sciences, Karachi',
    fajrIshaSummary: 'Fajr 18° · Isha 18°',
    description:
        'Used in Pakistan, India, Bangladesh, Afghanistan and by some '
        'communities in East Africa. Fajr 18°, Isha 18°.',
    preset: ptp.CalculationMethod.karachi,
  ),
  CalculationMethodOption(
    id: 'makkah',
    name: 'Umm al-Qura, Makkah',
    organization: 'Umm al-Qura University, Makkah',
    fajrIshaSummary: 'Fajr 18.5° · Isha 90 min after Maghrib',
    description:
        'Used in Saudi Arabia and parts of the Gulf. Fajr is 18.5°; Isha is '
        'a fixed interval of 90 minutes after Maghrib (120 minutes during '
        'Ramadan for locations in Saudi Arabia).',
    preset: ptp.CalculationMethod.ummAlQura,
  ),
  CalculationMethodOption(
    id: 'isna',
    name: 'ISNA (North America)',
    organization: 'Islamic Society of North America',
    fajrIshaSummary: 'Fajr 15° · Isha 15°',
    description:
        'Commonly used in North America. Both Fajr and Isha use a 15° '
        'twilight angle.',
    preset: ptp.CalculationMethod.northAmerica,
  ),
  CalculationMethodOption(
    id: 'dubai',
    name: 'Dubai',
    organization: 'Dubai Islamic Affairs',
    fajrIshaSummary: 'Fajr 18° · Isha 17°',
    description: 'Used in Dubai, United Arab Emirates. Fajr 18°, Isha 17°.',
    preset: ptp.CalculationMethod.dubai,
  ),
  CalculationMethodOption(
    id: 'qatar',
    name: 'Qatar',
    organization: 'Qatar Calendar House',
    fajrIshaSummary: 'Fajr 18° · Isha 90 min after Maghrib',
    description:
        'Used in Qatar. Fajr 18°; Maghrib is sunset plus 2 minutes and Isha '
        'is 90 minutes after Maghrib.',
    preset: ptp.CalculationMethod.qatar,
  ),
  CalculationMethodOption(
    id: 'kuwait',
    name: 'Kuwait',
    organization: 'Kuwait Awqaf Ministry',
    fajrIshaSummary: 'Fajr 18° · Isha 17.5°',
    description: 'Used in Kuwait. Fajr 18°, Isha 17.5°.',
    preset: ptp.CalculationMethod.kuwait,
  ),
  CalculationMethodOption(
    id: 'turkey',
    name: 'Diyanet (Türkiye)',
    organization: 'Diyanet İşleri Başkanlığı',
    fajrIshaSummary: 'Fajr 18° · Isha 16.93°',
    description:
        'Used by the Turkish religious authority. Fajr 18°, Isha 16.93°, '
        'with the authority’s standard minute offsets.',
    preset: ptp.CalculationMethod.turkey,
  ),
  CalculationMethodOption(
    id: 'sudan',
    name: 'Sudan',
    organization: 'Sudanese Ministry of Guidance',
    fajrIshaSummary: 'Fajr 18.12° · Isha 17.88°',
    description:
        'Used in Sudan. Fajr 18.12°, Isha 17.88°, with the method’s standard '
        'offsets.',
    preset: ptp.CalculationMethod.sudan,
  ),
  CalculationMethodOption(
    id: 'morocco',
    name: 'Morocco (Habous)',
    organization: 'Ministry of Endowments and Islamic Affairs',
    fajrIshaSummary: 'Fajr 19.09° · Isha 17°',
    description:
        'Used in Morocco. Fajr 19.09°, Isha 17°, with the authority’s '
        'standard offsets.',
    preset: ptp.CalculationMethod.morocco,
  ),
  CalculationMethodOption(
    id: 'algeria',
    name: 'Algeria',
    organization: 'Ministry of Religious Affairs, Algeria',
    fajrIshaSummary: 'Fajr 18° · Isha 17°',
    description:
        'Used in Algeria. Fajr 18°, Isha 17°, with the authority’s standard '
        'offsets.',
    preset: ptp.CalculationMethod.algeria,
  ),
  CalculationMethodOption(
    id: 'tunisia',
    name: 'Tunisia',
    organization: 'Ministry of Religious Affairs, Tunisia',
    fajrIshaSummary: 'Fajr 18° · Isha 18°',
    description:
        'Used in Tunisia. Fajr 18°, Isha 18°, with the authority’s standard '
        'offsets.',
    preset: ptp.CalculationMethod.tunisia,
  ),
  CalculationMethodOption(
    id: 'jordan',
    name: 'Jordan',
    organization: 'Ministry of Awqaf, Jordan',
    fajrIshaSummary: 'Fajr 18.12° · Isha 17.975°',
    description: 'Used in Jordan. Fajr 18.12°, Isha 17.975°.',
    preset: ptp.CalculationMethod.jordan,
  ),
  CalculationMethodOption(
    id: 'malaysia',
    name: 'Malaysia (JAKIM)',
    organization: 'Department of Islamic Development Malaysia',
    fajrIshaSummary: 'Fajr 20° · Isha 18°',
    description:
        'Used in Malaysia and several Southeast Asian countries. Fajr 20°, '
        'Isha 18°, with the method’s standard offsets.',
    preset: ptp.CalculationMethod.malaysia,
  ),
  CalculationMethodOption(
    id: 'indonesia',
    name: 'Indonesia (Kemenag)',
    organization: 'Ministry of Religious Affairs, Indonesia',
    fajrIshaSummary: 'Fajr 20° · Isha 18°',
    description:
        'Used in Indonesia. Fajr 20°, Isha 18°, with the authority’s '
        'standard offsets.',
    preset: ptp.CalculationMethod.indonesia,
  ),
  CalculationMethodOption(
    id: 'uoif',
    name: 'UOIF (France)',
    organization: 'Union of Islamic Organisations of France',
    fajrIshaSummary: 'Fajr 12° · Isha 12°',
    description:
        'Used by UOIF-affiliated mosques in France. Both Fajr and Isha use a '
        '12° twilight angle, with the method’s standard offsets.',
    preset: ptp.CalculationMethod.uoif,
  ),
];

final Map<String, CalculationMethodOption> _methodsById = {
  for (final method in kCalculationMethods) method.id: method,
};

CalculationMethodOption calculationMethodById(String id) =>
    _methodsById[id] ?? _methodsById[kDefaultCalculationMethodId]!;

bool isKnownCalculationMethod(String id) => _methodsById.containsKey(id);
