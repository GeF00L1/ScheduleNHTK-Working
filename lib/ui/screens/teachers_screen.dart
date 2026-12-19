import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../../schedule/schedule_parser.dart';
import '../responsive.dart';

final _teachers = FutureProvider.autoDispose((ref) async {
  final response =
      await ref.watch(scheduleClientProvider).get('/преподаватели.html');
  final list = ScheduleParser.parseTeacherList(response.body ?? '');
  if (list.isEmpty) throw const FormatException();
  return list;
});

final _classes =
    FutureProvider.autoDispose.family<List<Lesson>, String>((ref, url) async {
  final page = await ref
      .watch(scheduleClientProvider)
      .get(Uri.parse(url).removeFragment().toString());
  final html = page.body ?? '';
  final lessons = ScheduleParser.parseTeacherPage(html);
  if (lessons.isEmpty &&
      (html.contains('data-время') || !html.contains('расписание'))) {
    throw const FormatException();
  }
  return lessons.toList()..sort((a, b) => a.startMs.compareTo(b.startMs));
});

class TeachersScreen extends ConsumerStatefulWidget {
  const TeachersScreen({super.key, this.teacher});
  final TeacherRef? teacher;

  @override
  ConsumerState<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends ConsumerState<TeachersScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final teacher = widget.teacher;
    void reload() {
      if (teacher == null) {
        ref.invalidate(_teachers);
      } else {
        ref.invalidate(_classes(teacher.link!));
      }
    }

    Widget loading() => const Center(child: CircularProgressIndicator());
    Widget error(Object e, StackTrace stack) => Center(
        child: TextButton(
            onPressed: reload,
            child: const Text('Не удалось загрузить данные. Повторить')));
    return Scaffold(
      appBar: AppBar(title: Text(teacher?.name ?? 'Преподаватели'), actions: [
        IconButton(
            onPressed: reload,
            tooltip: 'Обновить',
            icon: const Icon(Icons.refresh)),
      ]),
      body: ResponsiveBody(
          maxWidth: 820,
          child: teacher == null
              ? ref.watch(_teachers).when(
                  loading: loading,
                  error: error,
                  data: (teachers) {
                    final filtered = teachers
                        .where((t) => t.name.toLowerCase().contains(query))
                        .toList();
                    return Column(children: [
                      Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextField(
                            decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.search),
                                hintText: 'Фамилия преподавателя'),
                            onChanged: (value) => setState(
                                () => query = value.trim().toLowerCase()),
                          )),
                      Expanded(
                          child: filtered.isEmpty
                              ? const Center(child: Text('Никого не нашли'))
                              : ListView.builder(
                                  itemCount: filtered.length,
                                  itemBuilder: (context, i) => ListTile(
                                      title: Text(filtered[i].name),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                              builder: (_) => TeachersScreen(
                                                  teacher: filtered[i])))),
                                ))
                    ]);
                  })
              : ref.watch(_classes(teacher.link!)).when(
                  loading: loading,
                  error: error,
                  data: (lessons) {
                    if (lessons.isEmpty)
                      return const Center(child: Text('Пары не опубликованы'));
                    return ListView.builder(
                        itemCount: lessons.length,
                        itemBuilder: (context, i) {
                          final lesson = lessons[i];
                          final room = lesson.roomsText;
                          return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (i == 0 ||
                                    lessons[i - 1].dayKey != lesson.dayKey)
                                  Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          16, 18, 16, 6),
                                      child: Text(
                                          formatDateCollege(lesson.startMs),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium)),
                                ListTile(
                                  title: Text([
                                    if (lesson.pairNo != null)
                                      '${lesson.pairNo} пара',
                                    lesson.timeLabel()
                                  ].join(' · ')),
                                  subtitle: Text([
                                    '${lesson.subject} ${lesson.markers.join(' ')}'
                                        .trim(),
                                    'Группа ${lesson.groupName} · ${room.isEmpty ? "Аудитория не указана" : "Ауд. $room"}'
                                  ].join('\n')),
                                )
                              ]);
                        });
                  })),
    );
  }
}
