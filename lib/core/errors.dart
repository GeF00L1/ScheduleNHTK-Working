/// Ошибки приложения с понятными пользователю сообщениями (на русском).
sealed class AppError implements Exception {
  AppError(this.userMessage, [this.originalMessage]);

  /// Сообщение, безопасное для показа пользователю.
  final String userMessage;

  /// Оригинальное сообщение из нижнего уровня (для диагностики).
  final String? originalMessage;

  @override
  String toString() => '$runtimeType: $userMessage';
}

/// Нет сети / сеть недоступна.
class NetworkError extends AppError {
  NetworkError({
    String? message,
    String? originalMessage,
    this.remoteAddress,
    this.remotePort,
  }) : super(
          message ?? 'Нет подключения к интернету. Проверьте соединение.',
          originalMessage,
        );
  /// Адрес, к которому пытались подключиться.
  final String? remoteAddress;
  /// Порт, к которому пытались подключиться.
  final int? remotePort;

  @override
  String toString() {
    final parts = <String>[];
    if (originalMessage != null) parts.add('($originalMessage)');
    if (remoteAddress != null) parts.add('[${remoteAddress}:${remotePort ?? '?'}]');
    final suffix = parts.isNotEmpty ? ' ${parts.join(' ')}' : '';
    return '$runtimeType: $userMessage$suffix';
  }
}

/// Ошибка SSL/TLS сертификата (сайт использует самоподписанный или недоверенный сертификат).
class SslError extends AppError {
  SslError([String? message])
      : super(message ??
            'Ошибка защищённого соединения (SSL). Сайт колледжа использует недоверенный сертификат.');
}

/// Сервер колледжа ответил ошибкой или недоступен.
class ServerError extends AppError {
  ServerError([String? message])
      : super(message ??
            'Сайт колледжа временно недоступен. Попробуйте обновить позже.');
}

/// Не удалось разобрать страницу расписания (изменилась структура сайта).
class ParseError extends AppError {
  ParseError([String? message])
      : super(message ??
            'Не удалось прочитать страницу расписания. Возможно, сайт колледжа изменился.');
}

/// Неверный логин или пароль.
class AuthInvalidCredentials extends AppError {
  AuthInvalidCredentials()
      : super('Неверный логин или пароль. Проверьте данные и попробуйте снова. '
            'Логин — это имя пользователя Moodle, обычно не ФИО.');
}

/// Токен/сессия истекли или отозваны — нужен повторный вход.
class AuthTokenInvalid extends AppError {
  AuthTokenInvalid([String? message])
      : super(message ?? 'Сессия истекла. Войдите в аккаунт заново.');
}

/// Прочая ошибка авторизации.
class AuthError extends AppError {
  AuthError([String? message])
      : super(message ?? 'Не удалось войти в аккаунт колледжа.');
}

/// Превышено время ожидания ответа.
class TimeoutError extends AppError {
  TimeoutError([String? message])
      : super(message ?? 'Сервер долго не отвечает. Проверьте соединение.');
}

/// Преобразование dio-исключения в понятную ошибку приложения.
AppError mapException(Object e) {
  if (e is AppError) return e;
  if (e is DioExceptionAdapter) return e.error;
  final type = e.runtimeType.toString();
  final isSsl = type.contains('HandshakeException') ||
      type.contains('Handshake') ||
      e.toString().contains('certificate') ||
      e.toString().contains('SSL') ||
      e.toString().contains('TLS');
  if (type.contains('SocketException') ||
      type.contains('NetworkException') ||
      type.contains('ConnectionError')) {
    if (isSsl) return SslError(e.toString());
    return NetworkError(message: e.toString(), originalMessage: e.toString());
  }
  if (type.contains('TimeoutException') || type.contains('Timeout')) {
    return TimeoutError(e.toString());
  }
  if (type.contains('DioException')) {
    final dioType = e.toString();
    if (dioType.contains('connectionTimeout') ||
        dioType.contains('receiveTimeout') ||
        dioType.contains('sendTimeout')) {
      return TimeoutError(dioType);
    }
    if (dioType.contains('connectionError') ||
        dioType.contains('SocketException')) {
      if (isSsl) return SslError(dioType);
      return NetworkError(message: dioType, originalMessage: dioType);
    }
    if (dioType.contains('badResponse')) return ServerError(dioType);
    if (isSsl) return SslError(dioType);
    return NetworkError(message: dioType, originalMessage: dioType);
  }
  return ServerError('Произошла непредвиденная ошибка: $type');
}

/// Обёртка, чтобы не тянуть dio в домен: хранит уже готовую AppError.
class DioExceptionAdapter implements Exception {
  DioExceptionAdapter(this.error);
  final AppError error;
}
