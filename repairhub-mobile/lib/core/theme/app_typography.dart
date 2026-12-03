import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography hierarchy matching "RepairHub — Tidy Counter".
///
/// Headlines: Bricolage Grotesque 600/700.
/// Body & labels: Plus Jakarta Sans 400/500/600.
/// Ticket codes, Rupiah prices & dates: JetBrains Mono 500 with tabular figures.
abstract final class AppTypography {
  static TextStyle display({Color color = AppColors.ink}) {
    return GoogleFonts.bricolageGrotesque(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 34 / 28,
      letterSpacing: -0.4,
      color: color,
    );
  }

  static TextStyle title({Color color = AppColors.ink}) {
    return GoogleFonts.bricolageGrotesque(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 26 / 20,
      letterSpacing: -0.2,
      color: color,
    );
  }

  static TextStyle body({Color color = AppColors.ink}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 22 / 15,
      letterSpacing: 0,
      color: color,
    );
  }

  static TextStyle bodyMedium({Color color = AppColors.ink}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      height: 22 / 15,
      letterSpacing: 0,
      color: color,
    );
  }

  static TextStyle bodySemibold({Color color = AppColors.ink}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 22 / 15,
      letterSpacing: 0,
      color: color,
    );
  }

  static TextStyle caption({Color color = AppColors.mutedInk}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 18 / 13,
      letterSpacing: 0,
      color: color,
    );
  }

  static TextStyle label({Color color = AppColors.mutedInk}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 16 / 12,
      letterSpacing: 0.4,
      color: color,
    );
  }

  static TextStyle mono({Color color = AppColors.ink}) {
    return GoogleFonts.jetBrainsMono(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      height: 18 / 13,
      letterSpacing: 0,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle monoSm({Color color = AppColors.mutedInk}) {
    return GoogleFonts.jetBrainsMono(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      height: 16 / 12,
      letterSpacing: 0,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle monoTitle({Color color = AppColors.ink}) {
    return GoogleFonts.jetBrainsMono(
      fontSize: 17,
      fontWeight: FontWeight.w500,
      height: 24 / 17,
      letterSpacing: 0,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextTheme buildTextTheme() {
    return TextTheme(
      headlineLarge: display(),
      headlineMedium: title(),
      titleLarge: title(),
      titleMedium: bodySemibold(),
      bodyLarge: body(),
      bodyMedium: body(),
      bodySmall: caption(),
      labelLarge: bodySemibold(),
      labelMedium: label(),
      labelSmall: label(),
    );
  }
}
