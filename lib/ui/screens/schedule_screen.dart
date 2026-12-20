/// Раздел расписания в стиле Linear: компактный переключатель «День / Неделя», табличная навигация и архив.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_pick_screen.dart';

import '../../core/errors.dart';
import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets/break_indicator.dart';
import '../widgets/lesson_details.dart';
import '../widgets/linear_ui.dart';

/// Группы загружаются из локальной базы. В расписании преподавателя
/// все опубликованные даты и группы уже есть на одной странице колледжа.
class TeacherTimetable {
  TeacherTimetable(this.name, this.lessons, this.refresh,
      {this.setStartup, this.changeTeacher});
  final VoidCallback? changeTeacher;
  final VoidCallback? setStartup;

  final String name;
  final List<Lesson> lessons;
  final RefreshCallback refresh;
  late final _byDay = _index();
  Map<String, List<Lesson>> _index() {
    final byDay = <String, List<Lesson>>{};
    for (final lesson in lessons) {
      (byDay[lesson.dayKey] ??= []).add(lesson);
    }
    return byDay;
  }

  Iterable<String> get days => _byDay.keys;

  String firstDay(String today) =>
      days.firstWhere((day) => day.compareTo(today) >= 0,
          orElse: () => days.isEmpty ? today : days.last);

  List<Lesson> range(String start, int count) => [
        for (var i = 0; i < count; i++) ...?_byDay[dayKeyPlus(start, i)],
      ];
}

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key, this.teacher});

  final TeacherTimetable? teacher;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  bool _weekMode = false;
  late String selectedDayKey;

  @override
  void initState() {
    super.initState();
    final today = dayKeyOf(nowInCollegeTzMs());
    selectedDayKey = widget.teacher?.firstDay(today) ?? today;
  }

  void _selectDay(String key) => setState(() => selectedDayKey = key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);
    final layout = ScreenLayout.of(context);
    final width = layout.width;

    final teacher = widget.teacher;
    final preview = teacher != null && teacher.changeTeacher == null;
    final selectedWeekKey =
        weekStartKeyOf(collegeMidnightMsOfDayKey(selectedDayKey));

    final day = collegeTime(collegeMidnightMsOfDayKey(selectedDayKey));
    final dayLabel =
        '${fullDateRu(day.weekday, day.day, day.month)} ${day.year}';

    final monday = collegeTime(collegeMidnightMsOfDayKey(selectedWeekKey));
    final sunday = monday.add(const Duration(days: 6));
    final weekLabel =
        '${dayMonthRu(monday.day, monday.month)} — ${dayMonthRu(sunday.day, sunday.month)} ${sunday.year}';

    final isToday = selectedDayKey == dayKeyOf(nowInCollegeTzMs());
    final isThisWeek = selectedWeekKey == weekStartKeyOf(nowInCollegeTzMs());
    final iconOnlySegments = width < (preview ? 450 : 390);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: preview ? 40 : null,
        leading: !preview
            ? null
            : IconButton(
                tooltip: 'Назад',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(LucideIcons.chevronLeft, size: 17),
              ),
        titleSpacing: 0,
        title: Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ScreenLayout.maxContentWidth,
            ),
            child: Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: layout.horizontalMargin),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('Расписание', maxLines: 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!(_weekMode ? isThisWeek : isToday)) ...[
                    IconButton(
                      tooltip: 'К текущему дню',
                      icon: const Icon(LucideIcons.calendarCheck, size: 15.5),
                      onPressed: () => _selectDay(dayKeyOf(nowInCollegeTzMs())),
                    ),
                    const SizedBox(width: 6),
                  ],
                  LinearSegmentedControl<bool>(
                    iconOnly: iconOnlySegments,
                    selected: _weekMode,
                    onChanged: (v) {
                      setState(() => _weekMode = v);
                    },
                    segments: const [
                      LinearSegment<bool>(
                        value: false,
                        label: 'День',
                        icon: LucideIcons.layoutList,
                        tooltip: 'День',
                      ),
                      LinearSegment<bool>(
                        value: true,
                        label: 'Неделя',
                        icon: LucideIcons.calendarDays,
                        tooltip: 'Неделя',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          ResponsiveBody(
            child: Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: layout.horizontalMargin),
              child: LinearSurface(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                teacher == null
                                    ? 'МОЯ ГРУППА'
                                    : 'ПРЕПОДАВАТЕЛЬ',
                                style: theme.textTheme.labelSmall),
                            Text(
                                teacher?.name ??
                                    ref.watch(selectedGroupProvider).value ??
                                    'Не выбрана',
                                style: teacher == null
                                    ? theme.textTheme.titleLarge
                                    : theme.textTheme.titleMedium),
                          ],
                        )),
                        TextButton(
                          onPressed: teacher != null
                              ? teacher.changeTeacher ??
                                  () => Navigator.of(context).maybePop()
                              : () => Navigator.of(context).push<String>(
                                    MaterialPageRoute(
                                        builder: (_) => const GroupPickScreen(
                                            fromSettings: true)),
                                  ),
                          child: const Text('Сменить'),
                        ),
                      ]),
                      if (teacher?.setStartup != null)
                        TextButton.icon(
                          onPressed: teacher!.setStartup,
                          icon: const Icon(LucideIcons.calendarCheck, size: 15),
                          label: const Text('Открывать при запуске'),
                        ),
                    ]),
              ),
            ),
          ),
          if (!_weekMode)
            ResponsiveBody(
                child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: layout.horizontalMargin, vertical: 12),
              child: Row(children: [
                for (var i = 0; i < 7; i++)
                  Expanded(child: Builder(builder: (context) {
                    final date = monday.add(Duration(days: i));
                    final key = dayKeyOf(date.millisecondsSinceEpoch);
                    final selected = key == selectedDayKey;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Semantics(
                        selected: selected,
                        child: Material(
                          color: selected ? p.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _selectDay(key),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(children: [
                                Text(
                                    const [
                                      'ПН',
                                      'ВТ',
                                      'СР',
                                      'ЧТ',
                                      'ПТ',
                                      'СБ',
                                      'ВС'
                                    ][i],
                                    style: theme.textTheme.labelSmall?.copyWith(
                                        color: selected
                                            ? p.background
                                            : p.textSecondary)),
                                const SizedBox(height: 4),
                                Text('${date.day}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                            color: selected
                                                ? p.background
                                                : p.textPrimary)),
                                if (teacher != null)
                                  Container(
                                    margin: const EdgeInsets.only(top: 3),
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: teacher.days.contains(key)
                                          ? (selected ? p.background : p.accent)
                                          : Colors.transparent,
                                    ),
                                  ),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    );
                  })),
              ]),
            )),
          // Date shifting and archive navigation are retained.
          Container(
            decoration: BoxDecoration(
              color: p.background,
              border: Border(bottom: BorderSide(color: p.divider, width: 1)),
            ),
            child: ResponsiveBody(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: (layout.horizontalMargin - 6).clamp(4.0, 20.0),
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip:
                          _weekMode ? 'Предыдущая неделя' : 'Предыдущий день',
                      onPressed: () => _shift(_weekMode ? -7 : -1),
                      icon: const Icon(LucideIcons.chevronLeft, size: 16),
                    ),
                    Expanded(
                      child: Text(
                        _weekMode ? weekLabel : dayLabel,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip:
                          _weekMode ? 'Следующая неделя' : 'Следующий день',
                      onPressed: () => _shift(_weekMode ? 7 : 1),
                      icon: const Icon(LucideIcons.chevronRight, size: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ResponsiveBody(
              child: _weekMode
                  ? _WeekView(weekKey: selectedWeekKey, teacher: teacher)
                  : _DayView(dayKey: selectedDayKey, teacher: teacher),
            ),
          ),
        ],
      ),
    );
  }

  void _shift(int days) => _selectDay(dayKeyPlus(selectedDayKey, days));
}

