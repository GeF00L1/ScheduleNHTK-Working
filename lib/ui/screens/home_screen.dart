/// Главный экран: сводка дня, текущая/ближайшая пара с таймером и занятия сегодня.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../responsive.dart';
import '../widgets/break_indicator.dart';
import '../widgets/lesson_details.dart';
import 'group_pick_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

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

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ScreenLayout.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.only(
                left: layout.horizontalMargin,
                right: (layout.horizontalMargin - 12).clamp(0.0, 24.0),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      'Расписание НХТК',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (group != null) const _HeaderSyncButton(),
                ],
              ),
            ),
          ),
        ),
      ),
      body: group == null
          ? const _NoGroupBody()
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(syncStatusProvider.notifier).runSync(force: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
                children: [
                  ResponsiveBody(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!online)
                          _OfflineBanner(marginH: layout.horizontalMargin),
                        _HeaderCard(
                          group: group,
                          nowMs: nowMs,
                          marginH: layout.horizontalMargin,
                        ),
                        lessonsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.all(48),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (e, _) =>
                              _ErrorCard(marginH: layout.horizontalMargin),
                          data: (lessons) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _NextLessonHero(
                                  lessons: lessons,
                                  nowMs: nowMs,
                                  marginH: layout.horizontalMargin,
                                ),
                                _SectionHeader(
                                  title: 'Занятия сегодня · ${lessons.length}',
                                  marginH: layout.horizontalMargin,
                                ),
                                if (lessons.isEmpty)
                                  _EmptyTodayCard(
                                      marginH: layout.horizontalMargin)
                                else
                                  ...buildDayLessonWidgetsWithBreaks(
                                    lessons: lessons,
                                    nowMs: nowMs,
                                    highlightNextStartMs:
                                        _nextLesson(lessons, nowMs)?.startMs,
                                    onTapLesson: (l) =>
                                        showLessonDetails(context, l),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  static Lesson? _nextLesson(List<Lesson> lessons, int nowMs) {
    Lesson? next;
    for (final l in lessons) {
      if (l.startMs > nowMs && (next == null || l.startMs < next.startMs)) {
        next = l;
      }
    }
    return next;
  }
}

/// Кнопка синхронизации справа в шапке (header), выровненная по горизонтали с заголовком.
class _HeaderSyncButton extends ConsumerWidget {
  const _HeaderSyncButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);

    return IconButton(
      tooltip: 'Синхронизировать расписание',
      onPressed: status.running
          ? null
          : () async {
              await ref
                  .read(syncStatusProvider.notifier)
                  .runSync(force: true);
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
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            )
          : const Icon(Icons.sync_rounded),
    );
  }
}

