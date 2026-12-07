/// Авторизация в Moodle колледжа.
///
/// Путь А (основной): мобильный токен (пароль не хранится).
/// Путь Б (запасной): веб-сессия (пароль хранится зашифрованным).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors.dart';
import '../core/network/moodle_client.dart';
import '../core/tz.dart';
import '../providers.dart';
import '../storage/secure_store.dart';

enum AuthStatus { unknown, unauthenticated, authenticated }

class AuthStateData {
  const AuthStateData({
    required this.status,
    this.fullName,
    this.login,
    this.groupCode,
    this.authMethod,
    this.offlineValidated = false,
  });

  final AuthStatus status;
  final String? fullName;
  final String? login;
  final String? groupCode;

  /// 'token' | 'session' | null (автономный режим без Moodle)
  final String? authMethod;

  /// true — сессия не проверена из-за отсутствия сети, но сохранённые данные есть.
  final bool offlineValidated;

  bool get hasGroup => groupCode != null && groupCode!.isNotEmpty;
}

/// Результат попытки входа.
class AuthLoginResult {
  const AuthLoginResult({
    required this.success,
    this.suggestedGroup,
    this.usedFallback = false,
    this.warning,
  });
  final bool success;
  final String? suggestedGroup;

  /// true — вход выполнен запасным путём (веб-сессия).
  final bool usedFallback;
  final String? warning;
}

class AuthController extends AsyncNotifier<AuthStateData> {
  SecureStore get _secure => ref.read(secureStoreProvider);
  MoodleClient get _moodle => ref.read(moodleClientProvider);

  @override
  Future<AuthStateData> build() async {
    ensureTimezones();
    return _restore();
  }

  Future<AuthStateData> _restore() async {
    final db = ref.read(dbProvider);
    final profile = await db.profile();
    final method = await _secure.readAuthMethod();
    final savedGroup = profile?.groupCode;

    if (method == null) {
      if (savedGroup == null || savedGroup.isEmpty) {
        return const AuthStateData(status: AuthStatus.unauthenticated);
      }
      // Автономный режим: группа выбрана, Moodle не задействован.
      return AuthStateData(
        status: AuthStatus.authenticated,
        fullName: profile?.fullName,
        groupCode: savedGroup,
      );
    }

    if (method == 'token') {
      final token = await _secure.readToken();
      final login = await _secure.readLogin();
      if (token == null) {
        return AuthStateData(
          status: AuthStatus.unauthenticated,
          groupCode: savedGroup,
        );
      }
      try {
        final info = await _moodle.siteInfo(token);
        await db.saveProfile(
          fullName: info.fullname,
          login: login ?? profile?.login,
          groupCode: savedGroup,
          authMethod: 'token',
        );
        return AuthStateData(
          status: AuthStatus.authenticated,
          fullName: info.fullname,
          login: login,
          groupCode: savedGroup,
          authMethod: 'token',
        );
      } on AuthTokenInvalid {
        await _secure.clearToken();
        return AuthStateData(
          status: AuthStatus.unauthenticated,
          groupCode: savedGroup,
        );
      } on AppError {
        // Нет сети или сервер недоступен — работаем с сохранёнными данными.
        return AuthStateData(
          status: AuthStatus.authenticated,
          fullName: profile?.fullName,
          login: login,
          groupCode: savedGroup,
          authMethod: 'token',
          offlineValidated: true,
        );
      }
    }

    if (method == 'session') {
      final login = await _secure.readLogin();
      final password = await _secure.readPassword();
      if (login == null || password == null) {
        await _secure.clearAll();
        return const AuthStateData(status: AuthStatus.unauthenticated);
      }
      try {
        await _moodle.webLogin(login, password);
        final detected = await _moodle.fetchGroupFromProfile();
        final group = (savedGroup == null || savedGroup.isEmpty)
            ? detected
            : savedGroup;
        await db.saveProfile(
          fullName: profile?.fullName ?? login,
          login: login,
          groupCode: group,
          authMethod: 'session',
        );
        return AuthStateData(
          status: AuthStatus.authenticated,
          fullName: profile?.fullName ?? login,
          login: login,
          groupCode: group,
          authMethod: 'session',
        );
      } on AuthInvalidCredentials {
        await _secure.clearAll();
        await db.clearProfile();
        return const AuthStateData(status: AuthStatus.unauthenticated);
      } on AppError {
        return AuthStateData(
          status: AuthStatus.authenticated,
          fullName: profile?.fullName,
          login: login,
          groupCode: savedGroup,
          authMethod: 'session',
          offlineValidated: true,
        );
      }
    }

    return const AuthStateData(status: AuthStatus.unauthenticated);
  }

