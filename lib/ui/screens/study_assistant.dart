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
import 'teachers_screen.dart';

typedef Turn = Map<String, dynamic>;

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
  String? warning;
  bool get busy => request != null;

  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    rules = await loadRules();
    prefs = await SharedPreferences.getInstance();
    try {
      final data = jsonDecode(prefs.getString(storage) ?? '[]') as List;
      if (data.isNotEmpty) {
        final restored = data
            .map((c) => (c as List).map((t) => Turn.from(t as Map)).toList())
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
      bottom();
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
    final token = CancelToken();
    final turn = <String, dynamic>{'q': q, 'a': ''};
    setState(() {
      request = token;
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
        if (chat.isEmpty) return;
        chats.insert(0, []);
      } else {
        final target = chats.removeAt(i);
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
    });
    save();
    bottom();
  }

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    if (!ready) return const Center(child: CircularProgressIndicator());
    return Scaffold(
        appBar: AppBar(title: const Text('НХТК AI'), actions: [
          IconButton(
              tooltip: 'История',
              onPressed: busy ? null : history,
              icon: const Icon(Icons.history)),
          IconButton(
              tooltip: 'Новый чат',
              onPressed: busy ? null : () => select(-1),
              icon: const Icon(Icons.add))
        ]),
        body: SafeArea(
            top: false,
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(children: [
                      if (warning != null) Text(warning!),
                      Expanded(
                          child: chat.isEmpty
                              ? ListView(
                                  padding: const EdgeInsets.all(22),
                                  children: [
                                      const SizedBox(height: 32),
                                      Icon(LucideIcons.sparkles,
                                          size: 38, color: p.accent),
                                      const SizedBox(height: 14),
                                      Text('Чем помочь?',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall),
                                      const SizedBox(height: 8),
                                      Text(
                                          'Расписание проверю на устройстве. Учебные вопросы можно отправить в облако.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: p.textSecondary)),
                                      const SizedBox(height: 20),
                                      for (final q in (rules['quick'] as List)
                                          .cast<String>())
                                        Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 8),
                                            child: OutlinedButton(
                                                onPressed: () => ask(q),
                                                child: Text(q)))
                                    ])
                              : ListView.builder(
                                  controller: scroll,
                                  padding: const EdgeInsets.all(16),
                                  itemCount: chat.length,
                                  itemBuilder: (context, i) {
                                    final t = chat[i];
                                    final answer = t['a'] as String;
                                    return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Align(
                                              alignment: Alignment.centerRight,
                                              child: Container(
                                                  padding:
                                                      const EdgeInsets.all(14),
                                                  decoration: BoxDecoration(
                                                      color: p.accentSubtle,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              20)),
                                                  child: Text(t['q']))),
                                          const SizedBox(height: 14),
                                          if (answer.isNotEmpty)
                                            if (t['cloud'] == true)
                                              MarkdownBody(
                                                  data: answer,
                                                  imageBuilder:
                                                      (uri, title, alt) =>
                                                          Text(alt ?? ''))
                                            else
                                              Text(answer),
                                          if (t['error'] != null)
                                            Text(t['error'],
                                                style: TextStyle(
                                                    color: p.statusDanger)),
                                          if (i == chat.length - 1 &&
                                              busy &&
                                              answer.isEmpty)
                                            const LinearProgressIndicator(),
                                          Row(children: [
                                            if (answer.isNotEmpty)
                                              Expanded(
                                                  child: Text(
                                                      t['cloud'] == true
                                                          ? 'Облако'
                                                          : 'На устройстве',
                                                      style: TextStyle(
                                                          color:
                                                              p.textSecondary)))
                                            else
                                              const Spacer(),
                                            if (answer.isNotEmpty)
                                              IconButton(
                                                  tooltip: 'Скопировать',
                                                  icon: const Icon(Icons.copy,
                                                      size: 18),
                                                  onPressed: () {
                                                    Clipboard.setData(
                                                        ClipboardData(
                                                            text: answer));
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                            const SnackBar(
                                                                content: Text(
                                                                    'Скопировано')));
                                                  }),
                                            if (!busy && i == chat.length - 1)
                                              IconButton(
                                                  tooltip: 'Повторить',
                                                  icon:
                                                      const Icon(Icons.refresh),
                                                  onPressed: () =>
                                                      ask(t['q'], retry: true))
                                          ])
                                        ]);
                                  })),
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          child: Row(children: [
                            Expanded(
                                child: TextField(
                                    controller: input,
                                    minLines: 1,
                                    maxLines: 4,
                                    maxLength: 2000,
                                    decoration: const InputDecoration(
                                        counterText: '',
                                        hintText: 'Спроси о парах или учёбе'))),
                            const SizedBox(width: 8),
                            IconButton.filled(
                                tooltip: busy ? 'Остановить' : 'Отправить',
                                onPressed: busy ? stop : () => ask(input.text),
                                icon: Icon(busy
                                    ? Icons.stop_rounded
                                    : Icons.arrow_upward))
                          ])),
                      Text('Не отправляй личные данные. ИИ может ошибаться.',
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center),
                      const SizedBox(height: 6)
                    ])))));
  }
}
