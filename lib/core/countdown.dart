/// Состояние занятия/перемены относительно текущего момента и таймеры в часах и минутах.
library;

import '../schedule/models.dart';

enum LessonState { past, current, upcoming }

LessonState lessonState(int nowMs, Lesson lesson) {
  if (nowMs >= lesson.endMs) return LessonState.past;
  if (nowMs >= lesson.startMs) return LessonState.current;
  return LessonState.upcoming;
}

/// Форматирует длительность [durationMs] в часах и минутах («1 ч 25 мин», «10 мин», «45 сек»).
String formatDurationHm(int durationMs, {bool showSecondsUnderMinute = false}) {
  if (durationMs <= 0) return 'меньше минуты';
  if (durationMs < 60000) {
    if (showSecondsUnderMinute) {
      final sec = ((durationMs + 999) ~/ 1000).clamp(1, 59);
      return '$sec сек';
    }
    return 'меньше 1 мин';
  }

  final totalMinutes = durationMs ~/ 60000;
  final seconds = ((durationMs % 60000) ~/ 1000);
  // Округляем вверх, если остались секунды и мы не показываем секунды отдельно,
  // чтобы за 9 мин 40 сек до звонка показывалось «10 мин», а не «9 мин».
  final roundedMinutes =
      seconds > 0 ? totalMinutes + 1 : (totalMinutes == 0 ? 1 : totalMinutes);

  if (roundedMinutes < 60) {
    return '$roundedMinutes мин';
  }

  final hours = roundedMinutes ~/ 60;
  final restMinutes = roundedMinutes % 60;
  if (hours < 24) {
    return restMinutes == 0 ? '$hours ч' : '$hours ч $restMinutes мин';
  }

  final days = hours ~/ 24;
  final remHours = hours % 24;
  if (remHours == 0) {
    return days == 1 ? '1 день' : '$days дн.';
  }
  return '$days дн. $remHours ч';
}

/// Сколько часов и минут осталось от [nowMs] до [targetMs].
String hoursMinutesLeft(
  int nowMs,
  int targetMs, {
  bool liveSeconds = false,
}) {
  final diff = targetMs - nowMs;
  if (diff <= 0) return 'уже сейчас';
  return formatDurationHm(diff, showSecondsUnderMinute: liveSeconds);
}

/// «через 2 ч 5 мин», «через 45 мин», «уже началось» и т. п.
String timeUntilText(int nowMs, int startMs) {
  final diff = startMs - nowMs;
  if (diff <= 0) return 'уже началось';
  if (diff < 60000) return 'меньше минуты';
  return 'через ${formatDurationHm(diff)}';
}

/// Цифровой таймер `Ч:ММ:СС` или `ММ:СС`.
String countdownText(int nowMs, int targetMs) {
  final diff = targetMs - nowMs;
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

/// Фаза текущего учебного дня (идёт пара / перемена между парами / до пар / после пар).
enum DayTimerPhase {
  /// Сейчас идёт учебная пара.
  inLesson,

  /// Сейчас перемена (окно) между двумя парами текущего дня.
  onBreak,

  /// Пары сегодня ещё не начались.
  beforeLessons,

  /// Все пары на сегодня завершились.
  afterLessons,

  /// На сегодня пар нет.
  noLessons,
}

class DayTimerStatus {
  const DayTimerStatus({
    required this.phase,
    this.currentLesson,
    this.previousLesson,
    this.nextLesson,
  });

  final DayTimerPhase phase;
  final Lesson? currentLesson;
  final Lesson? previousLesson;
  final Lesson? nextLesson;

  /// Общая длительность текущей перемены в мс (если сейчас перемена).
  int? get breakTotalMs {
    if (phase != DayTimerPhase.onBreak ||
        previousLesson == null ||
        nextLesson == null) {
      return null;
    }
    return nextLesson!.startMs - previousLesson!.endMs;
  }

  /// Длительность перемены после текущей идущей пары (если после неё сегодня ещё есть пара).
  int? get nextBreakAfterCurrentMs {
    if (currentLesson == null || nextLesson == null) return null;
    final gap = nextLesson!.startMs - currentLesson!.endMs;
    return gap > 0 ? gap : null;
  }
}

/// Вычисляет текущее состояние дня (пара / перемена / до начала / завершено).
DayTimerStatus resolveDayTimerStatus(List<Lesson> todayLessons, int nowMs) {
  if (todayLessons.isEmpty) {
    return const DayTimerStatus(phase: DayTimerPhase.noLessons);
  }

  final sorted = [...todayLessons]
    ..sort((a, b) {
      final cmp = a.startMs.compareTo(b.startMs);
      return cmp != 0 ? cmp : a.endMs.compareTo(b.endMs);
    });

  Lesson? current;
  Lesson? lastEnded;
  Lesson? nextUpcoming;

  for (final l in sorted) {
    if (nowMs >= l.startMs && nowMs < l.endMs) {
      // Если идут параллельные подгруппы, берём ту, что заканчивается позже, или первую.
      if (current == null || l.endMs > current.endMs) {
        current = l;
      }
    } else if (l.endMs <= nowMs) {
      if (lastEnded == null || l.endMs > lastEnded.endMs) {
        lastEnded = l;
      }
    } else if (l.startMs > nowMs) {
      if (nextUpcoming == null || l.startMs < nextUpcoming.startMs) {
        nextUpcoming = l;
      }
    }
  }

  if (current != null) {
    Lesson? afterCurrent;
    for (final l in sorted) {
      if (l.startMs >= current.endMs) {
        afterCurrent = l;
        break;
      }
    }
    return DayTimerStatus(
      phase: DayTimerPhase.inLesson,
      currentLesson: current,
      previousLesson: lastEnded,
      nextLesson: afterCurrent,
    );
  }

  if (lastEnded != null && nextUpcoming != null) {
    return DayTimerStatus(
      phase: DayTimerPhase.onBreak,
      previousLesson: lastEnded,
      nextLesson: nextUpcoming,
    );
  }

  if (nextUpcoming != null) {
    return DayTimerStatus(
      phase: DayTimerPhase.beforeLessons,
      nextLesson: nextUpcoming,
    );
  }

  return DayTimerStatus(
    phase: DayTimerPhase.afterLessons,
    previousLesson: lastEnded,
  );
}
