import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const pulseLime = Color(0xFFD2FC21);
const pulseInk = Color(0xFF101110);

const _kPrimary = Color(0xFF242821);
const _kOnPrimary = Colors.white;
const _kPrimaryCtnt = Color(0xFFEEF5DF);
const _kOnPrimaryCtnt = Color(0xFF303D0A);

const _kSecondary = Color(0xFF526700);
const _kOnSecondary = Colors.white;
const _kSecondaryCtnt = Color(0xFFF4FADF);
const _kOnSecondaryCtnt = Color(0xFF344400);

const _kTertiary = Color(0xFF059669);
const _kOnTertiary = Colors.white;
const _kTertiaryCtnt = Color(0xFFD1FAE5);
const _kOnTertiaryCtnt = Color(0xFF064E3B);

const _kBackground = Color(0xFFF6F7F4);
const _kOnBackground = Color(0xFF121412);

const _kSurface = Color(0xFFFFFFFF);
const _kOnSurface = Color(0xFF121412);

const _kSurfaceVariant = Color(0xFFF5F6F2);
const _kOnSurfaceVariant = Color(0xFF62695F);

const _kOutline = Color(0xFFDFE2DB);
const _kShadow = Color(0x12000000);
const _kScrim = Color(0x66000000);

const _kError = Color(0xFFDC2626);
const _kOnError = Colors.white;
const _kErrorContainer = Color(0xFFFEF2F2);
const _kOnErrorCtnt = Color(0xFFB91C1C);

ThemeData tema() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: _kPrimary,
    onPrimary: _kOnPrimary,
    primaryContainer: _kPrimaryCtnt,
    onPrimaryContainer: _kOnPrimaryCtnt,
    secondary: _kSecondary,
    onSecondary: _kOnSecondary,
    secondaryContainer: _kSecondaryCtnt,
    onSecondaryContainer: _kOnSecondaryCtnt,
    tertiary: _kTertiary,
    onTertiary: _kOnTertiary,
    tertiaryContainer: _kTertiaryCtnt,
    onTertiaryContainer: _kOnTertiaryCtnt,
    background: _kBackground,
    onBackground: _kOnBackground,
    surface: _kSurface,
    onSurface: _kOnSurface,
    surfaceVariant: _kSurfaceVariant,
    onSurfaceVariant: _kOnSurfaceVariant,
    outline: _kOutline,
    shadow: _kShadow,
    scrim: _kScrim,
    error: _kError,
    onError: _kOnError,
    errorContainer: _kErrorContainer,
    onErrorContainer: _kOnErrorCtnt,
    inverseSurface: _kOnSurface,
    onInverseSurface: _kBackground,
    inversePrimary: Color(0xFFD2FC21),
  );

  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Figtree',
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.background,
  );

  final pulseText = base.textTheme.apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );

  final textTheme = pulseText.copyWith(
    headlineLarge: TextStyle(
      fontFamily: 'Figtree',
      fontSize: 38,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.5,
      height: 1.02,
      color: scheme.onSurface,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Figtree',
      fontSize: 28,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1.06,
      color: scheme.onSurface,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Figtree',
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      height: 1.12,
      color: scheme.onSurface,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Figtree',
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      height: 1.2,
      color: scheme.onSurface,
    ),
    titleMedium: TextStyle(
      fontFamily: 'Figtree',
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
      height: 1.25,
      color: scheme.onSurface,
    ),
    titleSmall: TextStyle(
      fontFamily: 'Figtree',
      fontSize: 14,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
      color: scheme.onSurface,
    ),
    bodyLarge: pulseText.bodyLarge?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.6,
    ),
    bodyMedium: pulseText.bodyMedium?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.55,
    ),
    bodySmall: pulseText.bodySmall?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      height: 1.4,
      color: scheme.onSurface.withOpacity(0.55),
    ),
    labelLarge: pulseText.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    ),
    labelMedium: pulseText.labelMedium?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
    labelSmall: pulseText.labelSmall?.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
    ),
  );

  return base.copyWith(
    textTheme: textTheme,
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
      backgroundColor: pulseLime,
      foregroundColor: pulseInk,
      minimumSize: const Size(48, 50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
    )),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      scrolledUnderElevation: 0,
      backgroundColor: _kBackground,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Figtree',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: scheme.outline.withOpacity(0.6), width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      hintStyle: TextStyle(
        fontFamily: 'Figtree',
        color: _kOnSurfaceVariant,
        fontWeight: FontWeight.w400,
        fontSize: 14,
      ),
      labelStyle: TextStyle(
        fontFamily: 'Figtree',
        color: scheme.onSurface.withOpacity(0.65),
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: pulseLime,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: 'Figtree',
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          fontSize: 11,
          color: active ? scheme.primary : scheme.onSurface.withOpacity(0.55),
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return IconThemeData(
          color: active ? scheme.primary : scheme.onSurface.withOpacity(0.50),
          size: 22,
        );
      }),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        ),
        textStyle: WidgetStateProperty.all(
          TextStyle(
              fontFamily: 'Figtree', fontWeight: FontWeight.w700, fontSize: 15),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused) ||
              states.contains(WidgetState.pressed)) {
            return BorderSide(color: scheme.primary, width: 2);
          }
          return BorderSide(color: scheme.outline, width: 1.5);
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) return scheme.primary;
          return scheme.onSurface;
        }),
        overlayColor: WidgetStateProperty.all(scheme.primary.withOpacity(0.06)),
        elevation: WidgetStateProperty.all(0),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStateProperty.all(
          TextStyle(
              fontFamily: 'Figtree', fontWeight: FontWeight.w700, fontSize: 14),
        ),
        foregroundColor: WidgetStateProperty.all(scheme.primary),
        overlayColor: WidgetStateProperty.all(scheme.primary.withOpacity(0.08)),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: pulseLime,
      foregroundColor: pulseInk,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      extendedPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    ),
    iconTheme: IconThemeData(color: scheme.onSurface.withOpacity(0.80)),
    dividerTheme: DividerThemeData(
      color: scheme.outline.withOpacity(0.5),
      thickness: 1,
      space: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceVariant,
      side: BorderSide(color: scheme.outline.withOpacity(0.6)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: TextStyle(
        fontFamily: 'Figtree',
        fontWeight: FontWeight.w600,
        fontSize: 12,
        color: scheme.onSurface,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(
        fontFamily: 'Figtree',
        color: scheme.onInverseSurface,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurface.withOpacity(0.75),
      titleTextStyle: TextStyle(
        fontFamily: 'Figtree',
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'Figtree',
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface.withOpacity(0.55),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      horizontalTitleGap: 12,
    ),
  );
}
