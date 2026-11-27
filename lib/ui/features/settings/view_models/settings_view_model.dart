import 'package:flutter/material.dart';

import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/services/app_info_service.dart';
import '../../../../data/services/security_service.dart';
import '../../../../domain/models/app_settings.dart';

/// Manages global application settings, version info, and security lock state.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    SettingsRepository? settingsRepository,
    SecurityService? securityService,
    AppInfoService? appInfoService,
  }) : _settingsRepo = settingsRepository ?? SettingsRepository(),
       _securityService = securityService ?? SecurityService(),
       _appInfoService = appInfoService ?? AppInfoService.instance;

  final SettingsRepository _settingsRepo;
  final SecurityService _securityService;
  final AppInfoService _appInfoService;

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  AppVersionInfo _versionInfo = const AppVersionInfo(
    appName: 'مكتبتي الشخصية',
    version: '1.0.0',
    buildNumber: '1',
  );
  AppVersionInfo get versionInfo => _versionInfo;

  SecurityStatus _securityStatus = const SecurityStatus(
    lockEnabled: false,
    biometricsEnabled: false,
    biometricsAvailable: false,
    mustChangePassword: false,
    hasRecoveryKey: false,
  );
  SecurityStatus get securityStatus => _securityStatus;

  Future<void> initialize() async {
    _settings = await _settingsRepo.load();
    _versionInfo = await _appInfoService.getVersionInfo();
    _securityStatus = await _securityService.getStatus();
    notifyListeners();
  }

  Future<void> refreshSecurityStatus() async {
    _securityStatus = await _securityService.getStatus();
    notifyListeners();
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    await _settingsRepo.save(_settings);
    notifyListeners();
  }

  Future<void> updateLanguageCode(String languageCode) async {
    if (languageCode != 'ar' && languageCode != 'en') return;
    _settings = _settings.copyWith(languageCode: languageCode);
    await _settingsRepo.save(_settings);
    notifyListeners();
  }

  Future<void> updatePlayerPreference(
    VideoPlayerPreference preference, {
    String? customPath,
  }) async {
    _settings = _settings.copyWith(
      playerPreference: preference,
      customPlayerPath: customPath ?? _settings.customPlayerPath,
    );
    await _settingsRepo.save(_settings);
    notifyListeners();
  }

  Future<void> updateShowAdultContent(bool show) async {
    _settings = _settings.copyWith(showAdultContent: show);
    await _settingsRepo.save(_settings);
    notifyListeners();
  }

  Future<void> updateDriveConfig({
    required String clientId,
    required String clientSecret,
  }) async {
    _settings = _settings.copyWith(
      googleDriveClientId: clientId,
      googleDriveClientSecret: clientSecret,
    );
    await _settingsRepo.save(_settings);
    notifyListeners();
  }
}
