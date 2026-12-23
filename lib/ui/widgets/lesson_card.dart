/// Компактная карточка учебного занятия в визуальном языке Linear.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../schedule/models.dart';
import '../responsive.dart';
import '../theme.dart';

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
    final p = LinearPalette.of(context);
    final layout = ScreenLayout.of(context);
    final compact = layout.isCompact;
    final state = lessonState(nowMs, lesson);
    final highlighted = state == LessonState.current ||
        (state == LessonState.upcoming && isNext);
    final start = collegeTime(lesson.startMs);
    final end = collegeTime(lesson.endMs);
    final group = lesson.groupName;
    final gap = compact ? 9.0 : 15.0;
    final secondary = group != null ? lesson.subject : lesson.teachersText;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          layout.horizontalMargin, 0, layout.horizontalMargin, 10),
      child: Opacity(
        opacity: state == LessonState.past ? 0.76 : 1,
        child: Material(
          color: highlighted ? p.accentSubtle : p.surface,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
              onTap: onTap,
              child: Container(
                constraints: BoxConstraints(minHeight: compact ? 84 : 96),
                padding: EdgeInsets.all(compact ? 12 : 16),
                child: Row(children: [
                  Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hhmm(start.hour, start.minute),
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary)),
                        const SizedBox(height: 5),
                        Text(hhmm(end.hour, end.minute),
                            style: TextStyle(
                                fontSize: 14, color: p.textSecondary)),
                      ]),
                  SizedBox(width: gap),
                  Container(
                      width: 3,
                      height: 54,
                      decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(2))),
                  SizedBox(width: gap - 1),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        Text(group == null ? lesson.subject : 'Группа $group',
                            style: TextStyle(
                                color: p.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: compact ? 14 : 16,
                                height: 1.32)),
                        if (secondary.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(secondary,
                              style: TextStyle(
                                  color: p.textSecondary, fontSize: 13))
                        ],
                        if (lesson.markers.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(lesson.markers.join(' · '),
                              style: TextStyle(color: p.accent, fontSize: 12))
                        ],
                      ])),
                  if (lesson.roomsText.isNotEmpty) ...[
                    SizedBox(width: gap),
                    ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: compact ? 58 : 88),
                        child: Text(lesson.roomsText,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                                fontSize: compact ? 16 : 19,
                                fontWeight: FontWeight.w800,
                                color: p.accent))),
                  ],
                ]),
              )),
        ),
      ),
    );
  }
}
