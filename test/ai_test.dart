import 'package:flutter_test/flutter_test.dart';
import 'package:nhtk_schedule/ai/local.dart';
import 'package:nhtk_schedule/core/tz.dart';
import 'package:nhtk_schedule/schedule/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Answers from the group schedule stay local', () async {
    ensureTimezones();
    final rules = await loadRules();
    final now = collegeMidnightMs(2026, 12, 22);
    Future<String?> ask(String q) => localAnswer(
        q,
        rules,
        '09.07.15р',
        ['09.07.16р'],
        (g) async => [
              Lesson(
                  startMs: now + 8 * 3600000,
                  endMs: now + 10 * 3600000,
                  subject: 'Алгоритмы $g',
                  rowHash: 'x',
                  rooms: const [RoomRef(name: '305')],
                  teachers: const [TeacherRef(name: 'Иванов И.')])
            ],
        () async => [],
        now);
    expect(await ask('Какие пары сегодня?'), contains('08:00'));
    expect(await ask('Кабинет 305'), contains('Иванов'));
    expect(await ask('Преподаватель Иванов'), contains('305'));
    expect(await ask('Расписание на завтра'), contains('нет подходящих'));
    expect(await ask('Сравни группы 09.07.15р и 09.07.16р'),
        contains('Алгоритмы 09.07.16р'));
    expect(await ask('Что изменилось?'), contains('журнале'));
    expect(await ask('Объясни параметры функции'), isNull);
    expect(await ask('Привет'), isNotNull);
  });

  test(
      'All Figma questions work locally with exact subject, next class and end time',
      () async {
    ensureTimezones();
    final rules = await loadRules();
    final now = collegeMidnightMs(2026, 12, 22);
    final rows = List.generate(
        3,
        (i) => Lesson(
            startMs: now + (8 + 2 * i) * 3600000,
            endMs: now + (10 + 2 * i) * 3600000,
            subject: ['Алгебра', 'Английский язык', 'Физика'][i],
            rowHash: i.toString(),
            rooms: [RoomRef(name: (301 + i).toString())]));
    Future<String?> ask(String text) => localAnswer(text, rules, '09.07.15р',
        [], (g) async => rows, () async => [], now + 9 * 3600000);
    for (final q in (rules['quick'] as List).cast<String>()) {
      expect(await ask(q), isNotEmpty);
    }
    expect(await ask('Когда освобожусь?'), contains('14:00'));
    expect(await ask('Когда освобожусь завтра?'), contains('нет подходящих'));
    expect(await ask('Какая пара дальше?'), contains('10:00'));
    expect(await ask('Какая пара дальше?'), isNot(contains('Алгебра')));
    expect(await ask('Где проходит английский?'), contains('302'));
    expect(await ask('Где проходит английский?'), isNot(contains('303')));
    expect(await ask('Объясни английский алфавит'), isNull);
  });
}
