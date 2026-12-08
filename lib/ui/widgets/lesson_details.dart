/// Подробная информация о занятии (нижний лист).
library;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/idna.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../schedule/models.dart';

Future<void> showLessonDetails(BuildContext context, Lesson lesson) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (context) => SingleChildScrollView(
      child: _LessonDetails(lesson: lesson),
    ),
  );
}

class _LessonDetails extends StatelessWidget {
  const _LessonDetails({required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final start = collegeTime(lesson.startMs);
    final end = collegeTime(lesson.endMs);
    final dateLabel = '${fullDateRu(start.weekday, start.day, start.month)} '
        '${start.year} года';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Время и дата
          Text(
            '${hhmm(start.hour, start.minute)}–${hhmm(end.hour, end.minute)}',
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: scheme.primary),
          ),
          Text(
            dateLabel,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Text(
            lesson.subject,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (lesson.markers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                children: [
                  for (final m in lesson.markers)
                    Chip(
                      label: Text(m),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          if (lesson.pairNo != null)
            _Row(
              icon: Icons.filter_1_rounded,
              label: 'Пара',
              value: '№ ${lesson.pairNo}',
            ),
          if (lesson.roomsText.isNotEmpty)
            _Row(
              icon: Icons.meeting_room_outlined,
              label: lesson.rooms.length > 1 ? 'Аудитории' : 'Аудитория',
              value: lesson.roomsText,
            ),
          if (lesson.teachersText.isNotEmpty)
            _Row(
              icon: Icons.person_outline_rounded,
              label: lesson.teachers.length > 1
                  ? 'Преподаватели'
                  : 'Преподаватель',
              value: lesson.teachersText,
            ),
          const SizedBox(height: 16),
          if (lesson.subjectLink != null)
            FilledButton.icon(
              onPressed: () async {
                final uri =
                    Uri.tryParse(normalizeUrlString(lesson.subjectLink!));
                if (uri == null) return;
                try {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Не удалось открыть ссылку на курс Moodle.')),
                    );
                  }
                }
              },
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Открыть курс в Moodle'),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Text('$label: ',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant)),
          Expanded(
            child: Text(value,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
