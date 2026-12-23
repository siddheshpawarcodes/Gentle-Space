import 'package:flutter/material.dart';

const teal = Color(0xFF5B9290); // primary
const seafoam = Color(0xFFA9CECA); // secondary
const mist = Color(0xFFF2F8F7);
const white = Color(0xFFFFFFFF);
const sand = Color(0xFFE8D8C3); // accent
const navy = Color(0xFF263D45);

/// Light text on the scenery, frosted panels on top.
final appTheme = () {
  final scheme = ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark).copyWith(
    primary: seafoam,
    onPrimary: navy,
    secondary: sand,
    onSecondary: navy,
    secondaryContainer: teal,
    onSecondaryContainer: white,
    tertiary: sand,
    onTertiary: navy,
    surface: navy,
    onSurface: white,
    onSurfaceVariant: mist,
    surfaceContainerHigh: navy, // dialogs
    outline: seafoam,
    error: const Color(0xFFFFC9B8),
  );
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(30));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: white,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    // Bold 19 counts as large text, which keeps white on teal readable.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: teal,
        foregroundColor: white,
        shape: pill,
        textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: teal,
      height: 68,
      labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 11.5, color: white)),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: white)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: navy.withValues(alpha: 0.6),
      hintStyle: TextStyle(color: mist.withValues(alpha: 0.75)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: white.withValues(alpha: 0.25)),
      ),
    ),
  );
}();
