import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const teal = Color(0xFF5B9290); // primary
const seafoam = Color(0xFFA9CECA); // secondary
const mist = Color(0xFFF2F8F7);
const white = Color(0xFFFFFFFF);
const sand = Color(0xFFE8D8C3); // accent
const navy = Color(0xFF263D45);

/// The given palette as a light theme: navy text on mist, white panels, teal for action.
final appTheme = () {
  final scheme = ColorScheme.fromSeed(seedColor: teal).copyWith(
    primary: const Color(0xFF3F7674), // teal, deep enough for text on white
    onPrimary: white,
    secondary: sand,
    onSecondary: navy,
    secondaryContainer: seafoam,
    onSecondaryContainer: navy,
    surface: white,
    onSurface: navy,
    onSurfaceVariant: navy,
    surfaceContainerHigh: white, // dialogs
    outline: teal,
    error: const Color(0xFF9B3B2C),
  );
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(30));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: navy,
      systemOverlayStyle: SystemUiOverlayStyle.dark, // dark clock and battery on the light scenery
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
      indicatorColor: seafoam,
      height: 68,
      labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12, color: navy)),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: navy)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: white.withValues(alpha: 0.94),
      hintStyle: TextStyle(color: navy.withValues(alpha: 0.6)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: teal.withValues(alpha: 0.3)),
      ),
    ),
  );
}();
