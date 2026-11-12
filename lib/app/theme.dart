import 'package:flutter/material.dart';

/// One calm accent colour (muted teal), Material 3. No gradients (plan section 13).
const Color _seed = Color(0xFF2F7F79);

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
    ),
  );
}
