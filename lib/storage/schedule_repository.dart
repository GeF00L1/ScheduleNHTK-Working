/// Репозиторий расписания: доменные Lesson ↔ строки БД.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../schedule/models.dart';
import 'db.dart';

class ScheduleRepository {
  ScheduleRepository(this._db);

  final AppDb _db;

  Lesson _fromRow(LessonRow r) {
    final markerList = (jsonDecode(r.markersJson) as List?)?.cast<String>() ?? [];
    final teacherNames =
        (jsonDecode(r.teachersJson) as List?)?.cast<String>() ?? [];
    final teacherLinks =
        (jsonDecode(r.teacherLinksJson) as List?)?.cast<String>() ?? [];
    final roomNames = (jsonDecode(r.roomsJson) as List?)?.cast<String>() ?? [];
    final roomLinks =
        (jsonDecode(r.roomLinksJson) as List?)?.cast<String>() ?? [];

    final teachers = <TeacherRef>[];
    for (var i = 0; i < teacherNames.length; i++) {
      teachers.add(TeacherRef(
        name: teacherNames[i],
        link: i < teacherLinks.length ? teacherLinks[i] : null,
      ));
    }
    final rooms = <RoomRef>[];
    for (var i = 0; i < roomNames.length; i++) {
      rooms.add(RoomRef(
        name: roomNames[i],
        link: i < roomLinks.length ? roomLinks[i] : null,
      ));
    }

    return Lesson(
      startMs: r.startMs,
      endMs: r.endMs,
      pairNo: r.pairNo,
      timeText: r.timeText,
      subject: r.subject,
      subjectLink: r.subjectLink,
      markers: markerList,
      teachers: teachers,
      rooms: rooms,
      rowHash: r.rowHash,
    );
  }

  Future<List<Lesson>> lessonsForGroup(String groupCode) async {
    final rows = await _db.lessonsForGroup(groupCode);
    return rows.map(_fromRow).toList();
  }

  Future<void> replaceGroupLessons(String groupCode, List<Lesson> lessons) =>
      _db.replaceGroupLessons(groupCode, lessons);

  /// Полная замена занятий группы только в диапазоне [fromMs, toMs)
  /// (используется для докачки архивных недель, не трогая текущий период).
  Future<void> replaceGroupLessonsInRange(
      String groupCode, List<Lesson> lessons, int fromMs, int toMs) async {
    await _db.transaction(() async {
      await (_db.delete(_db.lessonRows)
            ..where((t) => t.groupCode.equals(groupCode) &
                t.startMs.isBiggerOrEqualValue(fromMs) &
                t.startMs.isSmallerThanValue(toMs)))
          .go();
      if (lessons.isNotEmpty) {
        await _db.batch((b) {
          b.insertAll(
            _db.lessonRows,
            lessons.map((l) => _toCompanion(groupCode, l)).toList(),
            mode: InsertMode.insertOrIgnore,
          );
        });
      }
    });
  }

  LessonRowsCompanion _toCompanion(String groupCode, Lesson l) =>
      LessonRowsCompanion.insert(
        groupCode: groupCode,
        startMs: l.startMs,
        endMs: l.endMs,
        dayKey: l.dayKey,
        subject: l.subject,
        rowHash: l.rowHash,
        pairNo: Value(l.pairNo),
        timeText: Value(l.timeText),
        subjectLink: Value(l.subjectLink),
        markersJson: Value(jsonEncode(l.markers)),
        teachersJson: Value(jsonEncode(l.teachers.map((t) => t.name).toList())),
        teacherLinksJson:
            Value(jsonEncode(l.teachers.map((t) => t.link).toList())),
        roomsJson: Value(jsonEncode(l.rooms.map((r) => r.name).toList())),
        roomLinksJson: Value(jsonEncode(l.rooms.map((r) => r.link).toList())),
      );

  Future<List<Lesson>> lessonsForDay(String groupCode, String dayKey) async {
    final rows = await _db.lessonsForDay(groupCode, dayKey);
    return rows.map(_fromRow).toList();
  }

  Stream<List<Lesson>> watchLessonsForDay(String groupCode, String dayKey) {
    return _db
        .watchLessonsForDay(groupCode, dayKey)
        .map((rows) => rows.map(_fromRow).toList());
  }

  Future<List<Lesson>> lessonsBetween(
      String groupCode, int fromMs, int toMs) async {
    final rows = await _db.lessonsBetween(groupCode, fromMs, toMs);
    return rows.map(_fromRow).toList();
  }

  /// Реактивный поток занятий за диапазон.
  Stream<List<Lesson>> watchLessonsBetween(
      String groupCode, int fromMs, int toMs) {
    return _db
        .watchLessonsBetween(groupCode, fromMs, toMs)
        .map((rows) => rows.map(_fromRow).toList());
  }

  Future<List<String>> allGroups() => _db.allGroups();

  Future<void> replaceGroups(List<String> codes) => _db.replaceGroups(codes);

  Future<String?> getSyncValue(String key) => _db.getSyncValue(key);
  Future<void> setSyncValue(String key, String value) =>
      _db.setSyncValue(key, value);
  Future<void> addChanges(String groupCode, List<ChangeRecord> changes) =>
      _db.addChanges(groupCode, changes);
  Future<List<ChangeRecord>> recentChanges({int limit = 50}) =>
      _db.recentChanges(limit: limit);
}
