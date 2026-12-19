/// Сервис проверки обновлений на GitHub, скачивания APK и запуска установщика Android.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import 'app_version.dart';

/// Информация о доступном релизе приложения.
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.version,
    required this.fileName,
    required this.downloadUrl,
    required this.htmlUrl,
    this.apiRawDownloadUrl,
    this.sizeBytes,
    this.notes,
    this.publishedAt,
  });

  final AppVersion version;
  final String fileName;

  /// Прямая ссылка на скачивание APK (GitHub Releases или raw).
  final String downloadUrl;

  /// Резервная прямая ссылка через `api.github.com` (`Accept: application/vnd.github.raw+json`),
  /// если `raw.githubusercontent.com` недоступен у мобильного оператора.
  final String? apiRawDownloadUrl;

  /// Веб-страница файла/релиза на `github.com` для открытия в браузере.
  final String htmlUrl;

  final int? sizeBytes;
  final String? notes;
  final DateTime? publishedAt;

  /// Человекочитаемый размер файла, например «62.4 МБ».
  String? get formattedSize {
    final bytes = sizeBytes;
    if (bytes == null || bytes <= 0) return null;
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} МБ';
  }
}

/// Результат проверки обновлений.
class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.latestRelease,
  });

  final AppVersion currentVersion;
  final AppReleaseInfo? latestRelease;

  bool get hasUpdate =>
      latestRelease != null &&
      latestRelease!.version.isNewerThan(currentVersion);
}

