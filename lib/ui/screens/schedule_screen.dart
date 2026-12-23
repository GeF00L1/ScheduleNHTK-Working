/// Раздел расписания в стиле Linear: компактный переключатель «День / Неделя», табличная навигация и архив.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_pick_screen.dart';
import 'changes_screen.dart';
import '../widgets/page_heading.dart';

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
  TeacherTimetable(this.name, this.lessons, this.refresh);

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
    final p = LinearPalette.of(context);
    final layout = ScreenLayout.of(context);
    final short = MediaQuery.sizeOf(context).height < 520;
    final tiny = MediaQuery.sizeOf(context).height < 395;
    final margin = layout.horizontalMargin;

    final teacher = widget.teacher;
    final selectedWeekKey =
        weekStartKeyOf(collegeMidnightMsOfDayKey(selectedDayKey));

    final day = collegeTime(collegeMidnightMsOfDayKey(selectedDayKey));
    const months = [
      'Январь',
      'Февраль',
      'Март',
      'Апрель',
      'Май',
      'Июнь',
      'Июль',
      'Август',
      'Сентябрь',
      'Октябрь',
      'Ноябрь',
      'Декабрь'
    ];
    final monthLabel = '${months[day.month - 1]} ${day.year}';
    final monday = collegeTime(collegeMidnightMsOfDayKey(selectedWeekKey));
    final sunday = monday.add(const Duration(days: 6));
    final weekLabel =
        '${dayMonthRu(monday.day, monday.month)} — ${dayMonthRu(sunday.day, sunday.month)} ${sunday.year}';

    final group =
        teacher == null ? ref.watch(selectedGroupProvider).value : null;
    void pickGroup() => Navigator.of(context).push(MaterialPageRoute<String>(
        builder: (_) => const GroupPickScreen(fromSettings: true)));
    final history = RoundAction(
        label: 'История изменений',
        icon: LucideIcons.history,
        onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ChangesScreen())));
    final controls = LinearSegmentedControl<bool>(
        selected: _weekMode,
        onChanged: (v) => setState(() => _weekMode = v),
        segments: const [
          LinearSegment<bool>(value: false, label: 'День', tooltip: 'День'),
          LinearSegment<bool>(value: true, label: 'Неделя', tooltip: 'Неделя'),
        ]);
    return Scaffold(
        body: SafeArea(
            bottom: teacher != null,
            child: Column(children: [
              ResponsiveBody(
                  child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: margin),
                      child: Column(children: [
                        if (teacher == null && !short)
                          PageHeading(
                              caption: 'Группа ${group ?? "не выбрана"}',
                              title: 'Расписание',
                              action: history,
                              onCaption: pickGroup)
                        else if (teacher != null) ...[
                          Row(children: [
                            RoundAction(
                                label: 'Назад',
                                onPressed: () =>
                                    Navigator.of(context).maybePop()),
                            const SizedBox(width: 10),
                            Expanded(
                                child: FittedBox(
                                    alignment: Alignment.centerLeft,
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                        short
                                            ? teacher.name
                                            : 'Расписание преподавателя',
                                        style: TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800,
                                            color: p.textPrimary)))),
                            if (short)
                              TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                  child: const Text('Сменить')),
                          ]),
                          if (!short)
                            Container(
                                margin:
                                    const EdgeInsets.only(top: 10, bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    color: p.accentSubtle,
                                    borderRadius: BorderRadius.circular(24)),
                                child: Row(children: [
                                  if (!layout.isCompact) ...[
                                    CircleAvatar(
                                        radius: 24,
                                        backgroundColor: p.accent,
                                        child: Text(
                                            teacherInitials(teacher.name),
                                            style: TextStyle(
                                                color: p.inverse,
                                                fontWeight: FontWeight.w700))),
                                    const SizedBox(width: 12)
                                  ],
                                  Expanded(
                                      child: Text(teacher.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: p.textPrimary))),
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).maybePop(),
                                      child: const Text('Сменить')),
                                ])),
                        ],
                        if (short && teacher == null)
                          Row(children: [
                            Expanded(child: controls),
                            const SizedBox(width: 8),
                            history
                          ])
                        else
                          controls,
                        Row(children: [
                          IconButton(
                              tooltip: _weekMode
                                  ? 'Предыдущая неделя'
                                  : 'Предыдущий день',
                              onPressed: () => _shift(_weekMode ? -7 : -1),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(LucideIcons.chevronLeft,
                                  size: 17)),
                          Expanded(
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                      _weekMode ? weekLabel : monthLabel,
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: p.textSecondary,
                                          fontWeight: FontWeight.w600)))),
                          IconButton(
                              tooltip: _weekMode
                                  ? 'Следующая неделя'
                                  : 'Следующий день',
                              onPressed: () => _shift(_weekMode ? 7 : 1),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(LucideIcons.chevronRight,
                                  size: 17)),
                          Tooltip(
                              message: 'К текущему дню',
                              child: TextButton(
                                  style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 5),
                                      visualDensity: VisualDensity.compact),
                                  onPressed: () =>
                                      _selectDay(dayKeyOf(nowInCollegeTzMs())),
                                  child: const Text('Сегодня',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700)))),
                        ]),
                        if (!_weekMode && !tiny)
                          Row(children: [
                            for (var i = 0; i < 7; i++) ...[
                              if (i != 0)
                                SizedBox(width: layout.isCompact ? 4 : 7),
                              Expanded(child: Builder(builder: (context) {
                                final date = monday.add(Duration(days: i));
                                final key =
                                    dayKeyOf(date.millisecondsSinceEpoch);
                                final selected = key == selectedDayKey;
                                return Semantics(
                                    selected: selected,
                                    button: true,
                                    label: fullDateRu(
                                        date.weekday, date.day, date.month),
                                    child: Material(
                                        color: selected ? p.accent : p.surface,
                                        borderRadius: BorderRadius.circular(
                                            layout.isCompact ? 15 : 20),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                            onTap: () => _selectDay(key),
                                            child: SizedBox(
                                                height: short
                                                    ? 50
                                                    : layout.isCompact
                                                        ? 60
                                                        : 72,
                                                child: ExcludeSemantics(
                                                    child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 2,
                                                                vertical: 4),
                                                        child: FittedBox(
                                                            fit: BoxFit
                                                                .scaleDown,
                                                            child: Column(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Text(
                                                                      const [
                                                                        'Пн',
                                                                        'Вт',
                                                                        'Ср',
                                                                        'Чт',
                                                                        'Пт',
                                                                        'Сб',
                                                                        'Вс'
                                                                      ][i],
                                                                      style: TextStyle(
                                                                          fontSize:
                                                                              12,
                                                                          fontWeight: FontWeight
                                                                              .w600,
                                                                          color: selected
                                                                              ? p.inverse
                                                                              : p.textSecondary)),
                                                                  Text(
                                                                      date.day
                                                                          .toString(),
                                                                      style: TextStyle(
                                                                          fontSize: layout.isCompact
                                                                              ? 17
                                                                              : 20,
                                                                          fontWeight: FontWeight
                                                                              .w800,
                                                                          color: selected
                                                                              ? p.inverse
                                                                              : p.textPrimary)),
                                                                  if (teacher !=
                                                                      null)
                                                                    Container(
                                                                        width:
                                                                            4,
                                                                        height:
                                                                            4,
                                                                        decoration: BoxDecoration(
                                                                            shape: BoxShape
                                                                                .circle,
                                                                            color: teacher.days.contains(key)
                                                                                ? (selected ? p.inverse : p.accent)
                                                                                : Colors.transparent))
                                                                ]))))))));
                              })),
                            ],
                          ]),
                      ]))),
              Expanded(
                  child: ResponsiveBody(
                      child: _weekMode
                          ? _WeekView(
                              weekKey: selectedWeekKey, teacher: teacher)
                          : _DayView(
                              dayKey: selectedDayKey, teacher: teacher))),
            ])));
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
        final date = collegeTime(lessons.first.startMs);
        final count = lessons.map((l) => l.startMs).toSet().length;
        final word = count == 1
            ? 'пара'
            : count < 5
                ? 'пары'
                : 'пар';
        final last = collegeTime(
            lessons.map((l) => l.endMs).reduce((a, b) => a > b ? a : b));
        final p = LinearPalette.of(context);
        final dayItems = buildDayLessonWidgetsWithBreaks(
          lessons: lessons,
          nowMs: nowMs,
          highlightNextStartMs:
              timer.currentLesson == null ? next?.startMs : null,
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
              Padding(
                  padding: EdgeInsets.fromLTRB(margin, 6, margin, 14),
                  child: Row(children: [
                    Expanded(
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                                fullDateRu(date.weekday, date.day, date.month),
                                style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800)))),
                    const SizedBox(width: 8),
                    Text('$count $word',
                        style: TextStyle(
                            fontSize: 13,
                            color: p.accent,
                            fontWeight: FontWeight.w700)),
                  ])),
              ...dayItems,
              Container(
                  margin: EdgeInsets.symmetric(horizontal: margin),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(children: [
                    Expanded(
                        child: Text('Конец занятий',
                            style: TextStyle(
                                color: p.textSecondary, fontSize: 14))),
                    Text(hhmm(last.hour, last.minute),
                        style: TextStyle(
                            color: p.accent,
                            fontSize: 16,
                            fontWeight: FontWeight.w800)),
                  ])),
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
