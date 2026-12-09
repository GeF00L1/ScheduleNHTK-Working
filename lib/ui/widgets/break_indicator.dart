/// Индикатор перемены между парами (с живым таймером, если перемена идёт прямо сейчас).
library;

import 'package:flutter/material.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../schedule/models.dart';
import '../responsive.dart';
import 'lesson_card.dart';

class BreakIndicator extends StatelessWidget {
  const BreakIndicator({
    super.key,
    required this.startMs,
    required this.endMs,
    required this.nowMs,
  });

  /// Начало перемены (= конец предыдущей пары).
  final int startMs;

  /// Конец перемены (= начало следующей пары).
  final int endMs;

  /// Текущее время (epoch ms).
  final int nowMs;

  @override
  Widget build(BuildContext context) {
    final totalMs = endMs - startMs;
    if (totalMs <= 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final layout = ScreenLayout.of(context);
    final isCurrentBreak = nowMs >= startMs && nowMs < endMs;

    final start = collegeTime(startMs);
    final end = collegeTime(endMs);
    final rangeLabel =
        '${hhmm(start.hour, start.minute)}–${hhmm(end.hour, end.minute)}';
    final totalLabel = formatDurationHm(totalMs);

    if (isCurrentBreak) {
      final leftLabel = hoursMinutesLeft(nowMs, endMs, liveSeconds: true);
      final digital = countdownText(nowMs, endMs);

      return Container(
        margin: EdgeInsets.symmetric(
          horizontal: layout.horizontalMargin,
          vertical: 4,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppThemeColors.amber.withOpacity(0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppThemeColors.amber, width: 1.5),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.free_breakfast_rounded,
              size: 20,
              color: AppThemeColors.amber,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Сейчас перемена ($rangeLabel)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'До следующей пары: $leftLabel ($digital)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: layout.horizontalMargin + 10,
        vertical: 2,
      ),
      child: Row(
        children: [
          Icon(
            Icons.more_vert_rounded,
            size: 16,
            color: scheme.outline,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Перемена $totalLabel ($rangeLabel)',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Строит список карточек пар одного дня, вставляя между ними индикаторы перемен
/// (корректно учитывая параллельные подгруппы с одинаковым временем).
List<Widget> buildDayLessonWidgetsWithBreaks({
  required List<Lesson> lessons,
  required int nowMs,
  required void Function(Lesson lesson) onTapLesson,
  int? highlightNextStartMs,
}) {
  final widgets = <Widget>[];
  int? maxEndSoFar;

  for (final lesson in lessons) {
    if (maxEndSoFar != null && lesson.startMs > maxEndSoFar) {
      widgets.add(
        BreakIndicator(
          startMs: maxEndSoFar,
          endMs: lesson.startMs,
          nowMs: nowMs,
        ),
      );
    }

    widgets.add(
      LessonCard(
        lesson: lesson,
        nowMs: nowMs,
        isNext: highlightNextStartMs != null &&
            lesson.startMs == highlightNextStartMs &&
            lessonState(nowMs, lesson) == LessonState.upcoming,
        onTap: () => onTapLesson(lesson),
      ),
    );

    if (maxEndSoFar == null || lesson.endMs > maxEndSoFar) {
      maxEndSoFar = lesson.endMs;
    }
  }

  return widgets;
}
