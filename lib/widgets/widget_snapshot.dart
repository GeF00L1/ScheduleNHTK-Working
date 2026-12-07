/// Снапшот данных для системных виджетов (единый формат для Android и iOS).
///
/// Нативные виджеты сами вычисляют «текущую/следующую пару» и обратный
/// отсчёт по меткам времени — Dart передаёт только список занятий.
library;

import '../schedule/models.dart';

Map<String, Object?> lessonToJson(Lesson l) => {
      's': l.startMs,
      'e': l.endMs,
      'p': l.pairNo,
      'sub': l.subject,
      'subLink': l.subjectLink,
      'time': l.timeText,
      'rooms': l.rooms.map((r) => r.name).toList(),
      'teachers': l.teachers.map((t) => t.name).toList(),
      'marks': l.markers,
    };

Map<String, Object?> buildWidgetSnapshot({
  required String? group,
  required String? fullName,
  required int lastSyncMs,
  required List<Lesson> today,
  required List<Lesson> upcoming,
}) {
  return {
    'v': 1,
    'group': group,
    'fullName': fullName,
    'lastSyncMs': lastSyncMs,
    'generatedMs': DateTime.now().millisecondsSinceEpoch,
    'today': today.map(lessonToJson).toList(),
    'upcoming': upcoming.map(lessonToJson).toList(),
  };
}
