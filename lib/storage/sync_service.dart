/// Синхронизация расписания с сайтом колледжа.
///
/// Логика:
///  1. Главная страница (период действия расписания) — условный GET.
///  2. Список групп — условный GET, кеш в БД.
///  3. Страница группы студента — условный GET; при изменениях —
///     дифф со старыми данными, запись журнала изменений, замена в БД.
///  4. Догрузка архивных недель по запросу (просмотр прошлых недель).
library;

import '../core/errors.dart';
import '../core/network/schedule_client.dart';
import '../core/tz.dart';
import '../schedule/models.dart';
import '../schedule/schedule_parser.dart';
import 'schedule_repository.dart';
import 'db.dart';

class SyncOutcome {
  SyncOutcome({
    required this.ok,
    required this.upToDate,
    this.changes = const [],
    this.periodTitle,
    this.error,
  });

  final bool ok;
  final bool upToDate;
  final List<ChangeRecord> changes;
  final String? periodTitle;
  final String? error;

  static SyncOutcome failed(String message) =>
      SyncOutcome(ok: false, upToDate: false, error: message);
}

class SyncService {
  SyncService({
    required AppDb db,
    required ScheduleRepository repo,
    required ScheduleClient client,
  })  : _db = db,
        _repo = repo,
        _client = client;

  final AppDb _db;
  final ScheduleRepository _repo;
  final ScheduleClient _client;

  /// Полная синхронизация текущего периода.
  Future<SyncOutcome> sync({bool force = false}) async {
    try {
      // 1. Главная страница — заголовок периода
      final indexEtag = await _db.getSyncValue(SyncKeys.indexEtag);
      final indexRes = await _client.get('/', etag: force ? null : indexEtag);
      String? periodTitle;
      if (!indexRes.notModified) {
        final period = ScheduleParser.parsePeriodTitle(indexRes.body ?? '');
        if (period != null) {
          periodTitle = period.title;
          await _db.setSyncValue(SyncKeys.periodTitle, period.title);
        }
        if (indexRes.etag != null) {
          await _db.setSyncValue(SyncKeys.indexEtag, indexRes.etag!);
        }
      } else {
        periodTitle = await _db.getSyncValue(SyncKeys.periodTitle);
      }

      // 2. Список групп
      await _refreshGroups();

      // 3. Страница группы
      final profile = await _db.profile();
      final group = profile?.groupCode;
      if (group == null || group.isEmpty) {
        await _markSync(true, null);
        return SyncOutcome(ok: true, upToDate: false, periodTitle: periodTitle);
      }

      final groupEtag = await _db.getSyncValue(SyncKeys.groupEtag(group));
      final groupRes =
          await _client.get('/${Uri.encodeComponent(group)}.html', etag: force ? null : groupEtag);

      var changes = <ChangeRecord>[];
      if (!groupRes.notModified) {
        final fresh = ScheduleParser.parseGroupPage(groupRes.body ?? '');
        if (fresh.isEmpty) {
          throw ParseError();
        }
        final old = await _repo.lessonsForGroup(group);
        changes = diffLessons(old, fresh, nowInCollegeTzMs());
        await _repo.replaceGroupLessons(group, fresh);
        if (changes.isNotEmpty) {
          await _repo.addChanges(group, changes);
        }
        if (groupRes.etag != null) {
          await _db.setSyncValue(SyncKeys.groupEtag(group), groupRes.etag!);
        }
      }

      await _markSync(true, null);
      return SyncOutcome(
        ok: true,
        upToDate: groupRes.notModified,
        changes: changes,
        periodTitle: periodTitle,
      );
    } on AppError catch (e) {
      await _markSync(false, e.userMessage);
      return SyncOutcome.failed(e.userMessage);
    } catch (e) {
      final message = 'Не удалось обновить расписание: ${e.runtimeType}';
      await _markSync(false, message);
      return SyncOutcome.failed(message);
    }
  }

  Future<void> _refreshGroups() async {
    final groupsEtag = await _db.getSyncValue(SyncKeys.groupsEtag);
    final res = await _client.get(
        '/${Uri.encodeComponent('группы.html')}',
        etag: groupsEtag);
    if (res.notModified) return;
    final codes = ScheduleParser.parseGroupList(res.body ?? '');
    if (codes.isNotEmpty) {
      final current = await _db.allGroups();
      if (current.join('|') != codes.join('|')) {
        await _db.replaceGroups(codes);
      }
      if (res.etag != null) {
        await _db.setSyncValue(SyncKeys.groupsEtag, res.etag!);
      }
    }
  }

  Future<void> _markSync(bool ok, String? error) async {
    final now = nowInCollegeTzMs();
    await _db.setSyncValue(SyncKeys.lastSyncMs, '$now');
    await _db.setSyncValue(SyncKeys.lastSyncOk, ok ? '1' : '0');
    if (error == null) {
      await _db.setSyncValue(SyncKeys.lastError, '');
    } else {
      await _db.setSyncValue(SyncKeys.lastError, error);
    }
  }

