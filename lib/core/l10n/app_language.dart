import 'arabic_strings.dart';

/// Interface languages bundled with the app. English and Arabic are both
/// complete offline: the Arabic catalogue is compiled into the app, so
/// switching needs no download.
enum AppLanguage {
  english('en', 'English', 'English'),
  arabic('ar', 'العربية', 'Arabic');

  const AppLanguage(this.code, this.nativeName, this.englishName);

  /// Stored in settings (`languageCode`) and passed to `MaterialApp.locale`.
  final String code;

  /// The language's own name, always shown in that language.
  final String nativeName;

  /// English name used in descriptions.
  final String englishName;

  bool get isArabic => this == AppLanguage.arabic;

  /// Right-to-left interface for Arabic; left-to-right for English.
  bool get isRtl => isArabic;

  static AppLanguage fromCode(String? code) =>
      code == 'ar' ? AppLanguage.arabic : AppLanguage.english;

  static bool isSupported(String? code) => code == 'en' || code == 'ar';
}

AppLanguage _currentLanguage = AppLanguage.english;

/// The language currently displayed. Updated by `SalatApp` whenever the
/// setting changes; allows plain functions (prayer names, date formatting,
/// painters) to translate without a `BuildContext`.
AppLanguage get currentAppLanguage => _currentLanguage;

void setCurrentAppLanguage(AppLanguage language) {
  _currentLanguage = language;
}

/// Optional hook used by the string-collection test to record every UI string
/// that passes through the translation layer. `null` in production.
void Function(String text)? untranslatedCollector;

final Map<String, RegExp> _templateRegexCache = {};

RegExp _regexForTemplate(String pattern) {
  return _templateRegexCache.putIfAbsent(pattern, () {
    final buffer = StringBuffer('^');
    var rest = pattern;
    while (true) {
      final start = rest.indexOf('{');
      if (start < 0) {
        buffer.write(RegExp.escape(rest));
        break;
      }
      buffer.write(RegExp.escape(rest.substring(0, start)));
      final end = rest.indexOf('}', start);
      if (end < 0) {
        buffer.write(RegExp.escape(rest.substring(start)));
        break;
      }
      final index = rest.substring(start + 1, end);
      if (int.tryParse(index) == null) {
        buffer.write(RegExp.escape(rest.substring(start, end + 1)));
      } else {
        buffer.write('(.+?)');
      }
      rest = rest.substring(end + 1);
    }
    buffer.write(r'$');
    return RegExp(buffer.toString(), dotAll: true);
  });
}

String _fillTemplate(
  String template,
  RegExpMatch match,
  AppLanguage language,
) {
  final buffer = StringBuffer();
  var rest = template;
  while (true) {
    final start = rest.indexOf('{');
    if (start < 0) {
      buffer.write(rest);
      break;
    }
    buffer.write(rest.substring(0, start));
    final end = rest.indexOf('}', start);
    if (end < 0) {
      buffer.write(rest.substring(start));
      break;
    }
    final index = int.tryParse(rest.substring(start + 1, end));
    if (index == null || index + 1 >= match.groupCount + 1) {
      buffer.write(rest.substring(start, end + 1));
    } else {
      // Runtime values can be labels themselves (e.g. `until Dhuhr`, `Fajr 5:10
      // AM`), so translate the captured part before inserting it.
      buffer.write(
        translateText(
          match.group(index + 1) ?? '',
          language,
          collect: false,
        ),
      );
    }
    rest = rest.substring(end + 1);
  }
  return buffer.toString();
}

/// Replaces standalone Latin tokens (weekdays, months, prayer names, compass
/// letters, AM/PM, units) inside a string that has no exact or template entry.
String _applyTokens(String source, AppLanguage language) {
  var result = source;
  for (final entry in _tokensByLength) {
    final key = entry.key;
    if (!result.contains(key)) continue;
    final escaped = RegExp.escape(key);
    final pattern = RegExp('(^|[^A-Za-z])$escaped(?=\$|[^A-Za-z])');
    result = result.replaceAllMapped(
      pattern,
      (match) => '${match.group(1) ?? ''}${entry.value}',
    );
  }
  return result;
}

final List<MapEntry<String, String>> _tokensByLength = () {
  final entries = kArabicTokens.entries.toList()
    ..sort((a, b) => b.key.length.compareTo(a.key.length));
  return entries;
}();

/// Translates an English UI [source] string into [language].
///
/// Resolution order: exact catalogue entry, placeholder template (for strings
/// with runtime values such as city names or counts), standalone-token
/// replacement, then the original English text as a safe fallback so an
/// untranslated label can never break the UI.
String translateText(
  String source,
  AppLanguage language, {
  bool collect = true,
}) {
  if (source.isEmpty) return source;
  if (language == AppLanguage.english) {
    if (collect) untranslatedCollector?.call(source);
    return source;
  }
  final exact = kArabicStrings[source];
  if (exact != null) return exact;
  for (final (pattern, template) in kArabicTemplates) {
    final match = _regexForTemplate(pattern).firstMatch(source);
    if (match != null) {
      final result = _applyTokens(
        _fillTemplate(template, match, language),
        language,
      );
      // A generic template that changes nothing is a miss: fall through to
      // token replacement / the collector so untranslated text is visible.
      if (result != source) return result;
      break;
    }
  }
  final tokenized = _applyTokens(source, language);
  if (tokenized != source) return tokenized;
  if (collect) untranslatedCollector?.call(source);
  return source;
}

/// Translates [source] into the language currently displayed.
String tr(String source) => translateText(source, _currentLanguage);
