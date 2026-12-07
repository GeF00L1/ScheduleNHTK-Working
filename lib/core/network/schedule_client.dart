/// Клиент сайта расписания колледжа.
/// Поддерживает условные GET (If-None-Match / 304) для экономной синхронизации.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../constants.dart';
import '../errors.dart';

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
  ScheduleClient() {
    final dio = Dio(BaseOptions(
      baseUrl: AppConstants.scheduleBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 15),
      headers: {'User-Agent': AppConstants.userAgent},
      responseType: ResponseType.plain,
      // 304 и 404 обрабатываем сами
      validateStatus: (code) => code != null && code < 500,
      followRedirects: true,
    ));
    // Кириллический домен и самоподписанные сертификаты колледжа —
    // принимаем недоверенные сертификаты, чтобы соединение проходило.
    dio.httpClientAdapter = IOHttpClientAdapter()
      ..createHttpClient = () {
        final client = HttpClient()
          ..badCertificateCallback =
              ((X509Certificate cert, String host, int port) => true);
        return client;
      };
    _dio = dio;
  }

  /// Детальное логирование сетевой ошибки для диагностики.
  void _logDioError(DioException e, String context) {
    final buf = StringBuffer();
    buf.writeln('[ScheduleClient] Ошибка в $context:');
    buf.writeln('  type: ${e.type}');
    buf.writeln('  message: ${e.message ?? '(null)'}');
    buf.writeln('  error: ${e.error}');
    if (e.response != null) {
      buf.writeln('  statusCode: ${e.response?.statusCode}');
      buf.writeln('  response: ${e.response?.data}');
    }
    buf.writeln('  stack: ${e.stackTrace.toString()}');
    print(buf.toString());
  }

  late final Dio _dio;

  /// GET страницы. При `etag != null` отправляет If-None-Match.
  Future<ScheduleResponse> get(String path, {String? etag}) async {
    final Response res;
    try {
      res = await _dio.get<String>(
        path,
        options: Options(headers: {
          if (etag != null && etag.isNotEmpty) 'if-none-match': etag,
        }),
      );
    } on DioException catch (e) {
      throw _mapDio(e);
    } on SocketException {
      throw NetworkError();
    }

    final code = res.statusCode ?? 0;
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

  AppError _mapDio(DioException e) {
    _logDioError(e, '_mapDio');
    final msg = e.message ?? '';
    final isSsl = msg.contains('HandshakeException') ||
        msg.contains('certificate') ||
        msg.contains('SSL') ||
        msg.contains('TLS') ||
        e.error is HandshakeException ||
        e.error.toString().contains('HandshakeException') ||
        e.error.toString().contains('certificate');

    String? remoteAddr;
    int? remotePort;
    String? socketMsg;
    if (e.error is SocketException) {
      final se = e.error as SocketException;
      remoteAddr = se.address?.address;
      remotePort = se.port;
      socketMsg = se.message;
    } else if (e.error != null) {
      socketMsg = e.error.toString();
    }

    final host = e.requestOptions.uri.host;
    final isDnsFailure =
        (socketMsg ?? '').toLowerCase().contains('failed host lookup');

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutError(msg.isEmpty ? 'Таймаут соединения с сайтом расписания.' : msg);
      case DioExceptionType.connectionError:
        if (isSsl) return SslError(msg);
        final detailMsg = isDnsFailure
            ? 'Сервер $host не найден. Подключитесь к Wi-Fi колледжа — '
                'он доступен только во внутренней сети.'
            : (msg.isNotEmpty ? msg : (socketMsg ?? 'Ошибка сети'));
        return NetworkError(
          message: detailMsg,
          originalMessage: socketMsg,
          remoteAddress: remoteAddr,
          remotePort: remotePort,
        );
      case DioExceptionType.badResponse:
        return ServerError(msg.isEmpty
            ? 'Сайт расписания ответил ошибкой.'
            : 'Сайт расписания ответил ошибкой: $msg');
      default:
        if (isSsl) return SslError(msg);
        final detailMsg = isDnsFailure
            ? 'Сервер $host не найден. Подключитесь к Wi-Fi колледжа — '
                'он доступен только во внутренней сети.'
            : (msg.isNotEmpty ? msg : (socketMsg ?? 'Ошибка сети'));
        return NetworkError(
          message: detailMsg,
          originalMessage: socketMsg,
          remoteAddress: remoteAddr,
          remotePort: remotePort,
        );
    }
  }

  void close() => _dio.close();
}
