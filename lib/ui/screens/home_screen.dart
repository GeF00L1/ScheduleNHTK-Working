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
import '../widgets/break_indicator.dart';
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
                right: (layout.horizontalMargin - 8).clamp(4.0, 24.0),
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
                padding: const EdgeInsets.fromLTRB(0, 10, 0, 24),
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
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 1.8),
                              ),
                            ),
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
                                  title: 'Занятия сегодня',
                                  count: lessons.length,
                                  marginH: layout.horizontalMargin,
                                ),
                                if (lessons.isEmpty)
                                  _EmptyTodayCard(
                                    marginH: layout.horizontalMargin,
                                  )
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
              width: 15,
              height: 15,
              child: CircularProgressIndicator(strokeWidth: 1.8),
            )
          : const Icon(LucideIcons.refreshCw, size: 15.5),
    );
  }
}

// ---------------------------------------------------------------------------
// Компактная строка группы (без блока учебных недель под номером группы)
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
    final p = LinearPalette.of(context);
    final t = collegeTime(nowMs);
    final dateLabel = fullDateRu(t.weekday, t.day, t.month);

    return LinearSurface(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
      padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.elevatedSurface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: p.borderSubtle, width: 1),
            ),
            child: Icon(LucideIcons.users, size: 14, color: p.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Группа $group',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  dateLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Сменить группу',
            icon: const Icon(LucideIcons.arrowLeftRight, size: 15),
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
    );
  }
}

// ---------------------------------------------------------------------------
// Панель текущей/следующей пары или активной перемены (без градиентов и теней)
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
    final p = LinearPalette.of(context);
    final isCurrent = status.phase == DayTimerPhase.inLesson;
    final isBreak = status.phase == DayTimerPhase.onBreak;

    final start = collegeTime(hero.startMs);
    final end = collegeTime(hero.endMs);
    final timeText =
        '${hhmm(start.hour, start.minute)}–${hhmm(end.hour, end.minute)}';

    final Color statusColor;
    final String statusLabel;
    final String timerTitle;
    final String digitalClock;
    String? secondaryHint;

    if (isCurrent) {
      statusColor = p.statusLive;
      statusLabel = 'Идёт сейчас';
      final leftHm = hoursMinutesLeft(nowMs, hero.endMs, liveSeconds: true);
      digitalClock = countdownText(nowMs, hero.endMs);
      timerTitle = 'Конец пары через $leftHm';

      final nextBreakMs = status.nextBreakAfterCurrentMs;
      if (nextBreakMs != null && status.nextLesson != null) {
        final nextRooms = status.nextLesson!.roomsText;
        final roomHint = nextRooms.isNotEmpty ? ' · далее ауд. $nextRooms' : '';
        secondaryHint =
            'Затем перемена ${formatDurationHm(nextBreakMs)}$roomHint';
      }
    } else if (isBreak) {
      statusColor = p.statusWarning;
      final breakStart = collegeTime(status.previousLesson!.endMs);
      final breakEnd = collegeTime(hero.startMs);
      final totalBreak = formatDurationHm(status.breakTotalMs ?? 0);
      statusLabel =
          'Сейчас перемена · ${hhmm(breakStart.hour, breakStart.minute)}–${hhmm(breakEnd.hour, breakEnd.minute)} ($totalBreak)';
      final leftHm = hoursMinutesLeft(nowMs, hero.startMs, liveSeconds: true);
      digitalClock = countdownText(nowMs, hero.startMs);
      timerTitle = 'Перемена закончится через $leftHm';
    } else {
      statusColor = p.accent;
      statusLabel = 'Следующая пара';
      final leftHm = hoursMinutesLeft(nowMs, hero.startMs, liveSeconds: true);
      digitalClock = countdownText(nowMs, hero.startMs);
      timerTitle = 'Начнётся через $leftHm';
    }

    return LinearSurface(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
      padding: const EdgeInsets.all(14),
      borderColor: statusColor.withValues(alpha: 0.4),
      leftStripeColor: statusColor,
      onTap: () => showLessonDetails(context, hero),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              LinearBadge(
                label: statusLabel,
                dotColor: statusColor,
                foregroundColor: p.textPrimary,
                backgroundColor: p.elevatedSurface,
                borderColor: p.borderStrong,
                tabularFigures: true,
              ),
              if (hero.pairNo != null)
                LinearBadge(
                  label: '${hero.pairNo} пара',
                  tabularFigures: true,
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (isBreak)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                'Далее по расписанию:',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.textSecondary,
                ),
              ),
            ),
          Text(
            hero.subject,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
              height: 1.32,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _HeroMeta(
                icon: LucideIcons.clock,
                text: timeText,
                tabular: true,
              ),
              if (hero.roomsText.isNotEmpty)
                _HeroMeta(
                  icon: LucideIcons.doorOpen,
                  text: hero.roomsText,
                ),
              if (hero.teachersText.isNotEmpty)
                _HeroMeta(
                  icon: LucideIcons.user,
                  text: hero.teachersText,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: p.elevatedSurface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: p.borderSubtle, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.timer, size: 14, color: statusColor),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        timerTitle,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: p.borderSubtle, width: 1),
                      ),
                      child: Text(
                        digitalClock,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                if (secondaryHint != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    secondaryHint,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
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

class _HeroMeta extends StatelessWidget {
  const _HeroMeta({
    required this.icon,
    required this.text,
    this.tabular = false,
  });

  final IconData icon;
  final String text;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: p.textTertiary),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: p.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontFeatures:
                      tabular ? const [FontFeature.tabularFigures()] : null,
                ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Заголовки секций и пустые/ошибочные состояния
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.marginH,
  });

  final String title;
  final int count;
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(marginH + 2, 12, marginH + 2, 6),
      child: Row(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: p.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(width: 6),
          LinearBadge(
            label: '$count',
            tabularFigures: true,
          ),
        ],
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
    final p = LinearPalette.of(context);
    return LinearSurface(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        children: [
          Icon(LucideIcons.calendarCheck, size: 22, color: p.textSecondary),
          const SizedBox(height: 10),
          Text(
            'Сегодня занятий нет',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Другие учебные дни доступны во вкладке «Расписание».',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.marginH});
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return LinearSurface(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
      borderColor: p.statusDanger.withValues(alpha: 0.45),
      child: Row(
        children: [
          Icon(LucideIcons.circleAlert, size: 16, color: p.statusDanger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Не удалось загрузить сохранённое расписание.',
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
