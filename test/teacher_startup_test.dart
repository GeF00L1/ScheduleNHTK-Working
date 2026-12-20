import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nhtk_schedule/core/network/schedule_client.dart';
import 'package:nhtk_schedule/core/tz.dart';
import 'package:nhtk_schedule/providers.dart';
import 'package:nhtk_schedule/storage/db.dart';
import 'package:nhtk_schedule/schedule/models.dart';
import 'package:nhtk_schedule/ui/app.dart';
import 'package:nhtk_schedule/ui/theme.dart';

class _LocalDb extends Fake implements AppDb {
  String? group;
  @override
  Future<ProfileRowData?> profile() async => group == null
      ? null
      : ProfileRowData(
          id: 1,
          fullName: null,
          login: null,
          groupCode: group,
          authMethod: null,
          updatedAtMs: 1);
  @override
  Future<String?> getSyncValue(String key) async => null;
  @override
  Future<void> setSyncValue(String key, String value) async {}
  @override
  Future<List<ChangeRecord>> recentChanges({int limit = 50}) async => [];
  @override
  Stream<List<LessonRow>> watchLessonsForDay(String groupCode, String dayKey) =>
      Stream.value([]);
  @override
  Future<List<String>> allGroups() async => ['221'];
}

class _College extends ScheduleClient {
  final page = File('test/fixtures/teacher.html').readAsStringSync();
  final paths = <String>[];
  bool offline = false;
  @override
  Future<ScheduleResponse> get(String path, {String? etag}) async {
    paths.add(path);
    if (offline) throw const SocketException('Offline');
    if (path == '/преподаватели.html') {
      return const ScheduleResponse(body: '''
        <a href="Абраменко.html#заголовок">Абраменко Ю. В.</a>
        <a href="Петрова.html#заголовок">Петрова Е. А.</a>''');
    }
    if (Uri.parse(path).hasAuthority) return ScheduleResponse(body: page);
    return const ScheduleResponse(body: '');
  }
}

void main() {
  setUpAll(ensureTimezones);
  late _College college;
  late _LocalDb local;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    local = _LocalDb();
    college = _College();
    addTearDown(college.close);
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    college.paths.clear();
    // При холодном запуске данные вновь проходят через канал платформы.
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    const codec = StandardMessageCodec();
    final data = {for (final key in prefs.getKeys()) key: prefs.get(key)};
    final restored = codec.decodeMessage(codec.encodeMessage(data)) as Map;
    SharedPreferences.setMockInitialValues(restored.cast<String, Object>());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(local),
        scheduleClientProvider.overrideWithValue(college),
        networkSignatureProvider.overrideWith((ref) => Stream.value('wifi')),
        connectivityProvider.overrideWith((ref) => Stream.value(true)),
        nowTickerProvider
            .overrideWith((ref) => Stream.value(nowInCollegeTzMs())),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: const RootGate()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Первый выбор фамилии открывает пары и запоминается при перезапуске',
      (tester) async {
    await launch(tester);
    await tester.tap(find.text('Я преподаватель'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Абраменко Ю. В.'));
    await tester.pumpAndSettle();
    expect(find.text('Группа 18.09.24'), findsOneWidget);
    final firstPage = college.paths.last;
    await launch(tester);
    expect(find.text('Абраменко Ю. В.'), findsOneWidget);
    expect(find.text('Группа 18.09.24'), findsOneWidget);
    expect(college.paths, [firstPage]);
  });

  testWidgets('Просмотр из группы не меняет стартовый экран до нажатия кнопки',
      (tester) async {
    local.group = '221';
    tester.view.physicalSize = const Size(412, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> viewTeacher() async {
      await launch(tester);
      expect(find.text('221'), findsOneWidget);
      await tester.tap(find.byType(NavigationDestination).at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Петрова Е. А.'));
      await tester.pumpAndSettle();
      expect(find.text('Группа 18.09.24'), findsOneWidget);
    }

    await viewTeacher();
    await viewTeacher();
    await tester.tap(find.text('Открывать при запуске'));
    await tester.pumpAndSettle();
    await launch(tester);
    expect(find.text('Петрова Е. А.'), findsOneWidget);
    expect(find.text('Группа 18.09.24'), findsOneWidget);

    college.offline = true;
    await launch(tester);
    expect(find.text('Не удалось загрузить расписание преподавателя.'),
        findsOneWidget);
    await tester.tap(find.text('Сменить'));
    await tester.pumpAndSettle();
    expect(find.text('Вернуться к группе 221'), findsOneWidget);
    college.offline = false;
    await tester.tap(find.text('Вернуться к группе 221'));
    await tester.pumpAndSettle();
    await launch(tester);
    expect(find.text('221'), findsOneWidget);
    expect(find.text('Петрова Е. А.'), findsNothing);
  });

  testWidgets(
      'Смена фамилии сохраняется, а возврат к выбору группы отменяет автозапуск',
      (tester) async {
    await launch(tester);
    await tester.tap(find.text('Я преподаватель'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Абраменко Ю. В.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сменить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Петрова Е. А.'));
    await tester.pumpAndSettle();
    await launch(tester);
    expect(find.text('Петрова Е. А.'), findsOneWidget);
    expect(Uri.decodeFull(college.paths.single), endsWith('/Петрова.html'));
    await tester.tap(find.text('Сменить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Выбрать группу'));
    await tester.pumpAndSettle();
    await launch(tester);
    expect(find.text('Выбор группы'), findsOneWidget);
  });
}
