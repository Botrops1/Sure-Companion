import 'package:flutter/material.dart';

import 'sure_tokens.dart';

/// The app's design rules, set once here so every screen looks the same
/// (issue #86, interface review U10). Screens take their colours, field style,
/// cards and headings from the theme instead of setting them by hand.
///
/// Since issue #101 the rules follow Sure's own design (its web app on a phone
/// and its mobile app): Sure's neutral greys instead of a colour accent, the
/// main buttons near-black in light mode and white in dark mode, Sure's green,
/// red and blue, 10 px corners and the Geist font ([SureTokens]).
ThemeData buildTheme(Brightness brightness) {
  final t = brightness == Brightness.dark ? SureTokens.dark : SureTokens.light;
  final scheme = ColorScheme(
    brightness: brightness,
    // Sure's main action colour: buttons, the + button, focus and switches.
    primary: t.buttonPrimary,
    onPrimary: t.textInverse,
    primaryContainer: t.surfaceInset,
    onPrimaryContainer: t.textPrimary,
    secondary: t.textSecondary,
    onSecondary: t.textInverse,
    // Chosen chips and the quieter buttons ("Add", "Replace key"). One step
    // darker than Sure's inset: that one is almost the page's own colour in
    // light mode, so a chosen chip looked like plain text on the page.
    secondaryContainer: t.surfaceInsetHover,
    onSecondaryContainer: t.textPrimary,
    tertiary: t.info,
    onTertiary: t.textInverse,
    error: t.destructive,
    onError: t.textInverse,
    errorContainer: t.destructiveSubtle,
    onErrorContainer: t.textPrimary,
    // The page is Sure's "surface"; cards, sheets and dialogs are its
    // "container", a step brighter (white in light mode, as in Sure).
    surface: t.surface,
    onSurface: t.textPrimary,
    onSurfaceVariant: t.textSecondary,
    surfaceContainerLowest: t.container,
    surfaceContainerLow: t.container,
    surfaceContainer: t.container,
    surfaceContainerHigh: t.container,
    surfaceContainerHighest: t.containerInset,
    surfaceTint: Colors.transparent,
    outline: t.borderPrimary,
    outlineVariant: t.borderSecondary,
    inverseSurface: t.bgInverse,
    onInverseSurface: t.textInverse,
    shadow: t.shadow,
  );
  final corner = BorderRadius.circular(SureTokens.radiusLg);
  final buttonShape = RoundedRectangleBorder(borderRadius: corner);
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(SureTokens.radiusMd),
    borderSide: BorderSide(color: t.borderPrimary),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: SureTokens.fontSans,
    scaffoldBackgroundColor: t.surface,
    extensions: [AppColors.forTokens(t)],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    // One text field style everywhere: the outlined box (owner's choice, U2),
    // with Sure's 8 px corners and thin border on the container colour.
    inputDecorationTheme: InputDecorationTheme(
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: t.textPrimary, width: 1.5),
      ),
      filled: true,
      fillColor: t.container,
    ),
    // Cards have no outer margin: their edges line up with the headings and
    // the other content of a screen (U5). Lists space them with gaps. Sure's
    // cards: the container colour, a hairline border, 10 px corners.
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: t.container,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: t.borderSubdued),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: buttonShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        foregroundColor: t.textPrimary,
        side: BorderSide(color: t.borderSecondary),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: buttonShape,
        foregroundColor: t.textPrimary,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.buttonPrimary,
      foregroundColor: t.textInverse,
      shape: buttonShape,
    ),
    // Sure's type tabs (Expense / Income / Transfer): a neutral pill for the
    // chosen one, no colour.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: buttonShape,
        selectedBackgroundColor: t.surfaceInsetHover,
        selectedForegroundColor: t.textPrimary,
        foregroundColor: t.textSecondary,
        side: BorderSide(color: t.borderSecondary),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SureTokens.radiusMd),
      ),
    ),
    // A switch that is off: Material draws it in the outline colour, which is
    // only a hairline here, so it looked greyed out. It is a control the user
    // can tap, so it gets the colour of secondary text.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ||
                states.contains(WidgetState.disabled)
            ? null
            : t.textSecondary,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ||
                states.contains(WidgetState.disabled)
            ? null
            : t.textSecondary,
      ),
    ),
    dividerTheme: DividerThemeData(color: t.borderSecondary),
    dialogTheme: DialogThemeData(
      backgroundColor: t.container,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
  return base;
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

  /// Expenses are not coloured: Sure's text colour (plan section 13).
  final Color expense;
  final Color income;
  final Color transfer;

  /// The status line when connected: the same green as income, so the app
  /// has one green.
  final Color online;

  /// Sure's colours for amounts: its text colour for expenses, its "success"
  /// green for income and its "info" blue for transfers (issue #101).
  static AppColors forTokens(SureTokenPalette t) => AppColors(
    expense: t.textPrimary,
    income: t.success,
    transfer: t.info,
    online: t.success,
  );

  static final dark = forTokens(SureTokens.dark);
  static final light = forTokens(SureTokens.light);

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
