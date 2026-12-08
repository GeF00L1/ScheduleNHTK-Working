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
    if (remoteAddress != null) {
      parts.add('[$remoteAddress:${remotePort ?? '?'}]');
    }
    final suffix = parts.isNotEmpty ? ' ${parts.join(' ')}' : '';
    return '$runtimeType: $userMessage$suffix';
  }
}

/// Ошибка SSL/TLS сертификата.
class SslError extends AppError {
  SslError([String? message])
      : super(message ??
            'Ошибка защищённого соединения (SSL) с сайтом расписания.');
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

/// Превышено время ожидания ответа.
class TimeoutError extends AppError {
  TimeoutError([String? message])
      : super(message ?? 'Сервер долго не отвечает. Проверьте соединение.');
}

/// Преобразование исключения в понятную ошибку приложения.
AppError mapException(Object e) {
  if (e is AppError) return e;
  if (e is DioExceptionAdapter) return e.error;
  final type = e.runtimeType.toString();
  final raw = e.toString();
  final isSsl = type.contains('HandshakeException') ||
      type.contains('Handshake') ||
      raw.contains('certificate') ||
      raw.contains('SSL') ||
      raw.contains('TLS');
  if (type.contains('SocketException') ||
      type.contains('NetworkException') ||
      type.contains('ConnectionError')) {
    if (isSsl) return SslError();
    return NetworkError(originalMessage: raw);
  }
  if (type.contains('TimeoutException') || type.contains('Timeout')) {
    return TimeoutError();
  }
  if (type.contains('DioException')) {
    if (raw.contains('connectionTimeout') ||
        raw.contains('receiveTimeout') ||
        raw.contains('sendTimeout')) {
      return TimeoutError();
    }
    if (raw.contains('connectionError') || raw.contains('SocketException')) {
      if (isSsl) return SslError();
      return NetworkError(originalMessage: raw);
    }
    if (raw.contains('badResponse')) return ServerError();
    if (isSsl) return SslError();
    return NetworkError(originalMessage: raw);
  }
  return ServerError('Произошла непредвиденная ошибка ($type).');
}

/// Обёртка, чтобы не тянуть dio в домен: хранит уже готовую AppError.
class DioExceptionAdapter implements Exception {
  DioExceptionAdapter(this.error);
  final AppError error;
}
