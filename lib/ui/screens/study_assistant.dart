import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../ai/cloud.dart';
import '../../ai/local.dart';
import '../../providers.dart';
import '../../schedule/schedule_parser.dart';
import '../lucide_icons.dart';
import '../theme.dart';
import '../widgets/atom.dart';
import '../widgets/design_icon.dart';
import 'teachers_screen.dart';

typedef Turn = Map<String, dynamic>;

enum _Page { welcome, quick, dialogue }

class StudyAssistant extends ConsumerStatefulWidget {
  const StudyAssistant({super.key});
  @override
  ConsumerState<StudyAssistant> createState() => _StudyAssistantState();
}

class _StudyAssistantState extends ConsumerState<StudyAssistant> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final client = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 52),
      followRedirects: false));
  late SharedPreferences prefs;
  late Rules rules;
  final chats = <List<Turn>>[[]];
  List<Turn> get chat => chats.first;
  String get storage => 'ai.chats.v1';
  CancelToken? request;
  bool ready = false;
  _Page page = _Page.welcome;
  _Page quickOrigin = _Page.welcome;
  bool get hasSavedChats => chats.any((c) => c.isNotEmpty);
  void showPage(_Page target) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (target == _Page.quick) quickOrigin = page;
      page = target;
    });
    if (target == _Page.dialogue) bottom();
  }

  void back() {
    if (page == _Page.quick) {
      showPage(quickOrigin);
    } else {
      if (busy) stop();
      showPage(_Page.welcome);
    }
  }

  String? warning;
  bool get busy => request != null;

  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      rules = await loadRules();
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      if (mounted) setState(() => warning = 'Не удалось открыть помощника.');
      return;
    }
    try {
      final data = jsonDecode(prefs.getString(storage) ?? '[]') as List;
      if (data.isNotEmpty) {
        final restored = data
            .take(50)
            .map((c) => (c as List)
                .take(40)
                .map((t) => Turn.from(t as Map))
                .where((t) =>
                    t['q'] is String &&
                    t['a'] is String &&
                    (t['q'] as String).length <= 2000 &&
                    (t['a'] as String).length <= 24000 &&
                    (t['error'] == null || t['error'] is String))
                .toList())
            .toList();
        chats
          ..clear()
          ..addAll(restored);
      }
    } catch (_) {
      warning = 'Не удалось прочитать историю.';
    }
    if (mounted) {
      setState(() => ready = true);
    }
  }

  Future<void> save() async {
    try {
      if (await prefs.setString(storage, jsonEncode(chats))) return;
    } catch (_) {}
    if (mounted) setState(() => warning = 'Не удалось сохранить историю.');
  }

  void bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
      });
  @override
  void dispose() {
    request?.cancel();
    client.close(force: true);
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void stop() {
    request?.cancel();
    setState(() {
      request = null;
      chat.last['error'] = 'Ответ остановлен.';
    });
    save();
  }

  Future<bool> consent() async {
    if (prefs.getBool('ai.consent.v1') == true) return true;
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Отправить в облако?'),
                content: const Text(
                    'Учебный вопрос и до двух последних облачных ответов с вопросами получат сервер сайта и Cloudflare или Groq. Расписание и профиль не прикрепляются. Не отправляй личные данные. ИИ может ошибаться. Разрешить для следующих вопросов?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Отмена')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Разрешить'))
                ]));
    if (ok == true) await prefs.setBool('ai.consent.v1', true);
    return ok == true;
  }

  Future<void> ask(String raw, {bool retry = false}) async {
    final q = raw.trim();
    if (q.isEmpty || busy || q.length > 2000) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final token = CancelToken();
    final turn = <String, dynamic>{'q': q, 'a': ''};
    setState(() {
      request = token;
      warning = null;
      if (page == _Page.welcome ||
          (page == _Page.quick && quickOrigin == _Page.welcome)) {
        if (chat.isNotEmpty) chats.insert(0, []);
        if (chats.length > 50) chats.removeLast();
      }
      page = _Page.dialogue;
      if (retry) {
        chat.removeLast();
      } else {
        input.clear();
      }
      chat.add(turn);
      if (chat.length > 40) chat.removeAt(0);
    });
    bottom();
    bool active() => mounted && request == token;
    try {
      final group = ref.read(selectedGroupProvider).asData?.value;
      if (group == null) throw AiError('Выбери группу.');
      final repo = ref.read(scheduleRepoProvider);
      final schedule = ref.read(scheduleClientProvider);
      final db = ref.read(dbProvider);
      final local = await localAnswer(
          q,
          rules,
          group,
          await repo.allGroups(),
          (code) async {
            final saved = await repo.lessonsForGroup(code);
            if (code == group || saved.isNotEmpty) return saved;
            final page = await schedule
                .get('/${Uri.encodeComponent(code)}.html')
                .timeout(const Duration(seconds: 10));
            return ScheduleParser.parseGroupPage(page.body ?? '');
          },
          () => db.recentChanges(group: group, limit: 8),
          DateTime.now().millisecondsSinceEpoch,
          teacherLookup: (name) async {
            if (!active()) return null;
            final list = await ref.read(teachersProvider.future);
            if (!active()) return null;
            final found =
                list.where((t) => normalize(t.name).startsWith(name)).toList();
            if (found.isEmpty) return null;
            if (found.length > 1) {
              throw AiError(rules['templates']['teacher'] as String);
            }
            final teacher = found.single;
            final rows =
                await ref.read(teacherClassesProvider(teacher.link!).future);
            return (teacher.name, rows);
          });
      if (!active()) return;
      if (local != null) {
        turn['a'] = local;
        return;
      }
      if (!await consent()) throw AiError('Вопрос не отправлен.');
      if (!active()) return;
      final random = Random.secure();
      final id = prefs.getString('ai.id') ??
          List.generate(16,
                  (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
              .join();
      await prefs.setString('ai.id', id);
      if (!active()) return;
      final history = <Map<String, String>>[];
      for (final t in chat.reversed
          .skip(1)
          .where((t) => t['cloud'] == true && t['error'] == null)
          .take(2)
          .toList()
          .reversed) {
        for (final key in ['q', 'a']) {
          final text = t[key] as String;
          history.add({
            'role': key == 'q' ? 'user' : 'assistant',
            'content': text.substring(0, min(1000, text.length))
          });
        }
      }
      turn['cloud'] = true;
      await for (final delta
          in cloudAnswer(client, token, id, q, history, retry)) {
        if (!active()) return;
        final follow = !scroll.hasClients || scroll.position.extentAfter < 90;
        setState(() => turn['a'] = "${turn['a']}$delta");
        if (follow) bottom();
      }
    } catch (e) {
      if (active()) {
        turn['error'] = e is AiError
            ? e.message
            : 'Не удалось получить ответ. Проверь подключение и повтори.';
      }
    } finally {
      if (active()) {
        setState(() => request = null);
        save();
        if (turn['cloud'] != true || turn['error'] != null) bottom();
      }
    }
  }

  void select(int i) {
    if (busy) return;
    setState(() {
      if (i < 0) {
        page = _Page.welcome;
        if (chat.isNotEmpty) chats.insert(0, []);
        if (chats.length > 50) chats.removeLast();
      } else {
        final target = chats.removeAt(i);
        page = target.isEmpty ? _Page.welcome : _Page.dialogue;
        if (chats.isNotEmpty && chat.isEmpty) chats.removeAt(0);
        chats.insert(0, target);
      }
      input.clear();
    });
    save();
    bottom();
  }

  Future<void> history() async {
    final result = await showModalBottomSheet<int>(
        context: context,
        useSafeArea: true,
        builder: (ctx) => ListView(shrinkWrap: true, children: [
              const ListTile(title: Text('Чаты на этом устройстве')),
              for (var i = 0; i < chats.length; i++)
                ListTile(
                    selected: i == 0,
                    title: Text(
                        chats[i].isEmpty ? 'Новый чат' : chats[i].first['q'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.pop(ctx, i),
                    trailing: IconButton(
                        tooltip: 'Удалить чат',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => Navigator.pop(ctx, -i - 1))),
              if (prefs.getBool('ai.consent.v1') == true)
                ListTile(
                    title: const Text('Снова спрашивать перед отправкой'),
                    onTap: () {
                      prefs.remove('ai.consent.v1');
                      Navigator.pop(ctx);
                    })
            ]));
    if (!mounted || result == null) return;
    if (result >= 0) {
      select(result);
      return;
    }
    setState(() {
      chats.removeAt(-result - 1);
      if (chats.isEmpty) chats.add([]);
      if (chat.isEmpty || result == -1) page = _Page.welcome;
    });
    save();
    bottom();
  }

  Future<void> copy(String text) async {
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      message = 'Скопировано';
    } catch (_) {
      message = 'Не удалось скопировать ответ.';
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(message), duration: const Duration(seconds: 2)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: _body(context));

  Widget _body(BuildContext context) {
    final p = LinearPalette.of(context);
    final group = ref.watch(selectedGroupProvider).asData?.value ?? '';
    if (!ready) {
      return Center(
          child: warning == null
              ? const CircularProgressIndicator()
              : TextButton(
                  onPressed: restore, child: Text('$warning Повторить')));
    }
    final quick = (rules['quick'] as List).cast<String>();
    final animate = !MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: page == _Page.welcome || !TickerMode.valuesOf(context).enabled,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) back();
      },
      child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: LayoutBuilder(builder: (context, bounds) {
                final short = bounds.maxHeight < 480;
                final tiny = bounds.maxHeight < 265;
                final compact = bounds.maxWidth < 360;
                final welcome = page == _Page.welcome;
                return Column(children: [
                  if (!welcome && !tiny) _header(p, group, compact, short),
                  Expanded(
                      child: AnimatedSwitcher(
                    duration: animate
                        ? const Duration(milliseconds: 180)
                        : Duration.zero,
                    switchInCurve: Curves.easeOutCubic,
                    child: switch (page) {
                      _Page.welcome =>
                        _welcome(p, group, quick, short, compact),
                      _Page.quick => _quickQuestions(p, quick),
                      _Page.dialogue => _dialogue(p),
                    },
                  )),
                  if (warning != null && !tiny)
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(warning!,
                            style: TextStyle(
                                color: p.statusWarning, fontSize: 12))),
                  if (!short && page == _Page.dialogue && !busy)
                    Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        child: _quickRow(
                            p, 'Другой вопрос', () => showPage(_Page.quick))),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        welcome ? 12 : 16,
                        short ? 4 : 12,
                        welcome ? 12 : 16,
                        short
                            ? 6
                            : welcome
                                ? 20
                                : 14),
                    child: _composer(p, short, tiny),
                  ),
                ]);
              }),
            ),
          )),
    );
  }

  Widget _historyButton(LinearPalette p) => IconButton(
      tooltip: 'История',
      onPressed: busy ? null : history,
      color: p.textSecondary,
      icon: const Icon(LucideIcons.history, size: 22));

  Widget _header(LinearPalette p, String group, bool compact, bool short) {
    final dialogue = page == _Page.dialogue;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, short ? 2 : 10, 16, short ? 2 : 12),
      child: Row(children: [
        IconButton(
            tooltip: 'Назад',
            onPressed: back,
            style: IconButton.styleFrom(
                backgroundColor: p.surface, minimumSize: const Size.square(44)),
            icon:
                Icon(Icons.arrow_back_rounded, size: 21, color: p.textPrimary)),
        SizedBox(width: compact ? 7 : 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('НХТК AI',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: p.textPrimary,
                  fontSize: compact
                      ? 18
                      : dialogue
                          ? 21
                          : 23,
                  fontWeight: FontWeight.w800)),
          if (dialogue && !short)
            Text('Группа $group',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: p.textSecondary)),
        ])),
        if (dialogue)
          Tooltip(
              message: 'Новый чат',
              child: TextButton(
                  onPressed: busy ? null : () => select(-1),
                  style: TextButton.styleFrom(
                      backgroundColor: p.surface,
                      foregroundColor: p.accent,
                      padding:
                          EdgeInsets.symmetric(horizontal: compact ? 10 : 14)),
                  child: const Text('Новый чат',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)))),
      ]),
    );
  }

  Widget _welcome(LinearPalette p, String group, List<String> quick, bool short,
      bool compact) {
    final shortcuts = [0, 1, 2, 5].where((i) => i < quick.length);
    return LayoutBuilder(
        key: const ValueKey('welcome'),
        builder: (context, box) {
          final narrow =
              compact || MediaQuery.textScalerOf(context).scale(13) > 16;
          final size = short ? 92.0 : (box.maxHeight * .23).clamp(108.0, 140.0);
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(children: [
                      Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(children: [
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text('Расписание НХТК · $group',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 13,
                                          color: p.textSecondary)),
                                  const SizedBox(height: 5),
                                  Text('НХТК AI',
                                      style: TextStyle(
                                          fontSize: 32,
                                          height: 1.32,
                                          fontWeight: FontWeight.w800,
                                          color: p.textPrimary)),
                                ])),
                            if (hasSavedChats ||
                                prefs.getBool('ai.consent.v1') == true)
                              _historyButton(p),
                          ])),
                      SizedBox(height: short ? 10 : 30),
                      Semantics(
                          button: true,
                          label: 'Быстрые запросы',
                          child: InkResponse(
                              onTap: () => showPage(_Page.quick),
                              radius: size / 2 + 5,
                              child: NhtkAtom(size: size, active: true))),
                      SizedBox(height: short ? 8 : 14),
                      Text('Чем помочь?',
                          style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              height: 1.32,
                              color: p.textPrimary)),
                      const SizedBox(height: 10),
                      Text('Нажми на атом для быстрых запросов',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 11, color: p.textSecondary)),
                      const SizedBox(height: 24),
                    ]),
                    LayoutBuilder(
                        builder: (context, bounds) => Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final i in shortcuts)
                                  SizedBox(
                                    width: (bounds.maxWidth - 10) / 2,
                                    child: Material(
                                      color: p.surface,
                                      borderRadius: BorderRadius.circular(20),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () => ask(quick[i]),
                                        child: Container(
                                          constraints: const BoxConstraints(
                                              minHeight: 52),
                                          padding: EdgeInsets.symmetric(
                                              horizontal: narrow ? 9 : 13,
                                              vertical: 8),
                                          child: Row(children: [
                                            DesignIcon('spark',
                                                size: narrow ? 12 : 14,
                                                color: p.accent),
                                            SizedBox(width: narrow ? 4 : 6),
                                            Expanded(
                                                child: Text(quick[i],
                                                    style: TextStyle(
                                                        color: p.textPrimary,
                                                        fontSize:
                                                            narrow ? 12 : 13,
                                                        height: 1.25,
                                                        fontWeight:
                                                            FontWeight.w700))),
                                          ]),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            )),
                  ]),
            ),
          );
        });
  }

  Widget _quickRow(LinearPalette p, String text, VoidCallback onTap) =>
      Material(
        color: p.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(children: [
                Expanded(
                    child: Text(text,
                        style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16))),
                const SizedBox(width: 8),
                DesignIcon('arrow', size: 22, color: p.accent),
              ]),
            )),
      );

  Widget _quickQuestions(LinearPalette p, List<String> quick) => ListView(
        key: const ValueKey('questions'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        children: [
          Text('Быстрые запросы',
              style: TextStyle(
                  fontSize: 19,
                  color: p.textPrimary,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          for (final q in quick)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _quickRow(p, q, () => ask(q))),
        ],
      );

  Widget _dialogue(LinearPalette p) => ListView.builder(
        key: const ValueKey('dialogue'),
        controller: scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        itemCount: chat.length,
        itemBuilder: (context, i) {
          final t = chat[i];
          final answer = t['a'] as String;
          final last = i == chat.length - 1;
          final loading = last && busy;
          final cloud = t['cloud'] == true;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                        widthFactor: .9,
                        child: Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14, horizontal: 18),
                              decoration: BoxDecoration(
                                  color: p.accent,
                                  borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(24),
                                      topRight: Radius.circular(24),
                                      bottomLeft: Radius.circular(24),
                                      bottomRight: Radius.circular(6))),
                              child: Text(t['q'] as String,
                                  style: TextStyle(
                                      fontSize: 15,
                                      color: p.inverse,
                                      fontWeight: FontWeight.w700)),
                            )))),
                const SizedBox(height: 18),
                Container(
                  margin: const EdgeInsets.only(bottom: 18),
                  padding: const EdgeInsets.fromLTRB(18, 18, 12, 6),
                  decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(6),
                          topRight: Radius.circular(24),
                          bottomLeft: Radius.circular(24),
                          bottomRight: Radius.circular(24))),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          NhtkAtom(
                              size: 28,
                              active: true,
                              moving: last,
                              busy: loading),
                          const SizedBox(width: 9),
                          Expanded(
                              child: Text(
                                  loading && answer.isEmpty
                                      ? 'НХТК AI думает…'
                                      : 'НХТК AI',
                                  style: TextStyle(
                                      fontSize: 14,
                                      color: p.accent,
                                      fontWeight: FontWeight.w700))),
                        ]),
                        const SizedBox(height: 12),
                        if (answer.isNotEmpty)
                          if (cloud && !loading)
                            AiMarkdown(answer)
                          else
                            SelectableText(answer,
                                style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 14,
                                    height: 1.55)),
                        if (t['error'] != null)
                          Text(t['error'] as String,
                              style: TextStyle(color: p.statusDanger)),
                        Row(children: [
                          Expanded(
                              child: Text(
                                  loading && answer.isEmpty
                                      ? ''
                                      : cloud
                                          ? 'Облако'
                                          : 'На устройстве',
                                  style: TextStyle(
                                      fontSize: 12, color: p.textSecondary))),
                          if (answer.isNotEmpty)
                            IconButton(
                                tooltip: 'Скопировать',
                                onPressed: () => copy(answer),
                                icon: Icon(Icons.content_copy_rounded,
                                    size: 18, color: p.accent)),
                          if (!busy && last)
                            IconButton(
                                tooltip: 'Повторить',
                                onPressed: () =>
                                    ask(t['q'] as String, retry: true),
                                icon: Icon(LucideIcons.refreshCw,
                                    size: 18, color: p.accent)),
                        ]),
                      ]),
                ),
              ]);
        },
      );

  Widget _composer(LinearPalette p, bool short, bool tiny) => Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: short ? 48 : 60),
          child: Row(children: [
            const SizedBox(width: 16),
            Expanded(
                child: TextField(
              controller: input,
              minLines: 1,
              maxLines: tiny
                  ? 1
                  : short
                      ? 2
                      : 4,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              onTap: () {
                if (page == _Page.dialogue) bottom();
              },
              style: TextStyle(fontSize: 15, color: p.textPrimary),
              decoration: InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  hintText: 'Задай вопрос…',
                  hintStyle: TextStyle(fontSize: 15, color: p.textSecondary)),
            )),
            IconButton(
                tooltip: busy ? 'Остановить' : 'Отправить',
                onPressed: busy ? stop : () => ask(input.text),
                icon: busy
                    ? Icon(Icons.stop_rounded, color: p.accent)
                    : DesignIcon('send', size: 22, color: p.accent)),
            const SizedBox(width: 2),
          ]),
        ),
      );
}

