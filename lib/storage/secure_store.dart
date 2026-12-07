/// Безопасное хранение учётных данных.
///
/// Android: EncryptedSharedPreferences / Keystore (flutter_secure_storage).
/// iOS: Keychain.
/// Пароль хранится ТОЛЬКО в запасном режиме (веб-сессия). Основной режим
/// хранит только токен Moodle.
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStore {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _kToken = 'moodle_token';
  static const _kLogin = 'moodle_login';
  static const _kPassword = 'moodle_password';
  static const _kAuthMethod = 'auth_method';

  Future<String?> readToken() => _storage.read(key: _kToken);
  Future<void> writeToken(String token) => _storage.write(key: _kToken, value: token);
  Future<void> clearToken() => _storage.delete(key: _kToken);

  Future<String?> readLogin() => _storage.read(key: _kLogin);
  Future<void> writeLogin(String login) => _storage.write(key: _kLogin, value: login);

  Future<String?> readPassword() => _storage.read(key: _kPassword);
  Future<void> writePassword(String password) =>
      _storage.write(key: _kPassword, value: password);
  Future<void> clearPassword() => _storage.delete(key: _kPassword);

  Future<String?> readAuthMethod() => _storage.read(key: _kAuthMethod);
  Future<void> writeAuthMethod(String method) =>
      _storage.write(key: _kAuthMethod, value: method);

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
