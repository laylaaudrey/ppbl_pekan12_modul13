import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/local_db.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this.db,ThemeMode initialMode):super(initialMode);
  final LocalDb db;
  static Future<ThemeMode> loadSavedTheme(LocalDb db) async =>
    await db.getSetting('theme_mode')=='dark'?ThemeMode.dark:ThemeMode.light;
  Future<void> toggle() async {
    final next=state==ThemeMode.dark?ThemeMode.light:ThemeMode.dark;
    await db.saveSetting('theme_mode',next.name);
    if(!isClosed)emit(next);
  }
}