// ---------------------------------------------------------------------------
// Карточка группы (компактная, без блока учебных недель под номером группы)
// ---------------------------------------------------------------------------

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.group,
    required this.nowMs,
    required this.marginH,
  });

  final String group;
  final int nowMs;
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = collegeTime(nowMs);
    final dateLabel = fullDateRu(t.weekday, t.day, t.month);

    return Card(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              child: Icon(Icons.groups_rounded, color: scheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Группа $group',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Сменить группу',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GroupPickScreen(fromSettings: true),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ближайшая/текущая пара и таймер перемены
// ---------------------------------------------------------------------------

class _NextLessonHero extends StatelessWidget {
  const _NextLessonHero({
    required this.lessons,
    required this.nowMs,
    required this.marginH,
  });

  final List<Lesson> lessons;
  final int nowMs;
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final status = resolveDayTimerStatus(lessons, nowMs);
    final hero = status.currentLesson ?? status.nextLesson;
    if (hero == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isCurrent = status.phase == DayTimerPhase.inLesson;
    final isBreak = status.phase == DayTimerPhase.onBreak;

    final start = collegeTime(hero.startMs);
    final end = collegeTime(hero.endMs);
    final timeText =
        '${hhmm(start.hour, start.minute)}–${hhmm(end.hour, end.minute)}';

    final List<Color> gradientColors;
    final IconData badgeIcon;
    final String badgeText;
    final String timerLine;
    String? secondaryTimerLine;

    if (isCurrent) {
      gradientColors = [
        scheme.primary,
        scheme.primary.withOpacity(0.75),
      ];
      badgeIcon = Icons.play_circle_rounded;
      final pairPrefix = hero.pairNo != null ? '${hero.pairNo} пара · ' : '';
      badgeText = '${pairPrefix}Идёт сейчас';
      final leftHm = hoursMinutesLeft(nowMs, hero.endMs, liveSeconds: true);
      final digital = countdownText(nowMs, hero.endMs);
      timerLine = 'Пара закончится через $leftHm ($digital)';

      final nextBreakMs = status.nextBreakAfterCurrentMs;
      if (nextBreakMs != null && status.nextLesson != null) {
        final nextRooms = status.nextLesson!.roomsText;
        final roomHint = nextRooms.isNotEmpty ? ' · далее ауд. $nextRooms' : '';
        secondaryTimerLine =
            'Затем перемена ${formatDurationHm(nextBreakMs)}$roomHint';
      }
    } else if (isBreak) {
      gradientColors = [
        const Color(0xFFB45309),
        const Color(0xFFD97706),
      ];
      badgeIcon = Icons.free_breakfast_rounded;
      final breakStart = collegeTime(status.previousLesson!.endMs);
      final breakEnd = collegeTime(hero.startMs);
      final totalBreak = formatDurationHm(status.breakTotalMs ?? 0);
      badgeText =
          'Сейчас перемена · ${hhmm(breakStart.hour, breakStart.minute)}–${hhmm(breakEnd.hour, breakEnd.minute)} ($totalBreak)';
      final leftHm = hoursMinutesLeft(nowMs, hero.startMs, liveSeconds: true);
      final digital = countdownText(nowMs, hero.startMs);
      timerLine = 'Перемена закончится через $leftHm ($digital)';
    } else {
      gradientColors = [
        scheme.primary,
        scheme.primary.withOpacity(0.75),
      ];
      badgeIcon = Icons.upcoming_rounded;
      final pairPrefix = hero.pairNo != null ? '${hero.pairNo} пара · ' : '';
      badgeText = '${pairPrefix}Следующая пара';
      final leftHm = hoursMinutesLeft(nowMs, hero.startMs, liveSeconds: true);
      final digital = countdownText(nowMs, hero.startMs);
      timerLine = 'Начнётся через $leftHm ($digital)';
    }

    const fgColor = Colors.white;
    final fgColorEffective = isBreak ? fgColor : scheme.onPrimary;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                badgeIcon,
                color: fgColorEffective,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  badgeText,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fgColorEffective,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isBreak)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                'Следующая пара:',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: fgColorEffective.withOpacity(0.85),
                ),
              ),
            ),
          Text(
            hero.subject,
            style: theme.textTheme.titleMedium?.copyWith(
              color: fgColorEffective,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _HeroChip(
                icon: Icons.schedule_rounded,
                text: timeText,
                color: fgColorEffective,
              ),
              if (hero.roomsText.isNotEmpty)
                _HeroChip(
                  icon: Icons.meeting_room_rounded,
                  text: hero.roomsText,
                  color: fgColorEffective,
                ),
            ],
          ),
          if (hero.teachersText.isNotEmpty) ...[
            const SizedBox(height: 6),
            _HeroChip(
              icon: Icons.person_rounded,
              text: hero.teachersText,
              color: fgColorEffective,
            ),
          ],
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 17,
                      color: fgColorEffective,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        timerLine,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: fgColorEffective,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (secondaryTimerLine != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    secondaryTimerLine,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: fgColorEffective.withOpacity(0.9),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.icon,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color.withOpacity(0.9)),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Прочие блоки
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.marginH});
  final String title;
  final double marginH;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(marginH + 4, 14, marginH + 4, 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _EmptyTodayCard extends StatelessWidget {
  const _EmptyTodayCard({required this.marginH});
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.event_available_rounded,
                size: 44, color: scheme.primary),
            const SizedBox(height: 10),
            Text(
              'Сегодня занятий нет',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Можно отдыхать — либо посмотрите расписание других дней в разделе «Расписание».',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.marginH});
  final double marginH;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Не удалось загрузить сохранённое расписание.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.marginH});
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: EdgeInsets.fromLTRB(marginH, 4, marginH, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded,
              size: 18, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Нет подключения к интернету. Показано сохранённое расписание.',
              style: TextStyle(color: scheme.onErrorContainer),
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
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Выберите учебную группу в настройках.'),
      ),
    );
  }
}
