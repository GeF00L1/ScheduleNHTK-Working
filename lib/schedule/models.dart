/// Доменные модели расписания.
/// Данные приходят из парсера реальных страниц сайта колледжа.
library;

import '../core/tz.dart';

class TeacherRef {
  const TeacherRef({required this.name, this.link});
  final String name;
  final String? link;
}

class RoomRef {
  const RoomRef({required this.name, this.link});
  final String name;
  final String? link;
}

/// Одно занятие (пара).
class Lesson {
  const Lesson({
    required this.startMs,
    required this.endMs,
    this.pairNo,
    this.timeText,
    required this.subject,
    this.subjectLink,
    this.groupName,
    this.markers = const [],
    this.teachers = const [],
    this.rooms = const [],
    required this.rowHash,
  });

  final int startMs;
  final int endMs;

  /// Номер пары, если указан на сайте.
  final int? pairNo;

  /// Текст времени с сайта, например «8:30–10:05».
  final String? timeText;
  final String subject;
  final String? subjectLink;

  /// Учебная группа из преподавательского расписания (не хранится в таблице занятий студентов).
  final String? groupName;

  /// Пометки: подгруппы «1 п/г», «2 п/г», «к/п» и т. п.
  final List<String> markers;

  final List<TeacherRef> teachers;
  final List<RoomRef> rooms;

  /// Хеш содержимого строки — для определения изменений.
  final String rowHash;

  /// Ключ дня (yyyy-MM-dd) в поясе колледжа.
  String get dayKey => dayKeyOf(startMs);

  String get teachersText => teachers.map((t) => t.name).join(', ');
  String get roomsText => rooms.map((r) => r.name).join(', ');

  /// Полная подпись времени: «8:30–10:05» (из текста сайта) либо из меток.
  String timeLabel() {
    if (timeText != null && timeText!.isNotEmpty) return timeText!;
    return '';
  }

  @override
  String toString() =>
      'Lesson(pair $pairNo, $subject, ${DateTime.fromMillisecondsSinceEpoch(startMs)})';
}

/// Период действия опубликованного расписания (например, 4 недели).
class PeriodInfo {
  const PeriodInfo({required this.title, this.start, this.end});
  final String title;
  final DateTime? start;
  final DateTime? end;
}

/// Тип изменения расписания.
enum ChangeKind {
  roomChanged,
  timeChanged,
  subjectChanged,
  teachersChanged,
  added,
  removed,
}

extension ChangeKindX on ChangeKind {
  String get title {
    switch (this) {
      case ChangeKind.roomChanged:
        return 'Изменена аудитория';
      case ChangeKind.timeChanged:
        return 'Изменено время занятия';
      case ChangeKind.subjectChanged:
        return 'Изменён предмет';
      case ChangeKind.teachersChanged:
        return 'Изменён преподаватель';
      case ChangeKind.added:
        return 'Добавлено занятие';
      case ChangeKind.removed:
        return 'Занятие отменено (удалено с сайта)';
    }
  }
}

/// Запись об изменении расписания.
class ChangeRecord {
  const ChangeRecord({
    required this.kind,
    required this.lessonStartMs,
    required this.detectedMs,
    required this.oldText,
    required this.newText,
  });
  final ChangeKind kind;
  final int lessonStartMs;
  final int detectedMs;
  final String oldText;
  final String newText;
}
