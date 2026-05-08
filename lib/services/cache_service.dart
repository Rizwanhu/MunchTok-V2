import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  CacheService._();

  static final CacheService instance = CacheService._();

  static const String _themeModeKey = 'app_theme_mode';

  SharedPreferences? _preferences;

  Future<void> init() async {
    _preferences ??= await SharedPreferences.getInstance();
  }

  Future<void> setString(String key, String value) async {
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  String? getString(String key) {
    return _preferences?.getString(key);
  }

  Future<void> setBool(String key, bool value) async {
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  bool? getBool(String key) {
    return _preferences?.getBool(key);
  }

  Future<void> setInt(String key, int value) async {
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  int? getInt(String key) {
    return _preferences?.getInt(key);
  }

  Future<void> remove(String key) async {
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  Future<void> clear() async {
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    await prefs.clear();
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await setString(_themeModeKey, mode.name);
  }

  ThemeMode getThemeMode({ThemeMode fallback = ThemeMode.light}) {
    final storedMode = getString(_themeModeKey);
    if (storedMode == ThemeMode.dark.name) return ThemeMode.dark;
    if (storedMode == ThemeMode.light.name) return ThemeMode.light;
    if (storedMode == ThemeMode.system.name) return ThemeMode.system;
    return fallback;
  }
}
