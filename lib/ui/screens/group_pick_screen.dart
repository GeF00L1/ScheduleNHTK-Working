/// Экран выбора учебной группы с адаптивной сеткой под разную ширину экрана.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../providers.dart';
import '../../schedule/schedule_parser.dart';
import '../responsive.dart';

class GroupPickScreen extends ConsumerStatefulWidget {
  const GroupPickScreen({super.key, this.fromSettings = false});

  /// true — экран открыт из настроек/главной для смены группы (после выбора — назад).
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
    ref.listenManual(connectivityProvider, (prev, next) {
      final online = next.value ?? false;
      if (online && _error != null && !_loading) {
        _load(forceRefresh: true);
      }
    });
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _loading = _groups.isEmpty || forceRefresh;
      _error = null;
    });

    final db = ref.read(dbProvider);
    if (!forceRefresh) {
      final saved = await db.allGroups();
      if (saved.isNotEmpty) {
        if (mounted) {
          setState(() {
            _groups = saved;
            _loading = false;
          });
        }
        unawaited(_refreshGroupsSilently());
        return;
      }
    }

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
      _handleLoadError(e.userMessage);
    } catch (_) {
      _handleLoadError('Не удалось получить список групп. Попробуйте ещё раз.');
    }
  }

  Future<void> _refreshGroupsSilently() async {
    try {
      final client = ref.read(scheduleClientProvider);
      final res = await client.get('/${Uri.encodeComponent('группы.html')}');
      final codes = ScheduleParser.parseGroupList(res.body ?? '');
      if (codes.isEmpty) return;
      final db = ref.read(dbProvider);
      await db.replaceGroups(codes);
      if (mounted) {
        setState(() => _groups = codes);
      }
    } catch (_) {
      // Кешированный список уже отображён — игнорируем фоновую ошибку.
    }
  }

  void _handleLoadError(String message) {
    if (!mounted) return;
    if (_groups.isNotEmpty) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }
    setState(() {
      _error = message;
      _loading = false;
    });
  }

  Future<void> _select(String code) async {
    setState(() => _saving = true);
    await ref.read(selectedGroupProvider.notifier).setGroup(code);
    ref.invalidate(dayLessonsProvider);
    ref.invalidate(weekLessonsProvider);
    ref.invalidate(periodInfoProvider);
    ref.invalidate(recentChangesProvider);
    ref.invalidate(lastSyncInfoProvider);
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
    final layout = ScreenLayout.of(context);
    final marginH = layout.horizontalMargin;
    final columns = layout.groupGridColumns;
    final currentGroup = ref.watch(selectedGroupProvider).value;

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
              onPressed: _loading ? null : () => _load(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: ResponsiveBody(
          maxWidth: 960,
          child: _loading && _groups.isEmpty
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
                              onPressed: () => _load(forceRefresh: true),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Повторить'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        if (!widget.fromSettings)
                          Padding(
                            padding:
                                EdgeInsets.fromLTRB(marginH + 4, 8, marginH + 4, 0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Выберите свою учебную группу — расписание загрузится автоматически без входа в аккаунт.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        Padding(
                          padding:
                              EdgeInsets.fromLTRB(marginH, 12, marginH, 4),
                          child: TextField(
                            onChanged: (v) => setState(() => _query = v),
                            decoration: const InputDecoration(
                              hintText: 'Поиск группы, например 18.12.131',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                          ),
                        ),
                        Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: marginH + 4),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Найдено групп: ${filtered.length}',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        ),
                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: LinearProgressIndicator(minHeight: 2),
                          ),
                        Expanded(
                          child: columns > 1
                              ? GridView.builder(
                                  padding: EdgeInsets.fromLTRB(
                                      marginH, 8, marginH, 16),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisExtent: 58,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 8,
                                  ),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, i) => _GroupTile(
                                    code: filtered[i],
                                    isSelected: filtered[i] == currentGroup,
                                    saving: _saving,
                                    inGrid: true,
                                    onTap: () => _select(filtered[i]),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, i) => _GroupTile(
                                    code: filtered[i],
                                    isSelected: filtered[i] == currentGroup,
                                    saving: _saving,
                                    inGrid: false,
                                    onTap: () => _select(filtered[i]),
                                  ),
                                ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.code,
    required this.isSelected,
    required this.saving,
    required this.inGrid,
    required this.onTap,
  });

  final String code;
  final bool isSelected;
  final bool saving;
  final bool inGrid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tile = ListTile(
      selected: isSelected,
      shape: inGrid
          ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))
          : null,
      leading: Icon(Icons.groups_rounded, color: scheme.primary),
      title: Text(code, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: isSelected ? scheme.primary : null,
            ),
      onTap: saving ? null : onTap,
    );

    if (!inGrid) return tile;
    return Card(
      margin: EdgeInsets.zero,
      child: Center(child: tile),
    );
  }
}