class UpdateService {
  UpdateService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(minutes: 5),
                headers: const {
                  'User-Agent': AppConstants.userAgent,
                  'Accept': 'application/vnd.github+json',
                },
              ),
            );

  final Dio _dio;
  static const MethodChannel _channel =
      MethodChannel(AppConstants.updaterChannel);

  /// Получает текущую установленную версию приложения (из Android PackageInfo / iOS Info.plist либо из констант).
  Future<AppVersion> getInstalledVersion() async {
    const fallback = AppVersion(
      major: 1,
      minor: 5,
      patch: 0,
      buildNumber: AppConstants.appBuildNumber,
    );
    final parsedFallback =
        AppVersion.tryParse(AppConstants.appVersion) ?? fallback;

    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (!isMobile) {
      return parsedFallback;
    }

    try {
      final map =
          await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (map == null) return parsedFallback;
      final versionName = (map['versionName'] as String?)?.trim() ?? '';
      final versionCode = map['versionCode'] as int?;
      if (versionName.isEmpty) return parsedFallback;
      final combined =
          versionCode != null && versionCode > 0 ? '$versionName+$versionCode' : versionName;
      return AppVersion.tryParse(combined) ?? parsedFallback;
    } catch (_) {
      return parsedFallback;
    }
  }

  /// Проверяет наличие новой версии в GitHub Releases, в папке `apk/` (`ipa/` на iOS)
  /// ветки `main`. Тестовые пакеты из открытых PR не устанавливаются автоматически.
  Future<UpdateCheckResult> checkForUpdate() async {
    final current = await getInstalledVersion();
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final packageExt = isIos ? '.ipa' : '.apk';
    final repoDir = isIos ? 'ipa' : 'apk';

    final candidates = <AppReleaseInfo>[];
    var anyNetworkSuccess = false;
    Object? lastError;

    // 1. GitHub Releases (/releases)
    try {
      final resp = await _dio.get<dynamic>(
        '${AppConstants.githubApiBaseUrl}/repos/'
        '${AppConstants.githubOwner}/${AppConstants.githubRepo}/releases',
        queryParameters: const {'per_page': 10},
      );
      anyNetworkSuccess = true;
      candidates.addAll(
        parseReleasesResponse(resp.data, extensionFilter: packageExt),
      );
    } catch (e) {
      lastError = e;
    }

    // 2. Папка apk/ (или ipa/ на iOS) в основной ветке (main)
    try {
      final resp = await _dio.get<dynamic>(
        '${AppConstants.githubApiBaseUrl}/repos/'
        '${AppConstants.githubOwner}/${AppConstants.githubRepo}/contents/$repoDir',
      );
      anyNetworkSuccess = true;
      candidates.addAll(
        parseContentsApkResponse(
          resp.data,
          ref: 'main',
          folder: repoDir,
          extensionFilter: packageExt,
        ),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        anyNetworkSuccess = true;
      } else {
        lastError = e;
      }
    } catch (e) {
      lastError = e;
    }

    // Only published releases and main are trusted update channels.
    // Unmerged PRs may contain test packages signed by another key.

    // 4. Резервный обход через веб-страницу GitHub, если лимит API исчерпан (HTTP 403/429)
    if (!anyNetworkSuccess) {
      try {
        final htmlResp = await _dio.get<String>(
          '${AppConstants.githubWebRepoUrl}/tree/main/$repoDir',
          options: Options(
            headers: const {
              'User-Agent': AppConstants.userAgent,
              'Accept': 'text/html,application/xhtml+xml',
            },
            responseType: ResponseType.plain,
          ),
        );
        anyNetworkSuccess = true;
        candidates.addAll(
          parseWebApkTreeFallback(
            htmlResp.data ?? '',
            folder: repoDir,
            extensionFilter: packageExt,
          ),
        );
      } catch (e) {
        lastError = e;
      }
    }

    if (!anyNetworkSuccess && candidates.isEmpty) {
      throw UpdateServiceException(_friendlyNetworkMessage(lastError));
    }

    final best = selectNewestRelease(candidates);
    return UpdateCheckResult(currentVersion: current, latestRelease: best);
  }

  /// Разбор ответа `/repos/{owner}/{repo}/releases`.
  static List<AppReleaseInfo> parseReleasesResponse(
    dynamic data, {
    String extensionFilter = '.apk',
  }) {
    if (data is! List) return const [];
    final result = <AppReleaseInfo>[];
    final ext = extensionFilter.toLowerCase();

    for (final item in data) {
      if (item is! Map) continue;
      if (item['draft'] == true || item['prerelease'] == true) continue;

      final tagName = (item['tag_name'] as String?) ?? '';
      final releaseName = (item['name'] as String?) ?? '';
      final body = (item['body'] as String?)?.trim();
      final htmlUrl =
          (item['html_url'] as String?) ?? AppConstants.githubWebRepoUrl;
      final publishedRaw = item['published_at'] as String?;
      final publishedAt =
          publishedRaw != null ? DateTime.tryParse(publishedRaw) : null;

      final assets = item['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is! Map) continue;
          final assetName = (asset['name'] as String?) ?? '';
          if (!assetName.toLowerCase().endsWith(ext)) continue;
          final downloadUrl = (asset['browser_download_url'] as String?) ?? '';
          if (downloadUrl.isEmpty) continue;
          final version = AppVersion.tryParse(assetName) ??
              AppVersion.tryParse(tagName) ??
              AppVersion.tryParse(releaseName);
          if (version == null) continue;
          final size = asset['size'] is int ? asset['size'] as int : null;
          result.add(
            AppReleaseInfo(
              version: version,
              fileName: assetName,
              downloadUrl: downloadUrl,
              htmlUrl: htmlUrl,
              sizeBytes: size,
              notes: (body != null && body.isNotEmpty) ? body : null,
              publishedAt: publishedAt,
            ),
          );
        }
      }
    }
    return result;
  }

  /// Разбор ответа `/repos/{owner}/{repo}/contents/{folder}`.
  static List<AppReleaseInfo> parseContentsApkResponse(
    dynamic data, {
    required String ref,
    String folder = 'apk',
    String extensionFilter = '.apk',
  }) {
    if (data is! List) return const [];
    final result = <AppReleaseInfo>[];
    final ext = extensionFilter.toLowerCase();

    for (final item in data) {
      if (item is! Map) continue;
      final name = (item['name'] as String?) ?? '';
      if (!name.toLowerCase().endsWith(ext)) continue;
      final version = AppVersion.tryParse(name);
      if (version == null) continue;

      final encodedName = Uri.encodeComponent(name);
      final encodedRef = Uri.encodeComponent(ref);
      final rawUrl = (item['download_url'] as String?)?.isNotEmpty == true
          ? item['download_url'] as String
          : '${AppConstants.githubWebRepoUrl}/raw/$encodedRef/$folder/$encodedName';
      final apiRawUrl = '${AppConstants.githubApiBaseUrl}/repos/'
          '${AppConstants.githubOwner}/${AppConstants.githubRepo}/contents/$folder/'
          '$encodedName?ref=$encodedRef';
      final htmlUrl = (item['html_url'] as String?)?.isNotEmpty == true
          ? item['html_url'] as String
          : '${AppConstants.githubWebRepoUrl}/blob/$encodedRef/$folder/$encodedName';
      final size = item['size'] is int ? item['size'] as int : null;

      result.add(
        AppReleaseInfo(
          version: version,
          fileName: name,
          downloadUrl: rawUrl,
          apiRawDownloadUrl: apiRawUrl,
          htmlUrl: htmlUrl,
          sizeBytes: size,
        ),
      );
    }
    return result;
  }

  /// Извлекает имена head-веток из `/pulls?state=open`.
  static List<String> extractPrHeadBranches(dynamic data) {
    if (data is! List) return const [];
    final branches = <String>{};
    for (final item in data) {
      if (item is! Map) continue;
      final head = item['head'];
      if (head is! Map) continue;
      final ref = (head['ref'] as String?)?.trim();
      if (ref != null && ref.isNotEmpty) {
        branches.add(ref);
      }
    }
    return branches.toList();
  }

  /// Резервный поиск имён `app-release-v*.apk` / `.ipa` в HTML страницы папки.
  static List<AppReleaseInfo> parseWebApkTreeFallback(
    String html, {
    String folder = 'apk',
    String extensionFilter = '.apk',
  }) {
    final escapedExt = RegExp.escape(extensionFilter);
    final matches = RegExp(
      'app-release-v\\d+\\.\\d+\\.\\d+(?:\\+\\d+)?(?:-[0-9A-Za-z._-]+)?$escapedExt',
    ).allMatches(html);
    final seen = <String>{};
    final result = <AppReleaseInfo>[];
    for (final m in matches) {
      final name = m.group(0)!;
      if (!seen.add(name)) continue;
      final version = AppVersion.tryParse(name);
      if (version == null) continue;
      final encoded = Uri.encodeComponent(name);
      result.add(
        AppReleaseInfo(
          version: version,
          fileName: name,
          downloadUrl:
              '${AppConstants.githubWebRepoUrl}/raw/main/$folder/$encoded',
          apiRawDownloadUrl: '${AppConstants.githubApiBaseUrl}/repos/'
              '${AppConstants.githubOwner}/${AppConstants.githubRepo}'
              '/contents/$folder/$encoded?ref=main',
          htmlUrl:
              '${AppConstants.githubWebRepoUrl}/blob/main/$folder/$encoded',
        ),
      );
    }
    return result;
  }

  /// Выбирает самую свежую версию среди всех найденных источников.
  static AppReleaseInfo? selectNewestRelease(List<AppReleaseInfo> candidates) {
    if (candidates.isEmpty) return null;
    var best = candidates.first;
    for (var i = 1; i < candidates.length; i++) {
      final c = candidates[i];
      final cmp = c.version.compareTo(best.version);
      if (cmp > 0) {
        best = c;
      } else if (cmp == 0 && best.notes == null && c.notes != null) {
        // При равной версии предпочитаем GitHub Release с описанием изменений.
        best = c;
      }
    }
    // Releases and main often contain the same APK. Keep the second route
    // when the release CDN is unavailable on the device.
    if (best.apiRawDownloadUrl == null) {
      for (final other in candidates) {
        if (other.fileName == best.fileName && other.version == best.version &&
            other.apiRawDownloadUrl != null && other.sizeBytes == best.sizeBytes) {
          return AppReleaseInfo(
            version: best.version, fileName: best.fileName,
            downloadUrl: best.downloadUrl, htmlUrl: best.htmlUrl,
            apiRawDownloadUrl: other.apiRawDownloadUrl,
            sizeBytes: best.sizeBytes, notes: best.notes, publishedAt: best.publishedAt,
          );
        }
      }
    }
    return best;
  }

  /// Скачивает APK обновления во временную папку и проверяет целостность ZIP-заголовка.
  Future<String> downloadApk(
    AppReleaseInfo release, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    final cacheRoot = await getTemporaryDirectory();
    final updatesDir = Directory(p.join(cacheRoot.path, 'updates'));
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }

    final safeName =
        release.fileName.replaceAll(RegExp(r'[^A-Za-z0-9._+-]'), '_');
    final targetPath = p.join(updatesDir.path, safeName);
    final partPath = '$targetPath.part';

    final existing = File(targetPath);
    if (await existing.exists() && await _isValidApkFile(existing, release)) {
      final len = await existing.length();
      onProgress(len, len);
      return targetPath;
    }

    // Очищаем старые скачанные APK, чтобы не занимать память устройства
    await _cleanOldFiles(updatesDir, keepName: safeName);

    final urlsToTry = <({String url, Map<String, String> headers})>[
      (
        url: release.downloadUrl,
        headers: const {'User-Agent': AppConstants.userAgent, 'Accept': 'application/octet-stream'},
      ),
      if (release.apiRawDownloadUrl != null)
        (
          url: release.apiRawDownloadUrl!,
          headers: const {
            'User-Agent': AppConstants.userAgent,
            'Accept': 'application/vnd.github.raw+json',
          },
        ),
    ];

    Object? lastErr;
    for (final attempt in urlsToTry) {
      if (cancelToken?.isCancelled ?? false) {
        throw const UpdateCancelledException();
      }
      final partFile = File(partPath);
      if (await partFile.exists()) {
        await partFile.delete();
      }
      try {
        await _dio.download(
          attempt.url,
          partPath,
          cancelToken: cancelToken,
          options: Options(
            headers: attempt.headers,
            followRedirects: true,
            maxRedirects: 5,
          ),
          onReceiveProgress: (received, total) {
            final effectiveTotal =
                total > 0 ? total : (release.sizeBytes ?? -1);
            onProgress(received, effectiveTotal);
          },
        );

        if (await _isValidApkFile(partFile, release)) {
          if (await existing.exists()) {
            await existing.delete();
          }
          await partFile.rename(targetPath);
          return targetPath;
        }
        lastErr = const UpdateServiceException(
          'Скачанный файл повреждён или не является установочным пакетом APK.',
        );
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) {
          if (await partFile.exists()) {
            await partFile.delete();
          }
          throw const UpdateCancelledException();
        }
        lastErr = e;
      } catch (e) {
        lastErr = e;
      }
    }

    if (lastErr is UpdateServiceException) throw lastErr;
    throw UpdateServiceException(_friendlyNetworkMessage(lastErr));
  }

  Future<bool> _isValidApkFile(File file, AppReleaseInfo release) async {
    try {
      final length = await file.length();
      // Релизный Flutter APK не может быть меньше 1 МБ
      if (length < 1024 * 1024) return false;
      if (release.sizeBytes != null &&
          release.sizeBytes! > 0 &&
          length != release.sizeBytes!) {
        return false;
      }
      // Проверяем сигнатуру ZIP/APK: 0x50 0x4B 0x03 0x04 ("PK\x03\x04")
      final raf = await file.open();
      try {
        final header = await raf.read(4);
        if (header.length < 4) return false;
        return header[0] == 0x50 &&
            header[1] == 0x4B &&
            header[2] == 0x03 &&
            header[3] == 0x04;
      } finally {
        await raf.close();
      }
    } catch (_) {
      return false;
    }
  }

  Future<void> _cleanOldFiles(Directory dir, {required String keepName}) async {
    try {
      await for (final entity in dir.list()) {
        if (entity is File && p.basename(entity.path) != keepName) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Ошибки очистки старого кеша не критичны.
    }
  }

  bool get supportsDirectApkInstall =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> canInstallPackages() async {
    if (!supportsDirectApkInstall) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('canInstallPackages');
      if (ok == null) {
        throw const UpdateServiceException('Android не вернул состояние разрешения установки.');
      }
      return ok;
    } on PlatformException catch (e) {
      throw UpdateServiceException(e.message ?? 'Не удалось проверить разрешение установки APK.');
    } on MissingPluginException {
      throw const UpdateServiceException('В этой сборке недоступна установка APK. Скачайте обновление через браузер.');
    }
  }

  Future<void> openInstallPermissionSettings() async {
    if (!supportsDirectApkInstall) return;
    try {
      final opened = await _channel.invokeMethod<bool>('openInstallPermissionSettings');
      if (opened != true) {
        throw const UpdateServiceException('Не удалось открыть настройки разрешения установки APK.');
      }
    } on PlatformException catch (e) {
      throw UpdateServiceException(e.message ?? 'Не удалось открыть настройки установки APK.');
    } on MissingPluginException {
      throw const UpdateServiceException('В этой сборке недоступны настройки установки APK.');
    }
  }

  Future<void> installApk(String apkPath) async {
    if (!supportsDirectApkInstall) {
      throw const UpdateServiceException(
        'Прямая установка APK поддерживается только на Android.',
      );
    }
    try {
      final started = await _channel.invokeMethod<bool>('installApk', {'path': apkPath});
      if (started != true) {
        throw const UpdateServiceException('Android не смог открыть установщик APK.');
      }
    } on PlatformException catch (e) {
      throw UpdateServiceException(
        e.message ?? 'Не удалось запустить установщик обновления Android.',
        missingFile: e.code == 'FILE_NOT_FOUND',
      );
    } on MissingPluginException {
      throw const UpdateServiceException('В этой сборке недоступен установщик APK. Скачайте обновление через браузер.');
    }
  }

  static String _friendlyNetworkMessage(Object? error) {
    if (error is UpdateServiceException) return error.message;
    if (error is DioException) {
      final code = error.response?.statusCode;
      if (code == 403 || code == 429) {
        return 'Сервер GitHub временно ограничил частоту запросов. Попробуйте через несколько минут.';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Нет соединения с сервером обновлений. Проверьте подключение к интернету.';
      }
    }
    return 'Не удалось связаться с сервером обновлений. Проверьте интернет и попробуйте снова.';
  }
}

class UpdateServiceException implements Exception {
  const UpdateServiceException(this.message, {this.missingFile = false});
  final bool missingFile;
  final String message;

  @override
  String toString() => message;
}

class UpdateCancelledException implements Exception {
  const UpdateCancelledException();
}
