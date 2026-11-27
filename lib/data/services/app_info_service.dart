import 'package:package_info_plus/package_info_plus.dart';

/// Holds resolved application version metadata for Splash and Settings screens.
class AppVersionInfo {
  const AppVersionInfo({
    required this.appName,
    required this.version,
    required this.buildNumber,
  });

  final String appName;
  final String version;
  final String buildNumber;

  String get formattedVersion => 'v$version ($buildNumber)';
}

class AppInfoService {
  AppInfoService._();
  static final AppInfoService instance = AppInfoService._();

  AppVersionInfo? _cached;

  Future<AppVersionInfo> getVersionInfo() async {
    if (_cached != null) return _cached!;
    try {
      final info = await PackageInfo.fromPlatform();
      _cached = AppVersionInfo(
        appName: info.appName.isNotEmpty ? info.appName : 'مكتبتي الشخصية',
        version: info.version,
        buildNumber: info.buildNumber,
      );
    } catch (_) {
      _cached = const AppVersionInfo(
        appName: 'مكتبتي الشخصية',
        version: '1.0.0',
        buildNumber: '1',
      );
    }
    return _cached!;
  }
}
