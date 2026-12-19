import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhtk_schedule/core/constants.dart';
import 'package:nhtk_schedule/update/app_version.dart';
import 'package:nhtk_schedule/update/update_controller.dart';
import 'package:nhtk_schedule/update/update_service.dart';

class InstallService extends UpdateService {
  static const current = AppVersion(major: 1, minor: 5, patch: 0, buildNumber: 7);
  static const release = AppReleaseInfo(
    version: AppVersion(major: 1, minor: 6, patch: 0, buildNumber: 8),
    fileName: 'update.apk',
    downloadUrl: 'https://example.com/update.apk',
    htmlUrl: 'https://example.com/release',
  );
  bool allowed = false;
  bool failSettings = false;
  bool failInstall = false;
  bool missing = false;
  int downloads = 0;
  int settingsOpened = 0;
  int installs = 0;
  Completer<void>? installGate;

  @override
  bool get supportsDirectApkInstall => true;
  @override
  Future<AppVersion> getInstalledVersion() async => current;
  @override
  Future<UpdateCheckResult> checkForUpdate() async =>
      const UpdateCheckResult(currentVersion: current, latestRelease: release);
  @override
  Future<String> downloadApk(AppReleaseInfo release, {
    required void Function(int, int) onProgress,
    CancelToken? cancelToken,
  }) async {
    downloads++;
    onProgress(100, 100);
    return '/cache/update.apk';
  }
  @override
  Future<bool> canInstallPackages() async => allowed;
  @override
  Future<void> openInstallPermissionSettings() async {
    settingsOpened++;
    if (failSettings) throw const UpdateServiceException('Настройки недоступны');
  }
  @override
  Future<void> installApk(String apkPath) async {
    installs++;
    if (missing) throw const UpdateServiceException('Нет файла', missingFile: true);
    if (failInstall) throw const UpdateServiceException('APK подписан другим ключом');
    if (installGate != null) await installGate!.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Повторная загрузка после очистки кеша Android', () async {
    final service = InstallService()..allowed = true..missing = true;
    final controller = UpdateController(service);
    addTearDown(controller.dispose);
    await controller.checkForUpdate();
    await controller.startUpdate();
    expect(controller.state.downloadedApkPath, isNull);
    service.missing = false;
    await controller.startUpdate();
    expect(service.downloads, 2);
    expect(service.installs, 2);
  });

  test('Для одного APK сохраняется резервный адрес из main', () {
    const release = InstallService.release;
    const mirror = AppReleaseInfo(
      version: AppVersion(major: 1, minor: 6, patch: 0, buildNumber: 8),
      fileName: 'update.apk',
      downloadUrl: 'raw', htmlUrl: 'main', apiRawDownloadUrl: 'api',
    );
    final selected = UpdateService.selectNewestRelease([release, mirror])!;
    expect(selected.downloadUrl, release.downloadUrl);
    expect(selected.apiRawDownloadUrl, 'api');
  });

  test('ошибка настроек видна, APK сохраняется для повторной установки', () async {
    final service = InstallService()..failSettings = true;
    final controller = UpdateController(service);
    addTearDown(controller.dispose);
    await controller.checkForUpdate();
    await controller.startUpdate();
    expect(controller.state.phase, UpdatePhase.error);
    expect(controller.state.errorMessage, 'Настройки недоступны');
    expect(controller.state.downloadedApkPath, '/cache/update.apk');
    service.allowed = true;
    await controller.startUpdate();
    expect(service.downloads, 1);
    expect(service.installs, 1);
    expect(controller.state.errorMessage, isNull);
  });

  test('возврат без разрешения не открывает настройки в цикле', () async {
    final service = InstallService();
    final controller = UpdateController(service);
    addTearDown(controller.dispose);
    await controller.checkForUpdate();
    await controller.startUpdate();
    await controller.onAppResumed();
    expect(controller.state.phase, UpdatePhase.awaitingPermission);
    expect(service.settingsOpened, 1);
    expect(service.installs, 0);
    service.allowed = true;
    service.failInstall = true;
    await controller.onAppResumed();
    expect(controller.state.phase, UpdatePhase.error);
    expect(controller.state.errorMessage, contains('другим ключом'));
    expect(service.downloads, 1);
  });

  test('двойное нажатие не запускает два установщика', () async {
    final service = InstallService()..allowed = true;
    service.installGate = Completer<void>();
    final controller = UpdateController(service);
    addTearDown(controller.dispose);
    await controller.checkForUpdate();
    final first = controller.startUpdate();
    await Future<void>.delayed(Duration.zero);
    await controller.startUpdate();
    expect(service.installs, 1);
    service.installGate!.complete();
    await first;
  });

  group('Android method channel failures', () {
    const channel = MethodChannel(AppConstants.updaterChannel);
    setUp(() { debugDefaultTargetPlatformOverride = TargetPlatform.android; });
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    test('ошибка проверки разрешения не считается выданным разрешением', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'PERMISSION_ERROR', message: 'Ошибка разрешения');
      });
      await expectLater(UpdateService().canInstallPackages(),
          throwsA(isA<UpdateServiceException>()));
    });
    test('установщик вернул false — это ошибка, а не успех', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => false);
      await expectLater(UpdateService().installApk('/cache/update.apk'),
          throwsA(isA<UpdateServiceException>()));
    });
    test('отсутствующий native bridge даёт понятную ошибку', () async {
      await expectLater(UpdateService().installApk('/cache/update.apk'),
          throwsA(isA<UpdateServiceException>()));
    });
  });
}
