import 'package:flutter/material.dart';

/// One calm accent colour (muted teal), Material 3. No gradients (plan section 13).
const Color _seed = Color(0xFF2F7F79);

/// The app's design rules, set once here so every screen looks the same
/// (issue #86, interface review U10). Screens take their colours, field style,
/// cards and headings from the theme instead of setting them by hand.
ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    extensions: [AppColors.forScheme(scheme)],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
    ),
    // One text field style everywhere: the outlined box (owner's choice, U2).
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    // Cards have no outer margin: their edges line up with the headings and
    // the other content of a screen (U5). Lists space them with gaps.
    cardTheme: const CardThemeData(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),
  );
}

/// The spacing scale the screens use (U10): 4, 8, 12, 16, 24.
abstract final class Gaps {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
}

/// The colours that are not part of Material's colour scheme: amounts and the
/// "online" status. In one place, for both brightnesses (U10).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.expense,
    required this.income,
    required this.transfer,
    required this.online,
  });

  /// Expenses are not coloured: white in the dark theme, the normal text
  /// colour in the light one (plan section 13).
  final Color expense;
  final Color income;
  final Color transfer;

  /// The status line when connected: the same green as income, so the app
  /// has one green next to the teal accent.
  final Color online;

  static const dark = AppColors(
    expense: Colors.white,
    income: Color(0xFF66BB6A), // green 400
    transfer: Color(0xFF64B5F6), // blue 300
    online: Color(0xFF66BB6A),
  );

  static const light = AppColors(
    expense: Color(0xFF191C1C), // replaced by the scheme's onSurface
    income: Color(0xFF2E7D32), // green 800
    transfer: Color(0xFF1565C0), // blue 800
    online: Color(0xFF2E7D32),
  );

  /// The colours for [scheme]. In the light theme expenses take the scheme's
  /// text colour, so a switch between light and dark blends two real colours.
  static AppColors forScheme(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark
      ? dark
      : light.copyWith(expense: scheme.onSurface);

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  AppColors copyWith({
    Color? expense,
    Color? income,
    Color? transfer,
    Color? online,
  }) => AppColors(
    expense: expense ?? this.expense,
    income: income ?? this.income,
    transfer: transfer ?? this.transfer,
    online: online ?? this.online,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      expense: Color.lerp(expense, other.expense, t)!,
      income: Color.lerp(income, other.income, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      online: Color.lerp(online, other.online, t)!,
    );
  }
}
