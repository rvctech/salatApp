import 'package:flutter/foundation.dart';

/// Bundled typefaces the user can choose for the app. Every family ships
/// inside the app as static TTF assets, so switching fonts needs no network —
/// and the Arabic face is always Amiri.
enum AppFontCategory {
  sansSerif('Sans-serif'),
  display('Display'),
  serif('Serif'),
  handwritten('Handwritten');

  const AppFontCategory(this.label);
  final String label;
}

/// One bundled, selectable typeface.
@immutable
class AppFont {
  const AppFont({
    required this.id,
    required this.name,
    required this.family,
    required this.category,
    required this.description,
    this.tracking = 0,
    this.weights = const [400, 500, 600, 700],
  });

  /// Stable identifier persisted in settings and used in widgets keys.
  final String id;

  /// Human-readable name shown in the picker.
  final String name;

  /// Font family name registered in `pubspec.yaml`.
  final String family;

  final AppFontCategory category;
  final String description;

  /// Extra letter spacing (logical pixels) added to display/headline styles
  /// when this face is the active display font. Condensed faces need a little
  /// air; serif faces read better slightly tightened.
  final double tracking;

  /// Static weights bundled under `assets/fonts/<family>-<weight>.ttf`.
  final List<int> weights;

  /// Path prefix of the bundled font files for this family.
  String get assetPrefix => 'assets/fonts/$family';
}

/// Default Salat Signature pairing: Space Grotesk for display, Plus Jakarta
/// Sans for body text.
const String kDefaultDisplayFontId = 'spaceGrotesk';
const String kDefaultBodyFontId = 'plusJakartaSans';

/// Name of the default pairing shown in the Fonts picker.
const String kSalatSignatureName = 'Salat Signature';

/// Arabic text always uses Amiri, whatever Latin font is selected.
const String kArabicFontFamily = 'Amiri';

/// Font id used when the interface language is Arabic: the whole UI is set in
/// bundled Amiri so Arabic text never depends on system fonts being present.
const String kArabicFontId = 'amiri';

/// Amiri as a catalog entry. It is not offered in the Fonts picker (where it
/// is always available for Arabic text), only used for the Arabic interface.
const AppFont kAmiriFont = AppFont(
  id: kArabicFontId,
  name: 'Amiri',
  family: kArabicFontFamily,
  category: AppFontCategory.serif,
  description: 'Classical Naskh Arabic face — used for Arabic text.',
  weights: [400, 700],
);

/// All bundled Latin typefaces, in the order shown in the picker.
const List<AppFont> kAppFonts = [
  AppFont(
    id: 'spaceGrotesk',
    name: 'Space Grotesk',
    family: 'SpaceGrotesk',
    category: AppFontCategory.display,
    description:
        'Technical, geometric display face used for Salat’s signature times '
        'and numerals.',
    weights: [500, 600, 700],
  ),
  AppFont(
    id: 'plusJakartaSans',
    name: 'Plus Jakarta Sans',
    family: 'PlusJakartaSans',
    category: AppFontCategory.sansSerif,
    description:
        'Clean humanist sans designed for comfortable reading in interfaces. '
        'The default Salat body font.',
    weights: [400, 500, 600, 700, 800],
  ),
  AppFont(
    id: 'inter',
    name: 'Inter',
    family: 'Inter',
    category: AppFontCategory.sansSerif,
    description:
        'Neutral interface sans with tall x-height and superb legibility at '
        'small sizes.',
    weights: [400, 500, 600, 700, 800],
  ),
  AppFont(
    id: 'poppins',
    name: 'Poppins',
    family: 'Poppins',
    category: AppFontCategory.sansSerif,
    description:
        'Geometric sans with round, friendly letterforms — bright and modern '
        'for both headings and text.',
  ),
  AppFont(
    id: 'montserrat',
    name: 'Montserrat',
    family: 'Montserrat',
    category: AppFontCategory.sansSerif,
    description:
        'Bold urban geometric sans with wide proportions and confident '
        'heading presence.',
  ),
  AppFont(
    id: 'oswald',
    name: 'Oswald',
    family: 'Oswald',
    category: AppFontCategory.display,
    description:
        'Tall condensed gothic — poster-style headings and slim, strong '
        'numerals.',
    tracking: 0.5,
  ),
  AppFont(
    id: 'playfairDisplay',
    name: 'Playfair Display',
    family: 'PlayfairDisplay',
    category: AppFontCategory.serif,
    description:
        'High-contrast transitional serif with an editorial, elegant feel.',
    tracking: -0.2,
  ),
  AppFont(
    id: 'lato',
    name: 'Lato',
    family: 'Lato',
    category: AppFontCategory.sansSerif,
    description:
        'Warm, stable sans with a classical skeleton — calm and easy on the '
        'eye.',
    weights: [400, 600, 700],
  ),
  AppFont(
    id: 'raleway',
    name: 'Raleway',
    family: 'Raleway',
    category: AppFontCategory.sansSerif,
    description:
        'Elegant sans with distinctive numerals and a refined, airy feel.',
  ),
  AppFont(
    id: 'nunito',
    name: 'Nunito',
    family: 'Nunito',
    category: AppFontCategory.sansSerif,
    description:
        'Soft rounded sans that feels friendly, gentle and very readable.',
  ),
  AppFont(
    id: 'rubik',
    name: 'Rubik',
    family: 'Rubik',
    category: AppFontCategory.sansSerif,
    description:
        'Slightly rounded geometric sans with a contemporary, playful edge.',
  ),
  AppFont(
    id: 'bebasNeue',
    name: 'Bebas Neue',
    family: 'BebasNeue',
    category: AppFontCategory.display,
    description:
        'All-caps display face for bold, punchy headings and giant times.',
    tracking: 0.8,
    weights: [400],
  ),
  AppFont(
    id: 'playpenSans',
    name: 'Playpen Sans',
    family: 'PlaypenSans',
    category: AppFontCategory.handwritten,
    description:
        'Playful handwritten sans that stays clear for text and numbers.',
    tracking: -0.2,
    weights: [400, 700],
  ),
  AppFont(
    id: 'patrickHand',
    name: 'Patrick Hand',
    family: 'PatrickHand',
    category: AppFontCategory.handwritten,
    description:
        'Casual handwritten print — a personal, notebook-style feel.',
    weights: [400],
  ),
];

