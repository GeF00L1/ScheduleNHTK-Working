/// Клиент сайта расписания колледжа.
/// Поддерживает условные GET (If-None-Match / 304), корректную работу с
/// кириллическим доменом через Punycode и устойчивость при смене сети
/// (любой Wi-Fi и мобильные данные).
library;

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import '../constants.dart';
import '../errors.dart';
import 'idna.dart';

class ScheduleResponse {
  const ScheduleResponse({this.body, this.etag}) : notModified = false;
  const ScheduleResponse.notModified()
      : body = null,
        etag = null,
        notModified = true;

  final String? body;
  final String? etag;
  final bool notModified;
}

class ScheduleClient {
  ScheduleClient({String? baseUrl})
      : _baseUri = normalizeUri(
          Uri.parse(baseUrl ?? AppConstants.scheduleBaseUrl),
        ) {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 20),
      headers: {
        'User-Agent': AppConstants.userAgent,
        'Accept': 'text/html,application/xhtml+xml,*/*;q=0.8',
      },
      responseType: ResponseType.plain,
      // Редиректы (3xx), 304 и 404 обрабатываем самостоятельно, чтобы
      // нормализовать возможные кириллические домены в заголовке Location.
      validateStatus: (code) => code != null && code < 500,
      followRedirects: false,
    ));
    dio.httpClientAdapter = _buildAdapter();
    _dio = dio;
  }

  final Uri _baseUri;
  late final Dio _dio;

  static IOHttpClientAdapter _buildAdapter() {
    return IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient()
          ..idleTimeout = const Duration(seconds: 15)
          ..connectionTimeout = const Duration(seconds: 20)
          // Принимаем сертификаты любых УЦ (включая НУЦ Минцифры и
          // самоподписанные сертификаты колледжа) на любых версиях ОС.
          ..badCertificateCallback =
              ((X509Certificate cert, String host, int port) => true);
        return client;
      },
    );
  }

  /// Сбрасывает пул соединений (важно при переключении Wi-Fi ↔ мобильная сеть).
  void _resetAdapter() {
    try {
      _dio.httpClientAdapter.close(force: true);
    } catch (_) {}
    _dio.httpClientAdapter = _buildAdapter();
  }

  void _logDioError(DioException e, String context) {
    if (!kDebugMode) return;
    final buf = StringBuffer()
      ..writeln('[ScheduleClient] Ошибка в $context:')
      ..writeln('  uri: ${e.requestOptions.uri}')
      ..writeln('  type: ${e.type}')
      ..writeln('  message: ${e.message ?? '(null)'}')
      ..writeln('  error: ${e.error}');
    if (e.response != null) {
      buf.writeln('  statusCode: ${e.response?.statusCode}');
    }
    debugPrint(buf.toString());
  }

  Uri _resolveTargetUri(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return normalizeUri(Uri.parse(path));
    }
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return normalizeUri(_baseUri.resolve(normalizedPath));
  }

  bool _isTransientDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.unknown:
        return e.error is SocketException || e.error is HttpException;
      default:
        return false;
    }
  }

  /// GET страницы. При `etag != null` отправляет `If-None-Match`.
  /// При временном сетевом сбое (например, смена Wi-Fi на мобильные данные)
  /// пересоздаёт соединение и повторяет запрос.
  Future<ScheduleResponse> get(String path, {String? etag}) async {
    final initialUri = _resolveTargetUri(path);

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _getFollowingRedirects(initialUri, etag: etag);
      } on DioException catch (e) {
        if (attempt == 0 && _isTransientDioError(e)) {
          _resetAdapter();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw _mapDio(e);
      } on SocketException catch (e) {
        if (attempt == 0) {
          _resetAdapter();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw NetworkError(originalMessage: e.message);
      } on HttpException catch (e) {
        if (attempt == 0) {
          _resetAdapter();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw NetworkError(originalMessage: e.message);
      }
    }

    throw NetworkError();
  }

  Future<ScheduleResponse> _getFollowingRedirects(
    Uri initialUri, {
    String? etag,
  }) async {
    var currentUri = initialUri;
    const maxRedirects = 5;

    for (var hop = 0; hop <= maxRedirects; hop++) {
      final res = await _dio.getUri<String>(
        currentUri,
        options: Options(headers: {
          if (hop == 0 && etag != null && etag.isNotEmpty)
            'if-none-match': etag,
        }),
      );

      final code = res.statusCode ?? 0;
      if (code == 301 ||
          code == 302 ||
          code == 303 ||
          code == 307 ||
          code == 308) {
        final location = res.headers.value('location');
        if (location == null || location.isEmpty) {
          throw ServerError('Некорректное перенаправление с сайта расписания.');
        }
        currentUri = normalizeUri(currentUri.resolve(location));
        continue;
      }

      if (code == 304) return const ScheduleResponse.notModified();
      if (code == 404) {
        throw ServerError('Страница расписания не найдена (404).');
      }
      if (code < 200 || code >= 300) {
        throw ServerError('Сайт расписания ответил ошибкой ($code).');
      }
      return ScheduleResponse(
        body: res.data?.toString() ?? '',
        etag: res.headers.value('etag'),
      );
    }

    throw ServerError('Слишком много перенаправлений при загрузке расписания.');
  }

  AppError _mapDio(DioException e) {
    _logDioError(e, '_mapDio');
    final msg = e.message ?? '';
    final errStr = e.error?.toString() ?? '';
    final isSsl = msg.contains('HandshakeException') ||
        msg.contains('certificate') ||
        msg.contains('SSL') ||
        msg.contains('TLS') ||
        e.error is HandshakeException ||
        errStr.contains('HandshakeException') ||
        errStr.contains('certificate');

    String? remoteAddr;
    int? remotePort;
    String? socketMsg;
    if (e.error is SocketException) {
      final se = e.error as SocketException;
      remoteAddr = se.address?.address;
      remotePort = se.port;
      socketMsg = se.message;
    } else if (e.error != null) {
      socketMsg = errStr;
    }

    final isDnsFailure =
        (socketMsg ?? '').toLowerCase().contains('failed host lookup');

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutError(
          'Сервер расписания долго не отвечает. Проверьте интернет-соединение и попробуйте ещё раз.',
        );
      case DioExceptionType.connectionError:
        if (isSsl) return SslError();
        final detailMsg = isDnsFailure
            ? 'Не удалось подключиться к сайту расписания '
                '(${AppConstants.scheduleDisplayHost}). '
                'Проверьте подключение к интернету (Wi-Fi или мобильные данные).'
            : 'Ошибка сети при загрузке расписания. Проверьте подключение к интернету.';
        return NetworkError(
          message: detailMsg,
          originalMessage: socketMsg ?? (msg.isNotEmpty ? msg : null),
          remoteAddress: remoteAddr,
          remotePort: remotePort,
        );
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        return ServerError(
          status != null
              ? 'Сайт расписания ответил ошибкой ($status).'
              : 'Сайт расписания временно недоступен.',
        );
      default:
        if (isSsl) return SslError();
        final detailMsg = isDnsFailure
            ? 'Не удалось подключиться к сайту расписания '
                '(${AppConstants.scheduleDisplayHost}). '
                'Проверьте подключение к интернету (Wi-Fi или мобильные данные).'
            : 'Не удалось соединиться с сайтом расписания. Проверьте подключение к интернету.';
        return NetworkError(
          message: detailMsg,
          originalMessage: socketMsg ?? (msg.isNotEmpty ? msg : null),
          remoteAddress: remoteAddr,
          remotePort: remotePort,
        );
    }
  }

  void close() => _dio.close();
}
