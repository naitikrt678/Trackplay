import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.black, // True Black for AMOLED
      primaryColor: Colors.tealAccent,
      colorScheme: const ColorScheme.dark(
        primary: Colors.tealAccent,
        secondary: Colors.amberAccent,
        surface: Color(0xFF121212), // Slightly lighter for cards
        background: Colors.black,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.black,
        elevation: 0,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: Colors.tealAccent,
        inactiveTrackColor: Colors.white24,
        thumbColor: Colors.tealAccent,
        overlayColor: Color(0x331DE9B6),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.tealAccent,
          foregroundColor: Colors.black,
        ),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primarySwatch: Colors.teal,
      scaffoldBackgroundColor: Colors.grey[100],
      colorScheme: ColorScheme.light(
        primary: Colors.teal,
        secondary: Colors.amber,
        surface: Colors.white,
        background: Colors.grey[100]!,
      ),
    );
  }
}
