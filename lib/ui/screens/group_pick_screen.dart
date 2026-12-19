/// Экран выбора учебной группы в стиле Linear: быстрый поиск и компактный табличный список/сетка.
library;

import 'dart:async';
import 'teachers_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../providers.dart';
import '../../schedule/schedule_parser.dart';
import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets/linear_ui.dart';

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
      _handleLoadError(
          'Не удалось получить список групп. Попробуйте ещё раз.');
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
    final p = LinearPalette.of(context);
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
          leading: widget.fromSettings
              ? IconButton(
                  tooltip: 'Назад',
                  icon: const Icon(LucideIcons.chevronLeft, size: 17),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : null,
          automaticallyImplyLeading: false,
          title: Text(widget.fromSettings ? 'Смена группы' : 'Выбор группы'),
          actions: [
            IconButton(
              tooltip: 'Преподаватели',
              icon: const Icon(Icons.school_outlined),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute<void>(builder: (_) => const TeachersScreen())),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Обновить список',
                onPressed: _loading ? null : () => _load(forceRefresh: true),
                icon: const Icon(LucideIcons.refreshCw, size: 15.5),
              ),
            ),
          ],
        ),
        body: ResponsiveBody(
          maxWidth: 920,
          child: _loading && _groups.isEmpty
              ? const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 1.8),
                  ),
                )
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: LinearSurface(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.wifiOff,
                                  size: 22,
                                  color: p.textSecondary,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 14),
                                FilledButton.icon(
                                  onPressed: () => _load(forceRefresh: true),
                                  icon: const Icon(LucideIcons.refreshCw,
                                      size: 14),
                                  label: const Text('Повторить'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!widget.fromSettings)
                          Padding(
                            padding:
                                EdgeInsets.fromLTRB(marginH, 12, marginH, 0),
                            child: Text(
                              'Выберите учебную группу — расписание синхронизируется автоматически.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(marginH, 10, marginH, 6),
                          child: TextField(
                            onChanged: (v) => setState(() => _query = v),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Поиск по номеру группы…',
                              prefixIcon: Icon(LucideIcons.search, size: 15),
                              prefixIconConstraints: BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                              marginH + 2, 0, marginH + 2, 6),
                          child: Row(
                            children: [
                              Text(
                                'Группы',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              LinearBadge(
                                label: '${filtered.length}',
                                tabularFigures: true,
                              ),
                            ],
                          ),
                        ),
                        if (_loading)
                          const LinearProgressIndicator(minHeight: 1.5),
                        Expanded(
                          child: columns > 1
                              ? GridView.builder(
                                  padding: EdgeInsets.fromLTRB(
                                      marginH, 4, marginH, 20),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisExtent: 42,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 6,
                                  ),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, i) => _GroupTile(
                                    code: filtered[i],
                                    isSelected: filtered[i] == currentGroup,
                                    saving: _saving,
                                    onTap: () => _select(filtered[i]),
                                  ),
                                )
                              : ListView.separated(
                                  padding: EdgeInsets.fromLTRB(
                                      marginH, 4, marginH, 20),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 5),
                                  itemBuilder: (context, i) => _GroupTile(
                                    code: filtered[i],
                                    isSelected: filtered[i] == currentGroup,
                                    saving: _saving,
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
    required this.onTap,
  });

  final String code;
  final bool isSelected;
  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final theme = Theme.of(context);

    return LinearSurface(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      borderColor: isSelected ? p.accent.withValues(alpha: 0.6) : p.borderSubtle,
      elevated: isSelected,
      onTap: saving ? null : onTap,
      child: Row(
        children: [
          Icon(
            LucideIcons.users,
            size: 14,
            color: isSelected ? p.accent : p.textTertiary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: p.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (saving && isSelected)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 1.8),
            )
          else
            Icon(
              isSelected ? LucideIcons.check : LucideIcons.chevronRight,
              size: 14,
              color: isSelected ? p.accent : p.textTertiary,
            ),
        ],
      ),
    );
  }
}
