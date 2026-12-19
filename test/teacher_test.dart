import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhtk_schedule/schedule/schedule_parser.dart';

void main() {
  test('Ссылки на преподавателей сохраняют пробелы в адресе сайта', () {
    final teacher = ScheduleParser.parseTeacherList(
      '<p class="преподаватель"><a href="Иванов&nbsp;И.&nbsp;И..html#заголовок">'
      'Иванов&nbsp;И.&nbsp;И.</a></p><a href="https://example.org/a.html">X</a>',
    ).single;
    expect(teacher.name, 'Иванов И. И.');
    expect(teacher.link, contains('%C2%A0'));
  });

  test('Страница преподавателя с пустым заголовком номера пары', () {
    final lesson = ScheduleParser.parseTeacherPage(
            File('test/fixtures/teacher.html').readAsStringSync())
        .single;
    expect(lesson.pairNo, 3);
    expect(lesson.timeLabel(), '12:20–13:55');
    expect(lesson.groupName, '18.09.24');
    expect(lesson.subject, 'Физическая культура');
    expect(lesson.roomsText, 'с/з');
    expect(lesson.dayKey, '2026-12-22');
  });
}
