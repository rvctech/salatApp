import 'package:flutter/material.dart' as m;
import 'package:flutter/widgets.dart' hide Text;

import '../../core/l10n/app_language.dart';

export 'package:flutter/material.dart' hide Text;

/// Provides the active [AppLanguage] to the widget tree. `SalatApp` places
/// this above `MaterialApp`; `Text` depends on it so every label rebuilds the
/// moment the language changes, including `const Text` widgets.
class SalatLanguageScope extends InheritedWidget {
  const SalatLanguageScope({
    super.key,
    required this.language,
    required super.child,
  });

  final AppLanguage language;

  static AppLanguage of(m.BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<SalatLanguageScope>();
    return scope?.language ?? currentAppLanguage;
  }

  @override
  bool updateShouldNotify(SalatLanguageScope oldWidget) =>
      oldWidget.language != language;
}

/// Drop-in replacement for Material's `Text` that translates its string
/// through the bundled Arabic catalogue when Arabic is selected. With English
/// selected the text is rendered unchanged, so every caller and test behaves
/// exactly like the standard widget.
class Text extends m.StatelessWidget {
  const Text(
    String this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : textSpan = null;

  const Text.rich(
    m.InlineSpan this.textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : data = null;

  final String? data;
  final m.InlineSpan? textSpan;
  final m.TextStyle? style;
  final m.StrutStyle? strutStyle;
  final m.TextAlign? textAlign;
  final m.TextDirection? textDirection;
  final m.Locale? locale;
  final bool? softWrap;
  final m.TextOverflow? overflow;
  final m.TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final m.TextWidthBasis? textWidthBasis;
  final m.TextHeightBehavior? textHeightBehavior;
  final m.Color? selectionColor;

  @override
  m.Widget build(m.BuildContext context) {
    final language = SalatLanguageScope.of(context);
    final label = data;
    if (label != null) {
      return m.Text(
        translateText(label, language),
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        selectionColor: selectionColor,
      );
    }
    return m.Text.rich(
      _translateSpan(textSpan!, language),
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }

  static m.InlineSpan _translateSpan(m.InlineSpan span, AppLanguage language) {
    if (span is m.TextSpan) {
      final text = span.text;
      final children = span.children;
      return m.TextSpan(
        text: text == null ? null : translateText(text, language),
        style: span.style,
        recognizer: span.recognizer,
        mouseCursor: span.mouseCursor,
        onEnter: span.onEnter,
        onExit: span.onExit,
        semanticsLabel: span.semanticsLabel,
        semanticsIdentifier: span.semanticsIdentifier,
        locale: span.locale,
        spellOut: span.spellOut,
        children: children
            ?.map((child) => _translateSpan(child, language))
            .toList(growable: false),
      );
    }
    return span;
  }
}
