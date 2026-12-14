import 'package:material_ui/material_ui.dart';

/// The single place for app colors, fonts and text sizes.
abstract final class AppTheme {
  static const seed = Color(0xFF1E88E5);

  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: seed),
    useMaterial3: true,
  );
}
