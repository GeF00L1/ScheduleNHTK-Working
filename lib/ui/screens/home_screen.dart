/// Главный экран в визуальном языке Linear: компактная шапка, статус текущей пары/перемены и список занятий дня.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets/lesson_card.dart';
import '../widgets/winter_decoration.dart';
import '../widgets/page_heading.dart';
import '../widgets/design_icon.dart';
import '../widgets/lesson_details.dart';
import '../widgets/linear_ui.dart';
import 'group_pick_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({this.onSchedule, super.key});
  final VoidCallback? onSchedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(selectedGroupProvider).value;
    final nowMs = ref.watch(nowTickerProvider).value ?? nowInCollegeTzMs();
    final todayKey = dayKeyOf(nowMs);
    final online = ref.watch(connectivityProvider).value ?? true;
    final layout = ScreenLayout.of(context);

    final lessonsAsync = group == null
        ? const AsyncValue<List<Lesson>>.data([])
        : ref.watch(dayLessonsProvider((group, todayKey)));

    if (group == null) return const Scaffold(body: _NoGroupBody());
    final p = LinearPalette.of(context);
    final now = collegeTime(nowMs);
    final greeting = now.hour < 5 || now.hour >= 23
        ? 'Доброй ночи!'
        : now.hour < 12
            ? 'Доброе утро!'
            : now.hour < 18
                ? 'Добрый день!'
                : 'Добрый вечер!';
    final pad = layout.horizontalMargin;
    final today = lessonsAsync.valueOrNull ?? const <Lesson>[];
    final timer = resolveDayTimerStatus(today, nowMs);
    final focal = timer.currentLesson ?? timer.nextLesson;
    final remaining =
        today.where((l) => l != focal && l.endMs > nowMs).toList();
    final later = remaining.isNotEmpty
        ? const <Lesson>[]
        : ref
                .watch(weekLessonsProvider((group, dayKeyPlus(todayKey, 1))))
                .valueOrNull ??
            const <Lesson>[];
    final hero = focal ?? later.firstOrNull;
    final more = remaining.isNotEmpty
        ? remaining
        : later.where((l) => l != hero).take(3).toList();
    final failedSync = ref.watch(syncStatusProvider).lastError;
    return Scaffold(
      body: SafeArea(
          bottom: false,
          child: ResponsiveBody(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(syncStatusProvider.notifier).runSync(force: true),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (showsWinterDecoration(now.month, now.day))
                    Padding(
                        padding: EdgeInsets.symmetric(horizontal: pad),
                        child: const WinterDecoration()),
                  Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: PageHeading(
                          caption: fullDateRu(now.weekday, now.day, now.month),
                          title: greeting,
                          action: const _HeaderSyncButton())),
                  Padding(
                      padding: EdgeInsets.fromLTRB(pad, 0, pad, 12),
                      child: Material(
                          color: p.surface,
                          clipBehavior: Clip.antiAlias,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<String>(
                                      builder: (_) => const GroupPickScreen(
                                          fromSettings: true))),
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  child: Row(children: [
                                    Expanded(
                                        child: Text('Моя группа',
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: p.textSecondary))),
                                    Expanded(
                                        child: Text(group,
                                            style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: p.accent),
                                            textAlign: TextAlign.end)),
                                    const SizedBox(width: 7),
                                    DesignIcon('arrow',
                                        size: 18, color: p.accent),
                                  ]))))),
                  if (!online)
                    _OfflineBanner(marginH: pad)
                  else if (failedSync != null)
                    Padding(
                        padding: EdgeInsets.fromLTRB(pad, 0, pad, 10),
                        child: Text(failedSync,
                            style: TextStyle(color: p.statusWarning))),
                  if (hero != null)
                    Padding(
                        padding: EdgeInsets.symmetric(horizontal: pad),
                        child: _NextLessonHero(
                            hero: hero, timer: timer, nowMs: nowMs))
                  else if (lessonsAsync.isLoading)
                    const Center(child: CircularProgressIndicator())
                  else
                    LinearSurface(
                        margin: EdgeInsets.symmetric(horizontal: pad),
                        padding: const EdgeInsets.all(22),
                        child: Text(
                            lessonsAsync.hasError
                                ? 'Не удалось открыть расписание'
                                : today.isEmpty
                                    ? 'На сегодня нет сохранённых пар'
                                    : 'Занятия на сегодня закончились',
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary))),
                  Padding(
                      padding: EdgeInsets.fromLTRB(pad, 10, pad, 6),
                      child: Row(children: [
                        Expanded(
                            child: Text(
                                remaining.isNotEmpty
                                    ? 'Дальше сегодня'
                                    : more.isEmpty
                                        ? 'Расписание'
                                        : 'Ближайшие пары',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: layout.isCompact ? 16 : 19,
                                    color: p.textPrimary))),
                        if (onSchedule != null)
                          TextButton(
                              onPressed: onSchedule,
                              style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero),
                              child: const Text('Всё расписание',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700))),
                      ])),
                  for (var i = 0; i < more.length; i++) ...[
                    if (more[i].dayKey != todayKey &&
                        (i == 0 || more[i].dayKey != more[i - 1].dayKey))
                      Padding(
                          padding: EdgeInsets.fromLTRB(pad, 6, pad, 6),
                          child: Text(_day(more[i]),
                              style: TextStyle(color: p.textSecondary))),
                    LessonCard(
                        lesson: more[i],
                        nowMs: nowMs,
                        onTap: () => showLessonDetails(context, more[i])),
                  ],
                ],
              ),
            ),
          )),
    );
  }
}

