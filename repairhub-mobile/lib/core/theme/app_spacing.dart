import 'package:flutter/material.dart';

/// 8pt spacing grid and shape tokens from `repairhub_design_system.md`.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double screen = 20;
  static const double lg = 24;
  static const double xl = 32;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: screen);
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double button = 16;
  static const double card = 20;
  static const double full = 9999;

  static final BorderRadius smAll = BorderRadius.circular(sm);
  static final BorderRadius mdAll = BorderRadius.circular(md);
  static final BorderRadius buttonAll = BorderRadius.circular(button);
  static final BorderRadius cardAll = BorderRadius.circular(card);
  static final BorderRadius fullAll = BorderRadius.circular(full);
}
