/// Глобальные константы приложения: адреса реальных ресурсов колледжа.
class AppConstants {
  AppConstants._();

  /// Официальный сайт расписания колледжа (Punycode для `расписание.нхтк.рф`).
  ///
  /// Использование ASCII Punycode необходимо для корректной работы DNS, TLS SNI
  /// и заголовка `Host` в любых сетях (любой Wi-Fi и мобильный интернет).
  static const String scheduleBaseUrl =
      'https://xn--80aapkb3algkc.xn--j1afpl.xn--p1ai';

  /// Человекочитаемое доменное имя сайта расписания для отображения в UI.
  static const String scheduleDisplayHost = 'расписание.нхтк.рф';

  /// Часовой пояс расписания колледжа.
  static const String scheduleTimezone = 'Asia/Novosibirsk';

  static const String userAgent = 'NHTK-ScheduleApp/1.1.0+2';

  /// Имя файла снапшота данных для системных виджетов (Android/iOS).
  static const String widgetSnapshotFile = 'widget_snapshot.json';

  /// Канал связи с нативной частью (виджеты).
  static const String widgetChannel = 'ru.nhtk.schedule/widget';

  /// Имя задачи периодической фоновой синхронизации (WorkManager).
  static const String syncTaskName = 'nhtkPeriodicSync';
}
