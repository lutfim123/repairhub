import 'package:flutter/services.dart';

/// Strict haptic policy from Section 7:
/// - `selectionClick`: switching segments, filter chips, or service toggles.
/// - `lightImpact`: status stamped to Diterima / Selesai, or tapping "Terima" in Antrean.
abstract final class AppHaptics {
  static void selectionClick() {
    HapticFeedback.selectionClick();
  }

  static void lightImpact() {
    HapticFeedback.lightImpact();
  }
}
