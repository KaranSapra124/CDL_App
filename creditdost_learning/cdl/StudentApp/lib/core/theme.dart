import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colour tokens from the Credit Saar prototype (:root in "Credit Saar – Student App Prototype.html").
class C {
  static const bg = Color(0xFF0B1628);
  static const bg2 = Color(0xFF0D1E36);
  static const card = Color(0xFF122035);
  static const line = Color(0xFF1E3450);
  static const rowLine = Color(0xFF111E30);
  static const chipBg = Color(0xFF1A2E4A);
  static const gold = Color(0xFFD4AF37);
  static const gold2 = Color(0xFFF0D060);
  static const text = Color(0xFFE2ECF9);
  static const sub = Color(0xFF9DB2CC);
  static const mut = Color(0xFF7F97B5);
  static const ok = Color(0xFF4ADE80);
  static const bad = Color(0xFFF87171);
  static const blue = Color(0xFF60A5FA);
  static const vio = Color(0xFFA78BFA);
  static const red = Color(0xFFEF4444);
  static const ink = Color(0xFF0B1628);
}

/// Dark theme with DM Sans, as in the prototype (font-family 'DM Sans').
ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.gold,
      onPrimary: C.ink,
      surface: C.bg,
      onSurface: C.text,
      error: C.bad,
    ),
  );
  return base.copyWith(
    textTheme: GoogleFonts.dmSansTextTheme(base.textTheme).apply(bodyColor: C.text, displayColor: C.text),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      hintStyle: const TextStyle(color: C.mut),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      errorStyle: const TextStyle(color: C.bad, fontSize: 12),
      border: _border(C.line),
      enabledBorder: _border(C.line),
      focusedBorder: _border(C.gold),
      errorBorder: _border(C.bad),
      focusedErrorBorder: _border(C.bad),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white,
    ),
  );
}

OutlineInputBorder _border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: 1.5),
    );
