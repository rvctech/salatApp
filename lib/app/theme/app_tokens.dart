import 'package:flutter/material.dart';

/// Shared spacing scale. Prefer these over magic numbers in new code.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  /// Standard horizontal page padding used by main screens.
  static const double page = 18;

  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(page, 10, page, 30);
}

/// Shared corner-radius scale.
abstract final class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double hero = 28;

  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));
  static BorderRadius circular(double r) => BorderRadius.circular(r);
}

/// Shared motion durations (see also `MediaQuery.disableAnimations`).
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 450);
}
