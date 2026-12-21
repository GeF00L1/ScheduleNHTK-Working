import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../../schedule/models.dart';
import '../../schedule/schedule_parser.dart';
import '../lucide_icons.dart';
import '../widgets/schedule_picker.dart';
import 'schedule_screen.dart';

final teachersProvider = FutureProvider.autoDispose((ref) async {
  final response =
      await ref.watch(scheduleClientProvider).get('/преподаватели.html');
  final list = ScheduleParser.parseTeacherList(response.body ?? '');
  if (list.isEmpty) throw const FormatException();
  return list;
});

final teacherClassesProvider =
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

class TeachersScreen extends ConsumerWidget {
  const TeachersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teachers = ref.watch(teachersProvider);
    void reload() => ref.invalidate(teachersProvider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: ModalRoute.of(context)?.canPop == true
            ? IconButton(
                tooltip: 'Назад',
                icon: const Icon(LucideIcons.chevronLeft, size: 17),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Преподаватели', maxLines: 1),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Обновить список',
              onPressed: teachers.isLoading ? null : reload,
              icon: const Icon(LucideIcons.refreshCw, size: 15.5),
            ),
          ),
        ],
      ),
      body: SchedulePicker<TeacherRef>(
        entries: teachers.valueOrNull ?? const [],
        label: (teacher) => teacher.name,
        title: 'Педагоги',
        hint: 'Поиск по фамилии…',
        icon: LucideIcons.user,
        loading: teachers.isLoading,
        retry: reload,
        error: teachers.hasError
            ? 'Не удалось загрузить список преподавателей.'
            : null,
        onSelected: (teacher) => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => _TeacherSchedule(teacher)),
        ),
      ),
    );
  }
}

class _TeacherSchedule extends ConsumerWidget {
  const _TeacherSchedule(this.teacher);
  final TeacherRef teacher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = teacherClassesProvider(teacher.link!);
    final result = ref.watch(provider);
    Future<void> refresh() async {
      try {
        ref.invalidate(provider);
        await ref.read(provider.future);
      } catch (_) {
        if (context.mounted && result.hasValue) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Не удалось обновить расписание преподавателя.'),
          ));
        }
      }
    }

    final lessons = result.valueOrNull;
    if (lessons != null) {
      return ScheduleScreen(
        teacher: TeacherTimetable(teacher.name, lessons, refresh),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Назад',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(LucideIcons.chevronLeft, size: 17),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(teacher.name, maxLines: 1),
        ),
      ),
      body: result.hasError
          ? ScheduleLoadError(
              message: 'Не удалось загрузить расписание преподавателя.',
              retry: refresh,
            )
          : const Center(
              child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 1.8))),
    );
  }
}
