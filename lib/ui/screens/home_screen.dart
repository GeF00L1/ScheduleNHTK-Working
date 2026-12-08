/// Главный экран: сводка дня, ближайшая пара, занятия сегодня, синхронизация.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/countdown.dart';
import '../../core/ru_dates.dart';
import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../responsive.dart';
import '../widgets/app_update_card.dart';
import '../widgets/lesson_card.dart';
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
        title: const Text('Расписание НХТК'),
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
                                  ...lessons.map((l) {
                                    final next = _nextLesson(lessons, nowMs);
                                    return LessonCard(
                                      lesson: l,
                                      nowMs: nowMs,
                                      isNext: next?.startMs == l.startMs &&
                                          lessonState(nowMs, l) ==
                                              LessonState.upcoming,
                                      onTap: () =>
                                          showLessonDetails(context, l),
                                    );
                                  }),
                              ],
                            );
                          },
                        ),
                        _SyncCard(marginH: layout.horizontalMargin),
                        AppUpdateCard(marginH: layout.horizontalMargin),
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

// ---------------------------------------------------------------------------
// Заголовок: группа, дата, неделя
// ---------------------------------------------------------------------------

class _HeaderCard extends ConsumerWidget {
  const _HeaderCard({
    required this.group,
    required this.nowMs,
    required this.marginH,
  });

  final String group;
  final int nowMs;
  final double marginH;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = collegeTime(nowMs);
    final dateLabel =
        '${fullDateRu(t.weekday, t.day, t.month)} ${t.year} года';

    final period = ref.watch(periodInfoProvider).value;
    String? weekLabel;
    if (period?.start != null) {
      final start = period!.start!;
      final days = DateTime(t.year, t.month, t.day)
          .difference(DateTime(start.year, start.month, start.day))
          .inDays;
      final week = (days ~/ 7) + 1;
      if (week >= 1) weekLabel = '$week-я неделя';
    }

    return Card(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(Icons.groups_rounded, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Группа $group',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'НХТК им. Д. И. Менделеева',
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
                        builder: (_) =>
                            const GroupPickScreen(fromSettings: true),
                      ),
                    );
                  },
                ),
              ],
            ),
            const Divider(height: 20),
            Text(
              dateLabel,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (weekLabel != null)
              Text(
                weekLabel,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            if (period != null)
              Text(
                period.title,
                style:
                    theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ближайшая/текущая пара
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
    Lesson? current;
    Lesson? next;
    for (final l in lessons) {
      if (lessonState(nowMs, l) == LessonState.current && current == null) {
        current = l;
      }
      if (l.startMs > nowMs && (next == null || l.startMs < next.startMs)) {
        next = l;
      }
    }

    final hero = current ?? next;
    if (hero == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isCurrent = current != null;

    final start = collegeTime(hero.startMs);
    final end = collegeTime(hero.endMs);
    final timeText =
        '${hhmm(start.hour, start.minute)}–${hhmm(end.hour, end.minute)}';

    return Container(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            scheme.primary.withOpacity(0.75),
          ],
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
                isCurrent ? Icons.play_circle_rounded : Icons.upcoming_rounded,
                color: scheme.onPrimary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isCurrent ? 'Идёт сейчас' : 'Следующая пара',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hero.subject,
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.onPrimary,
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
              ),
              if (hero.roomsText.isNotEmpty)
                _HeroChip(
                  icon: Icons.meeting_room_rounded,
                  text: hero.roomsText,
                ),
            ],
          ),
          if (hero.teachersText.isNotEmpty) ...[
            const SizedBox(height: 6),
            _HeroChip(icon: Icons.person_rounded, text: hero.teachersText),
          ],
          const SizedBox(height: 10),
          Text(
            isCurrent
                ? 'До конца: ${countdownText(nowMs, hero.endMs)}'
                : 'Начнётся ${timeUntilText(nowMs, hero.startMs)}',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: scheme.onPrimary.withOpacity(0.9)),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style:
                theme.textTheme.labelMedium?.copyWith(color: scheme.onPrimary),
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

// ---------------------------------------------------------------------------
// Карточка синхронизации
// ---------------------------------------------------------------------------

class _SyncCard extends ConsumerWidget {
  const _SyncCard({required this.marginH});
  final double marginH;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = ref.watch(syncStatusProvider);
    final lastInfo = ref.watch(lastSyncInfoProvider).value;

    String subtitle;
    if (status.running) {
      subtitle = 'Обновляем...';
    } else if (lastInfo != null && lastInfo.ms != null) {
      if (lastInfo.ok) {
        subtitle = 'Обновлено: ${formatDateTimeCollege(lastInfo.ms!)}';
      } else {
        subtitle = 'Последняя удачная: ${formatDateTimeCollege(lastInfo.ms!)}';
      }
    } else {
      subtitle = 'Ещё не синхронизировано';
    }

    return Card(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: ListTile(
          leading: status.running
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2))
              : Icon(
                  lastInfo?.ok ?? false
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_off_outlined,
                  color: lastInfo?.ok ?? false ? AppThemeColors.green : null,
                ),
          title: Text(
            'Синхронизация расписания',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle),
              if (!status.running && status.lastError != null)
                Text(
                  status.lastError!,
                  style: TextStyle(color: scheme.error),
                ),
            ],
          ),
          trailing: IconButton(
            tooltip: 'Обновить расписание',
            onPressed: status.running
                ? null
                : () => ref
                    .read(syncStatusProvider.notifier)
                    .runSync(force: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ),
      ),
    );
  }
}
