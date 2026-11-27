import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';

class SettingsRepository {
  static const _kThemeMode = 'app_theme_mode';
  static const _kLanguageCode = 'app_language_code';
  static const _kPlayerPref = 'app_player_pref';
  static const _kCustomPlayerPath = 'app_custom_player_path';
  static const _kShowAdult = 'app_show_adult';
  static const _kDriveClientId = 'gdrive_client_id';
  static const _kDriveClientSecret = 'gdrive_client_secret';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(_kThemeMode) ?? ThemeMode.system.index;
    final safeThemeIndex =
        (themeIndex >= 0 && themeIndex < ThemeMode.values.length)
            ? themeIndex
            : ThemeMode.system.index;
    final lang = prefs.getString(_kLanguageCode) ?? 'ar';

    return AppSettings(
      themeMode: ThemeMode.values[safeThemeIndex],
      languageCode: (lang == 'en' || lang == 'ar') ? lang : 'ar',
      playerPreference: VideoPlayerPreference.fromString(
        prefs.getString(_kPlayerPref),
      ),
      customPlayerPath: prefs.getString(_kCustomPlayerPath) ?? '',
      showAdultContent: prefs.getBool(_kShowAdult) ?? true,
      googleDriveClientId: prefs.getString(_kDriveClientId) ?? '',
      googleDriveClientSecret: prefs.getString(_kDriveClientSecret) ?? '',
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kThemeMode, settings.themeMode.index);
    await prefs.setString(_kLanguageCode, settings.languageCode);
    await prefs.setString(_kPlayerPref, settings.playerPreference.name);
    await prefs.setString(_kCustomPlayerPath, settings.customPlayerPath);
    await prefs.setBool(_kShowAdult, settings.showAdultContent);
    await prefs.setString(_kDriveClientId, settings.googleDriveClientId);
    await prefs.setString(
      _kDriveClientSecret,
      settings.googleDriveClientSecret,
    );
  }
}
