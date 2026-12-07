/// Клиент Moodle колледжа (do.nhtk-edu.ru).
///
/// Основной путь (путь А): официальный мобильный веб-сервис.
///   1) POST /login/token.php {username, password, service=moodle_mobile_app} → токен
///   2) POST /webservice/rest/server.php {wstoken, wsfunction, moodlewsrestformat=json}
///   Пароль при этом НЕ сохраняется — только токен (в Keystore/Keychain).
///
/// Запасной путь (путь Б): веб-сессия (форма /login/index.php с logintoken + cookies).
/// Используется, если мобильный сервис недоступен; пароль хранится только
/// зашифрованным (flutter_secure_storage).
library;

import 'dart:convert';
import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:html/parser.dart' as html_parser;

import '../constants.dart';
import '../errors.dart';

class MoodleSiteInfo {
  const MoodleSiteInfo({
    required this.userId,
    required this.fullname,
    this.username,
    this.sitename,
  });
  final int userId;
  final String fullname;
  final String? username;
  final String? sitename;
}

class MoodleClient {
  MoodleClient() {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      headers: {'User-Agent': AppConstants.userAgent},
      responseType: ResponseType.plain,
      validateStatus: (code) => code != null && code < 500,
      followRedirects: false, // веб-сессию ведём вручную
    ));
    // Колледж может использовать самоподписанный или недоверенный сертификат —
    // принимаем такие сертификаты, чтобы соединение проходило.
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
    buf.writeln('[MoodleClient] Ошибка в $context:');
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
  CookieJar? _cookieJar;
  bool _cookieManagerAdded = false;

  Map<String, dynamic> _decode(String body) {
    try {
      final v = jsonDecode(body);
      if (v is Map<String, dynamic>) return v;
      if (v is List) return {'__list': v};
      return {};
    } catch (_) {
      throw ServerError('Некорректный ответ сервера Moodle.');
    }
  }

  // ---------------------------------------------------------------------
  // Путь А: официальный мобильный токен
  // ---------------------------------------------------------------------

  /// Получение токена по логину/паролю.
  Future<String> obtainToken(String username, String password) async {
    final Response res;
    try {
      res = await _dio.post<String>(
        AppConstants.moodleTokenUrl,
        data: 'username=${Uri.encodeComponent(username)}'
            '&password=${Uri.encodeComponent(password)}'
            '&service=${AppConstants.moodleMobileService}',
        options: Options(
          contentType: 'application/x-www-form-urlencoded',
          followRedirects: true,
          validateStatus: (code) => code != null && code < 500,
        ),
      );
    } on DioException catch (e) {
      throw _mapDio(e);
    }

    final map = _decode(res.data?.toString() ?? '');
    if (map['error'] != null) {
      final code = map['errorcode']?.toString() ?? '';
      if (code == 'invalidlogin') throw AuthInvalidCredentials();
      throw AuthError(
          'Ошибка авторизации Moodle ($code). Проверьте данные и попробуйте снова.');
    }
    final token = map['token']?.toString();
    if (token == null || token.isEmpty) {
      throw AuthError('Сервер не вернул токен авторизации.');
    }
    return token;
  }

  /// Проверка токена и получение информации о пользователе.
  Future<MoodleSiteInfo> siteInfo(String token) async {
    final map = await _webservice(token, 'core_webservice_get_site_info', {});
    if (map.containsKey('exception')) {
      final code = map['errorcode']?.toString() ?? '';
      if (code == 'invalidtoken') throw AuthTokenInvalid();
      throw AuthError('Сервер Moodle отклонил запрос ($code).');
    }
    return MoodleSiteInfo(
      userId: (map['userid'] as num?)?.toInt() ?? 0,
      fullname: map['fullname']?.toString() ?? '',
      username: map['username']?.toString(),
      sitename: map['sitename']?.toString(),
    );
  }

  /// Попытка определить группу студента по профилю Moodle.
  /// Официальный веб-сервис может не давать доступ к кастомным полям —
  /// тогда вернём null (пользователь выберет группу сам).
  Future<String?> tryDetectGroup({
    required String token,
    required String login,
  }) async {
    try {
      final map = await _webservice(token, 'core_user_get_users_by_field', {
        'field': 'username',
        'values[0]': login,
      });
      if (map.containsKey('exception')) return null;
      final users = map['users'];
      if (users is! List || users.isEmpty) return null;
      final user = users.first;
      if (user is! Map) return null;
      final fields = user['customfields'];
      if (fields is List) {
        for (final f in fields) {
          if (f is Map) {
            final name = f['name']?.toString() ?? '';
            final value = f['value']?.toString() ?? '';
            if (name.toLowerCase().contains('групп') && value.isNotEmpty) {
              return value;
            }
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _webservice(
      String token, String function, Map<String, String> params) async {
    final Response res;
    try {
      final body = StringBuffer()
        ..write('wstoken=${Uri.encodeComponent(token)}')
        ..write('&wsfunction=${Uri.encodeComponent(function)}')
        ..write('&moodlewsrestformat=json');
      params.forEach((k, v) {
        body.write('&${Uri.encodeComponent(k)}=${Uri.encodeComponent(v)}');
      });
      res = await _dio.post<String>(
        AppConstants.moodleWebserviceUrl,
        data: body.toString(),
        options: Options(
          contentType: 'application/x-www-form-urlencoded',
          followRedirects: true,
          validateStatus: (code) => code != null && code < 500,
        ),
      );
    } on DioException catch (e) {
      throw _mapDio(e);
    }
    return _decode(res.data?.toString() ?? '');
  }

  // ---------------------------------------------------------------------
  // Путь Б: веб-сессия (запасной)
  // ---------------------------------------------------------------------

  bool get hasSession => _cookieJar != null;

  /// Вход через веб-форму Moodle.
  Future<void> webLogin(String username, String password) async {
    // Cookie jar для всей сессии
    _cookieJar = DefaultCookieJar();
    if (!_cookieManagerAdded) {
      _dio.interceptors.add(CookieManager(_cookieJar!));
      _cookieManagerAdded = true;
    }

    // 1. Получаем форму входа (там logintoken)
    final Response formRes;
    try {
      formRes = await _dio.get<String>(
        AppConstants.moodleLoginPageUrl,
        options: Options(followRedirects: true, validateStatus: (c) => c != null && c < 500),
      );
    } on DioException catch (e) {
      throw _mapDio(e);
    }
    final doc = html_parser.parse(formRes.data?.toString() ?? '');
    final logintoken =
        doc.querySelector('input[name="logintoken"]')?.attributes['value'] ?? '';

    // 2. POST учётных данных
    final Response postRes;
    try {
      postRes = await _dio.post<String>(
        AppConstants.moodleLoginPageUrl,
        data: 'username=${Uri.encodeComponent(username)}'
            '&password=${Uri.encodeComponent(password)}'
            '&logintoken=${Uri.encodeComponent(logintoken)}'
            '&anchor=',
        options: Options(
          contentType: 'application/x-www-form-urlencoded',
          validateStatus: (code) => code != null && code < 500,
        ),
      );
    } on DioException catch (e) {
      throw _mapDio(e);
    }

    final status = postRes.statusCode ?? 0;
    final location = postRes.headers.value('location');
    // При ошибке Moodle возвращает 200 с формой и сообщением об ошибке
    if (status == 200) {
      final body = postRes.data?.toString() ?? '';
      if (body.contains('loginerrors') || body.contains('logintoken')) {
        final errDoc = html_parser.parse(body);
        final err = errDoc.querySelector('.loginerrors, .alert-danger')?.text;
        if (err != null && err.isNotEmpty) {
          if (err.toLowerCase().contains('неверн')) throw AuthInvalidCredentials();
          throw AuthError(err.trim());
        }
        throw AuthInvalidCredentials();
      }
    } else if ((status == 303 || status == 302) &&
        location != null &&
        location.contains('loginerr')) {
      throw AuthInvalidCredentials();
    }

    // 3. Переходим по редиректу и проверяем, что мы внутри
    try {
      if (location != null) {
        await _dio.get<String>(
          location.startsWith('http') ? location : '${AppConstants.moodleBaseUrl}$location',
          options: Options(followRedirects: true, validateStatus: (c) => c != null && c < 500),
        );
      }
      final check = await _dio.get<String>(
        '${AppConstants.moodleBaseUrl}/my/',
        options: Options(validateStatus: (c) => c != null && c < 500),
      );
      final html = check.data?.toString() ?? '';
      if (check.statusCode != 200 || !html.contains('usermenu')) {
        final errDoc = html_parser.parse(html);
        final err = errDoc.querySelector('.loginerrors, .alert-danger')?.text;
        if (err != null && err.isNotEmpty) throw AuthError(err.trim());
        throw AuthError('Не удалось подтвердить вход на сайт колледжа.');
      }
    } on DioException catch (e) {
      throw _mapDio(e);
    }
  }

  /// Поиск id пользователя по ссылке на профиль на странице «Мой кабинет».
  Future<int?> fetchOwnUserId() async {
    if (_cookieJar == null) return null;
    try {
      final res = await _dio.get<String>(
        '${AppConstants.moodleBaseUrl}/my/',
        options: Options(followRedirects: true, validateStatus: (c) => c != null && c < 500),
      );
      final html = res.data?.toString() ?? '';
      final m = RegExp(r'user/profile\.php\?id=(\d+)').firstMatch(html);
      return m != null ? int.tryParse(m.group(1)!) : null;
    } catch (_) {
      return null;
    }
  }

  /// Попытка найти поле «Группа» в профиле (запасной путь).
  Future<String?> fetchGroupFromProfile() async {
    if (_cookieJar == null) return null;
    try {
      final userId = await fetchOwnUserId();
      if (userId == null) return null;
      final res = await _dio.get<String>(
        '${AppConstants.moodleBaseUrl}/user/profile.php?id=$userId',
        options: Options(followRedirects: true, validateStatus: (c) => c != null && c < 500),
      );
      final doc = html_parser.parse(res.data?.toString() ?? '');
      // кастомные поля: dt «Группа» / dd «значение»
      for (final dt in doc.querySelectorAll('dt')) {
        if (dt.text.toLowerCase().contains('групп')) {
          final dd = dt.nextElementSibling;
          if (dd != null) {
            final value = _clean(dd.text);
            if (value.isNotEmpty) return value;
          }
        }
      }
      // вариант: ячейка таблицы «Группа» + соседняя со значением
      for (final th in doc.querySelectorAll('td, th')) {
        if (th.text.toLowerCase().trim() == 'группа') {
          final td = th.nextElementSibling;
          if (td != null) {
            final value = _clean(td.text);
            if (value.isNotEmpty) return value;
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _clean(String? raw) {
    if (raw == null) return '';
    var s = raw.replaceAll('\u00AD', '').replaceAll('\u00A0', ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim();
  }

  void closeSession() {
    _cookieJar = null;
  }

  void close() {
    closeSession();
    _dio.close();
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

    // Извлекаем детали SocketException (адрес, порт, сообщение ОС).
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
        return TimeoutError(msg.isEmpty ? 'Таймаут соединения с Moodle.' : msg);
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
            ? 'Moodle ответил ошибкой.'
            : 'Moodle ответил ошибкой: $msg');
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
}
