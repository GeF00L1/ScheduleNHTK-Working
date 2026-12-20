/// Экран выбора учебной группы в стиле Linear: быстрый поиск и компактный табличный список/сетка.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../providers.dart';
import '../../schedule/schedule_parser.dart';
import '../lucide_icons.dart';
import '../widgets/schedule_picker.dart';
import 'teachers_screen.dart';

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

  void _openTeachers() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TeachersScreen(selectForStartup: !widget.fromSettings),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final currentGroup = ref.watch(selectedGroupProvider).value;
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
            if (widget.fromSettings)
              IconButton(
                tooltip: 'Преподаватели',
                icon: const Icon(LucideIcons.graduationCap, size: 17),
                onPressed: _openTeachers,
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
        body: Column(children: [
          if (!widget.fromSettings)
            OutlinedButton.icon(
              onPressed: _openTeachers,
              icon: const Icon(LucideIcons.graduationCap, size: 16),
              label: const Text('Я преподаватель'),
            ),
          Expanded(
              child: SchedulePicker<String>(
            entries: _groups,
            label: (code) => code,
            onSelected: _select,
            selected: currentGroup,
            saving: _saving,
            loading: _loading,
            error: _error,
            retry: () => _load(forceRefresh: true),
            title: 'Группы',
            hint: 'Поиск по номеру группы…',
            description: widget.fromSettings
                ? null
                : 'Выберите учебную группу — расписание синхронизируется автоматически.',
            icon: LucideIcons.users,
          )),
        ]),
      ),
    );
  }
}