// ---------------------------------------------------------------------------
// Вид дня
// ---------------------------------------------------------------------------

class _DayView extends ConsumerStatefulWidget {
  const _DayView({required this.dayKey, this.teacher});

  final TeacherTimetable? teacher;

  final String dayKey;

  @override
  ConsumerState<_DayView> createState() => _DayViewState();
}

class _DayViewState extends ConsumerState<_DayView> {
  bool _archiveLoading = false;
  String? _archiveError;

  @override
  Widget build(BuildContext context) {
    final teacher = widget.teacher;
    final group =
        teacher == null ? ref.watch(selectedGroupProvider).value : null;
    if (teacher == null && group == null) {
      return const Center(child: Text('Группа не выбрана.'));
    }

    final nowMs = ref.watch(nowTickerProvider).value ?? nowInCollegeTzMs();
    final lessonsAsync = teacher == null
        ? ref.watch(dayLessonsProvider((group!, widget.dayKey)))
        : AsyncData(teacher.range(widget.dayKey, 1));

    return lessonsAsync.when(
      loading: () => const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 1.8),
        ),
      ),
      error: (e, _) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Ошибка загрузки расписания.'),
        ),
      ),
      data: (lessons) {
        if (lessons.isEmpty) {
          if (teacher != null) {
            return _EmptyDayView(
              dayKey: widget.dayKey,
              nowMs: nowMs,
              teacher: teacher,
              week: false,
            );
          }
          final online = ref.watch(connectivityProvider).value ?? true;
          if (!online) {
            return const Center(
                child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  'Нет сети. Для этого дня нет сохранённых занятий. Подключитесь к интернету и обновите расписание.',
                  textAlign: TextAlign.center),
            ));
          }
          return _EmptyDayView(
            dayKey: widget.dayKey,
            nowMs: nowMs,
            archiveLoading: _archiveLoading,
            archiveError: _archiveError,
            onLoadArchive: () => _loadArchive(group!),
          );
        }
        final next = _nextLesson(lessons, nowMs);
        final timer = resolveDayTimerStatus(lessons, nowMs);
        final target = timer.currentLesson?.endMs ?? timer.nextLesson?.startMs;
        final showTimer = widget.dayKey == dayKeyOf(nowMs) && target != null;
        final online = ref.watch(connectivityProvider).value ?? true;
        final margin = ScreenLayout.of(context).horizontalMargin;
        final dayItems = buildDayLessonWidgetsWithBreaks(
          lessons: lessons,
          nowMs: nowMs,
          highlightNextStartMs: next?.startMs,
          onTapLesson: (l) => showLessonDetails(context, l),
        );
        return RefreshIndicator(
          onRefresh: teacher?.refresh ??
              () async {
                await ref
                    .read(syncStatusProvider.notifier)
                    .runSync(force: true);
              },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
            children: [
              if (!online)
                Padding(
                  padding: EdgeInsets.fromLTRB(margin, 0, margin, 12),
                  child:
                      const Text('Нет сети · показано сохранённое расписание'),
                ),
              ...dayItems,
              if (showTimer)
                LinearSurface(
                  margin: EdgeInsets.fromLTRB(margin, 16, margin, 0),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            timer.currentLesson != null
                                ? 'До конца пары'
                                : 'До следующей пары',
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 6),
                        Text(countdownText(nowMs, target),
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                    color: LinearPalette.of(context).accent)),
                      ]),
                ),
            ],
          ),
        );
      },
    );
  }

  Lesson? _nextLesson(List<Lesson> lessons, int nowMs) {
    Lesson? next;
    for (final l in lessons) {
      if (l.startMs > nowMs && (next == null || l.startMs < next.startMs)) {
        next = l;
      }
    }
    return next;
  }

  Future<void> _loadArchive(String group) async {
    setState(() {
      _archiveLoading = true;
      _archiveError = null;
    });
    try {
      final db = ref.read(dbProvider);
      final sync = ref.read(syncServiceProvider);
      final weekStart =
          weekStartKeyOf(collegeMidnightMsOfDayKey(widget.dayKey));
      final exists = await db.weekSource(weekStart) != null ||
          await sync.archiveWeekExists(weekStart);
      if (!exists) {
        setState(() {
          _archiveLoading = false;
          _archiveError =
              'Эта неделя недоступна на сайте колледжа (нет в архиве).';
        });
        return;
      }
      await sync.fetchArchiveWeek(group: group, weekStartKey: weekStart);
      if (mounted) {
        setState(() => _archiveLoading = false);
        ref.invalidate(dayLessonsProvider((group, widget.dayKey)));
        ref.invalidate(weekLessonsProvider((group, weekStart)));
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() {
          _archiveLoading = false;
          _archiveError = e.userMessage;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _archiveLoading = false;
          _archiveError = 'Не удалось загрузить архивную неделю.';
        });
      }
    }
  }
}