  /// Вход по логину и паролю.
  Future<AuthLoginResult> login(String username, String password) async {
    final db = ref.read(dbProvider);
    final oldProfile = await db.profile();

    // ---- Путь А: мобильный токен ----
    try {
      final token = await _moodle.obtainToken(username, password);
      final info = await _moodle.siteInfo(token);

      await _secure.writeToken(token);
      await _secure.writeLogin(username);
      await _secure.clearPassword();
      await _secure.writeAuthMethod('token');

      final suggested = await _moodle.tryDetectGroup(
          token: token, login: username);

      final group = (oldProfile?.groupCode != null &&
              oldProfile!.groupCode!.isNotEmpty)
          ? oldProfile.groupCode
          : _normalizeGroup(suggested);

      await db.saveProfile(
        fullName: info.fullname,
        login: username,
        groupCode: group,
        authMethod: 'token',
      );

      state = AsyncData(AuthStateData(
        status: AuthStatus.authenticated,
        fullName: info.fullname,
        login: username,
        groupCode: group,
        authMethod: 'token',
      ));

      return AuthLoginResult(
        success: true,
        suggestedGroup: suggested,
      );
    } on AuthInvalidCredentials {
      // Неверные данные — путь Б бессмыслен.
      rethrow;
    } on AppError catch (e) {
      print('[AuthController] Путь А (токен) упал: ${e.runtimeType} | ${e.userMessage} | orig=${e.originalMessage}');
      // ---- Путь Б: веб-сессия ----
      return _loginViaSession(username, password, reason: e);
    }
  }

  Future<AuthLoginResult> _loginViaSession(
    String username,
    String password, {
    required AppError reason,
  }) async {
    final db = ref.read(dbProvider);
    final oldProfile = await db.profile();
    try {
      await _moodle.webLogin(username, password);
    } on AuthInvalidCredentials {
      rethrow;
    } on AppError catch (e) {
      print('[AuthController] Путь Б (веб-сессия) упал: ${e.runtimeType} | ${e.userMessage} | orig=${e.originalMessage}');
      final detail = reason.originalMessage != null
          ? ' (${reason.originalMessage})'
          : '';
      final addr = e is NetworkError
          ? ' [${e.remoteAddress}:${e.remotePort ?? '?'}]'
          : '';
      final detail2 = e.originalMessage != null
          ? ' | путьБ: ${e.userMessage} (${e.originalMessage})$addr'
          : ' | путьБ: ${e.userMessage}$addr';
      throw AuthError(
          'Не удалось войти: ${reason.userMessage}$detail$detail2. Проверьте интернет и попробуйте позже.');
    }

    final detected = await _moodle.fetchGroupFromProfile();
    final group = (oldProfile?.groupCode != null &&
            oldProfile!.groupCode!.isNotEmpty)
        ? oldProfile.groupCode
        : _normalizeGroup(detected);

    await _secure.clearToken();
    await _secure.writeLogin(username);
    await _secure.writePassword(password);
    await _secure.writeAuthMethod('session');

    await db.saveProfile(
      fullName: oldProfile?.fullName ?? username,
      login: username,
      groupCode: group,
      authMethod: 'session',
    );

    state = AsyncData(AuthStateData(
      status: AuthStatus.authenticated,
      fullName: oldProfile?.fullName ?? username,
      login: username,
      groupCode: group,
      authMethod: 'session',
    ));

    return AuthLoginResult(
      success: true,
      suggestedGroup: detected,
      usedFallback: true,
      warning:
          'Мобильный вход недоступен, вход выполнен через веб-сессию. Все функции работают, но при смене пароля потребуется повторный вход.',
    );
  }

  /// Повторная авторизация сохранёнными данными (настройки).
  Future<bool> revalidate() async {
    final method = await _secure.readAuthMethod();
    try {
      if (method == 'token') {
        final token = await _secure.readToken();
        if (token == null) return false;
        await _moodle.siteInfo(token);
        ref.invalidateSelf();
        return true;
      }
      if (method == 'session') {
        final login = await _secure.readLogin();
        final password = await _secure.readPassword();
        if (login == null || password == null) return false;
        await _moodle.webLogin(login, password);
        ref.invalidateSelf();
        return true;
      }
      return false;
    } on AppError {
      return false;
    }
  }

  /// Выход из аккаунта.
  Future<void> logout() async {
    await _secure.clearAll();
    _moodle.closeSession();
    final db = ref.read(dbProvider);
    await db.clearProfile();
    state = const AsyncData(AuthStateData(status: AuthStatus.unauthenticated));
  }

  /// Выбор/смена группы.
  Future<void> setGroup(String code) async {
    final db = ref.read(dbProvider);
    final profile = await db.profile();
    await db.saveProfile(
      fullName: profile?.fullName,
      login: profile?.login ?? (await _secure.readLogin()),
      groupCode: code,
      authMethod: await _secure.readAuthMethod(),
    );
    final current = state.value ?? const AuthStateData(status: AuthStatus.authenticated);
    state = AsyncData(AuthStateData(
      status: AuthStatus.authenticated,
      fullName: profile?.fullName,
      login: current.login,
      groupCode: code,
      authMethod: current.authMethod,
    ));
  }

  String? _normalizeGroup(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll('\u00AD', '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}
