import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/services/app_info_service.dart';
import 'data/services/database_service.dart';
import 'data/services/security_service.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/home_shell.dart';
import 'ui/features/library/view_models/library_view_model.dart';
import 'ui/features/lock/lock_screen.dart';
import 'ui/features/settings/view_models/settings_view_model.dart';
import 'ui/features/splash/splash_screen.dart';

class PersonalLibraryApp extends StatefulWidget {
  const PersonalLibraryApp({super.key});

  @override
  State<PersonalLibraryApp> createState() => _PersonalLibraryAppState();
}

class _PersonalLibraryAppState extends State<PersonalLibraryApp> {
  final _settingsViewModel = SettingsViewModel();
  final _libraryViewModel = LibraryViewModel();
  final _securityService = SecurityService();

  bool _initializing = true;
  bool _unlocked = false;
  AppVersionInfo? _splashVersion;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final versionFuture = AppInfoService.instance.getVersionInfo();
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 1100));

    _splashVersion = await versionFuture;
    if (mounted) setState(() {});

    await DatabaseService.instance.initialize();
    await _settingsViewModel.initialize();
    await _libraryViewModel.loadAll(showSkeleton: true);
    await minDelay;

    if (!mounted) return;
    setState(() {
      _initializing = false;
      _unlocked = !_settingsViewModel.securityStatus.lockEnabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsViewModel,
      builder: (context, _) {
        Widget home;
        if (_initializing) {
          home = SplashScreen(versionInfo: _splashVersion);
        } else if (!_unlocked && _settingsViewModel.securityStatus.lockEnabled) {
          home = LockScreen(
            securityService: _securityService,
            status: _settingsViewModel.securityStatus,
            onUnlocked: ({required bool requirePasswordChange}) async {
              await _settingsViewModel.refreshSecurityStatus();
              if (!mounted) return;
              setState(() => _unlocked = !requirePasswordChange);
            },
          );
        } else {
          home = HomeShell(
            libraryViewModel: _libraryViewModel,
            settingsViewModel: _settingsViewModel,
          );
        }

        return MaterialApp(
          title: _settingsViewModel.settings.languageCode == 'en'
              ? 'Personal Library'
              : 'مكتبتي الشخصية',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _settingsViewModel.settings.themeMode,
          locale: Locale(_settingsViewModel.settings.languageCode),
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        );
      },
    );
  }
}
