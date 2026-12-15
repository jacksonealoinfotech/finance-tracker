import 'package:finanace_tracker/core/theme/app_glass.dart';
import 'package:finanace_tracker/core/theme/theme_extensions.dart';
import 'package:flutter/material.dart';

/// Ergonomic theme access extensions on [BuildContext].
extension ThemeContextExtension on BuildContext {
  /// Active [ThemeData].
  ThemeData get theme => Theme.of(this);

  /// Active Material 3 [ColorScheme].
  ColorScheme get colors => Theme.of(this).colorScheme;

  /// Active [TextTheme].
  TextTheme get text => Theme.of(this).textTheme;

  /// Whether current theme is dark.
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Semantic status colors (Success, Warning, Info).
  SemanticColors get semanticColors =>
      Theme.of(this).extension<SemanticColors>() ?? SemanticColors.light;

  /// Brand gradient presets.
  AppGradients get gradients =>
      Theme.of(this).extension<AppGradients>() ?? AppGradients.light;

  /// Colours of the frosted-glass look.
  AppGlass get glass => Theme.of(this).extension<AppGlass>() ?? AppGlass.light;

  /// Elevation shadow presets.
  AppShadows get shadows =>
      Theme.of(this).extension<AppShadows>() ?? AppShadows.light;
}