class AiMarkdown extends StatelessWidget {
  const AiMarkdown(this.answer, {super.key});
  final String answer;

  @override
  Widget build(BuildContext context) {
    // flutter_markdown_plus uses the SDK Material theme, while the app
    // provides its own material_ui theme. Pass the chat palette explicitly.
    final p = LinearPalette.of(context);
    final body = Theme.of(context)
        .textTheme
        .bodyMedium!
        .copyWith(color: p.textPrimary, fontSize: 14, height: 1.55);
    final heading = body.copyWith(fontWeight: FontWeight.w700);
    final panel = BoxDecoration(
        color: p.elevatedSurface, borderRadius: BorderRadius.circular(8));
    return MarkdownBody(
      data: answer,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        p: body,
        h1: heading.copyWith(fontSize: 21),
        h2: heading.copyWith(fontSize: 19),
        h3: heading.copyWith(fontSize: 17),
        h4: heading,
        h5: heading,
        h6: heading,
        a: body.copyWith(color: p.accent),
        listBullet: body,
        checkbox: body.copyWith(color: p.accent),
        tableHead: heading,
        tableBody: body,
        tableBorder: TableBorder.all(color: p.divider),
        blockquote: body,
        blockquoteDecoration: panel,
        code: body.copyWith(
            fontFamily: 'monospace', backgroundColor: p.elevatedSurface),
        codeblockDecoration: panel,
      ),
      imageBuilder: (uri, title, alt) => Text(alt ?? '', style: body),
    );
  }
}
