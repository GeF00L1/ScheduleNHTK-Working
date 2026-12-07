/// Глобальные константы приложения: адреса реальных ресурсов колледжа.
class AppConstants {
  AppConstants._();

  /// Официальный сайт расписания колледжа (публичный, без авторизации).
  static const String scheduleBaseUrl = 'https://расписание.нхтк.рф';

  /// Moodle колледжа (авторизация).
  static const String moodleBaseUrl = 'https://do.nhtk-edu.ru';
  static const String moodleTokenUrl = '$moodleBaseUrl/login/token.php';
  static const String moodleWebserviceUrl =
      '$moodleBaseUrl/webservice/rest/server.php';
  static const String moodleLoginPageUrl = '$moodleBaseUrl/login/index.php';

  /// Официальный сервис мобильного приложения Moodle.
  static const String moodleMobileService = 'moodle_mobile_app';

  /// Часовой пояс расписания колледжа.
  static const String scheduleTimezone = 'Asia/Novosibirsk';

  static const String userAgent = 'NHTK-ScheduleApp/1.0.0+1';

  /// Имя файла снапшота данных для системных виджетов (Android/iOS).
  static const String widgetSnapshotFile = 'widget_snapshot.json';

  /// Канал связи с нативной частью (виджеты).
  static const String widgetChannel = 'ru.nhtk.schedule/widget';

  /// Имя задачи периодической фоновой синхронизации (WorkManager).
  static const String syncTaskName = 'nhtkPeriodicSync';
}
