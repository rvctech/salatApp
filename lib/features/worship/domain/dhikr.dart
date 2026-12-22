import 'package:flutter/foundation.dart';

/// A dhikr phrase for the counter, with its default target.
@immutable
class DhikrItem {
  const DhikrItem({
    required this.id,
    required this.arabic,
    required this.transliteration,
    required this.target,
  });

  final String id;
  final String arabic;
  final String transliteration;
  final int target;
}

/// The six dhikr phrases offered by the reference site's counter.
const List<DhikrItem> kDhikrItems = [
  DhikrItem(
    id: 'subhan',
    arabic: 'سُبْحَانَ ٱللَّٰهِ',
    transliteration: 'SubhanAllah',
    target: 33,
  ),
  DhikrItem(
    id: 'hamd',
    arabic: 'ٱلْحَمْدُ لِلَّٰهِ',
    transliteration: 'Alhamdulillah',
    target: 33,
  ),
  DhikrItem(
    id: 'akbar',
    arabic: 'ٱللَّٰهُ أَكْبَر',
    transliteration: 'Allahu Akbar',
    target: 34,
  ),
  DhikrItem(
    id: 'istighfar',
    arabic: 'أَسْتَغْفِرُ ٱللَّٰه',
    transliteration: 'Astaghfirullah',
    target: 100,
  ),
  DhikrItem(
    id: 'tahlil',
    arabic: 'لَا إِلَٰهَ إِلَّا ٱللَّٰه',
    transliteration: 'La ilaha illa Allah',
    target: 100,
  ),
  DhikrItem(
    id: 'hawla',
    arabic: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّٰه',
    transliteration: 'La hawla wa la quwwata illa billah',
    target: 100,
  ),
];

/// Preset targets offered in the counter (the user can also type a custom one).
const List<int> kDhikrTargetOptions = [33, 100, 500, 1000, 5000, 10000];

const int kDhikrMinTarget = 1;
const int kDhikrMaxTarget = 100000;

DhikrItem? dhikrById(String id) {
  for (final item in kDhikrItems) {
    if (item.id == id) return item;
  }
  return null;
}
