/// Компактный индикатор перемены между парами в стиле Linear.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../schedule/models.dart';
import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import 'lesson_card.dart';
import 'linear_ui.dart';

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
    final p = LinearPalette.of(context);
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

      return LinearSurface(
        margin: EdgeInsets.symmetric(
          horizontal: layout.horizontalMargin,
          vertical: 3,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        borderColor: p.statusWarning.withValues(alpha: 0.45),
        leftStripeColor: p.statusWarning,
        child: Row(
          children: [
            Icon(LucideIcons.coffee, size: 15, color: p.statusWarning),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Сейчас перемена ($rangeLabel)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    'До следующей пары: $leftLabel ($digital)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.statusWarning,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
        horizontal: layout.horizontalMargin + 14,
        vertical: 2,
      ),
      child: Row(
        children: [
          Container(
            width: 1,
            height: 12,
            color: p.borderStrong,
          ),
          const SizedBox(width: 10),
          Icon(LucideIcons.coffee, size: 11.5, color: p.textTertiary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              'Перемена $totalLabel · $rangeLabel',
              style: theme.textTheme.labelSmall?.copyWith(
                color: p.textTertiary,
                fontFeatures: const [FontFeature.tabularFigures()],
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
