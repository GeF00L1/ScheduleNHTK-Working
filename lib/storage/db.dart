/// Локальная база данных (SQLite через drift).
/// Хранит расписание групп, состояние синхронизации, журнал изменений и профиль.
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../schedule/models.dart';
import '../core/tz.dart';

part 'db.g.dart';

// ---------------------------------------------------------------------------
// Таблицы
// ---------------------------------------------------------------------------

class LessonRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get groupCode => text()();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();
  TextColumn get dayKey => text()();
  IntColumn get pairNo => integer().nullable()();
  TextColumn get timeText => text().nullable()();
  TextColumn get subject => text()();
  TextColumn get subjectLink => text().nullable()();
  TextColumn get markersJson => text().withDefault(const Constant('[]'))();
  TextColumn get teachersJson => text().withDefault(const Constant('[]'))();
  TextColumn get teacherLinksJson => text().withDefault(const Constant('[]'))();
  TextColumn get roomsJson => text().withDefault(const Constant('[]'))();
  TextColumn get roomLinksJson => text().withDefault(const Constant('[]'))();
  TextColumn get rowHash => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {groupCode, startMs, endMs, subject},
      ];
}

class GroupCodes extends Table {
  TextColumn get code => text()();
  @override
  Set<Column> get primaryKey => {code};
}

class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

class ChangeRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get groupCode => text()();
  IntColumn get kindIndex => integer()();
  IntColumn get lessonStartMs => integer()();
  IntColumn get detectedMs => integer()();
  TextColumn get oldText => text()();
  TextColumn get newText => text()();
}

class ProfileRow extends Table {
  IntColumn get id => integer()();
  TextColumn get fullName => text().nullable()();
  TextColumn get login => text().nullable()();
  TextColumn get groupCode => text().nullable()();
  /// 'token' | 'session'
  TextColumn get authMethod => text().nullable()();
  IntColumn get updatedAtMs => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Источник данных для конкретной недели (текущий период или архив).
class WeekSources extends Table {
  /// Понедельник недели, формат yyyy-MM-dd.
  TextColumn get weekStart => text()();
  TextColumn get url => text()();
  TextColumn get etag => text().nullable()();
  IntColumn get fetchedMs => integer()();
  @override
  Set<Column> get primaryKey => {weekStart};
}

// ---------------------------------------------------------------------------
// База
// ---------------------------------------------------------------------------

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'nhtk_schedule.sqlite'));
    // Приложение и фоновый воркер могут открывать БД одновременно —
    // задаём таймаут ожидания блокировки, чтобы избежать "database is locked".
    return NativeDatabase.createInBackground(
      file,
      setup: (db) {
        db.execute('PRAGMA busy_timeout = 8000');
        db.execute('PRAGMA journal_mode = WAL');
      },
    );
  });
}

@DriftDatabase(tables: [
  LessonRows,
  GroupCodes,
  SyncState,
  ChangeRows,
  ProfileRow,
  WeekSources,
])
class AppDb extends _$AppDb {
  AppDb() : super(_openConnection());
  AppDb.inMemory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;

  // ----- Группы -----

  Future<void> replaceGroups(List<String> codes) async {
    await transaction(() async {
      await delete(groupCodes).go();
      await batch((b) {
        b.insertAll(groupCodes, codes.map((c) => GroupCodesCompanion.insert(code: c)).toList());
      });
    });
  }

  Future<List<String>> allGroups() async {
    final rows = await select(groupCodes).get();
    return rows.map((r) => r.code).toList();
  }

  // ----- Занятия -----

  Future<List<LessonRow>> lessonsForGroup(String groupCode) =>
      (select(lessonRows)..where((t) => t.groupCode.equals(groupCode))).get();

