import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/tz.dart';
import '../core/ru_dates.dart';
import '../schedule/models.dart';

typedef Rules = Map<String, dynamic>;
Future<Rules> loadRules() async =>
    jsonDecode(await rootBundle.loadString('assets/ai/rules.json')) as Rules;

String normalize(String text) => text.toLowerCase().replaceAll('ё', 'е').trim();
String clock(int ms) {
  final t = collegeTime(ms);
  return hhmm(t.hour, t.minute);
}

// Null is the only result eligible for cloud processing.
Future<String?> localAnswer(
    String question,
    Rules rules,
    String group,
    List<String> groups,
    Future<List<Lesson>> Function(String) lessons,
    Future<List<ChangeRecord>> Function() changes,
    int now,
    {Future<(String, List<Lesson>)?> Function(String)? teacherLookup}) async {
  final q = normalize(question);
  final words = q.split(RegExp('[^а-яa-z0-9]+'));
  final scheduleWord = (rules['words'] as List).any(words.contains);
  bool has(String key) => (rules[key] as List)
      .cast<String>()
      .any((word) => '$q '.contains(normalize(word)));
  String template(String key) => rules['templates'][key] as String;
  for (final item in rules['answers'] as List) {
    if ((item['keywords'] as List)
        .cast<String>()
        .any((k) => normalize(k) == q)) {
      return item['answer'] as String;
    }
  }
  final end = has('end');
  final names = q
      .split(RegExp('[^а-яa-z0-9.-]+'))
      .map((word) => word.replaceFirst(RegExp(r'\.+$'), ''))
      .toSet();
  final codes = {group, ...groups}
      .where((g) =>
          g.isNotEmpty &&
          names.contains(normalize(g)) &&
          (!RegExp(r'^\d{3}$').hasMatch(g) ||
              q.contains('групп') ||
              has('compare')))
      .toList();
  final codePattern = RegExp(r'\b\d{2}\.\d{2}\.\d{1,2}[а-яa-z0-9-]*');
  if (codePattern.allMatches(q).any((m) =>
      !RegExp(r"^\d{2}\.\d{2}\.20\d{2}$").hasMatch(m[0]!) &&
      !codes.any((c) => normalize(c) == m[0]))) {
    return template('unknown');
  }
  final compare = has('compare') &&
      (codes.isNotEmpty || q.contains('групп') || q.contains('расписан'));
  if (compare && codes.length == 1 && codes.first != group) {
    codes.insert(0, group);
  }
  if (compare && codes.length != 2 || codes.length > 2) {
    return template('compare');
  }
  if (has('changes') &&
      (scheduleWord ||
          has('schedule') ||
          q.startsWith('что ') ||
          q.startsWith('изменен') ||
          q.startsWith('замен'))) {
    if (codes.any((c) => c != group)) {
      return 'Журнал изменений доступен только для выбранной группы.';
    }
    final rows = await changes();
    return rows.isEmpty
        ? template('changes')
        : 'Изменения · $group\n\n${rows.take(8).map((c) => "${formatDateTimeCollege(c.lessonStartMs)} · ${c.oldText} → ${c.newText}").join("\n\n")}';
  }
  if (!end &&
      !scheduleWord &&
      !has('schedule') &&
      codes.isEmpty &&
      !RegExp(r'^(где |кто вед|когда пара|\d{3}$)').hasMatch(q)) {
    return null;
  }
  final today = dayKeyOf(now);
  final date = RegExp(r'\b(\d{1,2})\.(\d{1,2})(?:\.(\d{4}))?\b')
      .firstMatch(codes.fold(q, (s, g) => s.replaceAll(normalize(g), '')));
  final day = date == null
      ? dayKeyPlus(
          today,
          q.contains('послезавтра')
              ? 2
              : has('tomorrow')
                  ? 1
                  : 0)
      : '${date[3] ?? today.substring(0, 4)}-${date[2]!.padLeft(2, "0")}-${date[1]!.padLeft(2, "0")}';
  final room = RegExp(r'(?:^|\s)(\d{3})(?:\s|[?!.]|$)').firstMatch(q)?[1];
  final subject = (rules['subjects'] as Map)
      .values
      .map((v) => (v as List).cast<String>())
      .where((keys) => keys.any(q.contains))
      .firstOrNull;
  final teacher =
      RegExp(r'(?:преподавател[ья]|педагог|учитель|где)\s+([а-я-]{3,})')
          .firstMatch(q)?[1];
  final search = subject == null &&
      teacher != null &&
      ![
        'пара',
        'будет',
        'занятие',
        'аудитория',
        'кабинет',
        'сегодня',
        'завтра',
        'проходит',
        'ведет'
      ].contains(teacher);
  final next = has('next');
  final current = has('now') && !next;
  final directory =
      search && codes.isEmpty && teacherLookup != null && !q.startsWith('где ')
          ? await teacherLookup(teacher)
          : null;
  final span = (search || room != null || next || subject != null) &&
      !current &&
      !end &&
      date == null &&
      !has('tomorrow') &&
      !q.contains('сегодня');
  final output = <String>[];
  for (final code in codes.isEmpty ? [directory?.$1 ?? group] : codes) {
    final rows = (directory?.$2 ?? await lessons(code))
        .where((l) =>
            (span ? l.dayKey.compareTo(today) >= 0 : l.dayKey == day) &&
            (!next || l.startMs > now) &&
            (!current || l.startMs <= now && now < l.endMs) &&
            (subject == null || subject.any(normalize(l.subject).contains)) &&
            (room == null ||
                l.roomsText.split(RegExp('[^0-9]+')).contains(room)) &&
            (directory != null ||
                !search ||
                normalize(l.teachersText).contains(teacher) ||
                normalize(l.subject).contains(teacher)))
        .toList()
      ..sort((a, b) => a.startMs.compareTo(b.startMs));
    if (end && rows.isNotEmpty) {
      final finish = rows.map((l) => l.endMs).reduce((a, b) => a > b ? a : b);
      output.add('$code · $day\n\n${template("end")} ${clock(finish)}.');
      continue;
    }
    final lines = rows
        .where((l) => !next || l.startMs == rows.first.startMs)
        .take(10)
        .map((l) => [
              if (span) l.dayKey,
              '${clock(l.startMs)}–${clock(l.endMs)}',
              l.subject,
              if (directory != null && l.groupName != null) l.groupName!,
              if (l.roomsText.isNotEmpty) 'ауд. ${l.roomsText}',
              if (l.teachersText.isNotEmpty) l.teachersText
            ].join(' · '));
    output.add(
        '$code${span ? "" : " · $day"}\n\n${lines.isEmpty ? template(current ? "noCurrent" : subject != null ? "englishMissing" : "missing") : lines.join("\n\n")}');
  }
  return '${template("source")}\n\n${output.join("\n\n")}';
}
