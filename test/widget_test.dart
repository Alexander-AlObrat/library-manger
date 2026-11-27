import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_library/data/services/app_info_service.dart';
import 'package:personal_library/ui/core/widgets/skeleton_loader.dart';
import 'package:personal_library/ui/features/splash/splash_screen.dart';

void main() {
  testWidgets('SplashScreen renders app title, version, and developer info', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: SplashScreen(
          versionInfo: AppVersionInfo(
            appName: 'مكتبتي الشخصية',
            version: '1.2.3',
            buildNumber: '45',
          ),
        ),
      ),
    );

    expect(find.text('مكتبتي الشخصية'), findsOneWidget);
    expect(find.textContaining('v1.2.3 (45)'), findsOneWidget);
    expect(find.textContaining('اسكندر العبرات'), findsOneWidget);
  });

  testWidgets('SplashScreen renders English localization when locale is en', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: SplashScreen(
          versionInfo: AppVersionInfo(
            appName: 'Personal Library',
            version: '1.2.3',
            buildNumber: '45',
          ),
        ),
      ),
    );

    expect(find.text('Personal Library'), findsOneWidget);
    expect(find.textContaining('Eskander AlObrat'), findsOneWidget);
  });

  testWidgets('MediaGridSkeleton renders skeleton cards cleanly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MediaGridSkeleton()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(SkeletonBox), findsWidgets);
  });
}
