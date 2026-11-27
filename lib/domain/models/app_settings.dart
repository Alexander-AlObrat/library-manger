import 'package:flutter/material.dart';

/// Preferred player mode for anime video playback.
enum VideoPlayerPreference {
  builtIn,
  externalDefault,
  externalCustom;

  String labelFor(String languageCode) {
    if (languageCode == 'en') {
      return switch (this) {
        VideoPlayerPreference.builtIn => 'Built-in App Player',
        VideoPlayerPreference.externalDefault => 'System Default Player',
        VideoPlayerPreference.externalCustom => 'Custom External Player',
      };
    }
    return arabicLabel;
  }

  String get arabicLabel => switch (this) {
    VideoPlayerPreference.builtIn => 'المشغل الداخلي للتطبيق',
    VideoPlayerPreference.externalDefault => 'المشغل الافتراضي للنظام',
    VideoPlayerPreference.externalCustom => 'مشغل خارجي مخصص',
  };

  static VideoPlayerPreference fromString(String? value) {
    return VideoPlayerPreference.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VideoPlayerPreference.builtIn,
    );
  }
}

/// Application preferences persisted locally.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'ar',
    this.playerPreference = VideoPlayerPreference.builtIn,
    this.customPlayerPath = '',
    this.showAdultContent = true,
    this.googleDriveClientId = '',
    this.googleDriveClientSecret = '',
  });

  final ThemeMode themeMode;
  final String languageCode;
  final VideoPlayerPreference playerPreference;
  final String customPlayerPath;
  final bool showAdultContent;
  final String googleDriveClientId;
  final String googleDriveClientSecret;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    VideoPlayerPreference? playerPreference,
    String? customPlayerPath,
    bool? showAdultContent,
    String? googleDriveClientId,
    String? googleDriveClientSecret,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      playerPreference: playerPreference ?? this.playerPreference,
      customPlayerPath: customPlayerPath ?? this.customPlayerPath,
      showAdultContent: showAdultContent ?? this.showAdultContent,
      googleDriveClientId: googleDriveClientId ?? this.googleDriveClientId,
      googleDriveClientSecret:
          googleDriveClientSecret ?? this.googleDriveClientSecret,
    );
  }
}
