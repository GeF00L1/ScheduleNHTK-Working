/// Экран выбора учебной группы в стиле Linear: быстрый поиск и компактный табличный список/сетка.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../providers.dart';
import '../../schedule/schedule_parser.dart';
import '../theme.dart';
import '../widgets/atom.dart';
import '../widgets/design_icon.dart';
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
  late bool _choosing = widget.fromSettings;

  @override
  void initState() {
    super.initState();
    if (_choosing) _load();
    ref.listenManual(connectivityProvider, (prev, next) {
      final online = next.value ?? false;
      if (_choosing && online && _error != null && !_loading) {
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
    try {
      if (!forceRefresh) {
        final saved = await db.allGroups();
        if (saved.isNotEmpty) {
          if (mounted) {
            setState(() {
              _groups = saved;
              _loading = false;
            });
          }
          if (mounted) unawaited(_refreshGroupsSilently());
          return;
        }
      }

      if (!mounted) return;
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
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(selectedGroupProvider.notifier).setGroup(code);
      if (!mounted) return;
      ref.invalidate(dayLessonsProvider);
      ref.invalidate(weekLessonsProvider);
      ref.invalidate(periodInfoProvider);
      ref.invalidate(recentChangesProvider);
      ref.invalidate(lastSyncInfoProvider);
      unawaited(ref.read(syncStatusProvider.notifier).runSync());
      if (widget.fromSettings) Navigator.of(context).pop(code);
    } catch (_) {
      _handleLoadError('Не удалось сохранить группу. Попробуй ещё раз.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _back() {
    if (widget.fromSettings) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _choosing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentGroup = ref.watch(selectedGroupProvider).value;
    return PopScope(
      canPop: widget.fromSettings || !_choosing,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_saving) _back();
      },
      child: Scaffold(
          body: SafeArea(
        child: !_choosing
            ? _RoleChoice(
                onStudent: () {
                  setState(() => _choosing = true);
                  if (_groups.isEmpty) _load();
                },
                onTeacher: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => const TeachersScreen())),
              )
            : SchedulePicker<String>(
                entries: _groups,
                label: (code) => code,
                onSelected: _select,
                selected: currentGroup,
                saving: _saving,
                loading: _loading,
                error: _error,
                retry: () => _load(forceRefresh: true),
                onBack: _back,
                title: widget.fromSettings ? 'Смена группы' : 'Выбери группу',
                caption: 'Студент',
                hint: 'Поиск по номеру группы',
              ),
      )),
    );
  }
}

class _RoleChoice extends StatelessWidget {
  const _RoleChoice({required this.onStudent, required this.onTeacher});
  final VoidCallback onStudent;
  final VoidCallback onTeacher;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget role(String title, String subtitle, VoidCallback onTap,
            {bool teacher = false}) =>
        Material(
            color: p.surface,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 92),
                  padding: const EdgeInsets.all(18),
                  child: Row(children: [
                    CircleAvatar(
                        radius: 24,
                        backgroundColor: teacher
                            ? (dark
                                ? const Color(0xff23453f)
                                : const Color(0xffd4f3e9))
                            : p.accentSubtle,
                        child: Text(title[0],
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: teacher
                                    ? (dark
                                        ? const Color(0xff9fe4d6)
                                        : const Color(0xff196b58))
                                    : p.accent))),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(title,
                                  style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: p.textPrimary))),
                          const SizedBox(height: 3),
                          Text(subtitle,
                              style: TextStyle(
                                  fontSize: 13, color: p.textSecondary)),
                        ])),
                    DesignIcon('arrow', size: 22, color: p.accent),
                  ]),
                )));
    return Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: LayoutBuilder(builder: (context, box) {
              final short = box.maxHeight < 650;
              return SingleChildScrollView(
                  child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      16, short ? 24 : 58, 16, short ? 26 : 58),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(children: [
                          NhtkAtom(size: short ? 110 : 157, active: true),
                          const SizedBox(height: 15),
                          Text('Расписание',
                              style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary,
                                  height: 1.3)),
                          Text('НХТК',
                              style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  color: p.accent,
                                  height: 1.3)),
                          const SizedBox(height: 32),
                        ]),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Кто ты?',
                                  style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: p.textPrimary)),
                              const SizedBox(height: 14),
                              role('Студент', 'Расписание моей группы',
                                  onStudent),
                              const SizedBox(height: 12),
                              role('Преподаватель', 'Мои занятия и аудитории',
                                  onTeacher,
                                  teacher: true),
                            ]),
                      ]),
                ),
              ));
            })));
  }
}
