/// Локальные уведомления: напоминания о начале пар и сообщения об изменениях.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/tz.dart';
import '../schedule/models.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init({bool requestPermissions = true}) async {
    if (_initialized) return;
    ensureTimezones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    final iosInit = DarwinInitializationSettings(
      requestAlertPermission: requestPermissions,
      requestSoundPermission: requestPermissions,
      requestBadgePermission: false,
    );
    await _plugin.initialize(
      InitializationSettings(android: androidInit, iOS: iosInit),
    );
    _initialized = true;
    if (requestPermissions) await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: false, sound: true);
  }

  AndroidNotificationDetails _details() => const AndroidNotificationDetails(
        'nhtk_lessons',
        'Напоминания о занятиях',
        channelDescription: 'Напоминания о начале пар и изменениях расписания',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

  NotificationDetails _notificationDetails() => NotificationDetails(
        android: _details(),
        iOS: const DarwinNotificationDetails(),
      );

  int _idOf(int ms) => (ms ~/ 1000) & 0x7FFFFFFF;

  /// Перепланировать напоминания по списку предстоящих занятий.
  Future<void> refreshReminders({
    required List<Lesson> upcoming,
    required int remindMinutesBefore,
    required int nowMs,
  }) async {
    // Keep delivered announcements visible when the timetable changes.
    for (final request in await _plugin.pendingNotificationRequests()) {
      await _plugin.cancel(request.id);
    }
    final nowTz = collegeTime(nowMs);

    for (final lesson in upcoming) {
      final fire = collegeTime(lesson.startMs)
          .subtract(Duration(minutes: remindMinutesBefore));
      if (!fire.isAfter(nowTz)) continue;

      final hh = fire.hour.toString().padLeft(2, '0');
      final mm = fire.minute.toString().padLeft(2, '0');
      final rooms = lesson.roomsText.isEmpty ? '' : ', ауд. ${lesson.roomsText}';
      final body =
          '${lesson.subject}$rooms — начало в $hh:$mm';

      try {
        await _plugin.zonedSchedule(
          _idOf(lesson.startMs),
          'Скоро занятие',
          body,
          fire,
          _notificationDetails(),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } on Exception {
        // Точные будильники не разрешены — планируем неточно.
        try {
          await _plugin.zonedSchedule(
            _idOf(lesson.startMs),
            'Скоро занятие',
            body,
            fire,
            _notificationDetails(),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (_) {
          // Уведомления недоступны — не критично.
        }
      }
    }
  }

  Future<void> showAnnouncement(int id, String title, String body) async {
    await init(requestPermissions: false);
    await _plugin.show(id, title, body, NotificationDetails(
      android: AndroidNotificationDetails('announcements', 'Объявления',
        importance: Importance.high, priority: Priority.high,
        styleInformation: BigTextStyleInformation(body)),
      iOS: const DarwinNotificationDetails(),
    ));
  }

  /// Показать сообщение об изменении расписания.
  Future<void> showChange({
    required String title,
    required String body,
  }) async {
    try {
      await _plugin.show(
        (DateTime.now().millisecondsSinceEpoch ~/ 1000) & 0x7FFFFFFF,
        title,
        body,
        _notificationDetails(),
      );
    } catch (_) {
      // Уведомления недоступны — не критично.
    }
  }

  /// Отменить все запланированные напоминания.
  Future<void> cancelAll() => _plugin.cancelAll();
}
