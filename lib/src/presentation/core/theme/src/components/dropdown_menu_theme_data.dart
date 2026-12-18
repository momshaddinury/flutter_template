import 'package:flutter/material.dart';

import '../theme_extensions/extensions.dart';
import 'input_decoration_theme.dart';

class $DropdownMenuThemeData with ThemeExtensions {
  $DropdownMenuThemeData(this.color);

  final ColorExtension color;

  DropdownMenuThemeData call() {
    return DropdownMenuThemeData(
      textStyle: textStyle.body.regular.copyWith(
        color: color.text.defaultValue,
      ),
      inputDecorationTheme: $InputDecorationThemeData(color)(),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(color.background.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(dimensions.radius.large),
          ),
        ),
      ),
    );
  }
}
