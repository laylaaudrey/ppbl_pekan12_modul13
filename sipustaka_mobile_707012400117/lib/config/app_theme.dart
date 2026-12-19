import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF246B64);
  static ThemeData get dark => ThemeData(
    useMaterial3:true,
    colorScheme:ColorScheme.fromSeed(seedColor:primary,brightness:Brightness.dark),
    appBarTheme:const AppBarTheme(centerTitle:false),
    inputDecorationTheme:const InputDecorationTheme(border:OutlineInputBorder()),
  );
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: primary),
    scaffoldBackgroundColor: const Color(0xFFF6F8F8),
    appBarTheme: const AppBarTheme(centerTitle: false),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(), filled: true, fillColor: Colors.white,
    ),
  );
}
