/// История изменений расписания (определяется при синхронизации).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/tz.dart';
import '../../providers.dart';
import '../../schedule/models.dart';
import '../responsive.dart';

class ChangesScreen extends ConsumerWidget {
  const ChangesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changes = ref.watch(recentChangesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('История изменений')),
      body: ResponsiveBody(
        child: changes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('Ошибка загрузки.')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.radar_rounded, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Изменений пока не было',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Здесь появятся изменения расписания, которые приложение '
                      'обнаружит при синхронизации: смена аудитории, времени, '
                      'отмены и добавления.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final c = list[i];
              final t = collegeTime(c.lessonStartMs);
              return ListTile(
                leading: Icon(_iconOf(c.kind),
                    color: _colorOf(context, c.kind)),
                title: Text(c.kind.title),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${t.day}.${t.month}.${t.year}, ${_two(t.hour)}:${_two(t.minute)}'),
                    if (c.oldText.isNotEmpty)
                      Text('Было: ${c.oldText}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    if (c.newText.isNotEmpty)
                      Text('Стало: ${c.newText}',
                          maxLines: 2, overflow: TextOverflow.ellipsis),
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
        return Icons.meeting_room_outlined;
      case ChangeKind.timeChanged:
        return Icons.schedule_rounded;
      case ChangeKind.subjectChanged:
        return Icons.menu_book_outlined;
      case ChangeKind.teachersChanged:
        return Icons.person_outline_rounded;
      case ChangeKind.added:
        return Icons.add_circle_outline_rounded;
      case ChangeKind.removed:
        return Icons.cancel_outlined;
    }
  }

  Color _colorOf(BuildContext context, ChangeKind kind) {
    switch (kind) {
      case ChangeKind.roomChanged:
      case ChangeKind.timeChanged:
        return const Color(0xFFF59E0B);
      case ChangeKind.subjectChanged:
      case ChangeKind.teachersChanged:
        return Theme.of(context).colorScheme.primary;
      case ChangeKind.added:
        return const Color(0xFF2E7D32);
      case ChangeKind.removed:
        return const Color(0xFFC62828);
    }
  }
}
