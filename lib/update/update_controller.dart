/// Контроллер состояния проверки и установки обновлений приложения.
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import 'app_version.dart';
import 'update_service.dart';

enum UpdatePhase {
  /// Проверка ещё не запускалась.
  idle,

  /// Выполняется запрос к GitHub.
  checking,

  /// Проверено — установлена последняя версия.
  upToDate,

  /// Найдена более новая версия (показываем кнопку «Обновить приложение»).
  updateAvailable,

  /// Идёт скачивание APK обновления.
  downloading,

  /// Требуется однократное разрешение Android на установку пакетов.
  awaitingPermission,

  /// APK скачан и готов к запуску системного установщика.
  readyToInstall,

  /// Ошибка при проверке или скачивании.
  error,
}

class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.idle,
    required this.installedVersion,
    this.availableUpdate,
    this.downloadedBytes = 0,
    this.totalBytes = -1,
    this.downloadedApkPath,
    this.errorMessage,
  });

  final UpdatePhase phase;
  final AppVersion installedVersion;
  final AppReleaseInfo? availableUpdate;
  final int downloadedBytes;
  final int totalBytes;
  final String? downloadedApkPath;
  final String? errorMessage;

  bool get isBusy =>
      phase == UpdatePhase.checking || phase == UpdatePhase.downloading;

  /// Показывать ли кнопку «Обновить приложение».
  bool get hasUpdate => availableUpdate != null;

  double? get progress {
    if (totalBytes <= 0) return null;
    return (downloadedBytes / totalBytes).clamp(0.0, 1.0);
  }

  UpdateState copyWith({
    UpdatePhase? phase,
    AppVersion? installedVersion,
    AppReleaseInfo? availableUpdate,
    bool clearAvailableUpdate = false,
    int? downloadedBytes,
    int? totalBytes,
    String? downloadedApkPath,
    bool clearDownloadedPath = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UpdateState(
      phase: phase ?? this.phase,
      installedVersion: installedVersion ?? this.installedVersion,
      availableUpdate: clearAvailableUpdate
          ? null
          : (availableUpdate ?? this.availableUpdate),
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadedApkPath: clearDownloadedPath
          ? null
          : (downloadedApkPath ?? this.downloadedApkPath),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());

final appUpdateProvider =
    StateNotifierProvider<UpdateController, UpdateState>((ref) {
  return UpdateController(ref.watch(updateServiceProvider));
});

class UpdateController extends StateNotifier<UpdateState> {
  UpdateController(this._service)
      : super(
          UpdateState(
            installedVersion: AppVersion.tryParse(AppConstants.appVersion) ??
                const AppVersion(
                  major: 1,
                  minor: 5,
                  patch: 0,
                  buildNumber: AppConstants.appBuildNumber,
                ),
          ),
        ) {
    _loadInstalledVersion();
  }

  final UpdateService _service;
  CancelToken? _cancelToken;
  bool _startingUpdate = false;

  Future<void> _loadInstalledVersion() async {
    try {
      final current = await _service.getInstalledVersion();
      if (mounted) state = state.copyWith(installedVersion: current);
    } catch (_) {
      // Keep the built-in fallback; checking updates reports any service errors.
    }
  }

  /// Проверяет наличие последнего обновления.
  Future<void> checkForUpdate() async {
    if (state.isBusy || _startingUpdate) return;
    state = state.copyWith(
      phase: UpdatePhase.checking,
      clearError: true,
    );

    try {
      final result = await _service.checkForUpdate();
      if (!mounted) return;
      if (result.hasUpdate) {
        final sameApk = state.downloadedApkPath != null &&
            state.availableUpdate?.version == result.latestRelease?.version;
        state = state.copyWith(
          phase: sameApk
              ? UpdatePhase.readyToInstall
              : UpdatePhase.updateAvailable,
          installedVersion: result.currentVersion,
          availableUpdate: result.latestRelease,
          clearDownloadedPath: !sameApk,
          clearError: true,
        );
      } else {
        state = state.copyWith(
          phase: UpdatePhase.upToDate,
          installedVersion: result.currentVersion,
          clearAvailableUpdate: true,
          clearDownloadedPath: true,
          clearError: true,
        );
      }
    } on UpdateServiceException catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        phase: UpdatePhase.error,
        errorMessage: e.message,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        phase: UpdatePhase.error,
        errorMessage: 'Не удалось проверить наличие обновлений.',
      );
    }
  }

  /// Скачивает новую версию APK (если ещё не скачана) и запускает установку обновления.
  Future<void> startUpdate() async {
    if (_startingUpdate || state.isBusy) return;
    _startingUpdate = true;
    try {
      await _startUpdate();
    } on UpdateServiceException catch (e) {
      if (mounted) {
        state = state.copyWith(phase: UpdatePhase.error, errorMessage: e.message);
      }
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          phase: UpdatePhase.error,
          errorMessage: 'Не удалось запустить обновление. Попробуйте ещё раз или откройте загрузку в браузере.',
        );
      }
    } finally {
      _startingUpdate = false;
    }
  }

  Future<void> _startUpdate() async {
    final release = state.availableUpdate;
    if (release == null || state.isBusy) return;

    // На платформах без прямой установки APK открываем страницу скачивания в браузере.
    if (!_service.supportsDirectApkInstall) {
      await openInBrowser();
      return;
    }

    var apkPath = state.downloadedApkPath;
    if (apkPath == null) {
      final token = CancelToken();
      _cancelToken = token;
      state = state.copyWith(
        phase: UpdatePhase.downloading,
        downloadedBytes: 0,
        totalBytes: release.sizeBytes ?? -1,
        clearError: true,
      );

      try {
        apkPath = await _service.downloadApk(
          release,
          cancelToken: token,
          onProgress: (received, total) {
            if (!mounted) return;
            state = state.copyWith(
              downloadedBytes: received,
              totalBytes: total,
            );
          },
        );
      } on UpdateCancelledException {
        _cancelToken = null;
        if (!mounted) return;
        state = state.copyWith(
          phase: UpdatePhase.updateAvailable,
          downloadedBytes: 0,
          clearError: true,
        );
        return;
      } on UpdateServiceException catch (e) {
        _cancelToken = null;
        if (!mounted) return;
        state = state.copyWith(
          phase: UpdatePhase.error,
          errorMessage: e.message,
        );
        return;
      } catch (_) {
        _cancelToken = null;
        if (!mounted) return;
        state = state.copyWith(
          phase: UpdatePhase.error,
          errorMessage:
              'Ошибка при скачивании APK. Попробуйте ещё раз или скачайте через браузер.',
        );
        return;
      }
      _cancelToken = null;
    }

    if (!mounted) return;

    // Preserve the download even when the permission bridge/settings fails.
    state = state.copyWith(downloadedApkPath: apkPath);
    final allowed = await _service.canInstallPackages();
    if (!mounted) return;
    if (!allowed) {
      state = state.copyWith(
        phase: UpdatePhase.awaitingPermission,
        downloadedApkPath: apkPath,
        clearError: true,
      );
      await _service.openInstallPermissionSettings();
      return;
    }

    state = state.copyWith(
      phase: UpdatePhase.readyToInstall,
      downloadedApkPath: apkPath,
      clearError: true,
    );

    try {
      await _service.installApk(apkPath);
    } on UpdateServiceException catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        phase: UpdatePhase.error,
        clearDownloadedPath: e.missingFile,
        errorMessage: e.message,
      );
    }
  }

  /// Вызывается при возвращении пользователя из системных настроек разрешений Android.
  Future<void> onAppResumed() async {
    if (state.phase != UpdatePhase.awaitingPermission) return;
    if (_startingUpdate) return;
    try {
      // Returning without granting permission must not reopen settings in a loop.
      if (!await _service.canInstallPackages() || !mounted) return;
      await startUpdate();
    } on UpdateServiceException catch (e) {
      if (mounted) state = state.copyWith(phase: UpdatePhase.error, errorMessage: e.message);
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          phase: UpdatePhase.error,
          errorMessage: 'Не удалось проверить разрешение установки APK.',
        );
      }
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel('disposed');
    super.dispose();
  }

  /// Отменяет текущую загрузку APK.
  void cancelDownload() {
    _cancelToken?.cancel('user_cancelled');
    _cancelToken = null;
  }

  /// Открывает страницу обновления/APK во внешнем браузере (резервный способ).
  Future<void> openInBrowser() async {
    final release = state.availableUpdate;
    final rawUrl = release?.htmlUrl ?? AppConstants.githubWebRepoUrl;
    final uri = Uri.tryParse(rawUrl);
    try {
      if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw const UpdateServiceException('Не удалось открыть браузер для загрузки обновления.');
      }
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          phase: UpdatePhase.error,
          errorMessage: 'Не удалось открыть браузер для загрузки обновления.',
        );
      }
    }
  }
}
