/// Карточка учебного занятия с визуальными состояниями и адаптивной вёрсткой.
library;

import 'package:flutter/material.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../schedule/models.dart';
import '../responsive.dart';

class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.lesson,
    required this.nowMs,
    this.isNext = false,
    this.onTap,
  });

  final Lesson lesson;
  final int nowMs;

  /// Визуально выделить как «следующую» пару.
  final bool isNext;
  final VoidCallback? onTap;

  static String _timeRange(Lesson lesson) {
    final start = collegeTime(lesson.startMs);
    final end = collegeTime(lesson.endMs);
    return '${hhmm(start.hour, start.minute)}–${hhmm(end.hour, end.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final layout = ScreenLayout.of(context);
    final state = lessonState(nowMs, lesson);

    Color? borderColor;
    if (state == LessonState.current) borderColor = scheme.primary;
    if (state == LessonState.upcoming && isNext) {
      borderColor = AppThemeColors.amber;
    }

    final contentOpacity = state == LessonState.past ? 0.55 : 1.0;
    final badgeSize = layout.isCompact ? 38.0 : 44.0;
    final innerH = layout.isCompact ? 11.0 : 14.0;

    return Card(
      margin: EdgeInsets.symmetric(
        horizontal: layout.horizontalMargin,
        vertical: 6,
      ),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: borderColor == null
            ? BorderSide(color: scheme.outlineVariant.withOpacity(0.4))
            : BorderSide(color: borderColor, width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: contentOpacity,
          child: Padding(
            padding: EdgeInsets.fromLTRB(innerH, 12, innerH, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Номер пары
                Container(
                  width: badgeSize,
                  height: badgeSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: state == LessonState.current
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    lesson.pairNo?.toString() ?? '—',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                SizedBox(width: layout.isCompact ? 10 : 12),
                // Основное содержимое
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _timeRange(lesson),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lesson.subject,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (lesson.markers.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final m in lesson.markers)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: scheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  m,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 6),
                      if (lesson.roomsText.isNotEmpty)
                        _InfoRow(
                          icon: Icons.meeting_room_outlined,
                          text: lesson.roomsText,
                        ),
                      if (lesson.teachersText.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        _InfoRow(
                          icon: Icons.person_outline_rounded,
                          text: lesson.teachersText,
                        ),
                      ],
                      // Состояние
                      const SizedBox(height: 6),
                      _stateLabel(context, state),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stateLabel(BuildContext context, LessonState state) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    switch (state) {
      case LessonState.current:
        final left = hoursMinutesLeft(nowMs, lesson.endMs, liveSeconds: true);
        return Row(
          children: [
            const Icon(Icons.circle, size: 10, color: AppThemeColors.green),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Идёт сейчас · закончится через $left (в ${_endTimeText()})',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppThemeColors.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      case LessonState.upcoming:
        if (isNext) {
          final left =
              hoursMinutesLeft(nowMs, lesson.startMs, liveSeconds: true);
          return Row(
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 14, color: AppThemeColors.amber),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Следующая · начнётся через $left',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        }
        return const SizedBox.shrink();
      case LessonState.past:
        return Row(
          children: [
            Icon(Icons.check_circle_outline_rounded,
                size: 14, color: scheme.outline),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Завершено',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.outline),
              ),
            ),
          ],
        );
    }
  }

  String _endTimeText() {
    final end = collegeTime(lesson.endMs);
    return hhmm(end.hour, end.minute);
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Цвета состояний карточек.
class AppThemeColors {
  static const Color green = Color(0xFF2E7D32);
  static const Color amber = Color(0xFFF59E0B);
  static const Color red = Color(0xFFC62828);
}
