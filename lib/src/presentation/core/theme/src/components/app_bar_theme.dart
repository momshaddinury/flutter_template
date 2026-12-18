import 'package:flutter/material.dart';

import '../theme_extensions/extensions.dart';

/// The title color must stay in the titleTextStyle: AppBar merges
/// `foregroundColor` only into its *default* title style — a
/// theme-provided titleTextStyle is used verbatim, so dropping the color
/// here would render the title colorless, not foreground-colored.
class $AppBarThemeData with ThemeExtensions {
  $AppBarThemeData(this.color);

  final ColorExtension color;

  AppBarTheme call() {
    return AppBarTheme(
      elevation: dimensions.layout.none,
      scrolledUnderElevation: dimensions.layout.none,
      backgroundColor: color.background.canvas,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      titleSpacing: dimensions.space.s12,
      centerTitle: false,

      titleTextStyle: textStyle.heading.level3.copyWith(
        color: color.text.defaultValue,
      ),
      iconTheme: IconThemeData(
        color: color.text.defaultValue,
        size: dimensions.size.iconMedium,
      ),
    );
  }
}
