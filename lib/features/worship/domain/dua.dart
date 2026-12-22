import 'package:flutter/foundation.dart';

/// Occasions used to filter the daily duas (mirrors the reference site).
const List<String> kDuaOccasions = [
  'Morning',
  'Evening',
  'After Prayer',
  'Daily Life',
];

/// A dua from the curated collection. All text is bundled offline.
@immutable
class DuaItem {
  const DuaItem({
    required this.id,
    required this.categories,
    required this.arabic,
    required this.transliteration,
    required this.translation,
    required this.reference,
    this.repeat,
  });

  final String id;
  final List<String> categories;
  final String arabic;
  final String transliteration;
  final String translation;
  final String reference;

  /// Optional repetition count shown as a badge, e.g. `3x` or `7x`.
  final String? repeat;

  /// Free-text search across the Arabic, transliteration, translation,
  /// reference and categories. Case-insensitive for Latin text.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return transliteration.toLowerCase().contains(q) ||
        translation.toLowerCase().contains(q) ||
        arabic.contains(query.trim()) ||
        reference.toLowerCase().contains(q) ||
        categories.any((c) => c.toLowerCase().contains(q));
  }
}

/// 15 daily duas (Morning, Evening, After Prayer, Daily Life).
const List<DuaItem> kDuas = [
  DuaItem(
    id: 'morning-sovereignty',
    categories: ['Morning'],
    arabic: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    transliteration: 'Asbahna wa asbahal-mulku lillah, wal-hamdu lillah, la ilaha illallah wahdahu la sharika lah',
    translation: 'We have reached the morning, and sovereignty belongs to Allah. Praise be to Allah. None is worthy of worship but Allah alone, without partner.',
    reference: 'Sahih Muslim',
  ),
  DuaItem(
    id: 'morning-bika',
    categories: ['Morning'],
    arabic: 'اللَّهُمَّ بِكَ أَصْبَحْنَا وَبِكَ أَمْسَيْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ',
    transliteration: 'Allahumma bika asbahna, wa bika amsayna, wa bika nahya, wa bika namutu, wa ilaykan-nushur',
    translation: 'O Allah, by You we enter the morning and by You we enter the evening. By You we live and by You we die, and to You is the resurrection.',
    reference: 'Jami\' at-Tirmidhi',
  ),
  DuaItem(
    id: 'morning-knowledge',
    categories: ['Morning'],
    arabic: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا وَرِزْقًا طَيِّبًا وَعَمَلًا مُتَقَبَّلًا',
    transliteration: 'Allahumma inni as\'aluka \'ilman nafi\'an, wa rizqan tayyiban, wa \'amalan mutaqabbalal',
    translation: 'O Allah, I ask You for beneficial knowledge, wholesome provision, and accepted deeds.',
    reference: 'Sunan Ibn Majah',
  ),
  DuaItem(
    id: 'contentment',
    categories: ['Morning', 'Evening'],
    arabic: 'رَضِيتُ بِاللَّهِ رَبًّا وَبِالْإِسْلَامِ دِينًا وَبِمُحَمَّدٍ نَبِيًّا',
    transliteration: 'Raditu billahi rabban, wa bil-islami dinan, wa bi Muhammadin nabiyya',
    translation: 'I am pleased with Allah as my Lord, Islam as my religion, and Muhammad as my Prophet.',
    reference: 'Sunan Abi Dawud',
    repeat: '3x',
  ),
  DuaItem(
    id: 'evening-bika',
    categories: ['Evening'],
    arabic: 'اللَّهُمَّ بِكَ أَمْسَيْنَا وَبِكَ أَصْبَحْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ وَإِلَيْكَ الْمَصِيرُ',
    transliteration: 'Allahumma bika amsayna, wa bika asbahna, wa bika nahya, wa bika namutu, wa ilaykal-masir',
    translation: 'O Allah, by You we enter the evening and by You we enter the morning. By You we live and by You we die, and to You is the final return.',
    reference: 'Jami\' at-Tirmidhi',
  ),
  DuaItem(
    id: 'sufficient',
    categories: ['Morning', 'Evening'],
    arabic: 'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
    transliteration: 'Hasbiyallahu la ilaha illa huwa, \'alayhi tawakkaltu, wa huwa rabbul-\'arshil-\'azim',
    translation: 'Allah is sufficient for me. None is worthy of worship but Him. In Him I put my trust, and He is the Lord of the Mighty Throne.',
    reference: 'Sunan Abi Dawud',
    repeat: '7x',
  ),
  DuaItem(
    id: 'after-salah-salam',
    categories: ['After Prayer'],
    arabic: 'أَسْتَغْفِرُ اللَّهَ، أَسْتَغْفِرُ اللَّهَ، أَسْتَغْفِرُ اللَّهَ، اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
    transliteration: 'Astaghfirullah (3x). Allahumma antas-salam, wa minkas-salam, tabarakta ya dhal-jalali wal-ikram',
    translation: 'I seek Allah\'s forgiveness (3x). O Allah, You are Peace and from You is peace. Blessed are You, O Possessor of Majesty and Honor.',
    reference: 'Sahih Muslim',
  ),
  DuaItem(
    id: 'after-salah-help',
    categories: ['After Prayer'],
    arabic: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
    transliteration: 'Allahumma a\'inni \'ala dhikrika, wa shukrika, wa husni \'ibadatik',
    translation: 'O Allah, help me to remember You, to thank You, and to worship You in the best manner.',
    reference: 'Sunan Abi Dawud',
  ),
  DuaItem(
    id: 'before-eating',
    categories: ['Daily Life'],
    arabic: 'بِسْمِ اللَّهِ',
    transliteration: 'Bismillah',
    translation: 'In the name of Allah. (If forgotten at the start, say: Bismillahi awwalahu wa akhirahu.)',
    reference: 'Jami\' at-Tirmidhi',
  ),
  DuaItem(
    id: 'after-eating',
    categories: ['Daily Life'],
    arabic: 'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ',
    transliteration: 'Alhamdu lillahilladhi at\'amana, wa saqana, wa ja\'alana muslimin',
    translation: 'Praise be to Allah who fed us, gave us drink, and made us Muslims.',
    reference: 'Sunan Abi Dawud',
  ),
  DuaItem(
    id: 'leaving-home',
    categories: ['Daily Life'],
    arabic: 'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    transliteration: 'Bismillahi tawakkaltu \'alallah, wa la hawla wa la quwwata illa billah',
    translation: 'In the name of Allah, I place my trust in Allah; there is no power nor might except with Allah.',
    reference: 'Sunan Abi Dawud',
  ),
  DuaItem(
    id: 'sleep',
    categories: ['Daily Life'],
    arabic: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
    transliteration: 'Bismika Allahumma amutu wa ahya',
    translation: 'In Your name, O Allah, I die and I live.',
    reference: 'Sahih al-Bukhari',
  ),
  DuaItem(
    id: 'waking',
    categories: ['Daily Life'],
    arabic: 'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',
    transliteration: 'Alhamdu lillahilladhi ahyana ba\'da ma amatana, wa ilayhin-nushur',
    translation: 'Praise be to Allah who gave us life after death, and to Him is the resurrection.',
    reference: 'Sahih al-Bukhari',
  ),
  DuaItem(
    id: 'entering-masjid',
    categories: ['Daily Life'],
    arabic: 'اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ',
    transliteration: 'Allahummaftah li abwaba rahmatik',
    translation: 'O Allah, open for me the doors of Your mercy.',
    reference: 'Sahih Muslim',
  ),
  DuaItem(
    id: 'leaving-masjid',
    categories: ['Daily Life'],
    arabic: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ',
    transliteration: 'Allahumma inni as\'aluka min fadlik',
    translation: 'O Allah, I ask You of Your bounty.',
    reference: 'Sahih Muslim',
  ),
];