  /// Догрузка архивной недели (для просмотра прошлых недель).
  /// Возвращает true, если данные получены/уже есть.
  Future<bool> fetchArchiveWeek({
    required String group,
    required String weekStartKey,
    bool force = false,
  }) async {
    final existing = await _db.weekSource(weekStartKey);
    if (existing != null && !force) return true;

    // дд.мм.гггг—дд.мм.гггг (тире — U+2014)
    final startMs = collegeMidnightMsOfDayKey(weekStartKey);
    final endMs = collegeMidnightMsOfDayKey(dayKeyPlus(weekStartKey, 7));
    final s = collegeTime(startMs);
    final e = collegeTime(endMs).subtract(const Duration(days: 1));
    String two(int v) => v.toString().padLeft(2, '0');
    final range =
        '${two(s.day)}.${two(s.month)}.${s.year}—${two(e.day)}.${two(e.month)}.${e.year}';

    final path =
        '/.${Uri.encodeComponent('архив')}/${Uri.encodeComponent(range)}/${Uri.encodeComponent(group)}.html';

    final res = await _client.get(path, etag: existing?.etag);
    if (res.notModified) return true;
    final lessons = ScheduleParser.parseGroupPage(res.body ?? '');
    if (!lessons.any((l) => l.startMs >= startMs && l.startMs < endMs)) {
      return false;
    }
    await _repo.replaceGroupLessonsInRange(group, lessons, startMs, endMs);
    await _db.saveWeekSource(weekStartKey, path, res.etag);
    return true;
  }

  /// Есть ли на сайте архив для недели (без скачивания страницы группы).
  Future<bool> archiveWeekExists(String weekStartKey) async {
    final existing = await _db.weekSource(weekStartKey);
    if (existing != null) return true;
    final startMs = collegeMidnightMsOfDayKey(weekStartKey);
    final endMs = collegeMidnightMsOfDayKey(dayKeyPlus(weekStartKey, 7));
    final s = collegeTime(startMs);
    final e = collegeTime(endMs).subtract(const Duration(days: 1));
    String two(int v) => v.toString().padLeft(2, '0');
    final range =
        '${two(s.day)}.${two(s.month)}.${s.year}—${two(e.day)}.${two(e.month)}.${e.year}';
    try {
      final res = await _client.get(
          '/.${Uri.encodeComponent('архив')}/'
              '${Uri.encodeComponent(range)}/'
              '${Uri.encodeComponent('группы.html')}');
      return res.body?.contains('<h1') ?? false;
    } on AppError {
      return false;
    }
  }
}

// ---------------------------------------------------------------------------
// Дифф расписания
// ---------------------------------------------------------------------------

String describeLesson(Lesson l) {
  final parts = <String>[
    if (l.timeText != null && l.timeText!.isNotEmpty) l.timeText!,
    if (l.roomsText.isNotEmpty) 'ауд. ${l.roomsText}',
    if (l.teachersText.isNotEmpty) l.teachersText,
  ];
  return '${l.subject}${parts.isEmpty ? '' : ' — ${parts.join(', ')}'}';
}

List<ChangeRecord> diffLessons(List<Lesson> oldList, List<Lesson> newList, int nowMs) {
  final changes = <ChangeRecord>[];

  String keyOf(Lesson l) => '${l.startMs}|${l.endMs}';
  final oldByKey = {for (final l in oldList) keyOf(l): l};

  // 1. Совпадения по ключу (одно и то же время) — сравнение содержимого
  final matchedOld = <Lesson>{};
  final matchedNew = <Lesson>{};
  for (final l in newList) {
    final old = oldByKey[keyOf(l)];
    if (old == null) continue;
    matchedOld.add(old);
    matchedNew.add(l);
    if (old.rowHash == l.rowHash) continue;
    if (old.subject != l.subject) {
      changes.add(ChangeRecord(
        kind: ChangeKind.subjectChanged,
        lessonStartMs: l.startMs,
        detectedMs: nowMs,
        oldText: describeLesson(old),
        newText: describeLesson(l),
      ));
    }
    if (old.roomsText != l.roomsText) {
      changes.add(ChangeRecord(
        kind: ChangeKind.roomChanged,
        lessonStartMs: l.startMs,
        detectedMs: nowMs,
        oldText: describeLesson(old),
        newText: describeLesson(l),
      ));
    }
    if (old.teachersText != l.teachersText) {
      changes.add(ChangeRecord(
        kind: ChangeKind.teachersChanged,
        lessonStartMs: l.startMs,
        detectedMs: nowMs,
        oldText: describeLesson(old),
        newText: describeLesson(l),
      ));
    }
  }

  // 2. Изменение времени: пара «сместилась» — тот же предмет в другое время
  final remainingOld =
      oldList.where((l) => !matchedOld.contains(l)).toList();
  final remainingNew =
      newList.where((l) => !matchedNew.contains(l)).toList();
  final usedNew = <Lesson>{};
  for (final old in remainingOld) {
    Lesson? best;
    for (final cand in remainingNew) {
      if (usedNew.contains(cand)) continue;
      if (cand.subject == old.subject) {
        best = cand;
        break;
      }
    }
    if (best != null) {
      usedNew.add(best);
      changes.add(ChangeRecord(
        kind: ChangeKind.timeChanged,
        lessonStartMs: best.startMs,
        detectedMs: nowMs,
        oldText: describeLesson(old),
        newText: describeLesson(best),
      ));
    } else {
      changes.add(ChangeRecord(
        kind: ChangeKind.removed,
        lessonStartMs: old.startMs,
        detectedMs: nowMs,
        oldText: describeLesson(old),
        newText: '',
      ));
    }
  }
  for (final cand in remainingNew) {
    if (usedNew.contains(cand)) continue;
    changes.add(ChangeRecord(
      kind: ChangeKind.added,
      lessonStartMs: cand.startMs,
      detectedMs: nowMs,
      oldText: '',
      newText: describeLesson(cand),
    ));
  }

  return changes;
}
