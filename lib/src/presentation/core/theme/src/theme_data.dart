import 'package:flutter/material.dart';

import 'components/app_bar_theme.dart';
import 'components/bottom_navigation_bar_theme_data.dart';
import 'components/button_theme_data.dart';
import 'components/checkbox_theme.dart';
import 'components/dropdown_menu_theme_data.dart';
import 'components/input_decoration_theme.dart';
import 'theme_extensions/extensions.dart';

/// Assembles a theme from one set of colour bindings.
///
/// The same builder produces both modes: hand it [ColorExtension.light] or
/// [ColorExtension.dark] and every component theme follows, because they
/// all read colour through the instance they are given.
class $ThemeData with ThemeExtensions {
  $ThemeData(this.color);

  final ColorExtension color;

  ThemeData call() {
    return ThemeData(
      brightness: color.brightness,
      extensions: <ThemeExtension<dynamic>>[color, textStyle, dimensions],
      colorScheme: ColorScheme(
        brightness: color.brightness,
        primary: color.primary.strong,
        onPrimary: color.text.onPrimary,
        secondary: color.primary.defaultValue,
        onSecondary: color.text.onPrimary,
        surface: color.background.surface,
        onSurface: color.text.defaultValue,
        onSurfaceVariant: color.text.muted,
        error: color.status.danger,
        onError: color.text.onPrimary,
      ),
      scaffoldBackgroundColor: color.background.canvas,
      appBarTheme: $AppBarThemeData(color)(),
      bottomNavigationBarTheme: $BottomNavigationBarThemeData(color)(),
      elevatedButtonTheme: $ElevatedButtonThemeData(color)(),
      filledButtonTheme: $FilledButtonThemeData(color)(),
      outlinedButtonTheme: $OutlinedButtonThemeData(color)(),
      textButtonTheme: $TextButtonThemeData(color)(),
      checkboxTheme: $CheckboxThemeData(color)(),
      inputDecorationTheme: $InputDecorationThemeData(color)(),
      dropdownMenuTheme: $DropdownMenuThemeData(color)(),
      iconTheme: IconThemeData(
        color: color.text.muted,
        size: dimensions.size.iconLarge,
      ),
      dividerTheme: DividerThemeData(
        color: color.border.subtle,
        space: dimensions.layout.hairline,
        thickness: dimensions.border.xs,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: color.primary.strong,
      ),
    );
  }
}
