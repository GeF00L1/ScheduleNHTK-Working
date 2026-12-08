/// Раздел расписания: дни, недели, подробности, архивные недели.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/countdown.dart';
import '../../core/errors.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../responsive.dart';
import '../widgets/lesson_card.dart';
import '../widgets/lesson_details.dart';

/// Ключ выбранного дня (yyyy-MM-dd).
final selectedDayKeyProvider =
    StateProvider<String>((ref) => dayKeyOf(nowInCollegeTzMs()));

/// Ключ понедельника выбранной недели.
final selectedWeekKeyProvider =
    StateProvider<String>((ref) => weekStartKeyOf(nowInCollegeTzMs()));

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  bool _weekMode = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final layout = ScreenLayout.of(context);
    final width = layout.width;

    final selectedDayKey = ref.watch(selectedDayKeyProvider);
    final selectedWeekKey = ref.watch(selectedWeekKeyProvider);

    final day = collegeTime(collegeMidnightMsOfDayKey(selectedDayKey));
    final dayLabel =
        '${fullDateRu(day.weekday, day.day, day.month)} ${day.year} года';

    final monday = collegeTime(collegeMidnightMsOfDayKey(selectedWeekKey));
    final sunday = monday.add(const Duration(days: 6));
    final weekLabel =
        '${dayMonthRu(monday.day, monday.month)} — ${dayMonthRu(sunday.day, sunday.month)} ${sunday.year}';

    final isToday = selectedDayKey == dayKeyOf(nowInCollegeTzMs());
    final isThisWeek = selectedWeekKey == weekStartKeyOf(nowInCollegeTzMs());

    final iconOnlySegments = width < 340;
    final compactSegments = width < 410;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Расписание'),
        actions: [
          if (!(_weekMode ? isThisWeek : isToday))
            IconButton(
              tooltip: 'К текущему дню',
              icon: const Icon(Icons.today_rounded),
              onPressed: () {
                ref.read(selectedDayKeyProvider.notifier).state =
                    dayKeyOf(nowInCollegeTzMs());
                ref.read(selectedWeekKeyProvider.notifier).state =
                    weekStartKeyOf(nowInCollegeTzMs());
              },
            ),
          SegmentedButton<bool>(
            showSelectedIcon: !compactSegments,
            segments: [
              ButtonSegment<bool>(
                value: false,
                tooltip: 'День',
                icon: iconOnlySegments || !compactSegments
                    ? const Icon(Icons.view_day_rounded)
                    : null,
                label: iconOnlySegments ? null : const Text('День'),
              ),
              ButtonSegment<bool>(
                value: true,
                tooltip: 'Неделя',
                icon: iconOnlySegments || !compactSegments
                    ? const Icon(Icons.view_week_rounded)
                    : null,
                label: iconOnlySegments ? null : const Text('Неделя'),
              ),
            ],
            selected: {_weekMode},
            onSelectionChanged: (s) => setState(() => _weekMode = s.first),
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ResponsiveBody(
        child: Column(
          children: [
            // Навигация по дням/неделям
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: _weekMode ? 'Предыдущая неделя' : 'Предыдущий день',
                    onPressed: () => _shift(_weekMode ? -7 : -1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      _weekMode ? weekLabel : dayLabel,
                      textAlign: TextAlign.center,
                      style: (layout.isCompact
                              ? theme.textTheme.titleSmall
                              : theme.textTheme.titleMedium)
                          ?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 2,
                    ),
                  ),
                  IconButton(
                    tooltip: _weekMode ? 'Следующая неделя' : 'Следующий день',
                    onPressed: () => _shift(_weekMode ? 7 : 1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _weekMode
                  ? _WeekView(weekKey: selectedWeekKey)
                  : _DayView(dayKey: selectedDayKey),
            ),
          ],
        ),
      ),
    );
  }

  void _shift(int days) {
    if (_weekMode) {
      final current = ref.read(selectedWeekKeyProvider);
      ref.read(selectedWeekKeyProvider.notifier).state =
          dayKeyPlus(current, days);
      ref.read(selectedDayKeyProvider.notifier).state =
          dayKeyPlus(current, days);
    } else {
      final current = ref.read(selectedDayKeyProvider);
      final newKey = dayKeyPlus(current, days);
      ref.read(selectedDayKeyProvider.notifier).state = newKey;
      ref.read(selectedWeekKeyProvider.notifier).state =
          weekStartKeyOf(collegeMidnightMsOfDayKey(newKey));
    }
  }
}

// ---------------------------------------------------------------------------
// Вид дня
// ---------------------------------------------------------------------------

class _DayView extends ConsumerStatefulWidget {
  const _DayView({required this.dayKey});

  final String dayKey;

  @override
  ConsumerState<_DayView> createState() => _DayViewState();
}

