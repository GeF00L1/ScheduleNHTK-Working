/// Парсер реальных страниц сайта расписания колледжа (расписание.нхтк.рф).
///
/// Разметка подтверждена по живым страницам:
///  - таблица `table.расписание`;
///  - дни: `tr.дата > div.день-недели[data-id]` (метка полночи, epoch ms);
///  - занятия: `tr.занятие[data-время='[начало,конец]']` (epoch ms);
///  - предмет: `td > a.мудл` (ссылка на курс Moodle), пометки в `span.без-переносов`;
///  - преподаватели: ссылки вида `Фамилия И. О..html`;
///  - аудитории: ссылки вида `110.html`, `дист.html`.
library;

import 'package:crypto/crypto.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../core/constants.dart';
import '../core/network/idna.dart';
import '../core/ru_dates.dart';
import 'models.dart';

class ScheduleParser {
  ScheduleParser._();

  /// Убирает мягкие переносы (U+00AD) и нормализует пробелы.
  static String cleanText(String? raw) {
    if (raw == null) return '';
    var s = raw.replaceAll('\u00AD', '');
    s = s.replaceAll('\u00A0', ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim();
  }

  /// Похоже ли слово на пометку («2 п/г», «к/п», «с/з» и т. п.).
  static bool _isMarker(String token) {
    if (token.isEmpty || token.length > 8) return false;
    final lower = token.toLowerCase();
    if (RegExp(r'^\d+\s*п/г$').hasMatch(lower)) return true;
    if (RegExp(r'^[а-яё]{1,2}/[а-яё]{1,3}$').hasMatch(lower)) return true;
    return false;
  }

  static String _hashRow({
    required int startMs,
    required int endMs,
    required int? pairNo,
    required String? timeText,
    required String subject,
    required List<String> markers,
    required String teachers,
    required String rooms,
  }) {
    final src =
        '$startMs|$endMs|$pairNo|$timeText|$subject|${markers.join(';')}|$teachers|$rooms';
    return sha1.convert(src.codeUnits).toString().substring(0, 20);
  }

  static String? _absolutize(String? href) {
    if (href == null || href.isEmpty) return null;
    if (href.startsWith('http://') || href.startsWith('https://')) {
      return normalizeUrlString(href);
    }
    if (href.startsWith('/')) return AppConstants.scheduleBaseUrl + href;
    return '${AppConstants.scheduleBaseUrl}/$href';
  }

  /// Извлечение пар «имя + ссылка» из ячейки (преподаватели/аудитории).
  static List<T> _extractRefs<T>(
    Element cell,
    T Function(String name, String? link) factory,
  ) {
    final anchors = cell.querySelectorAll('a');
    final result = <T>[];
    if (anchors.isEmpty) {
      final text = cleanText(cell.text);
      if (text.isNotEmpty) result.add(factory(text, null));
      return result;
    }
    for (final a in anchors) {
      final name = cleanText(a.text);
      if (name.isEmpty) continue;
      result.add(factory(name, _absolutize(a.attributes['href'])));
    }
    return result;
  }

  /// Разбор страницы конкретной группы (например, `18.12.131.html`).
  static List<Lesson> parseGroupPage(String html) {
    final doc = html_parser.parse(html);
    final table = doc.querySelector('table.расписание');
    if (table == null) return const [];

    final lessons = <Lesson>[];

    for (final tr in table.querySelectorAll('tr')) {
      final cls = tr.className;

      if (cls.contains('дата') && !cls.contains('занятие')) {
        continue;
      }

      if (!cls.contains('занятие')) continue;

      final dataVremya = tr.attributes['data-время'];
      int? startMs;
      int? endMs;
      if (dataVremya != null) {
        final nums = RegExp(r'-?\d+')
            .allMatches(dataVremya)
            .map((m) => int.parse(m.group(0)!))
            .toList();
        if (nums.length >= 2) {
          startMs = nums[0];
          endMs = nums[1];
        }
      }
      if (startMs == null || endMs == null) continue;

      final tds = tr.querySelectorAll('td');
      if (tds.length < 5) continue;

      // Пара № и подсказка времени
      int? pairNo;
      final pairDiv = tds[0].querySelector('div.пара');
      if (pairDiv != null) {
        // цифры в текстовом узле без подсказки времени
        final ownText = pairDiv.nodes
            .where((n) => n.nodeType == Node.TEXT_NODE)
            .map((n) => n.text ?? '')
            .join();
        final m = RegExp(r'(\d+)').firstMatch(ownText) ??
            RegExp(r'(\d+)').firstMatch(cleanText(pairDiv.text));
        if (m != null) pairNo = int.tryParse(m.group(1)!);
      }

      // Время
      final timeSpan = tds[1].querySelector('span.время-пары');
      final timeText = cleanText(timeSpan?.text);

      // Предмет + пометки
      final subjCell = tds[2];
      final subjAnchor =
          subjCell.querySelector('a.мудл') ?? subjCell.querySelector('a');
      final markers = <String>[];
      for (final span in subjCell.querySelectorAll('span.без-переносов')) {
        final token = cleanText(span.text);
        if (_isMarker(token)) markers.add(token);
      }
      String subjectRaw;
      String? subjectLink;
      if (subjAnchor != null) {
        subjectRaw = subjAnchor.text;
        subjectLink = subjAnchor.attributes['href'];
      } else {
        subjectRaw = subjCell.text;
      }
      var subject = cleanText(subjectRaw);
      for (final mk in markers) {
        subject = subject.replaceFirst(mk, ' ');
      }
      subject = cleanText(subject);

      // Преподаватели и аудитории
      final teachers =
          _extractRefs<TeacherRef>(tds[3], (n, l) => TeacherRef(name: n, link: l));
      final rooms =
          _extractRefs<RoomRef>(tds[4], (n, l) => RoomRef(name: n, link: l));

      lessons.add(Lesson(
        startMs: startMs,
        endMs: endMs,
        pairNo: pairNo,
        timeText: timeText.isEmpty ? null : timeText,
        subject: subject,
        subjectLink: subjectLink,
        markers: List.unmodifiable(markers),
        teachers: List.unmodifiable(teachers),
        rooms: List.unmodifiable(rooms),
        rowHash: _hashRow(
          startMs: startMs,
          endMs: endMs,
          pairNo: pairNo,
          timeText: timeText,
          subject: subject,
          markers: markers,
          teachers: teachers.map((t) => t.name).join(','),
          rooms: rooms.map((r) => r.name).join(','),
        ),
      ));
    }
    return lessons;
  }

  /// Список преподавателей из страницы сайта `/преподаватели.html`.
  static List<TeacherRef> parseTeacherList(String html) {
    final doc = html_parser.parse(html);
    final byPath = <String, TeacherRef>{};
    for (final anchor in doc.querySelectorAll('a[href]')) {
      final name = cleanText(anchor.text);
      final href = anchor.attributes['href'] ?? '';
      if (name.isEmpty || !RegExp(r'\.html(?:#.*)?$', caseSensitive: false).hasMatch(href)) {
        continue;
      }
      final link = _absolutize(href);
      if (link == null) continue;
      final uri = Uri.tryParse(link);
      if (uri == null || uri.host != Uri.parse(AppConstants.scheduleBaseUrl).host) continue;
      byPath[uri.path] = TeacherRef(name: name, link: uri.toString());
    }
    final result = byPath.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return result;
  }

  /// Разбирает преподавательскую таблицу по названиям колонок, не полагаясь на их порядок.
  static List<Lesson> parseTeacherPage(String html) {
    final doc = html_parser.parse(html);
    final table = doc.querySelector('table.расписание');
    if (table == null) return const [];
    Element? header;
    for (final row in table.querySelectorAll('tr')) {
      if (row.className.contains('заголовки')) {
        header = row;
        break;
      }
    }
    if (header == null) return const [];
    final labels = header.querySelectorAll('th, td')
        .map((cell) => cleanText(cell.text).toLowerCase())
        .toList();
    int column(RegExp pattern) => labels.indexWhere(pattern.hasMatch);
    final pairColumn = header.querySelectorAll('th, td').indexWhere((cell) =>
        cleanText(cell.text).toLowerCase().contains('пара') ||
        cell.querySelector('.пара-заголовок') != null);
    final timeColumn = column(RegExp(r'время'));
    final groupColumn = column(RegExp(r'групп'));
    final subjectColumn = column(RegExp(r'предмет'));
    final roomColumn = column(RegExp(r'ауд'));
    final columns = [pairColumn, timeColumn, groupColumn, subjectColumn, roomColumn];
    if (columns.any((index) => index < 0)) return const [];

    final lessons = <Lesson>[];
    for (final row in table.querySelectorAll('tr.занятие')) {
      final cells = row.querySelectorAll('td');
      if (columns.any((index) => index >= cells.length)) continue;
      final dataTime = row.attributes['data-время'] ?? '';
      final numbers = RegExp(r'-?\d+')
          .allMatches(dataTime)
          .map((match) => int.tryParse(match.group(0)!))
          .whereType<int>()
          .toList();
      if (numbers.length < 2) continue;

      final pairCell = cells[pairColumn];
      final pairDiv = pairCell.querySelector('div.пара');
      final pairOwnText = pairDiv?.nodes
              .where((node) => node.nodeType == Node.TEXT_NODE)
              .map((node) => node.text ?? '')
              .join() ??
          cleanText(pairCell.text);
      final pairMatch = RegExp(r'\d+').firstMatch(pairOwnText) ??
          (pairDiv == null ? null : RegExp(r'\d+').firstMatch(cleanText(pairDiv.text)));
      final pairNo = pairMatch == null ? null : int.tryParse(pairMatch.group(0)!);

      final timeCell = cells[timeColumn];
      final timeText = cleanText(timeCell.querySelector('span.время-пары')?.text ?? timeCell.text);
      final groupName = cleanText(cells[groupColumn].text);
      final subjectCell = cells[subjectColumn];
      final subjectAnchor = subjectCell.querySelector('a.мудл') ?? subjectCell.querySelector('a');
      final markers = <String>[];
      for (final span in subjectCell.querySelectorAll('span.без-переносов')) {
        final marker = cleanText(span.text);
        if (_isMarker(marker)) markers.add(marker);
      }
      var subject = cleanText(subjectAnchor?.text ?? subjectCell.text);
      for (final marker in markers) {
        subject = subject.replaceFirst(marker, ' ');
      }
      subject = cleanText(subject);
      final rooms = _extractRefs<RoomRef>(
        cells[roomColumn],
        (name, link) => RoomRef(name: name, link: link),
      );

      lessons.add(Lesson(
        startMs: numbers[0],
        endMs: numbers[1],
        pairNo: pairNo,
        timeText: timeText.isEmpty ? null : timeText,
        subject: subject,
        subjectLink: subjectAnchor?.attributes['href'],
        groupName: groupName,
        markers: List.unmodifiable(markers),
        rooms: List.unmodifiable(rooms),
        rowHash: _hashRow(
          startMs: numbers[0],
          endMs: numbers[1],
          pairNo: pairNo,
          timeText: timeText,
          subject: subject,
          markers: markers,
          teachers: '',
          rooms: rooms.map((room) => room.name).join(','),
        ),
      ));
    }
    return lessons;
  }

  /// Список групп со страницы `группы.html`.
  static List<String> parseGroupList(String html) {
    final doc = html_parser.parse(html);
    final codes = <String>[];
    final anchors = doc.querySelectorAll('div.колонки-группы p a');
    if (anchors.isNotEmpty) {
      for (final a in anchors) {
        final code = cleanText(a.text);
        if (code.isNotEmpty) codes.add(code);
      }
    } else {
      // запасной вариант: любые ссылки вида <код>.html#заголовок
      final pattern = RegExp(r'^[^/]+\.html#');
      for (final a in doc.querySelectorAll('a')) {
        final href = a.attributes['href'] ?? '';
        final text = cleanText(a.text);
        if (pattern.hasMatch(href) && text.isNotEmpty) codes.add(text);
      }
    }
    return codes;
  }

  /// Заголовок периода с главной страницы, например
  /// «Расписание занятий 30 ноября — 26 декабря 2026 г.».
  static PeriodInfo? parsePeriodTitle(String html) {
    final doc = html_parser.parse(html);
    for (final h1 in doc.querySelectorAll('h1')) {
      final text = cleanText(h1.text);
      if (text.startsWith('Расписание занятий')) {
        return PeriodInfo(
          title: text,
          start: parsePeriodStartFromText(text),
          end: parsePeriodEndFromText(text),
        );
      }
    }
    return null;
  }

  /// Разбор начала периода из текста заголовка.
  static DateTime? parsePeriodStartFromText(String title) =>
      _parsePeriodStart(title);

  /// Разбор конца периода из текста заголовка.
  static DateTime? parsePeriodEndFromText(String title) =>
      _parsePeriodEnd(title);

  static int? _monthIndex(String name) {
    final n = name.toLowerCase();
    for (var i = 0; i < ruMonthsGenitive.length; i++) {
      final full = ruMonthsGenitive[i];
      if (n.startsWith(full)) return i + 1;
      // уникальные префиксы из трёх букв (для «мая» и т. п.)
      final prefix =
          full.substring(0, full.length >= 3 ? 3 : full.length);
      if (n.startsWith(prefix)) return i + 1;
    }
    return null;
  }

  static DateTime? _parsePeriodStart(String title) {
    // «7 декабря 2026 г. — 10 марта 2027 г.»
    final mCross = RegExp(
      r'(\d{1,2})\s+([а-яё]+)\s+(\d{4})(?:\s*г\.?)?\s*[—–-]\s*(\d{1,2})\s+([а-яё]+)\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (mCross != null) {
      final mo = _monthIndex(mCross.group(2)!);
      if (mo != null) {
        return DateTime(
          int.parse(mCross.group(3)!),
          mo,
          int.parse(mCross.group(1)!),
        );
      }
    }
    // «30 ноября — 26 декабря 2026»
    final m = RegExp(
      r'(\d{1,2})\s+([а-яё]+)\s*[—–-]\s*(\d{1,2})\s+([а-яё]+)\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (m != null) {
      final mo = _monthIndex(m.group(2)!);
      if (mo != null) {
        return DateTime(int.parse(m.group(5)!), mo, int.parse(m.group(1)!));
      }
    }
    // «23–29 ноября 2026»
    final m2 = RegExp(
      r'(\d{1,2})\s*[—–-]\s*(\d{1,2})\s+([а-яё]+)\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (m2 != null) {
      final mo = _monthIndex(m2.group(3)!);
      if (mo != null) {
        return DateTime(int.parse(m2.group(4)!), mo, int.parse(m2.group(1)!));
      }
    }
    return null;
  }

  static DateTime? _parsePeriodEnd(String title) {
    // «7 декабря 2026 г. — 10 марта 2027 г.»
    final mCross = RegExp(
      r'(\d{1,2})\s+([а-яё]+)\s+(\d{4})(?:\s*г\.?)?\s*[—–-]\s*(\d{1,2})\s+([а-яё]+)\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (mCross != null) {
      final mo = _monthIndex(mCross.group(5)!);
      if (mo != null) {
        return DateTime(
          int.parse(mCross.group(6)!),
          mo,
          int.parse(mCross.group(4)!),
        );
      }
    }
    final m = RegExp(
      r'(\d{1,2})\s+([а-яё]+)\s*[—–-]\s*(\d{1,2})\s+([а-яё]+)\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (m != null) {
      final mo = _monthIndex(m.group(4)!);
      if (mo != null) {
        return DateTime(int.parse(m.group(5)!), mo, int.parse(m.group(3)!));
      }
    }
    final m2 = RegExp(
      r'(\d{1,2})\s*[—–-]\s*(\d{1,2})\s+([а-яё]+)\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (m2 != null) {
      final mo = _monthIndex(m2.group(3)!);
      if (mo != null) {
        return DateTime(int.parse(m2.group(4)!), mo, int.parse(m2.group(2)!));
      }
    }
    return null;
  }

  /// Ссылки на недельные архивы: «30.11.2026—06.12.2026» и т. п.
  static List<String> parseArchiveWeeks(String html) {
    final doc = html_parser.parse(html);
    final weeks = <String>[];
    final pattern = RegExp(r'(\d{2}\.\d{2}\.\d{4})[—–-](\d{2}\.\d{2}\.\d{4})');
    for (final a in doc.querySelectorAll('a')) {
      final href = a.attributes['href'] ?? '';
      final m = pattern.firstMatch(href);
      if (m != null) weeks.add('${m.group(1)}—${m.group(2)}');
    }
    return weeks;
  }
}
