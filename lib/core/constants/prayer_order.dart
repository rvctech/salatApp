class PrayerItem {
  final String key;
  final String name;
  final String arabic;

  const PrayerItem({
    required this.key,
    required this.name,
    required this.arabic,
  });
}

const List<PrayerItem> prayerOrder = [
  PrayerItem(key: 'Fajr', name: 'Fajr', arabic: 'الفجر'),
  PrayerItem(key: 'Sunrise', name: 'Sunrise', arabic: 'الشروق'),
  PrayerItem(key: 'Dhuhr', name: 'Dhuhr', arabic: 'الظهر'),
  PrayerItem(key: 'Asr', name: 'Asr', arabic: 'العصر'),
  PrayerItem(key: 'Maghrib', name: 'Maghrib', arabic: 'المغرب'),
  PrayerItem(key: 'Isha', name: 'Isha', arabic: 'العشاء'),
];

List<PrayerItem> get salahOrder =>
    prayerOrder.where((p) => p.key != 'Sunrise').toList();
