import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nhtk_schedule/core/countdown.dart';
import 'package:nhtk_schedule/core/tz.dart';
import 'package:nhtk_schedule/schedule/models.dart';
import 'package:nhtk_schedule/ui/responsive.dart';
import 'package:nhtk_schedule/ui/widgets/break_indicator.dart';

void main() {
  setUpAll(ensureTimezones);

  List<Lesson> buildDayLessons() {
    // 1 пара: 08:30–10:05 (Asia/Novosibirsk = UTC+7 -> 01:30–03:05 UTC)
    final p1Start = DateTime.utc(2026, 12, 8, 1, 30).millisecondsSinceEpoch;
    final p1End = DateTime.utc(2026, 12, 8, 3, 5).millisecondsSinceEpoch;
    // Перемена 10 мин: 10:05–10:15 (03:05–03:15 UTC)
    // 2 пара: 10:15–11:50 (03:15–04:50 UTC)
    final p2Start = DateTime.utc(2026, 12, 8, 3, 15).millisecondsSinceEpoch;
    final p2End = DateTime.utc(2026, 12, 8, 4, 50).millisecondsSinceEpoch;

    return [
      Lesson(
        startMs: p1Start,
        endMs: p1End,
        pairNo: 1,
        timeText: '8:30–10:05',
        subject:
            'МДК 02.01 Управление качеством и автоматизированные системы химического производства',
        rooms: const [
          RoomRef(name: '110 (лаб. корпус)'),
          RoomRef(name: '215а'),
        ],
        teachers: const [
          TeacherRef(name: 'Иванова Елена Сергеевна'),
          TeacherRef(name: 'Петров А.В.'),
        ],
        markers: const ['1 п/г', 'практика'],
        rowHash: 'test-hash-1',
      ),
      Lesson(
        startMs: p2Start,
        endMs: p2End,
        pairNo: 2,
        timeText: '10:15–11:50',
        subject: 'Физическая и коллоидная химия',
        rooms: const [RoomRef(name: '304')],
        teachers: const [TeacherRef(name: 'Сидорова М.И.')],
        rowHash: 'test-hash-2',
      ),
    ];
  }

  group('Таймеры конца пары и перемены (resolveDayTimerStatus)', () {
    test('определяет идущую пару и оставшиеся часы/минуты до конца', () {
      final lessons = buildDayLessons();
      // Через 20 минут после начала 1-й пары (осталось 1 ч 15 мин)
      final nowMs = lessons[0].startMs + 20 * 60 * 1000;
      final status = resolveDayTimerStatus(lessons, nowMs);

      expect(status.phase, DayTimerPhase.inLesson);
      expect(status.currentLesson?.pairNo, 1);
      expect(status.nextLesson?.pairNo, 2);
      expect(status.nextBreakAfterCurrentMs, 10 * 60 * 1000);
      expect(hoursMinutesLeft(nowMs, lessons[0].endMs), '1 ч 15 мин');
    });

    test('определяет перемену между парами и оставшееся время перемены', () {
      final lessons = buildDayLessons();
      // Через 2 минуты после окончания 1-й пары (перемена ещё 8 мин)
      final nowMs = lessons[0].endMs + 2 * 60 * 1000;
      final status = resolveDayTimerStatus(lessons, nowMs);

      expect(status.phase, DayTimerPhase.onBreak);
      expect(status.previousLesson?.pairNo, 1);
      expect(status.nextLesson?.pairNo, 2);
      expect(status.breakTotalMs, 10 * 60 * 1000);
      expect(hoursMinutesLeft(nowMs, lessons[1].startMs), '8 мин');
    });
  });

  for (final size in const [
    Size(280, 640), // очень узкий экран / складной внешний дисплей
    Size(320, 640), // компактный телефон
    Size(390, 844), // обычный смартфон
    Size(720, 540), // альбомная ориентация / раскладушка
    Size(1024, 768), // планшет
  ]) {
    testWidgets(
      'Карточки пар и индикатор перемены без переполнения при ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final lessons = buildDayLessons();
        final duringBreakMs = lessons[0].endMs + 3 * 60 * 1000;
        late ScreenLayout captured;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  captured = ScreenLayout.of(context);
                  return ResponsiveBody(
                    child: ListView(
                      children: buildDayLessonWidgetsWithBreaks(
                        lessons: lessons,
                        nowMs: duringBreakMs,
                        highlightNextStartMs: lessons[1].startMs,
                        onTapLesson: (_) {},
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.textContaining('Сейчас перемена'), findsOneWidget);
        expect(find.textContaining('7 мин'), findsWidgets);
        expect(tester.takeException(), isNull);

        if (size.width < 360) {
          expect(captured.isCompact, isTrue);
        } else if (size.width >= 700) {
          expect(captured.useNavigationRail, isTrue);
        }
      },
    );
  }
}
