import 'package:flutter/material.dart';

/// Single source of truth for raw hex color palettes.
abstract final class AppColors {
  // Brand Core
  static const Color primarySeed = Color(0xFF0B6B6B);
  static const Color secondarySeed = Color(0xFF2F5D9B);
  static const Color tertiarySeed = Color(0xFFE08A4F);

  // ---------------------------------------------------------------------------
  // LIGHT PALETTE
  // ---------------------------------------------------------------------------
  static const Color lightPrimary = Color(0xFF0B6B6B);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFBFEBE7);
  static const Color lightOnPrimaryContainer = Color(0xFF00201F);

  static const Color lightSecondary = Color(0xFF2F5D9B);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFD3E6F2);
  static const Color lightOnSecondaryContainer = Color(0xFF08283B);

  static const Color lightTertiary = Color(0xFF94481C);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightTertiaryContainer = Color(0xFFFFDBC9);
  static const Color lightOnTertiaryContainer = Color(0xFF341100);

  static const Color lightSurface = Color(0xFFF3F8F8);
  static const Color lightOnSurface = Color(0xFF10201F);
  static const Color lightOnSurfaceVariant = Color(0xFF3F4D4C);
  static const Color lightSurfaceDim = Color(0xFFD3DDDC);
  static const Color lightSurfaceBright = Color(0xFFFCFEFE);

  static const Color lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFF6FAFA);
  static const Color lightSurfaceContainer = Color(0xFFEAF2F1);
  static const Color lightSurfaceContainerHigh = Color(0xFFE6EEED);
  static const Color lightSurfaceContainerHighest = Color(0xFFDCE6E5);

  static const Color lightOutline = Color(0xFF52605F);
  static const Color lightOutlineVariant = Color(0xFFBECCCA);

  // ---------------------------------------------------------------------------
  // DARK PALETTE
  // ---------------------------------------------------------------------------
  static const Color darkPrimary = Color(0xFF6FDAD0);
  static const Color darkOnPrimary = Color(0xFF003733);
  static const Color darkPrimaryContainer = Color(0xFF12504C);
  static const Color darkOnPrimaryContainer = Color(0xFFB8F2EC);

  static const Color darkSecondary = Color(0xFFA9C8FF);
  static const Color darkOnSecondary = Color(0xFF08305F);
  static const Color darkSecondaryContainer = Color(0xFF1D4A52);
  static const Color darkOnSecondaryContainer = Color(0xFFCDEBF0);

  static const Color darkTertiary = Color(0xFFFFB690);
  static const Color darkOnTertiary = Color(0xFF532200);
  static const Color darkTertiaryContainer = Color(0xFF6E3511);
  static const Color darkOnTertiaryContainer = Color(0xFFFFDBC9);

  static const Color darkSurface = Color(0xFF0A1416);
  static const Color darkOnSurface = Color(0xFFE1EAE9);
  static const Color darkOnSurfaceVariant = Color(0xFFB9C8C6);
  static const Color darkSurfaceDim = Color(0xFF0A1416);
  static const Color darkSurfaceBright = Color(0xFF2E4042);

  static const Color darkSurfaceContainerLowest = Color(0xFF071012);
  static const Color darkSurfaceContainerLow = Color(0xFF101C1E);
  static const Color darkSurfaceContainer = Color(0xFF142224);
  static const Color darkSurfaceContainerHigh = Color(0xFF1A2A2C);
  static const Color darkSurfaceContainerHighest = Color(0xFF273839);

  static const Color darkOutline = Color(0xFF93A5A3);
  static const Color darkOutlineVariant = Color(0xFF394A49);

  // ---------------------------------------------------------------------------
  // SEMANTIC & STATUS COLORS
  // ---------------------------------------------------------------------------
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF410002);

  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);

  static const Color success = Color(0xFF2E7D32);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color warning = Color(0xFFED6C02);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color info = Color(0xFF0288D1);
  static const Color onInfo = Color(0xFFFFFFFF);

  // Common Utilities
  static const Color shimmerBase = Color(0xFFD5E3E2);
  static const Color shimmerHighlight = Color(0xFFF2F8F8);
  static const Color shimmerDarkBase = Color(0xFF1C2C2E);
  static const Color shimmerDarkHighlight = Color(0xFF2E4244);
}
