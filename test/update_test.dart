import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nhtk_schedule/ui/widgets/app_update_card.dart';
import 'package:nhtk_schedule/update/app_version.dart';
import 'package:nhtk_schedule/update/update_controller.dart';
import 'package:nhtk_schedule/update/update_service.dart';

class _FakeUpdateService extends UpdateService {
  _FakeUpdateService({
    required this.installed,
  });

  final AppVersion installed;
  AppReleaseInfo? remote;
  int checkCalls = 0;

  @override
  Future<AppVersion> getInstalledVersion() async => installed;

  @override
  Future<UpdateCheckResult> checkForUpdate() async {
    checkCalls++;
    return UpdateCheckResult(
      currentVersion: installed,
      latestRelease: remote,
    );
  }
}

void main() {
  group('AppVersion', () {
    test('парсит версии из тегов и имён APK-файлов', () {
      expect(
        AppVersion.tryParse('app-release-v1.3.0+4-2026-12-08.apk'),
        const AppVersion(major: 1, minor: 3, patch: 0, buildNumber: 4),
      );
      expect(
        AppVersion.tryParse('app-release-v1.0.0+1-2026-12-07e.apk'),
        const AppVersion(major: 1, minor: 0, patch: 0, buildNumber: 1),
      );
      expect(
        AppVersion.tryParse('v2.1.5'),
        const AppVersion(major: 2, minor: 1, patch: 5),
      );
      expect(AppVersion.tryParse('invalid'), isNull);
    });

    test('корректно сравнивает более старые, равные и более новые версии', () {
      const current = AppVersion(major: 1, minor: 3, patch: 0, buildNumber: 4);
      const older = AppVersion(major: 1, minor: 2, patch: 0, buildNumber: 3);
      const same = AppVersion(major: 1, minor: 3, patch: 0, buildNumber: 4);
      const newerBuild =
          AppVersion(major: 1, minor: 3, patch: 0, buildNumber: 5);
      const newerMinor = AppVersion(major: 1, minor: 4, patch: 0);

      expect(older.isNewerThan(current), isFalse);
      expect(same.isNewerThan(current), isFalse);
      expect(newerBuild.isNewerThan(current), isTrue);
      expect(newerMinor.isNewerThan(current), isTrue);
    });
  });

  group('UpdateService парсеры GitHub', () {
    test('выбирает самый свежий APK среди веток и релизов', () {
      final fromContents = UpdateService.parseContentsApkResponse(
        [
          {
            'name': 'app-release-v1.2.0+3-2026-12-08.apk',
            'size': 65395399,
            'download_url':
                'https://raw.githubusercontent.com/GeF00L1/ScheduleNHTK-Working/main/apk/app-release-v1.2.0+3-2026-12-08.apk',
            'html_url':
                'https://github.com/GeF00L1/ScheduleNHTK-Working/blob/main/apk/app-release-v1.2.0%2B3-2026-12-08.apk',
          },
        ],
        ref: 'main',
      );

      final fromReleases = UpdateService.parseReleasesResponse([
        {
          'draft': false,
          'tag_name': 'v1.4.0+5',
          'name': 'Release 1.4.0',
          'body': 'Улучшения виджетов и расписания',
          'html_url':
              'https://github.com/GeF00L1/ScheduleNHTK-Working/releases/tag/v1.4.0+5',
          'assets': [
            {
              'name': 'app-release-v1.4.0+5-2026-12-09.apk',
              'size': 66000000,
              'browser_download_url':
                  'https://github.com/GeF00L1/ScheduleNHTK-Working/releases/download/v1.4.0+5/app-release-v1.4.0+5-2026-12-09.apk',
            },
          ],
        },
      ]);

      final best = UpdateService.selectNewestRelease([
        ...fromContents,
        ...fromReleases,
      ]);

      expect(best, isNotNull);
      expect(best!.version.fullLabel, '1.4.0+5');
      expect(best.notes, 'Улучшения виджетов и расписания');
    });

    test('разбирает пакеты .ipa для iOS из релизов и папки ipa/', () {
      final iosFromContents = UpdateService.parseContentsApkResponse(
        [
          {
            'name': 'app-release-v1.4.0+5-2026-12-08.ipa',
            'size': 28500000,
            'download_url':
                'https://raw.githubusercontent.com/GeF00L1/ScheduleNHTK-Working/main/ipa/app-release-v1.4.0+5-2026-12-08.ipa',
            'html_url':
                'https://github.com/GeF00L1/ScheduleNHTK-Working/blob/main/ipa/app-release-v1.4.0%2B5-2026-12-08.ipa',
          },
        ],
        ref: 'main',
        folder: 'ipa',
        extensionFilter: '.ipa',
      );

      expect(iosFromContents, hasLength(1));
      expect(iosFromContents.first.version.fullLabel, '1.4.0+5');
      expect(iosFromContents.first.fileName,
          'app-release-v1.4.0+5-2026-12-08.ipa');
    });
  });

  group('AppUpdateCard UI', () {
    for (final size in const [Size(280, 640), Size(840, 600)]) {
      testWidgets(
        'показывает кнопку проверки и при наличии обновления добавляет кнопку «Обновить приложение» (${size.width.toInt()}x${size.height.toInt()})',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final fakeService = _FakeUpdateService(
            installed:
                const AppVersion(major: 1, minor: 3, patch: 0, buildNumber: 4),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                updateServiceProvider.overrideWithValue(fakeService),
              ],
              child: const MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: AppUpdateCard(marginH: 12),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Изначально есть «Проверить обновления», но нет «Обновить приложение»
          expect(find.text('Проверить обновления'), findsOneWidget);
          expect(find.text('Обновить приложение'), findsNothing);

          // Проверка, когда обновлений нет
          await tester.tap(find.text('Проверить обновления'));
          await tester.pumpAndSettle();
          expect(fakeService.checkCalls, 1);
          expect(
            find.text('У вас установлена актуальная последняя версия приложения.'),
            findsOneWidget,
          );
          expect(find.text('Обновить приложение'), findsNothing);

          // Теперь на сервере появилась новая версия 1.4.0+5
          fakeService.remote = const AppReleaseInfo(
            version: AppVersion(major: 1, minor: 4, patch: 0, buildNumber: 5),
            fileName: 'app-release-v1.4.0+5-2026-12-09.apk',
            downloadUrl: 'https://example.com/app.apk',
            htmlUrl: 'https://example.com/release',
            sizeBytes: 65395399,
            notes: 'Добавлена проверка обновлений.',
          );

          await tester.tap(find.text('Проверить обновления'));
          await tester.pumpAndSettle();

          expect(fakeService.checkCalls, 2);
          expect(find.text('Обновить приложение'), findsOneWidget);
          expect(find.textContaining('1.4.0'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
