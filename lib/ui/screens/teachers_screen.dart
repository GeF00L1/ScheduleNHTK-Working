import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../../schedule/models.dart';
import '../../storage/startup_teacher.dart';
import '../../schedule/schedule_parser.dart';
import '../lucide_icons.dart';
import '../widgets/schedule_picker.dart';
import 'schedule_screen.dart';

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

Future<void> _setStartup(
    BuildContext context, WidgetRef ref, TeacherRef? teacher) async {
  try {
    final saved =
        await ref.read(startupTeacherProvider.notifier).select(teacher);
    if (saved && context.mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Не удалось сохранить выбор. Попробуйте ещё раз.'),
      ));
    }
  }
}

class TeachersScreen extends ConsumerWidget {
  const TeachersScreen({super.key, this.selectForStartup = false});
  final bool selectForStartup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teachers = ref.watch(_teachers);
    final current =
        selectForStartup ? ref.watch(startupTeacherProvider).valueOrNull : null;
    final group =
        current == null ? null : ref.watch(selectedGroupProvider).valueOrNull;
    void reload() => ref.invalidate(_teachers);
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
      body: Column(children: [
        if (current != null)
          OutlinedButton.icon(
            onPressed: () => _setStartup(context, ref, null),
            icon: const Icon(LucideIcons.users, size: 15),
            label: Text(
                group == null ? 'Выбрать группу' : 'Вернуться к группе $group'),
          ),
        Expanded(
            child: SchedulePicker<TeacherRef>(
          description: selectForStartup
              ? 'Выберите свою фамилию. При запуске сразу откроется ваше расписание.'
              : null,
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
          onSelected: (teacher) {
            if (selectForStartup) {
              _setStartup(context, ref, teacher);
            } else {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => TeacherSchedule(teacher),
              ));
            }
          },
        )),
      ]),
    );
  }
}

class TeacherSchedule extends ConsumerWidget {
  const TeacherSchedule(this.teacher, {super.key, this.isHome = false});
  final bool isHome;
  final TeacherRef teacher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _classes(teacher.link!);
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

    void changeTeacher() {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const TeachersScreen(selectForStartup: true),
      ));
    }

    final lessons = result.valueOrNull;
    if (lessons != null) {
      return ScheduleScreen(
        teacher: TeacherTimetable(
          teacher.name,
          lessons,
          refresh,
          changeTeacher: isHome ? changeTeacher : null,
          setStartup: isHome ? null : () => _setStartup(context, ref, teacher),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          if (isHome)
            TextButton(onPressed: changeTeacher, child: const Text('Сменить')),
        ],
        leading: isHome
            ? null
            : IconButton(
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