class _EmptyDayView extends StatelessWidget {
  const _EmptyDayView({
    required this.dayKey,
    required this.nowMs,
    this.archiveLoading = false,
    this.archiveError,
    this.onLoadArchive,
    this.teacher,
    this.week = false,
  });

  final String dayKey;
  final int nowMs;
  final bool archiveLoading;
  final String? archiveError;
  final VoidCallback? onLoadArchive;
  final TeacherTimetable? teacher;
  final bool week;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);
    final t = collegeTime(collegeMidnightMsOfDayKey(dayKey));
    final isPast = teacher == null &&
        dayKey != dayKeyOf(nowMs) &&
        t.isBefore(collegeTime(nowMs));

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: LinearSurface(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPast ? LucideIcons.archive : LucideIcons.calendarCheck,
                  size: 22,
                  color: p.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  isPast ? 'Занятий в этот день не найдено' : 'Занятий нет',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  teacher != null
                      ? (teacher!.lessons.isEmpty
                          ? 'Пары преподавателя пока не опубликованы.'
                          : week
                              ? 'На этой неделе пар нет.'
                              : 'На выбранный день пар нет.')
                      : isPast
                          ? 'Расписание за прошлые недели можно загрузить из архива колледжа.'
                          : 'В этот день учебных пар не запланировано.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                if (teacher != null) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: teacher!.refresh,
                    icon: const Icon(LucideIcons.refreshCw, size: 14),
                    label: const Text('Обновить'),
                  ),
                ] else if (archiveLoading) ...[
                  const SizedBox(height: 16),
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 1.8),
                  ),
                ] else if (isPast) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: onLoadArchive,
                    icon: const Icon(LucideIcons.cloudDownload, size: 14),
                    label: const Text('Загрузить архивную неделю'),
                  ),
                ],
                if (archiveError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    archiveError!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.statusDanger,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Вид недели
// ---------------------------------------------------------------------------

class _WeekView extends ConsumerStatefulWidget {
  const _WeekView({required this.weekKey, this.teacher});

  final TeacherTimetable? teacher;

  final String weekKey;

  @override
  ConsumerState<_WeekView> createState() => _WeekViewState();
}

class _WeekViewState extends ConsumerState<_WeekView> {
  bool _archiveLoading = false;
  String? _archiveError;

  @override
  Widget build(BuildContext context) {
    final teacher = widget.teacher;
    final group =
        teacher == null ? ref.watch(selectedGroupProvider).value : null;
    if (teacher == null && group == null) {
      return const Center(child: Text('Группа не выбрана.'));
    }

    final p = LinearPalette.of(context);
    final layout = ScreenLayout.of(context);
    final marginH = layout.horizontalMargin;
    final nowMs = ref.watch(nowTickerProvider).value ?? nowInCollegeTzMs();
    final todayKey = dayKeyOf(nowMs);
    final lessonsAsync = teacher == null
        ? ref.watch(weekLessonsProvider((group!, widget.weekKey)))
        : AsyncData(teacher.range(widget.weekKey, 7));

    return lessonsAsync.when(
      loading: () => const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 1.8),
        ),
      ),
      error: (e, _) => const Center(child: Text('Ошибка загрузки расписания.')),
      data: (lessons) {
        final byDay = <String, List<Lesson>>{};
        for (var i = 0; i < 7; i++) {
          byDay[dayKeyPlus(widget.weekKey, i)] = [];
        }
        for (final l in lessons) {
          byDay[l.dayKey]?.add(l);
        }

        if (lessons.isEmpty) {
          if (teacher != null) {
            return _EmptyDayView(
              dayKey: widget.weekKey,
              nowMs: nowMs,
              teacher: teacher,
              week: true,
            );
          }
          return _EmptyDayView(
            dayKey: widget.weekKey,
            nowMs: nowMs,
            archiveLoading: _archiveLoading,
            archiveError: _archiveError,
            onLoadArchive: () => _loadArchive(group!),
          );
        }

        return RefreshIndicator(
          onRefresh: teacher?.refresh ??
              () async {
                await ref
                    .read(syncStatusProvider.notifier)
                    .runSync(force: true);
              },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(0, 6, 0, 24),
            itemCount: 7,
            itemBuilder: (context, i) {
              final dayKey = dayKeyPlus(widget.weekKey, i);
              final dayLessons = byDay[dayKey] ?? const <Lesson>[];
              final t = collegeTime(collegeMidnightMsOfDayKey(dayKey));
              final isToday = dayKey == todayKey;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      marginH + 2,
                      i == 0 ? 6 : 14,
                      marginH + 2,
                      5,
                    ),
                    child: Row(
                      children: [
                        if (isToday) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: p.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            fullDateRu(t.weekday, t.day, t.month),
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isToday ? p.accent : p.textPrimary,
                                ),
                          ),
                        ),
                        if (dayLessons.isEmpty)
                          Text(
                            'нет пар',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: p.textTertiary),
                          )
                        else
                          LinearBadge(
                            label: '${dayLessons.length}',
                            tabularFigures: true,
                          ),
                      ],
                    ),
                  ),
                  if (dayLessons.isNotEmpty)
                    ...buildDayLessonWidgetsWithBreaks(
                      lessons: dayLessons,
                      nowMs: nowMs,
                      onTapLesson: (l) => showLessonDetails(context, l),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _loadArchive(String group) async {
    setState(() {
      _archiveLoading = true;
      _archiveError = null;
    });
    try {
      final db = ref.read(dbProvider);
      final sync = ref.read(syncServiceProvider);
      final exists = await db.weekSource(widget.weekKey) != null ||
          await sync.archiveWeekExists(widget.weekKey);
      if (!exists) {
        setState(() {
          _archiveLoading = false;
          _archiveError =
              'Эта неделя недоступна на сайте колледжа (нет в архиве).';
        });
        return;
      }
      await sync.fetchArchiveWeek(group: group, weekStartKey: widget.weekKey);
      if (mounted) {
        setState(() => _archiveLoading = false);
        ref.invalidate(weekLessonsProvider((group, widget.weekKey)));
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() {
          _archiveLoading = false;
          _archiveError = e.userMessage;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _archiveLoading = false;
          _archiveError = 'Не удалось загрузить архивную неделю.';
        });
      }
    }
  }
}