  Future<void> replaceGroupLessons(String groupCode, List<Lesson> lessons) async {
    await transaction(() async {
      await (delete(lessonRows)..where((t) => t.groupCode.equals(groupCode))).go();
      await batch((b) {
        b.insertAll(
          lessonRows,
          lessons.map((l) => _toCompanion(groupCode, l)).toList(),
          mode: InsertMode.insertOrIgnore,
        );
      });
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

  /// Занятия группы за день (по ключу дня в поясе колледжа).
  Stream<List<LessonRow>> watchLessonsForDay(String groupCode, String dayKey) {
    final q = select(lessonRows)
      ..where((t) => t.groupCode.equals(groupCode) & t.dayKey.equals(dayKey))
      ..orderBy([(t) => OrderingTerm.asc(t.startMs)]);
    return q.watch();
  }

  Future<List<LessonRow>> lessonsForDay(String groupCode, String dayKey) {
    final q = select(lessonRows)
      ..where((t) => t.groupCode.equals(groupCode) & t.dayKey.equals(dayKey))
      ..orderBy([(t) => OrderingTerm.asc(t.startMs)]);
    return q.get();
  }

  Future<List<LessonRow>> lessonsBetween(
      String groupCode, int fromMs, int toMs) {
    final q = select(lessonRows)
      ..where((t) =>
          t.groupCode.equals(groupCode) &
          t.startMs.isBiggerOrEqualValue(fromMs) &
          t.startMs.isSmallerThanValue(toMs))
      ..orderBy([(t) => OrderingTerm.asc(t.startMs)]);
    return q.get();
  }

  /// Реактивный поток занятий за диапазон (для недельного вида).
  Stream<List<LessonRow>> watchLessonsBetween(
      String groupCode, int fromMs, int toMs) {
    final q = select(lessonRows)
      ..where((t) =>
          t.groupCode.equals(groupCode) &
          t.startMs.isBiggerOrEqualValue(fromMs) &
          t.startMs.isSmallerThanValue(toMs))
      ..orderBy([(t) => OrderingTerm.asc(t.startMs)]);
    return q.watch();
  }

  Future<List<LessonRow>> allLessonsForGroup(String groupCode) {
    final q = select(lessonRows)
      ..where((t) => t.groupCode.equals(groupCode))
      ..orderBy([(t) => OrderingTerm.asc(t.startMs)]);
    return q.get();
  }

  // ----- Состояние синхронизации -----

  // The UI and WorkManager can observe one post simultaneously.
  Future<bool> claimAnnouncement(String key) async {
    return await customUpdate(
      'INSERT OR IGNORE INTO sync_state ("key", value) VALUES (?, ?)',
      variables: [Variable.withString(key), Variable.withString('1')],
      updates: {syncState},
    ) == 1;
  }

  Future<void> releaseAnnouncement(String key) async {
    await (delete(syncState)..where((t) => t.key.equals(key))).go();
  }

  Future<String?> getSyncValue(String key) async {
    final row = await (select(syncState)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSyncValue(String key, String value) async {
    await into(syncState).insertOnConflictUpdate(
        SyncStateCompanion.insert(key: key, value: value));
  }

  // ----- Журнал изменений -----

  Future<void> addChanges(String groupCode, List<ChangeRecord> changes) async {
    if (changes.isEmpty) return;
    await batch((b) {
      b.insertAll(changeRows, changes
          .map((c) => ChangeRowsCompanion.insert(
                groupCode: groupCode,
                kindIndex: c.kind.index,
                lessonStartMs: c.lessonStartMs,
                detectedMs: c.detectedMs,
                oldText: c.oldText,
                newText: c.newText,
              ))
          .toList());
    });
  }

  Future<List<ChangeRecord>> recentChanges({int limit = 50, String? group}) async {
    final query = select(changeRows);
    if (group != null) query.where((t) => t.groupCode.equals(group));
    final rows = await (query
          ..orderBy([
            (t) => OrderingTerm.desc(t.detectedMs),
          ])
          ..limit(limit))
        .get();
    return rows.map((r) {
      final kind = ChangeKind.values[r.kindIndex];
      return ChangeRecord(
        kind: kind,
        lessonStartMs: r.lessonStartMs,
        detectedMs: r.detectedMs,
        oldText: r.oldText,
        newText: r.newText,
      );
    }).toList();
  }

  // ----- Профиль -----

  Future<ProfileRowData?> profile() =>
      (select(profileRow)..where((t) => t.id.equals(1))).getSingleOrNull();

  Future<void> saveProfile({
    required String? fullName,
    required String? login,
    required String? groupCode,
    required String? authMethod,
  }) async {
    await into(profileRow).insertOnConflictUpdate(ProfileRowCompanion.insert(
      id: const Value(1),
      fullName: Value(fullName),
      login: Value(login),
      groupCode: Value(groupCode),
      authMethod: Value(authMethod),
      updatedAtMs: nowInCollegeTzMs(),
    ));
  }

  Future<void> clearProfile() async {
    await (delete(profileRow)..where((t) => t.id.equals(1))).go();
  }

  // ----- Недели (архив/период) -----

  Future<WeekSource?> weekSource(String weekStart) =>
      (select(weekSources)..where((t) => t.weekStart.equals(weekStart)))
          .getSingleOrNull();

  Future<void> saveWeekSource(
      String weekStart, String url, String? etag) async {
    await into(weekSources).insertOnConflictUpdate(
        WeekSourcesCompanion.insert(
            weekStart: weekStart, url: url, etag: Value(etag), fetchedMs: nowInCollegeTzMs()));
  }

  // ----- Служебное -----

  /// Копия файла базы — для отладочного экспорта.
  Future<File> exportCopy(String targetPath) async {
    final dir = await getApplicationDocumentsDirectory();
    final source = File(p.join(dir.path, 'nhtk_schedule.sqlite'));
    return source.copy(targetPath);
  }

  Future<void> wipeScheduleData() async {
    await transaction(() async {
      await delete(lessonRows).go();
      await delete(changeRows).go();
      await delete(weekSources).go();
    });
  }
}

/// Ключи таблицы sync_state.
class SyncKeys {
  static const periodTitle = 'periodTitle';
  static const lastSyncMs = 'lastSyncMs';
  static const lastSyncOk = 'lastSyncOk';
  static const lastError = 'lastError';
  static const groupsEtag = 'groupsEtag';
  static const indexEtag = 'indexEtag';
  static String groupEtag(String code) => 'etag:$code';
}
