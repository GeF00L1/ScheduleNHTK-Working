import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhtk_schedule/core/network/schedule_client.dart';
import 'package:nhtk_schedule/core/tz.dart';
import 'package:nhtk_schedule/providers.dart';
import 'package:nhtk_schedule/ui/screens/teachers_screen.dart';
import 'package:nhtk_schedule/ui/screens/schedule_screen.dart';
import 'package:nhtk_schedule/ui/theme.dart';
import 'package:nhtk_schedule/ui/widgets/lesson_card.dart';
import 'package:nhtk_schedule/ui/widgets/break_indicator.dart';
import 'package:nhtk_schedule/ui/widgets/linear_ui.dart';
import 'package:nhtk_schedule/schedule/models.dart';

class _TeacherClient extends ScheduleClient {
  _TeacherClient(this.page);
  String page;
  int loads = 0;
  @override
  Future<ScheduleResponse> get(String path, {String? etag}) async {
    if (path == '/преподаватели.html') {
      return const ScheduleResponse(body: '''
        <a href="Абраменко.html">Абраменко Ю. В.</a>
        <a href="Семёнова.html">Семёнова-Лебедева А. С.</a>''');
    }
    loads++;
    return ScheduleResponse(body: page);
  }
}

void main() {
  setUpAll(ensureTimezones);
  final html = File('test/fixtures/teacher.html').readAsStringSync();

  test('Календарь находит ближайший день и разделяет недели', () {
    Lesson pair(String date) {
      final start = collegeMidnightMsOfDayKey(date);
      return Lesson(
          startMs: start, endMs: start + 1000, subject: 'Химия', rowHash: date);
    }

    final t = TeacherTimetable(
        'А', [pair('2026-12-20'), pair('2026-12-22')], () async {});
    expect(t.firstDay('2026-12-21'), '2026-12-22');
    expect(t.firstDay('2027-01-01'), '2026-12-22');
    expect(t.range('2026-12-14', 7).single.dayKey, '2026-12-20');
    expect(t.range('2026-12-21', 7).single.dayKey, '2026-12-22');
    expect(t.range('2026-12-21', 1), isEmpty);
  });

  for (final width in [280.0, 390.0, 840.0]) {
    for (final dark in [true, false]) {
      testWidgets(
          'Педагоги: выбор, карточки и смена даты, ширина $width, тёмная тема $dark',
          (tester) async {
        tester.view.physicalSize = Size(width, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final today = dayKeyOf(nowInCollegeTzMs());
        final start = collegeMidnightMsOfDayKey(today) + 9 * 3600000;
        final row = RegExp('<tr class="занятие".*?</tr>', dotAll: true)
            .firstMatch(html)!
            .group(0)!;
        String lesson(int n) => row
            .replaceFirst('1797916800000', '${start + n * 6300000}')
            .replaceFirst('1797922500000', '${start + n * 6300000 + 5700000}')
            .replaceFirst('>3<span', '>${3 + n}<span');
        final client =
            _TeacherClient(html.replaceFirst(row, lesson(0) + lesson(1)));
        addTearDown(client.close);
        await tester.pumpWidget(ProviderScope(
            overrides: [
              scheduleClientProvider.overrideWithValue(client),
              connectivityProvider.overrideWith((ref) => Stream.value(true)),
              nowTickerProvider
                  .overrideWith((ref) => Stream.value(start + 1000)),
            ],
            child: MaterialApp(
                theme: dark ? AppTheme.dark() : AppTheme.light(),
                home: const TeachersScreen())));
        await tester.pumpAndSettle();
        expect(find.text('Абраменко Ю. В.'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'семенова');
        await tester.pumpAndSettle();
        expect(find.text('Абраменко Ю. В.'), findsNothing);
        await tester.tap(find.text('Семёнова-Лебедева А. С.'));
        await tester.pumpAndSettle();
        expect(find.byType(ScheduleScreen), findsOneWidget);
        expect(find.byType(LinearSegmentedControl<bool>), findsOneWidget);
        expect(find.text('Группа 18.09.24'), findsWidgets);
        expect(find.text('с/з'), findsWidgets);
        expect(find.byType(LessonCard), findsWidgets);
        expect(find.byType(BreakIndicator), findsOneWidget);
        await tester.tap(find.text('Физическая культура').first);
        await tester.pumpAndSettle();
        expect(find.text('Группа'), findsOneWidget);
        expect(find.text('18.09.24'), findsOneWidget);
        await tester.tap(find.text('Закрыть'));
        await tester.pumpAndSettle();
        final lessons = find
            .descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable))
            .first;
        await tester.scrollUntilVisible(find.text('До конца пары'), 150,
            scrollable: lessons);
        expect(find.text('До конца пары'), findsOneWidget);
        await tester.tap(find.byTooltip('Следующий день'));
        await tester.pumpAndSettle();
        expect(find.text('Занятий нет'), findsOneWidget);
        expect(find.text('Загрузить архивную неделю'), findsNothing);
        await tester.tap(find.text('Обновить'));
        await tester.pumpAndSettle();
        expect(client.loads, 2);
        await tester.tap(find.byTooltip('К текущему дню'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Неделя'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Следующая неделя'), findsOneWidget);
        await tester.tap(find.byTooltip('Следующая неделя'));
        await tester.pumpAndSettle();
        expect(find.text('На этой неделе пар нет.'), findsOneWidget);
        await tester.tap(find.text('Сменить'));
        await tester.pumpAndSettle();
        expect(find.text('семенова'), findsOneWidget);
        await tester.tap(find.byTooltip('Очистить поиск'));
        await tester.pumpAndSettle();
        expect(find.text('Абраменко Ю. В.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
