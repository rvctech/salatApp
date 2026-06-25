const _hijriMonthDays = [30, 29, 30, 29, 30, 29, 30, 29, 30, 29, 30, 29];
const _hijriMonthNames = [
  'Muharram', 'Safar', 'Rabi\' I', 'Rabi\' II',
  'Jumada I', 'Jumada II', 'Rajab', 'Sha\'ban',
  'Ramadan', 'Shawwal', 'Dhu\'l-Qi\'dah', 'Dhu\'l-Hijjah',
];

bool _isHijriLeapYear(int year) {
  const leaps = {2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29};
  return leaps.contains(year % 30);
}

int _hijriMonthLength(int month, int year) {
  if (month == 12) return _isHijriLeapYear(year) ? 30 : 29;
  return _hijriMonthDays[month - 1];
}

int _hijriToDays(int day, int month, int year) {
  const cycleDays = 19 * 354 + 11 * 355;
  int cycles = (year - 1) ~/ 30;
  int days = cycles * cycleDays;
  for (int y = 1; y <= (year - 1) % 30; y++) {
    days += _isHijriLeapYear(y) ? 355 : 354;
  }
  for (int m = 1; m < month; m++) {
    days += _hijriMonthLength(m, year);
  }
  return days + day;
}

(int day, int month, int year) _daysToHijri(int total) {
  int year = 1;
  while (true) {
    int yrDays = _isHijriLeapYear(year) ? 355 : 354;
    if (total <= yrDays) break;
    total -= yrDays;
    year++;
  }
  int month = 1;
  while (true) {
    int mDays = _hijriMonthLength(month, year);
    if (total <= mDays) break;
    total -= mDays;
    month++;
  }
  return (total, month, year);
}

String adjustedHijri(String dayStr, String monthEn, String yearStr, int offset) {
  if (offset == 0) return '$dayStr $monthEn $yearStr';
  final day = int.tryParse(dayStr) ?? 1;
  final year = int.tryParse(yearStr) ?? 1446;
  final monthIdx = _hijriMonthNames.indexOf(monthEn) + 1;
  final month = monthIdx > 0 ? monthIdx : 1;
  final total = _hijriToDays(day, month, year) + offset;
  if (total < 1) return '1 Muharram 1';
  final (adjDay, adjMonth, adjYear) = _daysToHijri(total);
  return '$adjDay ${_hijriMonthNames[adjMonth - 1]} $adjYear';
}