class _DayViewState extends ConsumerState<_DayView> {
  bool _archiveLoading = false;
  String? _archiveError;

  @override
  Widget build(BuildContext context) {
    final group = ref.watch(selectedGroupProvider).value;
    if (group == null) {
      return const Center(child: Text('Группа не выбрана.'));
    }

    final nowMs = ref.watch(nowTickerProvider).value ?? nowInCollegeTzMs();
    final lessonsAsync = ref.watch(dayLessonsProvider((group, widget.dayKey)));

    return lessonsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => const Center(
          child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Ошибка загрузки расписания.'),
      )),
      data: (lessons) {
        if (lessons.isEmpty) {
          return _EmptyDayView(
            dayKey: widget.dayKey,
            nowMs: nowMs,
            archiveLoading: _archiveLoading,
            archiveError: _archiveError,
            onLoadArchive: () => _loadArchive(group),
          );
        }
        final next = _nextLesson(lessons, nowMs);
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(syncStatusProvider.notifier).runSync(force: true),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
            itemCount: lessons.length,
            itemBuilder: (context, i) {
              final l = lessons[i];
              return LessonCard(
                lesson: l,
                nowMs: nowMs,
                isNext: next?.startMs == l.startMs &&
                    lessonState(nowMs, l) == LessonState.upcoming,
                onTap: () => showLessonDetails(context, l),
              );
            },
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
      final weekStart = weekStartKeyOf(collegeMidnightMsOfDayKey(widget.dayKey));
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
    required this.archiveLoading,
    required this.archiveError,
    required this.onLoadArchive,
  });

  final String dayKey;
  final int nowMs;
  final bool archiveLoading;
  final String? archiveError;
  final VoidCallback onLoadArchive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = collegeTime(collegeMidnightMsOfDayKey(dayKey));
    final isPast = dayKey != dayKeyOf(nowMs) && t.isBefore(collegeTime(nowMs));

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPast ? Icons.history_rounded : Icons.event_available_rounded,
              size: 48,
              color: scheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              isPast ? 'Занятий в этот день не найдено' : 'Занятий нет',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              isPast
                  ? 'Расписание за прошлые недели можно загрузить из архива сайта колледжа.'
                  : 'В этот день занятий не запланировано. Отдыхайте!',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (archiveLoading) ...[
              const SizedBox(height: 20),
              const CircularProgressIndicator(),
            ] else if (isPast) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onLoadArchive,
                icon: const Icon(Icons.cloud_download_outlined),
                label: const Text('Загрузить архивную неделю'),
              ),
            ],
            if (archiveError != null) ...[
              const SizedBox(height: 12),
              Text(
                archiveError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Вид недели
// ---------------------------------------------------------------------------

class _WeekView extends ConsumerStatefulWidget {
  const _WeekView({required this.weekKey});

  final String weekKey;

  @override
  ConsumerState<_WeekView> createState() => _WeekViewState();
}

class _WeekViewState extends ConsumerState<_WeekView> {
  bool _archiveLoading = false;
  String? _archiveError;

  @override
  Widget build(BuildContext context) {
    final group = ref.watch(selectedGroupProvider).value;
    if (group == null) {
      return const Center(child: Text('Группа не выбрана.'));
    }

    final layout = ScreenLayout.of(context);
    final marginH = layout.horizontalMargin;
    final nowMs = ref.watch(nowTickerProvider).value ?? nowInCollegeTzMs();
    final todayKey = dayKeyOf(nowMs);
    final lessonsAsync =
        ref.watch(weekLessonsProvider((group, widget.weekKey)));

    return lessonsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          const Center(child: Text('Ошибка загрузки расписания.')),
      data: (lessons) {
        final byDay = <String, List<Lesson>>{};
        for (var i = 0; i < 7; i++) {
          byDay[dayKeyPlus(widget.weekKey, i)] = [];
        }
        for (final l in lessons) {
          byDay[l.dayKey]?.add(l);
        }

        if (lessons.isEmpty) {
          return _EmptyDayView(
            dayKey: widget.weekKey,
            nowMs: nowMs,
            archiveLoading: _archiveLoading,
            archiveError: _archiveError,
            onLoadArchive: () => _loadArchive(group),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(syncStatusProvider.notifier).runSync(force: true),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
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
                    padding:
                        EdgeInsets.fromLTRB(marginH + 4, 12, marginH + 4, 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          fullDateRu(t.weekday, t.day, t.month),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isToday
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                        ),
                        if (dayLessons.isEmpty)
                          Text(
                            '— занятий нет',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                  if (dayLessons.isNotEmpty)
                    ...dayLessons.map((l) => LessonCard(
                          lesson: l,
                          nowMs: nowMs,
                          onTap: () => showLessonDetails(context, l),
                        )),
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
