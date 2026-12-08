/// Работа с часовым поясом колледжа (Asia/Novosibirsk).
/// Все временные метки расписания — абсолютные (epoch ms),
/// а группировка по дням и уведомления считаются в поясе колледжа,
/// чтобы расписание не «уезжало» при смене пояса на устройстве.
library;

import 'package:timezone/data/latest.dart' as tzdb;
import 'package:timezone/timezone.dart' as tz;

import 'constants.dart';
import 'ru_dates.dart';

bool _initialized = false;
late tz.Location _collegeLocation;

/// Инициализация tz-базы (идемпотентно, можно вызывать многократно).
void ensureTimezones() {
  if (_initialized) return;
  tzdb.initializeTimeZones();
  _collegeLocation = tz.getLocation(AppConstants.scheduleTimezone);
  tz.setLocalLocation(_collegeLocation);
  _initialized = true;
}

/// Момент времени в поясе колледжа.
tz.TZDateTime collegeTime(int ms) {
  ensureTimezones();
  return tz.TZDateTime.fromMillisecondsSinceEpoch(_collegeLocation, ms);
}

/// Ключ дня в поясе колледжа: yyyy-MM-dd.
String dayKeyOf(int ms) {
  final t = collegeTime(ms);
  final m = t.month.toString().padLeft(2, '0');
  final d = t.day.toString().padLeft(2, '0');
  return '${t.year}-$m-$d';
}

/// Текущее время в поясе колледжа (epoch ms).
int nowInCollegeTzMs() => DateTime.now().millisecondsSinceEpoch;

/// Полночь указанного дня в поясе колледжа (epoch ms).
int collegeMidnightMs(int year, int month, int day) {
  ensureTimezones();
  return tz.TZDateTime(_collegeLocation, year, month, day).millisecondsSinceEpoch;
}

/// Понедельник недели, содержащей момент ms (в поясе колледжа), как ключ yyyy-MM-dd.
String weekStartKeyOf(int ms) {
  final t = collegeTime(ms);
  // DateTime.weekday: пн=1 ... вс=7
  final back = t.weekday - 1;
  final monday = t.subtract(Duration(days: back));
  final m = monday.month.toString().padLeft(2, '0');
  final d = monday.day.toString().padLeft(2, '0');
  return '${monday.year}-$m-$d';
}

/// Ключ дня yyyy-MM-dd → полночь этого дня в поясе колледжа (epoch ms).
int collegeMidnightMsOfDayKey(String dayKey) {
  final parts = dayKey.split('-');
  if (parts.length != 3) return 0;
  final y = int.parse(parts[0]);
  final m = int.parse(parts[1]);
  final d = int.parse(parts[2]);
  return collegeMidnightMs(y, m, d);
}

/// Ключ дня yyyy-MM-dd → +N дней от этого дня (ключ).
String dayKeyPlus(String dayKey, int days) {
  final ms = collegeMidnightMsOfDayKey(dayKey);
  final t = collegeTime(ms).add(Duration(days: days));
  final m = t.month.toString().padLeft(2, '0');
  final d = t.day.toString().padLeft(2, '0');
  return '${t.year}-$m-$d';
}

/// «02.12.2026»
String formatDateCollege(int ms) {
  final t = collegeTime(ms);
  final m = t.month.toString().padLeft(2, '0');
  final d = t.day.toString().padLeft(2, '0');
  return '$d.$m.${t.year}';
}

/// «02.12.2026, 08:30»
String formatDateTimeCollege(int ms) {
  final t = collegeTime(ms);
  return '${formatDateCollege(ms)}, ${hhmm(t.hour, t.minute)}';
}
