/// Экран выбора учебной группы.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../schedule/schedule_parser.dart';
import '../../providers.dart';

class GroupPickScreen extends ConsumerStatefulWidget {
  const GroupPickScreen({super.key, this.fromSettings = false});

  /// true — экран открыт из настроек для смены группы (после выбора — назад).
  final bool fromSettings;

  @override
  ConsumerState<GroupPickScreen> createState() => _GroupPickScreenState();
}

class _GroupPickScreenState extends ConsumerState<GroupPickScreen> {
  List<String> _groups = const [];
  bool _loading = true;
  String? _error;
  String _query = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final db = ref.read(dbProvider);
    final saved = await db.allGroups();
    if (saved.isNotEmpty && mounted) {
      setState(() {
        _groups = saved;
        _loading = false;
      });
      return;
    }
    // В базе пусто — получаем список с сайта.
    try {
      final client = ref.read(scheduleClientProvider);
      final res = await client.get('/${Uri.encodeComponent('группы.html')}');
      final codes = ScheduleParser.parseGroupList(res.body ?? '');
      if (codes.isEmpty) throw ParseError();
      await db.replaceGroups(codes);
      if (mounted) {
        setState(() {
          _groups = codes;
          _loading = false;
        });
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() {
          _error = e.userMessage;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Не удалось получить список групп. Попробуйте ещё раз.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _select(String code) async {
    setState(() => _saving = true);
    await ref.read(authProvider.notifier).setGroup(code);
    // Обновляем все зависимые данные
    ref.invalidate(dayLessonsProvider);
    ref.invalidate(weekLessonsProvider);
    ref.invalidate(periodInfoProvider);
    ref.invalidate(recentChangesProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(lastSyncInfoProvider);
    // Мгновенно обновляем виджеты и напоминания под новую группу
    unawaited(ref.read(syncStatusProvider.notifier).runSync());
    if (!mounted) return;
    if (widget.fromSettings) {
      Navigator.of(context).pop(code);
    }
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final filtered = _groups
        .where((g) => g.toLowerCase().contains(_query.toLowerCase().trim()))
        .toList()
      ..sort();

    return PopScope(
      canPop: widget.fromSettings,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.fromSettings ? 'Смена группы' : 'Выбор группы'),
          automaticallyImplyLeading: widget.fromSettings,
          actions: [
            IconButton(
              tooltip: 'Обновить список',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.wifi_off_rounded, size: 52),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Повторить'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v),
                          decoration: const InputDecoration(
                            hintText: 'Поиск группы, например 18.12.131',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Найдено групп: ${filtered.length}',
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant),
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) {
                            final code = filtered[i];
                            return ListTile(
                              leading: Icon(Icons.groups_rounded,
                                  color: scheme.primary),
                              title: Text(code,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              trailing: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : const Icon(Icons.chevron_right_rounded),
                              onTap: _saving ? null : () => _select(code),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
