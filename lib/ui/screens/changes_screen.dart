/// История изменений расписания в виде компактного журнала событий Linear.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets/linear_ui.dart';

class ChangesScreen extends ConsumerWidget {
  const ChangesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changes = ref.watch(recentChangesProvider);
    final p = LinearPalette.of(context);
    final marginH = ScreenLayout.of(context).horizontalMargin;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Назад',
          icon: const Icon(LucideIcons.chevronLeft, size: 17),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('История изменений'),
      ),
      body: ResponsiveBody(
        child: changes.when(
          loading: () => const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 1.8),
            ),
          ),
          error: (e, _) => const Center(child: Text('Ошибка загрузки.')),
          data: (list) {
            if (list.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: LinearSurface(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.radar,
                            size: 22,
                            color: p.textSecondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Изменений пока не было',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Здесь фиксируются смены аудитории, времени, '
                            'преподавателя, отмены и новые пары.',
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: p.textSecondary,
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: EdgeInsets.fromLTRB(marginH, 10, marginH, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, i) {
                final c = list[i];
                final t = collegeTime(c.lessonStartMs);
                final color = _colorOf(p, c.kind);
                return LinearSurface(
                  padding: const EdgeInsets.all(12),
                  leftStripeColor: color,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(_iconOf(c.kind), size: 15, color: color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c.kind.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  '${_two(t.day)}.${_two(t.month)}.${t.year} ${_two(t.hour)}:${_two(t.minute)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: p.textTertiary,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ),
                            if (c.oldText.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Было: ${c.oldText}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: p.textSecondary),
                              ),
                            ],
                            if (c.newText.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Стало: ${c.newText}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: p.textPrimary),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  IconData _iconOf(ChangeKind kind) {
    switch (kind) {
      case ChangeKind.roomChanged:
        return LucideIcons.doorOpen;
      case ChangeKind.timeChanged:
        return LucideIcons.clock;
      case ChangeKind.subjectChanged:
        return LucideIcons.bookOpen;
      case ChangeKind.teachersChanged:
        return LucideIcons.user;
      case ChangeKind.added:
        return LucideIcons.circlePlus;
      case ChangeKind.removed:
        return LucideIcons.circleX;
    }
  }

  Color _colorOf(LinearPalette p, ChangeKind kind) {
    switch (kind) {
      case ChangeKind.roomChanged:
      case ChangeKind.timeChanged:
        return p.statusWarning;
      case ChangeKind.subjectChanged:
      case ChangeKind.teachersChanged:
        return p.accent;
      case ChangeKind.added:
        return p.statusLive;
      case ChangeKind.removed:
        return p.statusDanger;
    }
  }
}
