/// Тесты парсера расписания на реальных страницах сайта колледжа
/// (фикстуры — сохранённые живые страницы, не выдуманные данные).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:nhtk_schedule/core/constants.dart';
import 'package:nhtk_schedule/core/network/idna.dart';
import 'package:nhtk_schedule/core/tz.dart';
import 'package:nhtk_schedule/schedule/models.dart';
import 'package:nhtk_schedule/schedule/schedule_parser.dart';
import 'package:nhtk_schedule/storage/sync_service.dart';

String _fixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

void main() {
  setUp(() {
    ensureTimezones();
  });

  group('parseGroupList — список групп со страницы «Группы»', () {
    test('возвращает реальный список групп', () {
      final html = _fixture('gruppy.html');
      final groups = ScheduleParser.parseGroupList(html);
      expect(groups, isNotEmpty);
      expect(groups.length, greaterThan(50));
      expect(groups, contains('18.12.131'));
      expect(groups, contains('09.07.13п1'));
      expect(groups, contains('38.01.44з'));
      // Все коди уникальны
      expect(groups.toSet().length, groups.length);
    });
  });

  group('parsePeriodTitle — период расписания', () {
    test('разбирает заголовок текущего периода', () {
      final html = _fixture('index.html');
      final period = ScheduleParser.parsePeriodTitle(html);
      expect(period, isNotNull);
      expect(period!.title, startsWith('Расписание занятий'));
      expect(period.start, isNotNull);
      expect(period.end, isNotNull);
      // Период 30.11.2026 — 26.12.2026
      expect(period.start!.day, 30);
      expect(period.start!.month, 11);
      expect(period.start!.year, 2026);
      expect(period.end!.day, 26);
      expect(period.end!.month, 12);
    });

    test('разбирает заголовок периода на стыке двух лет', () {
      const title =
          'Расписание занятий 7 декабря 2026 г. — 10 марта 2027 г.';
      final start = ScheduleParser.parsePeriodStartFromText(title);
      final end = ScheduleParser.parsePeriodEndFromText(title);
      expect(start, DateTime(2026, 12, 7));
      expect(end, DateTime(2027, 3, 10));
    });
  });

  group('IDNA / Punycode — корректная работа в любых сетях', () {
    test('scheduleBaseUrl содержит валидный ASCII Punycode хост', () {
      final uri = Uri.parse(AppConstants.scheduleBaseUrl);
      expect(uri.host, 'xn--80aapkb3algkc.xn--j1afpl.xn--p1ai');
      expect(uri.host.codeUnits.every((c) => c < 0x80), isTrue);
    });

    test('преобразует кириллический домен и percent-encoded хост в Punycode', () {
      expect(
        domainToAscii('расписание.нхтк.рф'),
        'xn--80aapkb3algkc.xn--j1afpl.xn--p1ai',
      );
      final rawDartUri = Uri.parse(
        'https://расписание.нхтк.рф/%D0%B3%D1%80%D1%83%D0%BF%D0%BF%D1%8B.html',
      );
      final normalized = normalizeUri(rawDartUri);
      expect(normalized.host, 'xn--80aapkb3algkc.xn--j1afpl.xn--p1ai');
      expect(normalized.path, '/%D0%B3%D1%80%D1%83%D0%BF%D0%BF%D1%8B.html');
    });
  });

  group('parseGroupPage — расписание группы 18.12.131', () {
    late final List<Lesson> lessons;

    setUpAll(() {
      lessons = ScheduleParser.parseGroupPage(_fixture('group_18.12.131.html'));
    });

    test('находит занятия и не содержит мягких переносов', () {
      expect(lessons, isNotEmpty);
      for (final l in lessons) {
        expect(l.subject.contains('\u00AD'), isFalse,
            reason: 'мягкие переносы должны быть удалены');
        expect(l.subject, isNotEmpty);
      }
    });

    test('первая пара понедельника разобрана верно', () {
      // Понедельник 30.11.2026, пара 1, 8:30–10:05
      final first = lessons.first;
      expect(first.startMs, 1796002200000);
      expect(first.endMs, 1796007900000);
      expect(first.pairNo, 1);
      expect(first.dayKey, '2026-11-30');
      expect(first.subject, contains('Титриметрические'));
      expect(first.teachers.map((t) => t.name), contains('Преподаватель 1'));
      expect(first.rooms.map((r) => r.name), contains('дист'));
      expect(first.subjectLink, contains('do.nhtk-edu.ru/course/view.php'));
    });

    test('несколько преподавателей и аудиторий', () {
      // Четверг: «Выполнение работ…» — два преподавателя, ауд. 501, 502
      final multi = lessons.where((l) => l.teachers.length >= 2).toList();
      expect(multi, isNotEmpty);
      final lesson = multi.first;
      expect(lesson.teachers.map((t) => t.name),
          containsAll(['Преподаватель 6', 'Преподаватель 7']));
      expect(lesson.rooms.map((r) => r.name), containsAll(['501', '502']));
    });

    test('пометки подгрупп извлечены из названия', () {
      final withMarker = lessons
          .where((l) => l.markers.any((m) => m.endsWith('п/г')))
          .toList();
      expect(withMarker, isNotEmpty);
      // Название не содержит саму пометку
      final subject = withMarker.first.subject;
      expect(RegExp(r'\d\s*п/г').hasMatch(subject), isFalse);
    });

    test('дни без занятий отсутствуют, занятия отсортированы', () {
      final dayKeys = lessons.map((l) => l.dayKey).toSet().toList();
      // Воскресенье отсутствует в неделе 30.11–05.12
      expect(dayKeys.contains('2026-12-06'), isFalse);
      for (var i = 1; i < lessons.length; i++) {
        expect(lessons[i].startMs,
            greaterThanOrEqualTo(lessons[i - 1].startMs));
      }
    });
  });

  group('архивная неделя', () {
    test('страница группы из архива разбирается', () {
      final lessons =
          ScheduleParser.parseGroupPage(_fixture('archive_week.html'));
      // Неделя 23–29.11.2026: занятия должны быть в этом диапазоне
      expect(lessons, isNotEmpty);
      for (final l in lessons) {
        expect(l.dayKey.compareTo('2026-11-23'), greaterThanOrEqualTo(0));
        expect(l.dayKey.compareTo('2026-11-29'), lessThanOrEqualTo(0));
      }
    });

    test('индекс архива содержит ссылки на недели', () {
      final weeks = ScheduleParser.parseArchiveWeeks(_fixture('archive_index.html'));
      expect(weeks, isNotEmpty);
      expect(weeks.first, matches(RegExp(r'\d{2}\.\d{2}\.\d{4}—\d{2}\.\d{2}\.\d{4}')));
    });
  });

  group('дифф расписания', () {
    Lesson lesson({
      required int start,
      int end = 0,
      String subject = 'Предмет',
      String room = '110',
      String teacher = 'Иванов И. И.',
    }) {
      final startMs = start;
      final endMs = end == 0 ? start + 90 * 60000 : end;
      return Lesson(
        startMs: startMs,
        endMs: endMs,
        pairNo: 1,
        timeText: '8:30–10:05',
        subject: subject,
        markers: const [],
        teachers: [TeacherRef(name: teacher)],
        rooms: [RoomRef(name: room)],
        rowHash: 'h-$startMs-$endMs-$subject-$room-$teacher',
      );
    }

    test('не находит изменений при идентичных данных', () {
      final a = [lesson(start: 1000), lesson(start: 2000, subject: 'Другой')];
      final changes = diffLessons(a, a, 5000);
      expect(changes, isEmpty);
    });

    test('определяет добавление и отмену', () {
      final old = [lesson(start: 1000), lesson(start: 2000)];
      final newL = [lesson(start: 1000)];
      final changes = diffLessons(old, newL, 5000);
      expect(changes.any((c) => c.kind == ChangeKind.removed), isTrue);
      expect(changes.any((c) => c.kind == ChangeKind.added), isFalse);
    });

    test('определяет изменение аудитории', () {
      final old = [lesson(start: 1000, room: '110')];
      final newL = [lesson(start: 1000, room: '205')];
      final changes = diffLessons(old, newL, 5000);
      expect(changes.map((c) => c.kind), contains(ChangeKind.roomChanged));
    });

    test('определяет изменение времени занятия', () {
      final old = [lesson(start: 1000, room: '110')];
      final newL = [lesson(start: 3000, room: '110')];
      final changes = diffLessons(old, newL, 5000);
      expect(changes.map((c) => c.kind), contains(ChangeKind.timeChanged));
    });
  });
}
