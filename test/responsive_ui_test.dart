import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nhtk_schedule/core/tz.dart';
import 'package:nhtk_schedule/schedule/models.dart';
import 'package:nhtk_schedule/ui/responsive.dart';
import 'package:nhtk_schedule/ui/widgets/lesson_card.dart';

void main() {
  setUpAll(ensureTimezones);

  Lesson buildLongLesson() {
    return Lesson(
      startMs: DateTime.utc(2026, 12, 8, 1, 30).millisecondsSinceEpoch,
      endMs: DateTime.utc(2026, 12, 8, 3, 5).millisecondsSinceEpoch,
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
    );
  }

  for (final size in const [
    Size(280, 640), // очень узкий экран / складной внешний дисплей
    Size(320, 640), // компактный телефон
    Size(390, 844), // обычный смартфон
    Size(720, 540), // альбомная ориентация / раскладушка
    Size(1024, 768), // планшет
  ]) {
    testWidgets(
      'LessonCard и ResponsiveBody без переполнения при ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final lesson = buildLongLesson();
        late ScreenLayout captured;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  captured = ScreenLayout.of(context);
                  return ResponsiveBody(
                    child: ListView(
                      children: [
                        LessonCard(
                          lesson: lesson,
                          nowMs: lesson.startMs - 15 * 60 * 1000,
                          isNext: true,
                        ),
                        LessonCard(
                          lesson: lesson,
                          nowMs: lesson.startMs + 10 * 60 * 1000,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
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
