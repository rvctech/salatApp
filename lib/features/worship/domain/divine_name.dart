import 'package:flutter/foundation.dart';

import '../../../core/utils/calendar_date.dart';

/// One of the 99 Names of Allah (Asma ul-Husna).
@immutable
class DivineName {
  const DivineName({
    required this.id,
    required this.arabic,
    required this.transliteration,
    required this.meaning,
  });

  /// 1..99, in the traditional order.
  final int id;
  final String arabic;
  final String transliteration;
  final String meaning;

  /// Search by number, transliteration, meaning or Arabic text.
  bool matches(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return true;
    final q = trimmed.toLowerCase();
    return transliteration.toLowerCase().contains(q) ||
        meaning.toLowerCase().contains(q) ||
        arabic.contains(trimmed) ||
        id.toString() == q;
  }
}

/// The 99 Names of Allah, in order.
const List<DivineName> kDivineNames = [
  DivineName(
    id: 1,
    arabic: 'ٱلرَّحْمَٰنُ',
    transliteration: 'Ar-Rahman',
    meaning: 'The Most Merciful',
  ),
  DivineName(
    id: 2,
    arabic: 'ٱلرَّحِيمُ',
    transliteration: 'Ar-Rahim',
    meaning: 'The Especially Merciful',
  ),
  DivineName(
    id: 3,
    arabic: 'ٱلْمَلِكُ',
    transliteration: 'Al-Malik',
    meaning: 'The King, Owner of Dominion',
  ),
  DivineName(
    id: 4,
    arabic: 'ٱلْقُدُّوسُ',
    transliteration: 'Al-Quddus',
    meaning: 'The Absolutely Pure',
  ),
  DivineName(
    id: 5,
    arabic: 'ٱلسَّلَامُ',
    transliteration: 'As-Salam',
    meaning: 'The Source of Peace',
  ),
  DivineName(
    id: 6,
    arabic: 'ٱلْمُؤْمِنُ',
    transliteration: 'Al-Mu\'min',
    meaning: 'The Granter of Security',
  ),
  DivineName(
    id: 7,
    arabic: 'ٱلْمُهَيْمِنُ',
    transliteration: 'Al-Muhaymin',
    meaning: 'The Guardian, the Overseer',
  ),
  DivineName(
    id: 8,
    arabic: 'ٱلْعَزِيزُ',
    transliteration: 'Al-Aziz',
    meaning: 'The Almighty, the Invincible',
  ),
  DivineName(
    id: 9,
    arabic: 'ٱلْجَبَّارُ',
    transliteration: 'Al-Jabbar',
    meaning: 'The Compeller, the Restorer',
  ),
  DivineName(
    id: 10,
    arabic: 'ٱلْمُتَكَبِّرُ',
    transliteration: 'Al-Mutakabbir',
    meaning: 'The Supreme in Glory',
  ),
  DivineName(
    id: 11,
    arabic: 'ٱلْخَٰلِقُ',
    transliteration: 'Al-Khaliq',
    meaning: 'The Creator',
  ),
  DivineName(
    id: 12,
    arabic: 'ٱلْبَارِئُ',
    transliteration: 'Al-Bari',
    meaning: 'The Originator',
  ),
  DivineName(
    id: 13,
    arabic: 'ٱلْمُصَوِّرُ',
    transliteration: 'Al-Musawwir',
    meaning: 'The Fashioner of Forms',
  ),
  DivineName(
    id: 14,
    arabic: 'ٱلْغَفَّارُ',
    transliteration: 'Al-Ghaffar',
    meaning: 'The Constant Forgiver',
  ),
  DivineName(
    id: 15,
    arabic: 'ٱلْقَهَّارُ',
    transliteration: 'Al-Qahhar',
    meaning: 'The Subduer',
  ),
  DivineName(
    id: 16,
    arabic: 'ٱلْوَهَّابُ',
    transliteration: 'Al-Wahhab',
    meaning: 'The Giver of Gifts',
  ),
  DivineName(
    id: 17,
    arabic: 'ٱلرَّزَّاقُ',
    transliteration: 'Ar-Razzaq',
    meaning: 'The Constant Provider',
  ),
  DivineName(
    id: 18,
    arabic: 'ٱلْفَتَّاحُ',
    transliteration: 'Al-Fattah',
    meaning: 'The Opener, the Judge',
  ),
  DivineName(
    id: 19,
    arabic: 'ٱلْعَلِيمُ',
    transliteration: 'Al-Alim',
    meaning: 'The All-Knowing',
  ),
  DivineName(
    id: 20,
    arabic: 'ٱلْقَابِضُ',
    transliteration: 'Al-Qabid',
    meaning: 'The Withholder',
  ),
  DivineName(
    id: 21,
    arabic: 'ٱلْبَاسِطُ',
    transliteration: 'Al-Basit',
    meaning: 'The Extender',
  ),
  DivineName(
    id: 22,
    arabic: 'ٱلْخَافِضُ',
    transliteration: 'Al-Khafid',
    meaning: 'The Abaser',
  ),
  DivineName(
    id: 23,
    arabic: 'ٱلرَّافِعُ',
    transliteration: 'Ar-Rafi',
    meaning: 'The Exalter',
  ),
  DivineName(
    id: 24,
    arabic: 'ٱلْمُعِزُّ',
    transliteration: 'Al-Muizz',
    meaning: 'The Bestower of Honor',
  ),
  DivineName(
    id: 25,
    arabic: 'ٱلْمُذِلُّ',
    transliteration: 'Al-Mudhill',
    meaning: 'The Humiliator',
  ),
  DivineName(
    id: 26,
    arabic: 'ٱلسَّمِيعُ',
    transliteration: 'As-Sami',
    meaning: 'The All-Hearing',
  ),
  DivineName(
    id: 27,
    arabic: 'ٱلْبَصِيرُ',
    transliteration: 'Al-Basir',
    meaning: 'The All-Seeing',
  ),
  DivineName(
    id: 28,
    arabic: 'ٱلْحَكَمُ',
    transliteration: 'Al-Hakam',
    meaning: 'The Judge',
  ),
  DivineName(
    id: 29,
    arabic: 'ٱلْعَدْلُ',
    transliteration: 'Al-Adl',
    meaning: 'The Utterly Just',
  ),
  DivineName(
    id: 30,
    arabic: 'ٱللَّطِيفُ',
    transliteration: 'Al-Latif',
    meaning: 'The Most Gentle, the Subtle',
  ),
  DivineName(
    id: 31,
    arabic: 'ٱلْخَبِيرُ',
    transliteration: 'Al-Khabir',
    meaning: 'The All-Aware',
  ),
  DivineName(
    id: 32,
    arabic: 'ٱلْحَلِيمُ',
    transliteration: 'Al-Halim',
    meaning: 'The Most Forbearing',
  ),
  DivineName(
    id: 33,
    arabic: 'ٱلْعَظِيمُ',
    transliteration: 'Al-Azim',
    meaning: 'The Magnificent',
  ),
  DivineName(
    id: 34,
    arabic: 'ٱلْغَفُورُ',
    transliteration: 'Al-Ghafur',
    meaning: 'The Exceedingly Forgiving',
  ),
  DivineName(
    id: 35,
    arabic: 'ٱلشَّكُورُ',
    transliteration: 'Ash-Shakur',
    meaning: 'The Most Appreciative',
  ),
  DivineName(
    id: 36,
    arabic: 'ٱلْعَلِيُّ',
    transliteration: 'Al-Ali',
    meaning: 'The Most High',
  ),
  DivineName(
    id: 37,
    arabic: 'ٱلْكَبِيرُ',
    transliteration: 'Al-Kabir',
    meaning: 'The Most Great',
  ),
  DivineName(
    id: 38,
    arabic: 'ٱلْحَفِيظُ',
    transliteration: 'Al-Hafiz',
    meaning: 'The Preserver',
  ),
  DivineName(
    id: 39,
    arabic: 'ٱلْمُقِيتُ',
    transliteration: 'Al-Muqit',
    meaning: 'The Nourisher',
  ),
  DivineName(
    id: 40,
    arabic: 'ٱلْحَسِيبُ',
    transliteration: 'Al-Hasib',
    meaning: 'The Reckoner',
  ),
  DivineName(
    id: 41,
    arabic: 'ٱلْجَلِيلُ',
    transliteration: 'Al-Jalil',
    meaning: 'The Majestic',
  ),
  DivineName(
    id: 42,
    arabic: 'ٱلْكَرِيمُ',
    transliteration: 'Al-Karim',
    meaning: 'The Most Generous',
  ),
  DivineName(
    id: 43,
    arabic: 'ٱلرَّقِيبُ',
    transliteration: 'Ar-Raqib',
    meaning: 'The Watchful',
  ),
  DivineName(
    id: 44,
    arabic: 'ٱلْمُجِيبُ',
    transliteration: 'Al-Mujib',
    meaning: 'The Responsive',
  ),
  DivineName(
    id: 45,
    arabic: 'ٱلْوَاسِعُ',
    transliteration: 'Al-Wasi',
    meaning: 'The All-Encompassing',
  ),
  DivineName(
    id: 46,
    arabic: 'ٱلْحَكِيمُ',
    transliteration: 'Al-Hakim',
    meaning: 'The All-Wise',
  ),
  DivineName(
    id: 47,
    arabic: 'ٱلْوَدُودُ',
    transliteration: 'Al-Wadud',
    meaning: 'The Most Loving',
  ),
  DivineName(
    id: 48,
    arabic: 'ٱلْمَجِيدُ',
    transliteration: 'Al-Majid',
    meaning: 'The All-Glorious',
  ),
  DivineName(
    id: 49,
    arabic: 'ٱلْبَاعِثُ',
    transliteration: 'Al-Baith',
    meaning: 'The Resurrector',
  ),
  DivineName(
    id: 50,
    arabic: 'ٱلشَّهِيدُ',
    transliteration: 'Ash-Shahid',
    meaning: 'The All-Witnessing',
  ),
  DivineName(
    id: 51,
    arabic: 'ٱلْحَقُّ',
    transliteration: 'Al-Haqq',
    meaning: 'The Absolute Truth',
  ),
  DivineName(
    id: 52,
    arabic: 'ٱلْوَكِيلُ',
    transliteration: 'Al-Wakil',
    meaning: 'The Trustee',
  ),
  DivineName(
    id: 53,
    arabic: 'ٱلْقَوِيُّ',
    transliteration: 'Al-Qawiyy',
    meaning: 'The All-Strong',
  ),
  DivineName(
    id: 54,
    arabic: 'ٱلْمَتِينُ',
    transliteration: 'Al-Matin',
    meaning: 'The Firm, the Steadfast',
  ),
  DivineName(
    id: 55,
    arabic: 'ٱلْوَلِيُّ',
    transliteration: 'Al-Waliyy',
    meaning: 'The Protecting Friend',
  ),
  DivineName(
    id: 56,
    arabic: 'ٱلْحَمِيدُ',
    transliteration: 'Al-Hamid',
    meaning: 'The Praiseworthy',
  ),
  DivineName(
    id: 57,
    arabic: 'ٱلْمُحْصِي',
    transliteration: 'Al-Muhsi',
    meaning: 'The Counter',
  ),
  DivineName(
    id: 58,
    arabic: 'ٱلْمُبْدِئُ',
    transliteration: 'Al-Mubdi',
    meaning: 'The Originator',
  ),
  DivineName(
    id: 59,
    arabic: 'ٱلْمُعِيدُ',
    transliteration: 'Al-Muid',
    meaning: 'The Restorer',
  ),
  DivineName(
    id: 60,
    arabic: 'ٱلْمُحْيِي',
    transliteration: 'Al-Muhyi',
    meaning: 'The Giver of Life',
  ),
  DivineName(
    id: 61,
    arabic: 'ٱلْمُمِيتُ',
    transliteration: 'Al-Mumit',
    meaning: 'The Bringer of Death',
  ),
  DivineName(
    id: 62,
    arabic: 'ٱلْحَيُّ',
    transliteration: 'Al-Hayy',
    meaning: 'The Ever-Living',
  ),
  DivineName(
    id: 63,
    arabic: 'ٱلْقَيُّومُ',
    transliteration: 'Al-Qayyum',
    meaning: 'The Self-Subsisting',
  ),
  DivineName(
    id: 64,
    arabic: 'ٱلْوَاجِدُ',
    transliteration: 'Al-Wajid',
    meaning: 'The Self-Sufficient',
  ),
  DivineName(
    id: 65,
    arabic: 'ٱلْمَاجِدُ',
    transliteration: 'Al-Maajid',
    meaning: 'The Noble',
  ),
  DivineName(
    id: 66,
    arabic: 'ٱلْوَاحِدُ',
    transliteration: 'Al-Wahid',
    meaning: 'The One, Indivisible',
  ),
  DivineName(
    id: 67,
    arabic: 'ٱلْأَحَدُ',
    transliteration: 'Al-Ahad',
    meaning: 'The Unique, the Only One',
  ),
  DivineName(
    id: 68,
    arabic: 'ٱلصَّمَدُ',
    transliteration: 'As-Samad',
    meaning: 'The Eternal, upon Whom all depend',
  ),
  DivineName(
    id: 69,
    arabic: 'ٱلْقَادِرُ',
    transliteration: 'Al-Qadir',
    meaning: 'The Omnipotent',
  ),
  DivineName(
    id: 70,
    arabic: 'ٱلْمُقْتَدِرُ',
    transliteration: 'Al-Muqtadir',
    meaning: 'The All-Powerful',
  ),
  DivineName(
    id: 71,
    arabic: 'ٱلْمُقَدِّمُ',
    transliteration: 'Al-Muqaddim',
    meaning: 'The Expediter',
  ),
  DivineName(
    id: 72,
    arabic: 'ٱلْمُؤَخِّرُ',
    transliteration: 'Al-Muakhkhir',
    meaning: 'The Delayer',
  ),
  DivineName(
    id: 73,
    arabic: 'ٱلْأَوَّلُ',
    transliteration: 'Al-Awwal',
    meaning: 'The First',
  ),
  DivineName(
    id: 74,
    arabic: 'ٱلْآخِرُ',
    transliteration: 'Al-Akhir',
    meaning: 'The Last',
  ),
  DivineName(
    id: 75,
    arabic: 'ٱلظَّاهِرُ',
    transliteration: 'Az-Zahir',
    meaning: 'The Manifest',
  ),
  DivineName(
    id: 76,
    arabic: 'ٱلْبَاطِنُ',
    transliteration: 'Al-Batin',
    meaning: 'The Hidden',
  ),
  DivineName(
    id: 77,
    arabic: 'ٱلْوَالِي',
    transliteration: 'Al-Wali',
    meaning: 'The Sole Governor',
  ),
  DivineName(
    id: 78,
    arabic: 'ٱلْمُتَعَالِي',
    transliteration: 'Al-Mutaali',
    meaning: 'The Self-Exalted',
  ),
  DivineName(
    id: 79,
    arabic: 'ٱلْبَرُّ',
    transliteration: 'Al-Barr',
    meaning: 'The Source of Goodness',
  ),
  DivineName(
    id: 80,
    arabic: 'ٱلتَّوَابُ',
    transliteration: 'At-Tawwab',
    meaning: 'The Accepter of Repentance',
  ),
  DivineName(
    id: 81,
    arabic: 'ٱلْمُنْتَقِمُ',
    transliteration: 'Al-Muntaqim',
    meaning: 'The Avenger',
  ),
  DivineName(
    id: 82,
    arabic: 'ٱلْعَفُوُّ',
    transliteration: 'Al-Afuww',
    meaning: 'The Pardoner',
  ),
  DivineName(
    id: 83,
    arabic: 'ٱلرَّءُوفُ',
    transliteration: 'Ar-Rauf',
    meaning: 'The Most Kind',
  ),
  DivineName(
    id: 84,
    arabic: 'مَالِكُ ٱلْمُلْكِ',
    transliteration: 'Malik-ul-Mulk',
    meaning: 'Master of the Kingdom',
  ),
  DivineName(
    id: 85,
    arabic: 'ذُو ٱلْجَلَالِ وَٱلْإِكْرَامِ',
    transliteration: 'Dhul-Jalali-wal-Ikram',
    meaning: 'Lord of Majesty and Honor',
  ),
  DivineName(
    id: 86,
    arabic: 'ٱلْمُقْسِطُ',
    transliteration: 'Al-Muqsit',
    meaning: 'The Just One',
  ),
  DivineName(
    id: 87,
    arabic: 'ٱلْجَامِعُ',
    transliteration: 'Al-Jami',
    meaning: 'The Gatherer',
  ),
  DivineName(
    id: 88,
    arabic: 'ٱلْغَنِيُّ',
    transliteration: 'Al-Ghaniyy',
    meaning: 'The Self-Sufficient',
  ),
  DivineName(
    id: 89,
    arabic: 'ٱلْمُغْنِيُ',
    transliteration: 'Al-Mughni',
    meaning: 'The Enricher',
  ),
  DivineName(
    id: 90,
    arabic: 'ٱلْمَانِعُ',
    transliteration: 'Al-Mani',
    meaning: 'The Withholder',
  ),
  DivineName(
    id: 91,
    arabic: 'ٱلضَّارُّ',
    transliteration: 'Ad-Darr',
    meaning: 'The Creator of Harm',
  ),
  DivineName(
    id: 92,
    arabic: 'ٱلنَّافِعُ',
    transliteration: 'An-Nafi',
    meaning: 'The Benefactor',
  ),
  DivineName(
    id: 93,
    arabic: 'ٱلنُّورُ',
    transliteration: 'An-Nur',
    meaning: 'The Light',
  ),
  DivineName(
    id: 94,
    arabic: 'ٱلْهَادِي',
    transliteration: 'Al-Hadi',
    meaning: 'The Guide',
  ),
  DivineName(
    id: 95,
    arabic: 'ٱلْبَدِيعُ',
    transliteration: 'Al-Badi',
    meaning: 'The Incomparable',
  ),
  DivineName(
    id: 96,
    arabic: 'ٱلْبَاقِي',
    transliteration: 'Al-Baqi',
    meaning: 'The Everlasting',
  ),
  DivineName(
    id: 97,
    arabic: 'ٱلْوَارِثُ',
    transliteration: 'Al-Warith',
    meaning: 'The Inheritor',
  ),
  DivineName(
    id: 98,
    arabic: 'ٱلرَّشِيدُ',
    transliteration: 'Ar-Rashid',
    meaning: 'The Guide to the Right Path',
  ),
  DivineName(
    id: 99,
    arabic: 'ٱلصَّبُورُ',
    transliteration: 'As-Sabur',
    meaning: 'The Patient',
  ),
];

/// Number of names shown before "Show all 99 names" is tapped.
const int kDivineNamesPreviewCount = 9;

/// Deterministically picks the "Name of the day": the same day always shows
/// the same name, and successive days walk through the 99 names in order.
DivineName divineNameForDate(CalendarDate date) {
  final daysSinceEpoch =
      date.utcDateTime.difference(DateTime.utc(2026, 1, 1)).inDays;
  final index = ((daysSinceEpoch % kDivineNames.length) +
          kDivineNames.length) %
      kDivineNames.length;
  return kDivineNames[index];
}
