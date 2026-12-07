/// Русские названия дней недели и месяцев.
/// Используется часовой пояс колледжа (Asia/Novosibirsk), см. core/tz.dart.
library;

const List<String> ruWeekdaysFull = [
  'Понедельник',
  'Вторник',
  'Среда',
  'Четверг',
  'Пятница',
  'Суббота',
  'Воскресенье',
];

const List<String> ruMonthsGenitive = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];

/// Понедельник = 1 ... Воскресенье = 7.
String weekdayNameRu(int weekday) => ruWeekdaysFull[weekday - 1];

/// «30 ноября»
String dayMonthRu(int day, int month) => '$day ${ruMonthsGenitive[month - 1]}';

/// «Вторник, 2 декабря»
String fullDateRu(int weekday, int day, int month) =>
    '${weekdayNameRu(weekday)}, ${dayMonthRu(day, month)}';

/// «02.12» время в формате «08:30»
String hhmm(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

/// ключ дня в формате yyyy-MM-dd
String dayKey(int year, int month, int day) =>
    '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
