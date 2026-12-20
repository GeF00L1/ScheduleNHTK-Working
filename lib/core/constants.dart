/// Глобальные константы приложения: адреса реальных ресурсов колледжа и обновлений.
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

  /// Текущая встроенная версия приложения (резерв, если PackageManager недоступен).
  static const String appVersionName = '1.6.5';
  static const int appBuildNumber = 14;
  static const String appVersion = '$appVersionName+$appBuildNumber';

  static const String userAgent = 'NHTK-ScheduleApp/$appVersion';

  /// Репозиторий GitHub для проверки и загрузки обновлений APK / IPA.
  static const String githubOwner = 'GeF00L1';
  static const String githubRepo = 'ScheduleNHTK-Working';
  static const String githubApiBaseUrl = 'https://api.github.com';
  static const String githubWebRepoUrl =
      'https://github.com/$githubOwner/$githubRepo';

  /// Имя файла снапшота данных для системных виджетов (Android/iOS).
  static const String widgetSnapshotFile = 'widget_snapshot.json';

  /// Канал связи с нативной частью (виджеты).
  static const String widgetChannel = 'ru.nhtk.schedule/widget';

  /// Канал связи с нативной частью (обновление APK / версия iOS).
  static const String updaterChannel = 'ru.nhtk.schedule/updater';

  /// Имя задачи периодической фоновой синхронизации (Android WorkManager).
  static const String syncTaskName = 'nhtkPeriodicSync';

  /// Идентификатор задачи фонового обновления на iOS (BGTaskScheduler).
  static const String iosSyncTaskName =
      'ru.nhtk.nhtkSchedule.nhtkPeriodicSync';
}
