import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nhtk_schedule/core/countdown.dart';
import 'package:nhtk_schedule/core/tz.dart';
import 'package:nhtk_schedule/providers.dart';
import 'package:nhtk_schedule/schedule/models.dart';
import 'package:nhtk_schedule/ui/lucide_icons.dart';
import 'package:nhtk_schedule/ui/responsive.dart';
import 'package:nhtk_schedule/ui/screens/home_screen.dart';
import 'package:nhtk_schedule/ui/theme.dart';
import 'package:nhtk_schedule/ui/widgets/break_indicator.dart';
import 'package:nhtk_schedule/ui/widgets/lesson_details.dart';

class _TestGroupController extends GroupController {
  @override
  Future<String?> build() async => '221';
}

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

  group('Дизайн-система НХТК (палитра и типографика Manrope)', () {
    test('проверяет точные цвета палитры и шрифт Manrope', () {
      final dark = AppTheme.dark(platform: TargetPlatform.android);
      const palette = LinearPalette.dark;

      expect(palette.background, const Color(0xFF17181F));
      expect(palette.surface, const Color(0xFF242830));
      expect(palette.elevatedSurface, const Color(0xFF303541));
      expect(palette.textPrimary, const Color(0xFFF5F5FF));
      expect(palette.textSecondary, const Color(0xFFBFC2D0));
      expect(palette.accent, const Color(0xFFC4CAFF));

      expect(dark.scaffoldBackgroundColor, const Color(0xFF17181F));
      expect(dark.colorScheme.primary, const Color(0xFFC4CAFF));
      expect(dark.textTheme.bodyMedium?.fontFamily, 'Manrope');
      expect(dark.cardTheme.elevation, 0);
    });
  });

  test(
      'iOS and Android use the same Figma colors and native platform transitions',
      () {
    final ios = AppTheme.dark(platform: TargetPlatform.iOS);
    final android = AppTheme.dark(platform: TargetPlatform.android);
    expect(ios.scaffoldBackgroundColor, const Color(0xFF17181F));
    expect(LinearPalette.light.surface, const Color(0xFFE9EDF7));
    expect(LinearPalette.dark.accentSubtle, const Color(0xFF303D69));
    expect(ios.colorScheme.primary, const Color(0xFFC4CAFF));
    expect(android.colorScheme.primary, const Color(0xFFC4CAFF));
    expect(ios.platform, TargetPlatform.iOS);
    // Platform transitions come from this SDK, not a version-specific iOS class.
    expect(ios.pageTransitionsTheme.builders[TargetPlatform.iOS], isNotNull);
    expect(android.pageTransitionsTheme.builders[TargetPlatform.android],
        isNotNull);
    expect(AppTheme.light(platform: TargetPlatform.android).colorScheme.primary,
        const Color(0xFF4056B4));
  });

  group('Таймеры конца пары и перемены (resolveDayTimerStatus)', () {
    test('определяет идущую пару и оставшиеся часы/минуты до конца', () {
      final lessons = buildDayLessons();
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
    Size(280, 640),
    Size(320, 640),
    Size(390, 844),
    Size(720, 540),
    Size(1024, 768),
  ]) {
    testWidgets(
      'Карточки пар и индикатор перемены в теме Linear без переполнения при ${size.width.toInt()}x${size.height.toInt()}',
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
            theme: AppTheme.dark(),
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
                        onTapLesson: (l) => showLessonDetails(context, l),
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

  testWidgets(
    'Главный экран Linear: выровненная иконка Lucide в header, компактная строка группы и диалог деталей пары',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final lessons = buildDayLessons();
      final duringLessonMs = lessons[0].startMs + 15 * 60 * 1000;
      final dayKey = dayKeyOf(duringLessonMs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            selectedGroupProvider.overrideWith(_TestGroupController.new),
            nowTickerProvider
                .overrideWith((ref) => Stream.value(duringLessonMs)),
            connectivityProvider.overrideWith((ref) => Stream.value(true)),
            dayLessonsProvider(('221', dayKey))
                .overrideWith((ref) => Stream.value(lessons)),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final titleFinder = find.text('Доброе утро!');
      final syncIconFinder = find.byIcon(LucideIcons.refreshCw);
      expect(titleFinder, findsOneWidget);
      expect(syncIconFinder, findsOneWidget);

      final titleCenter = tester.getCenter(titleFinder);
      final syncCenter = tester.getCenter(syncIconFinder);
      expect(syncCenter.dx, greaterThan(titleCenter.dx));
      expect((titleCenter.dy - syncCenter.dy).abs(), lessThan(24));

      expect(find.text('Сейчас'), findsOneWidget);
      final groupRect = tester.getRect(find.text('Моя группа'));
      expect(groupRect.top, greaterThan(tester.getBottomLeft(titleFinder).dy));
      expect(groupRect.bottom,
          lessThan(tester.getTopLeft(find.text('Сейчас')).dy));
      expect(find.text('221'), findsOneWidget);
      expect(find.text('Дальше сегодня'), findsOneWidget);
      expect(find.textContaining('неделя'), findsNothing);
      expect(find.textContaining('Расписание занятий'), findsNothing);
      expect(find.text('Синхронизация расписания'), findsNothing);
      expect(find.text('Проверить обновления'), findsNothing);
      expect(find.text('Обновление приложения'), findsNothing);

      // Проверяем открытие и закрытие диалогового окна деталей пары
      await tester.ensureVisible(find.text('Физическая и коллоидная химия'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Физическая и коллоидная химия'));
      await tester.pumpAndSettle();
      expect(find.text('Пара № 2'), findsOneWidget);
      expect(find.text('Закрыть'), findsOneWidget);

      await tester.tap(find.text('Закрыть'));
      await tester.pumpAndSettle();
      expect(find.text('Пара № 2'), findsNothing);

      expect(tester.takeException(), isNull);
    },
  );
}
