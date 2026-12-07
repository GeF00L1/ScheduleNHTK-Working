/// Состояние занятия относительно текущего момента и тексты обратного отсчёта.
library;

import '../schedule/models.dart';

enum LessonState { past, current, upcoming }

LessonState lessonState(int nowMs, Lesson lesson) {
  if (nowMs >= lesson.endMs) return LessonState.past;
  if (nowMs >= lesson.startMs) return LessonState.current;
  return LessonState.upcoming;
}

/// «через 2 ч 5 мин», «через 45 мин», «уже идёт» и т. п.
String timeUntilText(int nowMs, int startMs) {
  final diff = startMs - nowMs;
  if (diff <= 0) return 'уже началось';
  final minutes = (diff / 60000).round();
  if (minutes < 1) return 'меньше минуты';
  if (minutes < 60) return 'через $minutes мин';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours < 24) {
    return rest == 0 ? 'через $hours ч' : 'через $hours ч $rest мин';
  }
  final days = hours ~/ 24;
  return days == 1 ? 'через день' : 'через $days дн.';
}

/// «2 ч 5 мин» — компактный остаток времени до начала.
String countdownText(int nowMs, int startMs) {
  final diff = startMs - nowMs;
  if (diff <= 0) return '00:00';
  final minutes = diff ~/ 60000;
  final seconds = ((diff % 60000) / 1000).floor();
  if (minutes >= 60) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '$h:${m.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}