String _day(Lesson l) {
  final d = collegeTime(l.startMs);
  return dayMonthRu(d.day, d.month);
}

class _HeaderSyncButton extends ConsumerWidget {
  const _HeaderSyncButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);

    return IconButton(
      tooltip: 'Синхронизировать расписание',
      style: IconButton.styleFrom(
          backgroundColor: LinearPalette.of(context).surface,
          foregroundColor: LinearPalette.of(context).accent),
      onPressed: status.running
          ? null
          : () async {
              await ref.read(syncStatusProvider.notifier).runSync(force: true);
              if (!context.mounted) return;
              final err = ref.read(syncStatusProvider).lastError;
              if (err != null && err.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err)),
                );
              }
            },
      icon: status.running
          ? const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(strokeWidth: 1.8),
            )
          : const Icon(LucideIcons.refreshCw, size: 19),
    );
  }
}

class _NextLessonHero extends StatelessWidget {
  const _NextLessonHero(
      {required this.hero, required this.timer, required this.nowMs});
  final Lesson hero;
  final DayTimerStatus timer;
  final int nowMs;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final live = timer.phase == DayTimerPhase.inLesson;
    final gap = timer.phase == DayTimerPhase.onBreak;
    final status = live
        ? 'Сейчас'
        : gap
            ? 'Перемена'
            : hero.dayKey == dayKeyOf(nowMs)
                ? 'Следующая'
                : _day(hero);
    final start = collegeTime(hero.startMs);
    final end = collegeTime(hero.endMs);
    final durationStart = live
        ? hero.startMs
        : gap
            ? timer.previousLesson?.endMs
            : null;
    final target = live ? hero.endMs : hero.startMs;
    final remaining = hoursMinutesLeft(nowMs, target, liveSeconds: true);
    final secondary = TextStyle(color: p.textSecondary, fontSize: 14);
    return Material(
      color: p.accentSubtle,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
          onTap: () => showLessonDetails(context, hero),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                            child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                    color: p.accent,
                                    borderRadius: BorderRadius.circular(18)),
                                child: Text(status,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: p.inverse,
                                        fontWeight: FontWeight.w700)))),
                        const SizedBox(width: 8),
                        Flexible(
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                    '${hhmm(start.hour, start.minute)} – ${hhmm(end.hour, end.minute)}',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: p.textPrimary,
                                        fontSize: 15)))),
                      ]),
                  const SizedBox(height: 16),
                  Text(hero.subject,
                      style: TextStyle(
                          fontSize:
                              ScreenLayout.of(context).isCompact ? 22 : 28,
                          fontWeight: FontWeight.w800,
                          height: 1.23,
                          color: p.textPrimary)),
                  if (hero.teachersText.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(hero.teachersText, style: secondary)
                  ],
                  if (hero.markers.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(hero.markers.join(' · '), style: secondary)
                  ],
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                        child: Text(
                            hero.roomsText.isEmpty
                                ? ''
                                : 'Ауд. ${hero.roomsText}',
                            style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: p.textPrimary))),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(
                            live ? 'Ещё $remaining' : 'Через $remaining',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: p.accent))),
                  ]),
                  if (durationStart != null && target > durationStart) ...[
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                        value:
                            ((nowMs - durationStart) / (target - durationStart))
                                .clamp(0.0, 1.0),
                        color: p.accent,
                        backgroundColor: p.borderStrong,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(8)),
                  ],
                ]),
          )),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.marginH});
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return LinearSurface(
      margin: EdgeInsets.fromLTRB(marginH, 0, marginH, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      borderColor: p.statusWarning.withValues(alpha: 0.4),
      child: Row(
        children: [
          Icon(LucideIcons.wifiOff, size: 14, color: p.statusWarning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Офлайн-режим · показано сохранённое расписание',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.textPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoGroupBody extends StatelessWidget {
  const _NoGroupBody();

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Выберите учебную группу в настройках.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: p.textSecondary,
              ),
        ),
      ),
    );
  }
}
