/// Компактная карточка учебного занятия в визуальном языке Linear.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../schedule/models.dart';
import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import 'linear_ui.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);
    final layout = ScreenLayout.of(context);
    final state = lessonState(nowMs, lesson);

    final start = collegeTime(lesson.startMs);
    final end = collegeTime(lesson.endMs);
    final startStr = hhmm(start.hour, start.minute);
    final endStr = hhmm(end.hour, end.minute);

    Color? borderColor;
    Color? stripeColor;
    if (state == LessonState.current) {
      borderColor = p.accent.withValues(alpha: 0.45);
      stripeColor = p.accent;
    } else if (state == LessonState.upcoming && isNext) {
      borderColor = p.accent.withValues(alpha: 0.5);
      stripeColor = p.accent;
    }

    final contentOpacity = state == LessonState.past ? 0.52 : 1.0;
    final padH = layout.isCompact ? 10.0 : 12.0;

    return LinearSurface(
      margin: EdgeInsets.symmetric(
        horizontal: layout.horizontalMargin,
        vertical: 6,
      ),
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: 16),
      borderColor: borderColor,
      leftStripeColor: stripeColor,
      onTap: onTap,
      child: Opacity(
        opacity: contentOpacity,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Компактная колонка номера пары и времени (табличные цифры)
            SizedBox(
              width: layout.isCompact ? 46 : 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: state == LessonState.current
                          ? p.accent.withValues(alpha: 0.14)
                          : (isNext && state == LessonState.upcoming
                              ? p.accentSubtle
                              : p.elevatedSurface),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: state == LessonState.current
                            ? p.accent.withValues(alpha: 0.35)
                            : p.borderSubtle,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      lesson.pairNo != null ? '#${lesson.pairNo}' : '—',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: state == LessonState.current
                            ? p.accent
                            : (isNext && state == LessonState.upcoming
                                ? p.accent
                                : p.textSecondary),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    startStr,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    endStr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: layout.isCompact ? 8 : 12),
            // Основная информация о занятии
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.subject,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                      height: 1.32,
                    ),
                  ),
                  if (lesson.roomsText.isNotEmpty ||
                      (lesson.groupName?.isNotEmpty ?? false) ||
                      lesson.teachersText.isNotEmpty ||
                      lesson.markers.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (lesson.roomsText.isNotEmpty)
                          _MetaInline(
                            icon: LucideIcons.doorOpen,
                            text: lesson.roomsText,
                          ),
                        if (lesson.groupName?.isNotEmpty ?? false)
                          _MetaInline(
                            icon: LucideIcons.users,
                            text: 'Группа ${lesson.groupName}',
                          ),
                        if (lesson.teachersText.isNotEmpty)
                          _MetaInline(
                            icon: LucideIcons.user,
                            text: lesson.teachersText,
                          ),
                        for (final m in lesson.markers)
                          LinearBadge(label: m),
                      ],
                    ),
                  ],
                  _buildStatusFooter(context, state, endStr),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusFooter(
    BuildContext context,
    LessonState state,
    String endStr,
  ) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);

    switch (state) {
      case LessonState.current:
        final left = hoursMinutesLeft(nowMs, lesson.endMs, liveSeconds: true);
        return Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: p.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Идёт сейчас · закончится через $left (в $endStr)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.accent,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      case LessonState.upcoming:
        if (!isNext) return const SizedBox.shrink();
        final left = hoursMinutesLeft(nowMs, lesson.startMs, liveSeconds: true);
        return Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Row(
            children: [
              Icon(LucideIcons.clock, size: 12, color: p.accent),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  'Следующая · начнётся через $left',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.accent,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      case LessonState.past:
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Icon(LucideIcons.check, size: 12, color: p.textTertiary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Завершено',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _MetaInline extends StatelessWidget {
  const _MetaInline({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: p.textTertiary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: p.textSecondary,
                ),
          ),
        ),
      ],
    );
  }
}

/// Семантические цвета состояний.
class AppThemeColors {
  static const Color green = Color(0xFF4CB782);
  static const Color amber = Color(0xFFE5993E);
  static const Color red = Color(0xFFEB5757);
}