final Map<String, AppFont> _fontsById = {
  for (final font in kAppFonts) font.id: font,
};

AppFont? appFontOrNull(String? id) {
  if (id == null) return null;
  if (id == kArabicFontId) return kAmiriFont;
  return _fontsById[id];
}

/// Looks up a font, falling back to the default display font for unknown ids.
AppFont appFontById(String? id) =>
    appFontOrNull(id) ?? _fontsById[kDefaultDisplayFontId]!;

bool isKnownFontId(String? id) => appFontOrNull(id) != null;

/// Fonts offered as a single, uniform app font in the Fonts picker.
///
/// The two Salat defaults (Space Grotesk + Plus Jakarta Sans) are represented
/// by the [kSalatSignatureName] option instead, so they are not repeated here.
List<AppFont> get kUniformFonts => [
  for (final font in kAppFonts)
    if (font.id != kDefaultDisplayFontId && font.id != kDefaultBodyFontId) font,
];

/// The font families used by the app. By default this is the Salat Signature
/// pairing (Space Grotesk for display, Plus Jakarta Sans for body); picking a
/// single font in the Fonts screen sets both ids to that font, so the whole
/// app uses it uniformly.
@immutable
class AppFontPair {
  const AppFontPair({
    this.displayId = kDefaultDisplayFontId,
    this.bodyId = kDefaultBodyFontId,
  });

  /// One font for everything (titles, times, body text and labels).
  factory AppFontPair.uniform(String fontId) =>
      AppFontPair(displayId: fontId, bodyId: fontId);

  /// Builds a pair from stored ids, substituting defaults for unknown ids.
  factory AppFontPair.validated(String? displayId, String? bodyId) {
    return AppFontPair(
      displayId: isKnownFontId(displayId) ? displayId! : kDefaultDisplayFontId,
      bodyId: isKnownFontId(bodyId) ? bodyId! : kDefaultBodyFontId,
    );
  }

  final String displayId;
  final String bodyId;

  AppFont get display => appFontById(displayId);
  AppFont get body => appFontById(bodyId);

  String get displayFamily => display.family;
  String get bodyFamily => body.family;

  /// True for the default Space Grotesk + Plus Jakarta Sans pairing.
  bool get isSignature =>
      displayId == kDefaultDisplayFontId && bodyId == kDefaultBodyFontId;

  /// True when one font is used for both display and body text.
  bool get isUniform => displayId == bodyId;

  /// Short label for the picker summary: `Salat Signature`, a single font
  /// name such as `Inter`, or a legacy mixed pair `Poppins + Lato`.
  String get summary {
    if (isSignature) return kSalatSignatureName;
    if (isUniform) return display.name;
    return '${display.name} + ${body.name}';
  }

  @override
  bool operator ==(Object other) =>
      other is AppFontPair &&
      other.displayId == displayId &&
      other.bodyId == bodyId;

  @override
  int get hashCode => Object.hash(displayId, bodyId);

  @override
  String toString() => 'AppFontPair($displayId, $bodyId)';
}

/// Human summary used on the Settings hub tile: `Salat Signature`, `Inter`,
/// or (for a mix saved by an older build) `Poppins + Lato`.
String fontStyleSummary(AppFontPair pair) => pair.summary;
