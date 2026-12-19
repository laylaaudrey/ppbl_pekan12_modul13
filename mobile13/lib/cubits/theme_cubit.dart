import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_db.dart';

// ============================================================
// THEME CUBIT (MODE TERANG / GELAP)
// ============================================================
// State-nya cukup satu nilai ThemeMode: light atau dark.
// Pilihan pengguna disimpan di tabel settings SQLite
// (key = 'theme_mode'), sehingga tetap sama saat aplikasi dibuka lagi.
class ThemeCubit extends Cubit<ThemeMode> {
  final LocalDb db;
  ThemeCubit(this.db, ThemeMode initialMode) : super(initialMode);
  bool get isDark => state == ThemeMode.dark;

  /// Membaca tema yang tersimpan di SQLite.
  /// Dipanggil di main() sebelum runApp().
  static Future<ThemeMode> loadSavedTheme(LocalDb db) async {
    final value = await db.getSetting('theme_mode');
    return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  /// Mengganti tema, lalu menyimpannya ke SQLite
  Future<void> toggleTheme() async {
    final newMode = isDark ? ThemeMode.light : ThemeMode.dark;
    emit(newMode); // tampilan langsung berubah
    await db.saveSetting('theme_mode', newMode.name); // 'light' / 'dark'
  }
}
