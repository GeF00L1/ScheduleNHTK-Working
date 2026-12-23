/// Диалоговое окно подробностей занятия в строгом стиле Linear с компактной таблицей свойств.
library;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../schedule/models.dart';
import '../lucide_icons.dart';
import '../theme.dart';
import 'linear_ui.dart';

Future<void> showLessonDetails(BuildContext context, Lesson lesson) {
  final course = Uri.tryParse(lesson.subjectLink ?? '');
  final start = collegeTime(lesson.startMs);
  final dateLabel =
      '${fullDateRu(start.weekday, start.day, start.month)} ${start.year}';

  return showLinearDialog<void>(
    context: context,
    title: lesson.pairNo != null ? 'Пара № ${lesson.pairNo}' : 'Детали занятия',
    subtitle: dateLabel,
    child: _LessonDetailsBody(lesson: lesson),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Закрыть'),
      ),
      if (course != null &&
          course.scheme == 'https' &&
          course.userInfo.isEmpty &&
          course.port == 443 &&
          (course.host == 'nhtk-edu.ru' ||
              course.host.endsWith('.nhtk-edu.ru')))
        FilledButton.icon(
          onPressed: () async {
            try {
              if (!await launchUrl(course,
                  mode: LaunchMode.externalApplication)) {
                throw const FormatException();
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Не удалось открыть ссылку на курс.'),
                  ),
                );
              }
            }
          },
          icon: const Icon(LucideIcons.externalLink, size: 14),
          label: const Text('Открыть курс'),
        ),
    ],
  );
}

class _LessonDetailsBody extends StatelessWidget {
  const _LessonDetailsBody({required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);

    final start = collegeTime(lesson.startMs);
    final end = collegeTime(lesson.endMs);
    final timeRange =
        '${hhmm(start.hour, start.minute)}–${hhmm(end.hour, end.minute)}';

    final rows = <_PropertyRowData>[
      _PropertyRowData(
        icon: LucideIcons.clock,
        label: 'Время',
        value: timeRange,
        tabular: true,
      ),
      if (lesson.pairNo != null)
        _PropertyRowData(
          icon: LucideIcons.hash,
          label: 'Номер пары',
          value: '${lesson.pairNo}',
          tabular: true,
        ),
      if (lesson.roomsText.isNotEmpty)
        _PropertyRowData(
          icon: LucideIcons.doorOpen,
          label: lesson.rooms.length > 1 ? 'Аудитории' : 'Аудитория',
          value: lesson.roomsText,
        ),
      if (lesson.groupName?.isNotEmpty ?? false)
        _PropertyRowData(
          icon: LucideIcons.users,
          label: 'Группа',
          value: lesson.groupName!,
        ),
      if (lesson.teachersText.isNotEmpty)
        _PropertyRowData(
          icon: LucideIcons.user,
          label: lesson.teachers.length > 1 ? 'Преподаватели' : 'Преподаватель',
          value: lesson.teachersText,
        ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          lesson.subject,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
            height: 1.35,
          ),
        ),
        if (lesson.markers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in lesson.markers) LinearBadge(label: m),
            ],
          ),
        ],
        const SizedBox(height: 14),
        // Компактная таблица свойств занятия
        Container(
          decoration: BoxDecoration(
            color: p.elevatedSurface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.borderSubtle, width: 1),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, color: p.divider),
                _PropertyTableRow(data: rows[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PropertyRowData {
  const _PropertyRowData({
    required this.icon,
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool tabular;
}

class _PropertyTableRow extends StatelessWidget {
  const _PropertyTableRow({required this.data});

  final _PropertyRowData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(data.icon, size: 13.5, color: p.textTertiary),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 104,
            child: Text(
              data.label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              data.value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
                fontFeatures:
                    data.tabular ? const [FontFeature.tabularFigures()] : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
