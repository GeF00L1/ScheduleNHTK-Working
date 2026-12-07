// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'db.dart';

// ignore_for_file: type=lint
class $LessonRowsTable extends LessonRows
    with TableInfo<$LessonRowsTable, LessonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LessonRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _groupCodeMeta =
      const VerificationMeta('groupCode');
  @override
  late final GeneratedColumn<String> groupCode = GeneratedColumn<String>(
      'group_code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _startMsMeta =
      const VerificationMeta('startMs');
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
      'start_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
      'end_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<String> dayKey = GeneratedColumn<String>(
      'day_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _pairNoMeta = const VerificationMeta('pairNo');
  @override
  late final GeneratedColumn<int> pairNo = GeneratedColumn<int>(
      'pair_no', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _timeTextMeta =
      const VerificationMeta('timeText');
  @override
  late final GeneratedColumn<String> timeText = GeneratedColumn<String>(
      'time_text', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _subjectMeta =
      const VerificationMeta('subject');
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
      'subject', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _subjectLinkMeta =
      const VerificationMeta('subjectLink');
  @override
  late final GeneratedColumn<String> subjectLink = GeneratedColumn<String>(
      'subject_link', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _markersJsonMeta =
      const VerificationMeta('markersJson');
  @override
  late final GeneratedColumn<String> markersJson = GeneratedColumn<String>(
      'markers_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _teachersJsonMeta =
      const VerificationMeta('teachersJson');
  @override
  late final GeneratedColumn<String> teachersJson = GeneratedColumn<String>(
      'teachers_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _teacherLinksJsonMeta =
      const VerificationMeta('teacherLinksJson');
  @override
  late final GeneratedColumn<String> teacherLinksJson = GeneratedColumn<String>(
      'teacher_links_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _roomsJsonMeta =
      const VerificationMeta('roomsJson');
  @override
  late final GeneratedColumn<String> roomsJson = GeneratedColumn<String>(
      'rooms_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _roomLinksJsonMeta =
      const VerificationMeta('roomLinksJson');
  @override
  late final GeneratedColumn<String> roomLinksJson = GeneratedColumn<String>(
      'room_links_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _rowHashMeta =
      const VerificationMeta('rowHash');
  @override
  late final GeneratedColumn<String> rowHash = GeneratedColumn<String>(
      'row_hash', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        groupCode,
        startMs,
        endMs,
        dayKey,
        pairNo,
        timeText,
        subject,
        subjectLink,
        markersJson,
        teachersJson,
        teacherLinksJson,
        roomsJson,
        roomLinksJson,
        rowHash
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lesson_rows';
  @override
  VerificationContext validateIntegrity(Insertable<LessonRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('group_code')) {
      context.handle(_groupCodeMeta,
          groupCode.isAcceptableOrUnknown(data['group_code']!, _groupCodeMeta));
    } else if (isInserting) {
      context.missing(_groupCodeMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(_startMsMeta,
          startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta));
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
          _endMsMeta, endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta));
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta,
          dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('pair_no')) {
      context.handle(_pairNoMeta,
          pairNo.isAcceptableOrUnknown(data['pair_no']!, _pairNoMeta));
    }
    if (data.containsKey('time_text')) {
      context.handle(_timeTextMeta,
          timeText.isAcceptableOrUnknown(data['time_text']!, _timeTextMeta));
    }
    if (data.containsKey('subject')) {
      context.handle(_subjectMeta,
          subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta));
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('subject_link')) {
      context.handle(
          _subjectLinkMeta,
          subjectLink.isAcceptableOrUnknown(
              data['subject_link']!, _subjectLinkMeta));
    }
    if (data.containsKey('markers_json')) {
      context.handle(
          _markersJsonMeta,
          markersJson.isAcceptableOrUnknown(
              data['markers_json']!, _markersJsonMeta));
    }
    if (data.containsKey('teachers_json')) {
      context.handle(
          _teachersJsonMeta,
          teachersJson.isAcceptableOrUnknown(
              data['teachers_json']!, _teachersJsonMeta));
    }
    if (data.containsKey('teacher_links_json')) {
      context.handle(
          _teacherLinksJsonMeta,
          teacherLinksJson.isAcceptableOrUnknown(
              data['teacher_links_json']!, _teacherLinksJsonMeta));
    }
    if (data.containsKey('rooms_json')) {
      context.handle(_roomsJsonMeta,
          roomsJson.isAcceptableOrUnknown(data['rooms_json']!, _roomsJsonMeta));
    }
    if (data.containsKey('room_links_json')) {
      context.handle(
          _roomLinksJsonMeta,
          roomLinksJson.isAcceptableOrUnknown(
              data['room_links_json']!, _roomLinksJsonMeta));
    }
    if (data.containsKey('row_hash')) {
      context.handle(_rowHashMeta,
          rowHash.isAcceptableOrUnknown(data['row_hash']!, _rowHashMeta));
    } else if (isInserting) {
      context.missing(_rowHashMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {groupCode, startMs, endMs, subject},
      ];
  @override
  LessonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LessonRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      groupCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}group_code'])!,
      startMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}start_ms'])!,
      endMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}end_ms'])!,
      dayKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}day_key'])!,
      pairNo: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}pair_no']),
      timeText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time_text']),
      subject: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}subject'])!,
      subjectLink: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}subject_link']),
      markersJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}markers_json'])!,
      teachersJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}teachers_json'])!,
      teacherLinksJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}teacher_links_json'])!,
      roomsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rooms_json'])!,
      roomLinksJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}room_links_json'])!,
      rowHash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}row_hash'])!,
    );
  }

  @override
  $LessonRowsTable createAlias(String alias) {
    return $LessonRowsTable(attachedDatabase, alias);
  }
}

class LessonRow extends DataClass implements Insertable<LessonRow> {
  final int id;
  final String groupCode;
  final int startMs;
  final int endMs;
  final String dayKey;
  final int? pairNo;
  final String? timeText;
  final String subject;
  final String? subjectLink;
  final String markersJson;
  final String teachersJson;
  final String teacherLinksJson;
  final String roomsJson;
  final String roomLinksJson;
  final String rowHash;
  const LessonRow(
      {required this.id,
      required this.groupCode,
      required this.startMs,
      required this.endMs,
      required this.dayKey,
      this.pairNo,
      this.timeText,
      required this.subject,
      this.subjectLink,
      required this.markersJson,
      required this.teachersJson,
      required this.teacherLinksJson,
      required this.roomsJson,
      required this.roomLinksJson,
      required this.rowHash});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['group_code'] = Variable<String>(groupCode);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    map['day_key'] = Variable<String>(dayKey);
    if (!nullToAbsent || pairNo != null) {
      map['pair_no'] = Variable<int>(pairNo);
    }
    if (!nullToAbsent || timeText != null) {
      map['time_text'] = Variable<String>(timeText);
    }
    map['subject'] = Variable<String>(subject);
    if (!nullToAbsent || subjectLink != null) {
      map['subject_link'] = Variable<String>(subjectLink);
    }
    map['markers_json'] = Variable<String>(markersJson);
    map['teachers_json'] = Variable<String>(teachersJson);
    map['teacher_links_json'] = Variable<String>(teacherLinksJson);
    map['rooms_json'] = Variable<String>(roomsJson);
    map['room_links_json'] = Variable<String>(roomLinksJson);
    map['row_hash'] = Variable<String>(rowHash);
    return map;
  }

  LessonRowsCompanion toCompanion(bool nullToAbsent) {
    return LessonRowsCompanion(
      id: Value(id),
      groupCode: Value(groupCode),
      startMs: Value(startMs),
      endMs: Value(endMs),
      dayKey: Value(dayKey),
      pairNo:
          pairNo == null && nullToAbsent ? const Value.absent() : Value(pairNo),
      timeText: timeText == null && nullToAbsent
          ? const Value.absent()
          : Value(timeText),
      subject: Value(subject),
      subjectLink: subjectLink == null && nullToAbsent
          ? const Value.absent()
          : Value(subjectLink),
      markersJson: Value(markersJson),
      teachersJson: Value(teachersJson),
      teacherLinksJson: Value(teacherLinksJson),
      roomsJson: Value(roomsJson),
      roomLinksJson: Value(roomLinksJson),
      rowHash: Value(rowHash),
    );
  }

  factory LessonRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LessonRow(
      id: serializer.fromJson<int>(json['id']),
      groupCode: serializer.fromJson<String>(json['groupCode']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      dayKey: serializer.fromJson<String>(json['dayKey']),
      pairNo: serializer.fromJson<int?>(json['pairNo']),
      timeText: serializer.fromJson<String?>(json['timeText']),
      subject: serializer.fromJson<String>(json['subject']),
      subjectLink: serializer.fromJson<String?>(json['subjectLink']),
      markersJson: serializer.fromJson<String>(json['markersJson']),
      teachersJson: serializer.fromJson<String>(json['teachersJson']),
      teacherLinksJson: serializer.fromJson<String>(json['teacherLinksJson']),
      roomsJson: serializer.fromJson<String>(json['roomsJson']),
      roomLinksJson: serializer.fromJson<String>(json['roomLinksJson']),
      rowHash: serializer.fromJson<String>(json['rowHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'groupCode': serializer.toJson<String>(groupCode),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'dayKey': serializer.toJson<String>(dayKey),
      'pairNo': serializer.toJson<int?>(pairNo),
      'timeText': serializer.toJson<String?>(timeText),
      'subject': serializer.toJson<String>(subject),
      'subjectLink': serializer.toJson<String?>(subjectLink),
      'markersJson': serializer.toJson<String>(markersJson),
      'teachersJson': serializer.toJson<String>(teachersJson),
      'teacherLinksJson': serializer.toJson<String>(teacherLinksJson),
      'roomsJson': serializer.toJson<String>(roomsJson),
      'roomLinksJson': serializer.toJson<String>(roomLinksJson),
      'rowHash': serializer.toJson<String>(rowHash),
    };
  }

  LessonRow copyWith(
          {int? id,
          String? groupCode,
          int? startMs,
          int? endMs,
          String? dayKey,
          Value<int?> pairNo = const Value.absent(),
          Value<String?> timeText = const Value.absent(),
          String? subject,
          Value<String?> subjectLink = const Value.absent(),
          String? markersJson,
          String? teachersJson,
          String? teacherLinksJson,
          String? roomsJson,
          String? roomLinksJson,
          String? rowHash}) =>
      LessonRow(
        id: id ?? this.id,
        groupCode: groupCode ?? this.groupCode,
        startMs: startMs ?? this.startMs,
        endMs: endMs ?? this.endMs,
        dayKey: dayKey ?? this.dayKey,
        pairNo: pairNo.present ? pairNo.value : this.pairNo,
        timeText: timeText.present ? timeText.value : this.timeText,
        subject: subject ?? this.subject,
        subjectLink: subjectLink.present ? subjectLink.value : this.subjectLink,
        markersJson: markersJson ?? this.markersJson,
        teachersJson: teachersJson ?? this.teachersJson,
        teacherLinksJson: teacherLinksJson ?? this.teacherLinksJson,
        roomsJson: roomsJson ?? this.roomsJson,
        roomLinksJson: roomLinksJson ?? this.roomLinksJson,
        rowHash: rowHash ?? this.rowHash,
      );
  LessonRow copyWithCompanion(LessonRowsCompanion data) {
    return LessonRow(
      id: data.id.present ? data.id.value : this.id,
      groupCode: data.groupCode.present ? data.groupCode.value : this.groupCode,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      pairNo: data.pairNo.present ? data.pairNo.value : this.pairNo,
      timeText: data.timeText.present ? data.timeText.value : this.timeText,
      subject: data.subject.present ? data.subject.value : this.subject,
      subjectLink:
          data.subjectLink.present ? data.subjectLink.value : this.subjectLink,
      markersJson:
          data.markersJson.present ? data.markersJson.value : this.markersJson,
      teachersJson: data.teachersJson.present
          ? data.teachersJson.value
          : this.teachersJson,
      teacherLinksJson: data.teacherLinksJson.present
          ? data.teacherLinksJson.value
          : this.teacherLinksJson,
      roomsJson: data.roomsJson.present ? data.roomsJson.value : this.roomsJson,
      roomLinksJson: data.roomLinksJson.present
          ? data.roomLinksJson.value
          : this.roomLinksJson,
      rowHash: data.rowHash.present ? data.rowHash.value : this.rowHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LessonRow(')
          ..write('id: $id, ')
          ..write('groupCode: $groupCode, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('dayKey: $dayKey, ')
          ..write('pairNo: $pairNo, ')
          ..write('timeText: $timeText, ')
          ..write('subject: $subject, ')
          ..write('subjectLink: $subjectLink, ')
          ..write('markersJson: $markersJson, ')
          ..write('teachersJson: $teachersJson, ')
          ..write('teacherLinksJson: $teacherLinksJson, ')
          ..write('roomsJson: $roomsJson, ')
          ..write('roomLinksJson: $roomLinksJson, ')
          ..write('rowHash: $rowHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      groupCode,
      startMs,
      endMs,
      dayKey,
      pairNo,
      timeText,
      subject,
      subjectLink,
      markersJson,
      teachersJson,
      teacherLinksJson,
      roomsJson,
      roomLinksJson,
      rowHash);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LessonRow &&
          other.id == this.id &&
          other.groupCode == this.groupCode &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.dayKey == this.dayKey &&
          other.pairNo == this.pairNo &&
          other.timeText == this.timeText &&
          other.subject == this.subject &&
          other.subjectLink == this.subjectLink &&
          other.markersJson == this.markersJson &&
          other.teachersJson == this.teachersJson &&
          other.teacherLinksJson == this.teacherLinksJson &&
          other.roomsJson == this.roomsJson &&
          other.roomLinksJson == this.roomLinksJson &&
          other.rowHash == this.rowHash);
}

class LessonRowsCompanion extends UpdateCompanion<LessonRow> {
  final Value<int> id;
  final Value<String> groupCode;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<String> dayKey;
  final Value<int?> pairNo;
  final Value<String?> timeText;
  final Value<String> subject;
  final Value<String?> subjectLink;
  final Value<String> markersJson;
  final Value<String> teachersJson;
  final Value<String> teacherLinksJson;
  final Value<String> roomsJson;
  final Value<String> roomLinksJson;
  final Value<String> rowHash;
  const LessonRowsCompanion({
    this.id = const Value.absent(),
    this.groupCode = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.dayKey = const Value.absent(),
    this.pairNo = const Value.absent(),
    this.timeText = const Value.absent(),
    this.subject = const Value.absent(),
    this.subjectLink = const Value.absent(),
    this.markersJson = const Value.absent(),
    this.teachersJson = const Value.absent(),
    this.teacherLinksJson = const Value.absent(),
    this.roomsJson = const Value.absent(),
    this.roomLinksJson = const Value.absent(),
    this.rowHash = const Value.absent(),
  });
  LessonRowsCompanion.insert({
    this.id = const Value.absent(),
    required String groupCode,
    required int startMs,
    required int endMs,
    required String dayKey,
    this.pairNo = const Value.absent(),
    this.timeText = const Value.absent(),
    required String subject,
    this.subjectLink = const Value.absent(),
    this.markersJson = const Value.absent(),
    this.teachersJson = const Value.absent(),
    this.teacherLinksJson = const Value.absent(),
    this.roomsJson = const Value.absent(),
    this.roomLinksJson = const Value.absent(),
    required String rowHash,
  })  : groupCode = Value(groupCode),
        startMs = Value(startMs),
        endMs = Value(endMs),
        dayKey = Value(dayKey),
        subject = Value(subject),
        rowHash = Value(rowHash);
  static Insertable<LessonRow> custom({
    Expression<int>? id,
    Expression<String>? groupCode,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<String>? dayKey,
    Expression<int>? pairNo,
    Expression<String>? timeText,
    Expression<String>? subject,
    Expression<String>? subjectLink,
    Expression<String>? markersJson,
    Expression<String>? teachersJson,
    Expression<String>? teacherLinksJson,
    Expression<String>? roomsJson,
    Expression<String>? roomLinksJson,
    Expression<String>? rowHash,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupCode != null) 'group_code': groupCode,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (dayKey != null) 'day_key': dayKey,
      if (pairNo != null) 'pair_no': pairNo,
      if (timeText != null) 'time_text': timeText,
      if (subject != null) 'subject': subject,
      if (subjectLink != null) 'subject_link': subjectLink,
      if (markersJson != null) 'markers_json': markersJson,
      if (teachersJson != null) 'teachers_json': teachersJson,
      if (teacherLinksJson != null) 'teacher_links_json': teacherLinksJson,
      if (roomsJson != null) 'rooms_json': roomsJson,
      if (roomLinksJson != null) 'room_links_json': roomLinksJson,
      if (rowHash != null) 'row_hash': rowHash,
    });
  }

  LessonRowsCompanion copyWith(
      {Value<int>? id,
      Value<String>? groupCode,
      Value<int>? startMs,
      Value<int>? endMs,
      Value<String>? dayKey,
      Value<int?>? pairNo,
      Value<String?>? timeText,
      Value<String>? subject,
      Value<String?>? subjectLink,
      Value<String>? markersJson,
      Value<String>? teachersJson,
      Value<String>? teacherLinksJson,
      Value<String>? roomsJson,
      Value<String>? roomLinksJson,
      Value<String>? rowHash}) {
    return LessonRowsCompanion(
      id: id ?? this.id,
      groupCode: groupCode ?? this.groupCode,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      dayKey: dayKey ?? this.dayKey,
      pairNo: pairNo ?? this.pairNo,
      timeText: timeText ?? this.timeText,
      subject: subject ?? this.subject,
      subjectLink: subjectLink ?? this.subjectLink,
      markersJson: markersJson ?? this.markersJson,
      teachersJson: teachersJson ?? this.teachersJson,
      teacherLinksJson: teacherLinksJson ?? this.teacherLinksJson,
      roomsJson: roomsJson ?? this.roomsJson,
      roomLinksJson: roomLinksJson ?? this.roomLinksJson,
      rowHash: rowHash ?? this.rowHash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (groupCode.present) {
      map['group_code'] = Variable<String>(groupCode.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<String>(dayKey.value);
    }
    if (pairNo.present) {
      map['pair_no'] = Variable<int>(pairNo.value);
    }
    if (timeText.present) {
      map['time_text'] = Variable<String>(timeText.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (subjectLink.present) {
      map['subject_link'] = Variable<String>(subjectLink.value);
    }
    if (markersJson.present) {
      map['markers_json'] = Variable<String>(markersJson.value);
    }
    if (teachersJson.present) {
      map['teachers_json'] = Variable<String>(teachersJson.value);
    }
    if (teacherLinksJson.present) {
      map['teacher_links_json'] = Variable<String>(teacherLinksJson.value);
    }
    if (roomsJson.present) {
      map['rooms_json'] = Variable<String>(roomsJson.value);
    }
    if (roomLinksJson.present) {
      map['room_links_json'] = Variable<String>(roomLinksJson.value);
    }
    if (rowHash.present) {
      map['row_hash'] = Variable<String>(rowHash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LessonRowsCompanion(')
          ..write('id: $id, ')
          ..write('groupCode: $groupCode, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('dayKey: $dayKey, ')
          ..write('pairNo: $pairNo, ')
          ..write('timeText: $timeText, ')
          ..write('subject: $subject, ')
          ..write('subjectLink: $subjectLink, ')
          ..write('markersJson: $markersJson, ')
          ..write('teachersJson: $teachersJson, ')
          ..write('teacherLinksJson: $teacherLinksJson, ')
          ..write('roomsJson: $roomsJson, ')
          ..write('roomLinksJson: $roomLinksJson, ')
          ..write('rowHash: $rowHash')
          ..write(')'))
        .toString();
  }
}

class $GroupCodesTable extends GroupCodes
    with TableInfo<$GroupCodesTable, GroupCode> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupCodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
      'code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [code];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'group_codes';
  @override
  VerificationContext validateIntegrity(Insertable<GroupCode> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(
          _codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  GroupCode map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupCode(
      code: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}code'])!,
    );
  }

  @override
  $GroupCodesTable createAlias(String alias) {
    return $GroupCodesTable(attachedDatabase, alias);
  }
}

class GroupCode extends DataClass implements Insertable<GroupCode> {
  final String code;
  const GroupCode({required this.code});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    return map;
  }

  GroupCodesCompanion toCompanion(bool nullToAbsent) {
    return GroupCodesCompanion(
      code: Value(code),
    );
  }

  factory GroupCode.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupCode(
      code: serializer.fromJson<String>(json['code']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
    };
  }

  GroupCode copyWith({String? code}) => GroupCode(
        code: code ?? this.code,
      );
  GroupCode copyWithCompanion(GroupCodesCompanion data) {
    return GroupCode(
      code: data.code.present ? data.code.value : this.code,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupCode(')
          ..write('code: $code')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => code.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is GroupCode && other.code == this.code);
}

class GroupCodesCompanion extends UpdateCompanion<GroupCode> {
  final Value<String> code;
  final Value<int> rowid;
  const GroupCodesCompanion({
    this.code = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupCodesCompanion.insert({
    required String code,
    this.rowid = const Value.absent(),
  }) : code = Value(code);
  static Insertable<GroupCode> custom({
    Expression<String>? code,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupCodesCompanion copyWith({Value<String>? code, Value<int>? rowid}) {
    return GroupCodesCompanion(
      code: code ?? this.code,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupCodesCompanion(')
          ..write('code: $code, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(Insertable<SyncStateData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateData(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateData extends DataClass implements Insertable<SyncStateData> {
  final String key;
  final String value;
  const SyncStateData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SyncStateData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncStateData copyWith({String? key, String? value}) => SyncStateData(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SyncStateData copyWithCompanion(SyncStateCompanion data) {
    return SyncStateData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateData &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SyncStateData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SyncStateCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChangeRowsTable extends ChangeRows
    with TableInfo<$ChangeRowsTable, ChangeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChangeRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _groupCodeMeta =
      const VerificationMeta('groupCode');
  @override
  late final GeneratedColumn<String> groupCode = GeneratedColumn<String>(
      'group_code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _kindIndexMeta =
      const VerificationMeta('kindIndex');
  @override
  late final GeneratedColumn<int> kindIndex = GeneratedColumn<int>(
      'kind_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lessonStartMsMeta =
      const VerificationMeta('lessonStartMs');
  @override
  late final GeneratedColumn<int> lessonStartMs = GeneratedColumn<int>(
      'lesson_start_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _detectedMsMeta =
      const VerificationMeta('detectedMs');
  @override
  late final GeneratedColumn<int> detectedMs = GeneratedColumn<int>(
      'detected_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _oldTextMeta =
      const VerificationMeta('oldText');
  @override
  late final GeneratedColumn<String> oldText = GeneratedColumn<String>(
      'old_text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _newTextMeta =
      const VerificationMeta('newText');
  @override
  late final GeneratedColumn<String> newText = GeneratedColumn<String>(
      'new_text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, groupCode, kindIndex, lessonStartMs, detectedMs, oldText, newText];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'change_rows';
  @override
  VerificationContext validateIntegrity(Insertable<ChangeRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('group_code')) {
      context.handle(_groupCodeMeta,
          groupCode.isAcceptableOrUnknown(data['group_code']!, _groupCodeMeta));
    } else if (isInserting) {
      context.missing(_groupCodeMeta);
    }
    if (data.containsKey('kind_index')) {
      context.handle(_kindIndexMeta,
          kindIndex.isAcceptableOrUnknown(data['kind_index']!, _kindIndexMeta));
    } else if (isInserting) {
      context.missing(_kindIndexMeta);
    }
    if (data.containsKey('lesson_start_ms')) {
      context.handle(
          _lessonStartMsMeta,
          lessonStartMs.isAcceptableOrUnknown(
              data['lesson_start_ms']!, _lessonStartMsMeta));
    } else if (isInserting) {
      context.missing(_lessonStartMsMeta);
    }
    if (data.containsKey('detected_ms')) {
      context.handle(
          _detectedMsMeta,
          detectedMs.isAcceptableOrUnknown(
              data['detected_ms']!, _detectedMsMeta));
    } else if (isInserting) {
      context.missing(_detectedMsMeta);
    }
    if (data.containsKey('old_text')) {
      context.handle(_oldTextMeta,
          oldText.isAcceptableOrUnknown(data['old_text']!, _oldTextMeta));
    } else if (isInserting) {
      context.missing(_oldTextMeta);
    }
    if (data.containsKey('new_text')) {
      context.handle(_newTextMeta,
          newText.isAcceptableOrUnknown(data['new_text']!, _newTextMeta));
    } else if (isInserting) {
      context.missing(_newTextMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChangeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChangeRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      groupCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}group_code'])!,
      kindIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}kind_index'])!,
      lessonStartMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}lesson_start_ms'])!,
      detectedMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}detected_ms'])!,
      oldText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}old_text'])!,
      newText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}new_text'])!,
    );
  }

  @override
  $ChangeRowsTable createAlias(String alias) {
    return $ChangeRowsTable(attachedDatabase, alias);
  }
}

class ChangeRow extends DataClass implements Insertable<ChangeRow> {
  final int id;
  final String groupCode;
  final int kindIndex;
  final int lessonStartMs;
  final int detectedMs;
  final String oldText;
  final String newText;
  const ChangeRow(
      {required this.id,
      required this.groupCode,
      required this.kindIndex,
      required this.lessonStartMs,
      required this.detectedMs,
      required this.oldText,
      required this.newText});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['group_code'] = Variable<String>(groupCode);
    map['kind_index'] = Variable<int>(kindIndex);
    map['lesson_start_ms'] = Variable<int>(lessonStartMs);
    map['detected_ms'] = Variable<int>(detectedMs);
    map['old_text'] = Variable<String>(oldText);
    map['new_text'] = Variable<String>(newText);
    return map;
  }

  ChangeRowsCompanion toCompanion(bool nullToAbsent) {
    return ChangeRowsCompanion(
      id: Value(id),
      groupCode: Value(groupCode),
      kindIndex: Value(kindIndex),
      lessonStartMs: Value(lessonStartMs),
      detectedMs: Value(detectedMs),
      oldText: Value(oldText),
      newText: Value(newText),
    );
  }

  factory ChangeRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChangeRow(
      id: serializer.fromJson<int>(json['id']),
      groupCode: serializer.fromJson<String>(json['groupCode']),
      kindIndex: serializer.fromJson<int>(json['kindIndex']),
      lessonStartMs: serializer.fromJson<int>(json['lessonStartMs']),
      detectedMs: serializer.fromJson<int>(json['detectedMs']),
      oldText: serializer.fromJson<String>(json['oldText']),
      newText: serializer.fromJson<String>(json['newText']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'groupCode': serializer.toJson<String>(groupCode),
      'kindIndex': serializer.toJson<int>(kindIndex),
      'lessonStartMs': serializer.toJson<int>(lessonStartMs),
      'detectedMs': serializer.toJson<int>(detectedMs),
      'oldText': serializer.toJson<String>(oldText),
      'newText': serializer.toJson<String>(newText),
    };
  }

  ChangeRow copyWith(
          {int? id,
          String? groupCode,
          int? kindIndex,
          int? lessonStartMs,
          int? detectedMs,
          String? oldText,
          String? newText}) =>
      ChangeRow(
        id: id ?? this.id,
        groupCode: groupCode ?? this.groupCode,
        kindIndex: kindIndex ?? this.kindIndex,
        lessonStartMs: lessonStartMs ?? this.lessonStartMs,
        detectedMs: detectedMs ?? this.detectedMs,
        oldText: oldText ?? this.oldText,
        newText: newText ?? this.newText,
      );
  ChangeRow copyWithCompanion(ChangeRowsCompanion data) {
    return ChangeRow(
      id: data.id.present ? data.id.value : this.id,
      groupCode: data.groupCode.present ? data.groupCode.value : this.groupCode,
      kindIndex: data.kindIndex.present ? data.kindIndex.value : this.kindIndex,
      lessonStartMs: data.lessonStartMs.present
          ? data.lessonStartMs.value
          : this.lessonStartMs,
      detectedMs:
          data.detectedMs.present ? data.detectedMs.value : this.detectedMs,
      oldText: data.oldText.present ? data.oldText.value : this.oldText,
      newText: data.newText.present ? data.newText.value : this.newText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChangeRow(')
          ..write('id: $id, ')
          ..write('groupCode: $groupCode, ')
          ..write('kindIndex: $kindIndex, ')
          ..write('lessonStartMs: $lessonStartMs, ')
          ..write('detectedMs: $detectedMs, ')
          ..write('oldText: $oldText, ')
          ..write('newText: $newText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, groupCode, kindIndex, lessonStartMs, detectedMs, oldText, newText);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChangeRow &&
          other.id == this.id &&
          other.groupCode == this.groupCode &&
          other.kindIndex == this.kindIndex &&
          other.lessonStartMs == this.lessonStartMs &&
          other.detectedMs == this.detectedMs &&
          other.oldText == this.oldText &&
          other.newText == this.newText);
}

class ChangeRowsCompanion extends UpdateCompanion<ChangeRow> {
  final Value<int> id;
  final Value<String> groupCode;
  final Value<int> kindIndex;
  final Value<int> lessonStartMs;
  final Value<int> detectedMs;
  final Value<String> oldText;
  final Value<String> newText;
  const ChangeRowsCompanion({
    this.id = const Value.absent(),
    this.groupCode = const Value.absent(),
    this.kindIndex = const Value.absent(),
    this.lessonStartMs = const Value.absent(),
    this.detectedMs = const Value.absent(),
    this.oldText = const Value.absent(),
    this.newText = const Value.absent(),
  });
  ChangeRowsCompanion.insert({
    this.id = const Value.absent(),
    required String groupCode,
    required int kindIndex,
    required int lessonStartMs,
    required int detectedMs,
    required String oldText,
    required String newText,
  })  : groupCode = Value(groupCode),
        kindIndex = Value(kindIndex),
        lessonStartMs = Value(lessonStartMs),
        detectedMs = Value(detectedMs),
        oldText = Value(oldText),
        newText = Value(newText);
  static Insertable<ChangeRow> custom({
    Expression<int>? id,
    Expression<String>? groupCode,
    Expression<int>? kindIndex,
    Expression<int>? lessonStartMs,
    Expression<int>? detectedMs,
    Expression<String>? oldText,
    Expression<String>? newText,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupCode != null) 'group_code': groupCode,
      if (kindIndex != null) 'kind_index': kindIndex,
      if (lessonStartMs != null) 'lesson_start_ms': lessonStartMs,
      if (detectedMs != null) 'detected_ms': detectedMs,
      if (oldText != null) 'old_text': oldText,
      if (newText != null) 'new_text': newText,
    });
  }

  ChangeRowsCompanion copyWith(
      {Value<int>? id,
      Value<String>? groupCode,
      Value<int>? kindIndex,
      Value<int>? lessonStartMs,
      Value<int>? detectedMs,
      Value<String>? oldText,
      Value<String>? newText}) {
    return ChangeRowsCompanion(
      id: id ?? this.id,
      groupCode: groupCode ?? this.groupCode,
      kindIndex: kindIndex ?? this.kindIndex,
      lessonStartMs: lessonStartMs ?? this.lessonStartMs,
      detectedMs: detectedMs ?? this.detectedMs,
      oldText: oldText ?? this.oldText,
      newText: newText ?? this.newText,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (groupCode.present) {
      map['group_code'] = Variable<String>(groupCode.value);
    }
    if (kindIndex.present) {
      map['kind_index'] = Variable<int>(kindIndex.value);
    }
    if (lessonStartMs.present) {
      map['lesson_start_ms'] = Variable<int>(lessonStartMs.value);
    }
    if (detectedMs.present) {
      map['detected_ms'] = Variable<int>(detectedMs.value);
    }
    if (oldText.present) {
      map['old_text'] = Variable<String>(oldText.value);
    }
    if (newText.present) {
      map['new_text'] = Variable<String>(newText.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChangeRowsCompanion(')
          ..write('id: $id, ')
          ..write('groupCode: $groupCode, ')
          ..write('kindIndex: $kindIndex, ')
          ..write('lessonStartMs: $lessonStartMs, ')
          ..write('detectedMs: $detectedMs, ')
          ..write('oldText: $oldText, ')
          ..write('newText: $newText')
          ..write(')'))
        .toString();
  }
}

class $ProfileRowTable extends ProfileRow
    with TableInfo<$ProfileRowTable, ProfileRowData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfileRowTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _fullNameMeta =
      const VerificationMeta('fullName');
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
      'full_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _loginMeta = const VerificationMeta('login');
  @override
  late final GeneratedColumn<String> login = GeneratedColumn<String>(
      'login', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _groupCodeMeta =
      const VerificationMeta('groupCode');
  @override
  late final GeneratedColumn<String> groupCode = GeneratedColumn<String>(
      'group_code', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _authMethodMeta =
      const VerificationMeta('authMethod');
  @override
  late final GeneratedColumn<String> authMethod = GeneratedColumn<String>(
      'auth_method', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMsMeta =
      const VerificationMeta('updatedAtMs');
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
      'updated_at_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, fullName, login, groupCode, authMethod, updatedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profile_row';
  @override
  VerificationContext validateIntegrity(Insertable<ProfileRowData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('full_name')) {
      context.handle(_fullNameMeta,
          fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta));
    }
    if (data.containsKey('login')) {
      context.handle(
          _loginMeta, login.isAcceptableOrUnknown(data['login']!, _loginMeta));
    }
    if (data.containsKey('group_code')) {
      context.handle(_groupCodeMeta,
          groupCode.isAcceptableOrUnknown(data['group_code']!, _groupCodeMeta));
    }
    if (data.containsKey('auth_method')) {
      context.handle(
          _authMethodMeta,
          authMethod.isAcceptableOrUnknown(
              data['auth_method']!, _authMethodMeta));
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
          _updatedAtMsMeta,
          updatedAtMs.isAcceptableOrUnknown(
              data['updated_at_ms']!, _updatedAtMsMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileRowData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRowData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      fullName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}full_name']),
      login: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}login']),
      groupCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}group_code']),
      authMethod: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}auth_method']),
      updatedAtMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at_ms'])!,
    );
  }

  @override
  $ProfileRowTable createAlias(String alias) {
    return $ProfileRowTable(attachedDatabase, alias);
  }
}

class ProfileRowData extends DataClass implements Insertable<ProfileRowData> {
  final int id;
  final String? fullName;
  final String? login;
  final String? groupCode;

  /// 'token' | 'session'
  final String? authMethod;
  final int updatedAtMs;
  const ProfileRowData(
      {required this.id,
      this.fullName,
      this.login,
      this.groupCode,
      this.authMethod,
      required this.updatedAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || fullName != null) {
      map['full_name'] = Variable<String>(fullName);
    }
    if (!nullToAbsent || login != null) {
      map['login'] = Variable<String>(login);
    }
    if (!nullToAbsent || groupCode != null) {
      map['group_code'] = Variable<String>(groupCode);
    }
    if (!nullToAbsent || authMethod != null) {
      map['auth_method'] = Variable<String>(authMethod);
    }
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  ProfileRowCompanion toCompanion(bool nullToAbsent) {
    return ProfileRowCompanion(
      id: Value(id),
      fullName: fullName == null && nullToAbsent
          ? const Value.absent()
          : Value(fullName),
      login:
          login == null && nullToAbsent ? const Value.absent() : Value(login),
      groupCode: groupCode == null && nullToAbsent
          ? const Value.absent()
          : Value(groupCode),
      authMethod: authMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(authMethod),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory ProfileRowData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRowData(
      id: serializer.fromJson<int>(json['id']),
      fullName: serializer.fromJson<String?>(json['fullName']),
      login: serializer.fromJson<String?>(json['login']),
      groupCode: serializer.fromJson<String?>(json['groupCode']),
      authMethod: serializer.fromJson<String?>(json['authMethod']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'fullName': serializer.toJson<String?>(fullName),
      'login': serializer.toJson<String?>(login),
      'groupCode': serializer.toJson<String?>(groupCode),
      'authMethod': serializer.toJson<String?>(authMethod),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  ProfileRowData copyWith(
          {int? id,
          Value<String?> fullName = const Value.absent(),
          Value<String?> login = const Value.absent(),
          Value<String?> groupCode = const Value.absent(),
          Value<String?> authMethod = const Value.absent(),
          int? updatedAtMs}) =>
      ProfileRowData(
        id: id ?? this.id,
        fullName: fullName.present ? fullName.value : this.fullName,
        login: login.present ? login.value : this.login,
        groupCode: groupCode.present ? groupCode.value : this.groupCode,
        authMethod: authMethod.present ? authMethod.value : this.authMethod,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );
  ProfileRowData copyWithCompanion(ProfileRowCompanion data) {
    return ProfileRowData(
      id: data.id.present ? data.id.value : this.id,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      login: data.login.present ? data.login.value : this.login,
      groupCode: data.groupCode.present ? data.groupCode.value : this.groupCode,
      authMethod:
          data.authMethod.present ? data.authMethod.value : this.authMethod,
      updatedAtMs:
          data.updatedAtMs.present ? data.updatedAtMs.value : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRowData(')
          ..write('id: $id, ')
          ..write('fullName: $fullName, ')
          ..write('login: $login, ')
          ..write('groupCode: $groupCode, ')
          ..write('authMethod: $authMethod, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, fullName, login, groupCode, authMethod, updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRowData &&
          other.id == this.id &&
          other.fullName == this.fullName &&
          other.login == this.login &&
          other.groupCode == this.groupCode &&
          other.authMethod == this.authMethod &&
          other.updatedAtMs == this.updatedAtMs);
}

class ProfileRowCompanion extends UpdateCompanion<ProfileRowData> {
  final Value<int> id;
  final Value<String?> fullName;
  final Value<String?> login;
  final Value<String?> groupCode;
  final Value<String?> authMethod;
  final Value<int> updatedAtMs;
  const ProfileRowCompanion({
    this.id = const Value.absent(),
    this.fullName = const Value.absent(),
    this.login = const Value.absent(),
    this.groupCode = const Value.absent(),
    this.authMethod = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  ProfileRowCompanion.insert({
    this.id = const Value.absent(),
    this.fullName = const Value.absent(),
    this.login = const Value.absent(),
    this.groupCode = const Value.absent(),
    this.authMethod = const Value.absent(),
    required int updatedAtMs,
  }) : updatedAtMs = Value(updatedAtMs);
  static Insertable<ProfileRowData> custom({
    Expression<int>? id,
    Expression<String>? fullName,
    Expression<String>? login,
    Expression<String>? groupCode,
    Expression<String>? authMethod,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fullName != null) 'full_name': fullName,
      if (login != null) 'login': login,
      if (groupCode != null) 'group_code': groupCode,
      if (authMethod != null) 'auth_method': authMethod,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  ProfileRowCompanion copyWith(
      {Value<int>? id,
      Value<String?>? fullName,
      Value<String?>? login,
      Value<String?>? groupCode,
      Value<String?>? authMethod,
      Value<int>? updatedAtMs}) {
    return ProfileRowCompanion(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      login: login ?? this.login,
      groupCode: groupCode ?? this.groupCode,
      authMethod: authMethod ?? this.authMethod,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (login.present) {
      map['login'] = Variable<String>(login.value);
    }
    if (groupCode.present) {
      map['group_code'] = Variable<String>(groupCode.value);
    }
    if (authMethod.present) {
      map['auth_method'] = Variable<String>(authMethod.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRowCompanion(')
          ..write('id: $id, ')
          ..write('fullName: $fullName, ')
          ..write('login: $login, ')
          ..write('groupCode: $groupCode, ')
          ..write('authMethod: $authMethod, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $WeekSourcesTable extends WeekSources
    with TableInfo<$WeekSourcesTable, WeekSource> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeekSourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _weekStartMeta =
      const VerificationMeta('weekStart');
  @override
  late final GeneratedColumn<String> weekStart = GeneratedColumn<String>(
      'week_start', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
      'url', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _etagMeta = const VerificationMeta('etag');
  @override
  late final GeneratedColumn<String> etag = GeneratedColumn<String>(
      'etag', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fetchedMsMeta =
      const VerificationMeta('fetchedMs');
  @override
  late final GeneratedColumn<int> fetchedMs = GeneratedColumn<int>(
      'fetched_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [weekStart, url, etag, fetchedMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'week_sources';
  @override
  VerificationContext validateIntegrity(Insertable<WeekSource> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('week_start')) {
      context.handle(_weekStartMeta,
          weekStart.isAcceptableOrUnknown(data['week_start']!, _weekStartMeta));
    } else if (isInserting) {
      context.missing(_weekStartMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
          _urlMeta, url.isAcceptableOrUnknown(data['url']!, _urlMeta));
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('etag')) {
      context.handle(
          _etagMeta, etag.isAcceptableOrUnknown(data['etag']!, _etagMeta));
    }
    if (data.containsKey('fetched_ms')) {
      context.handle(_fetchedMsMeta,
          fetchedMs.isAcceptableOrUnknown(data['fetched_ms']!, _fetchedMsMeta));
    } else if (isInserting) {
      context.missing(_fetchedMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {weekStart};
  @override
  WeekSource map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeekSource(
      weekStart: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}week_start'])!,
      url: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}url'])!,
      etag: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}etag']),
      fetchedMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fetched_ms'])!,
    );
  }

  @override
  $WeekSourcesTable createAlias(String alias) {
    return $WeekSourcesTable(attachedDatabase, alias);
  }
}

class WeekSource extends DataClass implements Insertable<WeekSource> {
  /// Понедельник недели, формат yyyy-MM-dd.
  final String weekStart;
  final String url;
  final String? etag;
  final int fetchedMs;
  const WeekSource(
      {required this.weekStart,
      required this.url,
      this.etag,
      required this.fetchedMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['week_start'] = Variable<String>(weekStart);
    map['url'] = Variable<String>(url);
    if (!nullToAbsent || etag != null) {
      map['etag'] = Variable<String>(etag);
    }
    map['fetched_ms'] = Variable<int>(fetchedMs);
    return map;
  }

  WeekSourcesCompanion toCompanion(bool nullToAbsent) {
    return WeekSourcesCompanion(
      weekStart: Value(weekStart),
      url: Value(url),
      etag: etag == null && nullToAbsent ? const Value.absent() : Value(etag),
      fetchedMs: Value(fetchedMs),
    );
  }

  factory WeekSource.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeekSource(
      weekStart: serializer.fromJson<String>(json['weekStart']),
      url: serializer.fromJson<String>(json['url']),
      etag: serializer.fromJson<String?>(json['etag']),
      fetchedMs: serializer.fromJson<int>(json['fetchedMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'weekStart': serializer.toJson<String>(weekStart),
      'url': serializer.toJson<String>(url),
      'etag': serializer.toJson<String?>(etag),
      'fetchedMs': serializer.toJson<int>(fetchedMs),
    };
  }

  WeekSource copyWith(
          {String? weekStart,
          String? url,
          Value<String?> etag = const Value.absent(),
          int? fetchedMs}) =>
      WeekSource(
        weekStart: weekStart ?? this.weekStart,
        url: url ?? this.url,
        etag: etag.present ? etag.value : this.etag,
        fetchedMs: fetchedMs ?? this.fetchedMs,
      );
  WeekSource copyWithCompanion(WeekSourcesCompanion data) {
    return WeekSource(
      weekStart: data.weekStart.present ? data.weekStart.value : this.weekStart,
      url: data.url.present ? data.url.value : this.url,
      etag: data.etag.present ? data.etag.value : this.etag,
      fetchedMs: data.fetchedMs.present ? data.fetchedMs.value : this.fetchedMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeekSource(')
          ..write('weekStart: $weekStart, ')
          ..write('url: $url, ')
          ..write('etag: $etag, ')
          ..write('fetchedMs: $fetchedMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(weekStart, url, etag, fetchedMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeekSource &&
          other.weekStart == this.weekStart &&
          other.url == this.url &&
          other.etag == this.etag &&
          other.fetchedMs == this.fetchedMs);
}

class WeekSourcesCompanion extends UpdateCompanion<WeekSource> {
  final Value<String> weekStart;
  final Value<String> url;
  final Value<String?> etag;
  final Value<int> fetchedMs;
  final Value<int> rowid;
  const WeekSourcesCompanion({
    this.weekStart = const Value.absent(),
    this.url = const Value.absent(),
    this.etag = const Value.absent(),
    this.fetchedMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WeekSourcesCompanion.insert({
    required String weekStart,
    required String url,
    this.etag = const Value.absent(),
    required int fetchedMs,
    this.rowid = const Value.absent(),
  })  : weekStart = Value(weekStart),
        url = Value(url),
        fetchedMs = Value(fetchedMs);
  static Insertable<WeekSource> custom({
    Expression<String>? weekStart,
    Expression<String>? url,
    Expression<String>? etag,
    Expression<int>? fetchedMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (weekStart != null) 'week_start': weekStart,
      if (url != null) 'url': url,
      if (etag != null) 'etag': etag,
      if (fetchedMs != null) 'fetched_ms': fetchedMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WeekSourcesCompanion copyWith(
      {Value<String>? weekStart,
      Value<String>? url,
      Value<String?>? etag,
      Value<int>? fetchedMs,
      Value<int>? rowid}) {
    return WeekSourcesCompanion(
      weekStart: weekStart ?? this.weekStart,
      url: url ?? this.url,
      etag: etag ?? this.etag,
      fetchedMs: fetchedMs ?? this.fetchedMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (weekStart.present) {
      map['week_start'] = Variable<String>(weekStart.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    if (fetchedMs.present) {
      map['fetched_ms'] = Variable<int>(fetchedMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeekSourcesCompanion(')
          ..write('weekStart: $weekStart, ')
          ..write('url: $url, ')
          ..write('etag: $etag, ')
          ..write('fetchedMs: $fetchedMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDb extends GeneratedDatabase {
  _$AppDb(QueryExecutor e) : super(e);
  $AppDbManager get managers => $AppDbManager(this);
  late final $LessonRowsTable lessonRows = $LessonRowsTable(this);
  late final $GroupCodesTable groupCodes = $GroupCodesTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final $ChangeRowsTable changeRows = $ChangeRowsTable(this);
  late final $ProfileRowTable profileRow = $ProfileRowTable(this);
  late final $WeekSourcesTable weekSources = $WeekSourcesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [lessonRows, groupCodes, syncState, changeRows, profileRow, weekSources];
}

typedef $$LessonRowsTableCreateCompanionBuilder = LessonRowsCompanion Function({
  Value<int> id,
  required String groupCode,
  required int startMs,
  required int endMs,
  required String dayKey,
  Value<int?> pairNo,
  Value<String?> timeText,
  required String subject,
  Value<String?> subjectLink,
  Value<String> markersJson,
  Value<String> teachersJson,
  Value<String> teacherLinksJson,
  Value<String> roomsJson,
  Value<String> roomLinksJson,
  required String rowHash,
});
typedef $$LessonRowsTableUpdateCompanionBuilder = LessonRowsCompanion Function({
  Value<int> id,
  Value<String> groupCode,
  Value<int> startMs,
  Value<int> endMs,
  Value<String> dayKey,
  Value<int?> pairNo,
  Value<String?> timeText,
  Value<String> subject,
  Value<String?> subjectLink,
  Value<String> markersJson,
  Value<String> teachersJson,
  Value<String> teacherLinksJson,
  Value<String> roomsJson,
  Value<String> roomLinksJson,
  Value<String> rowHash,
});

class $$LessonRowsTableFilterComposer
    extends Composer<_$AppDb, $LessonRowsTable> {
  $$LessonRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupCode => $composableBuilder(
      column: $table.groupCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startMs => $composableBuilder(
      column: $table.startMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get endMs => $composableBuilder(
      column: $table.endMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dayKey => $composableBuilder(
      column: $table.dayKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pairNo => $composableBuilder(
      column: $table.pairNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get timeText => $composableBuilder(
      column: $table.timeText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subject => $composableBuilder(
      column: $table.subject, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subjectLink => $composableBuilder(
      column: $table.subjectLink, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get markersJson => $composableBuilder(
      column: $table.markersJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get teachersJson => $composableBuilder(
      column: $table.teachersJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get teacherLinksJson => $composableBuilder(
      column: $table.teacherLinksJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get roomsJson => $composableBuilder(
      column: $table.roomsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get roomLinksJson => $composableBuilder(
      column: $table.roomLinksJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rowHash => $composableBuilder(
      column: $table.rowHash, builder: (column) => ColumnFilters(column));
}

class $$LessonRowsTableOrderingComposer
    extends Composer<_$AppDb, $LessonRowsTable> {
  $$LessonRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get groupCode => $composableBuilder(
      column: $table.groupCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startMs => $composableBuilder(
      column: $table.startMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endMs => $composableBuilder(
      column: $table.endMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dayKey => $composableBuilder(
      column: $table.dayKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pairNo => $composableBuilder(
      column: $table.pairNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get timeText => $composableBuilder(
      column: $table.timeText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subject => $composableBuilder(
      column: $table.subject, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subjectLink => $composableBuilder(
      column: $table.subjectLink, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get markersJson => $composableBuilder(
      column: $table.markersJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get teachersJson => $composableBuilder(
      column: $table.teachersJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get teacherLinksJson => $composableBuilder(
      column: $table.teacherLinksJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get roomsJson => $composableBuilder(
      column: $table.roomsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get roomLinksJson => $composableBuilder(
      column: $table.roomLinksJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rowHash => $composableBuilder(
      column: $table.rowHash, builder: (column) => ColumnOrderings(column));
}

class $$LessonRowsTableAnnotationComposer
    extends Composer<_$AppDb, $LessonRowsTable> {
  $$LessonRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get groupCode =>
      $composableBuilder(column: $table.groupCode, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<int> get pairNo =>
      $composableBuilder(column: $table.pairNo, builder: (column) => column);

  GeneratedColumn<String> get timeText =>
      $composableBuilder(column: $table.timeText, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get subjectLink => $composableBuilder(
      column: $table.subjectLink, builder: (column) => column);

  GeneratedColumn<String> get markersJson => $composableBuilder(
      column: $table.markersJson, builder: (column) => column);

  GeneratedColumn<String> get teachersJson => $composableBuilder(
      column: $table.teachersJson, builder: (column) => column);

  GeneratedColumn<String> get teacherLinksJson => $composableBuilder(
      column: $table.teacherLinksJson, builder: (column) => column);

  GeneratedColumn<String> get roomsJson =>
      $composableBuilder(column: $table.roomsJson, builder: (column) => column);

  GeneratedColumn<String> get roomLinksJson => $composableBuilder(
      column: $table.roomLinksJson, builder: (column) => column);

  GeneratedColumn<String> get rowHash =>
      $composableBuilder(column: $table.rowHash, builder: (column) => column);
}

class $$LessonRowsTableTableManager extends RootTableManager<
    _$AppDb,
    $LessonRowsTable,
    LessonRow,
    $$LessonRowsTableFilterComposer,
    $$LessonRowsTableOrderingComposer,
    $$LessonRowsTableAnnotationComposer,
    $$LessonRowsTableCreateCompanionBuilder,
    $$LessonRowsTableUpdateCompanionBuilder,
    (LessonRow, BaseReferences<_$AppDb, $LessonRowsTable, LessonRow>),
    LessonRow,
    PrefetchHooks Function()> {
  $$LessonRowsTableTableManager(_$AppDb db, $LessonRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LessonRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LessonRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LessonRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> groupCode = const Value.absent(),
            Value<int> startMs = const Value.absent(),
            Value<int> endMs = const Value.absent(),
            Value<String> dayKey = const Value.absent(),
            Value<int?> pairNo = const Value.absent(),
            Value<String?> timeText = const Value.absent(),
            Value<String> subject = const Value.absent(),
            Value<String?> subjectLink = const Value.absent(),
            Value<String> markersJson = const Value.absent(),
            Value<String> teachersJson = const Value.absent(),
            Value<String> teacherLinksJson = const Value.absent(),
            Value<String> roomsJson = const Value.absent(),
            Value<String> roomLinksJson = const Value.absent(),
            Value<String> rowHash = const Value.absent(),
          }) =>
              LessonRowsCompanion(
            id: id,
            groupCode: groupCode,
            startMs: startMs,
            endMs: endMs,
            dayKey: dayKey,
            pairNo: pairNo,
            timeText: timeText,
            subject: subject,
            subjectLink: subjectLink,
            markersJson: markersJson,
            teachersJson: teachersJson,
            teacherLinksJson: teacherLinksJson,
            roomsJson: roomsJson,
            roomLinksJson: roomLinksJson,
            rowHash: rowHash,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String groupCode,
            required int startMs,
            required int endMs,
            required String dayKey,
            Value<int?> pairNo = const Value.absent(),
            Value<String?> timeText = const Value.absent(),
            required String subject,
            Value<String?> subjectLink = const Value.absent(),
            Value<String> markersJson = const Value.absent(),
            Value<String> teachersJson = const Value.absent(),
            Value<String> teacherLinksJson = const Value.absent(),
            Value<String> roomsJson = const Value.absent(),
            Value<String> roomLinksJson = const Value.absent(),
            required String rowHash,
          }) =>
              LessonRowsCompanion.insert(
            id: id,
            groupCode: groupCode,
            startMs: startMs,
            endMs: endMs,
            dayKey: dayKey,
            pairNo: pairNo,
            timeText: timeText,
            subject: subject,
            subjectLink: subjectLink,
            markersJson: markersJson,
            teachersJson: teachersJson,
            teacherLinksJson: teacherLinksJson,
            roomsJson: roomsJson,
            roomLinksJson: roomLinksJson,
            rowHash: rowHash,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LessonRowsTable, LessonRow>(table),
                    BaseReferences<_$AppDb, $LessonRowsTable, LessonRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LessonRowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDb,
    $LessonRowsTable,
    LessonRow,
    $$LessonRowsTableFilterComposer,
    $$LessonRowsTableOrderingComposer,
    $$LessonRowsTableAnnotationComposer,
    $$LessonRowsTableCreateCompanionBuilder,
    $$LessonRowsTableUpdateCompanionBuilder,
    (LessonRow, BaseReferences<_$AppDb, $LessonRowsTable, LessonRow>),
    LessonRow,
    PrefetchHooks Function()>;
typedef $$GroupCodesTableCreateCompanionBuilder = GroupCodesCompanion Function({
  required String code,
  Value<int> rowid,
});
typedef $$GroupCodesTableUpdateCompanionBuilder = GroupCodesCompanion Function({
  Value<String> code,
  Value<int> rowid,
});

class $$GroupCodesTableFilterComposer
    extends Composer<_$AppDb, $GroupCodesTable> {
  $$GroupCodesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnFilters(column));
}

class $$GroupCodesTableOrderingComposer
    extends Composer<_$AppDb, $GroupCodesTable> {
  $$GroupCodesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnOrderings(column));
}

class $$GroupCodesTableAnnotationComposer
    extends Composer<_$AppDb, $GroupCodesTable> {
  $$GroupCodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);
}

class $$GroupCodesTableTableManager extends RootTableManager<
    _$AppDb,
    $GroupCodesTable,
    GroupCode,
    $$GroupCodesTableFilterComposer,
    $$GroupCodesTableOrderingComposer,
    $$GroupCodesTableAnnotationComposer,
    $$GroupCodesTableCreateCompanionBuilder,
    $$GroupCodesTableUpdateCompanionBuilder,
    (GroupCode, BaseReferences<_$AppDb, $GroupCodesTable, GroupCode>),
    GroupCode,
    PrefetchHooks Function()> {
  $$GroupCodesTableTableManager(_$AppDb db, $GroupCodesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupCodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupCodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupCodesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> code = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GroupCodesCompanion(
            code: code,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String code,
            Value<int> rowid = const Value.absent(),
          }) =>
              GroupCodesCompanion.insert(
            code: code,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$GroupCodesTable, GroupCode>(table),
                    BaseReferences<_$AppDb, $GroupCodesTable, GroupCode>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$GroupCodesTableProcessedTableManager = ProcessedTableManager<
    _$AppDb,
    $GroupCodesTable,
    GroupCode,
    $$GroupCodesTableFilterComposer,
    $$GroupCodesTableOrderingComposer,
    $$GroupCodesTableAnnotationComposer,
    $$GroupCodesTableCreateCompanionBuilder,
    $$GroupCodesTableUpdateCompanionBuilder,
    (GroupCode, BaseReferences<_$AppDb, $GroupCodesTable, GroupCode>),
    GroupCode,
    PrefetchHooks Function()>;
typedef $$SyncStateTableCreateCompanionBuilder = SyncStateCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SyncStateTableUpdateCompanionBuilder = SyncStateCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncStateTableFilterComposer
    extends Composer<_$AppDb, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SyncStateTableOrderingComposer
    extends Composer<_$AppDb, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SyncStateTableAnnotationComposer
    extends Composer<_$AppDb, $SyncStateTable> {
  $$SyncStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncStateTableTableManager extends RootTableManager<
    _$AppDb,
    $SyncStateTable,
    SyncStateData,
    $$SyncStateTableFilterComposer,
    $$SyncStateTableOrderingComposer,
    $$SyncStateTableAnnotationComposer,
    $$SyncStateTableCreateCompanionBuilder,
    $$SyncStateTableUpdateCompanionBuilder,
    (SyncStateData, BaseReferences<_$AppDb, $SyncStateTable, SyncStateData>),
    SyncStateData,
    PrefetchHooks Function()> {
  $$SyncStateTableTableManager(_$AppDb db, $SyncStateTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncStateCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncStateCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncStateTable, SyncStateData>(table),
                    BaseReferences<_$AppDb, $SyncStateTable, SyncStateData>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncStateTableProcessedTableManager = ProcessedTableManager<
    _$AppDb,
    $SyncStateTable,
    SyncStateData,
    $$SyncStateTableFilterComposer,
    $$SyncStateTableOrderingComposer,
    $$SyncStateTableAnnotationComposer,
    $$SyncStateTableCreateCompanionBuilder,
    $$SyncStateTableUpdateCompanionBuilder,
    (SyncStateData, BaseReferences<_$AppDb, $SyncStateTable, SyncStateData>),
    SyncStateData,
    PrefetchHooks Function()>;
typedef $$ChangeRowsTableCreateCompanionBuilder = ChangeRowsCompanion Function({
  Value<int> id,
  required String groupCode,
  required int kindIndex,
  required int lessonStartMs,
  required int detectedMs,
  required String oldText,
  required String newText,
});
typedef $$ChangeRowsTableUpdateCompanionBuilder = ChangeRowsCompanion Function({
  Value<int> id,
  Value<String> groupCode,
  Value<int> kindIndex,
  Value<int> lessonStartMs,
  Value<int> detectedMs,
  Value<String> oldText,
  Value<String> newText,
});

class $$ChangeRowsTableFilterComposer
    extends Composer<_$AppDb, $ChangeRowsTable> {
  $$ChangeRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupCode => $composableBuilder(
      column: $table.groupCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get kindIndex => $composableBuilder(
      column: $table.kindIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lessonStartMs => $composableBuilder(
      column: $table.lessonStartMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get detectedMs => $composableBuilder(
      column: $table.detectedMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get oldText => $composableBuilder(
      column: $table.oldText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get newText => $composableBuilder(
      column: $table.newText, builder: (column) => ColumnFilters(column));
}

class $$ChangeRowsTableOrderingComposer
    extends Composer<_$AppDb, $ChangeRowsTable> {
  $$ChangeRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get groupCode => $composableBuilder(
      column: $table.groupCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get kindIndex => $composableBuilder(
      column: $table.kindIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lessonStartMs => $composableBuilder(
      column: $table.lessonStartMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get detectedMs => $composableBuilder(
      column: $table.detectedMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get oldText => $composableBuilder(
      column: $table.oldText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get newText => $composableBuilder(
      column: $table.newText, builder: (column) => ColumnOrderings(column));
}

class $$ChangeRowsTableAnnotationComposer
    extends Composer<_$AppDb, $ChangeRowsTable> {
  $$ChangeRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get groupCode =>
      $composableBuilder(column: $table.groupCode, builder: (column) => column);

  GeneratedColumn<int> get kindIndex =>
      $composableBuilder(column: $table.kindIndex, builder: (column) => column);

  GeneratedColumn<int> get lessonStartMs => $composableBuilder(
      column: $table.lessonStartMs, builder: (column) => column);

  GeneratedColumn<int> get detectedMs => $composableBuilder(
      column: $table.detectedMs, builder: (column) => column);

  GeneratedColumn<String> get oldText =>
      $composableBuilder(column: $table.oldText, builder: (column) => column);

  GeneratedColumn<String> get newText =>
      $composableBuilder(column: $table.newText, builder: (column) => column);
}

class $$ChangeRowsTableTableManager extends RootTableManager<
    _$AppDb,
    $ChangeRowsTable,
    ChangeRow,
    $$ChangeRowsTableFilterComposer,
    $$ChangeRowsTableOrderingComposer,
    $$ChangeRowsTableAnnotationComposer,
    $$ChangeRowsTableCreateCompanionBuilder,
    $$ChangeRowsTableUpdateCompanionBuilder,
    (ChangeRow, BaseReferences<_$AppDb, $ChangeRowsTable, ChangeRow>),
    ChangeRow,
    PrefetchHooks Function()> {
  $$ChangeRowsTableTableManager(_$AppDb db, $ChangeRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChangeRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChangeRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChangeRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> groupCode = const Value.absent(),
            Value<int> kindIndex = const Value.absent(),
            Value<int> lessonStartMs = const Value.absent(),
            Value<int> detectedMs = const Value.absent(),
            Value<String> oldText = const Value.absent(),
            Value<String> newText = const Value.absent(),
          }) =>
              ChangeRowsCompanion(
            id: id,
            groupCode: groupCode,
            kindIndex: kindIndex,
            lessonStartMs: lessonStartMs,
            detectedMs: detectedMs,
            oldText: oldText,
            newText: newText,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String groupCode,
            required int kindIndex,
            required int lessonStartMs,
            required int detectedMs,
            required String oldText,
            required String newText,
          }) =>
              ChangeRowsCompanion.insert(
            id: id,
            groupCode: groupCode,
            kindIndex: kindIndex,
            lessonStartMs: lessonStartMs,
            detectedMs: detectedMs,
            oldText: oldText,
            newText: newText,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ChangeRowsTable, ChangeRow>(table),
                    BaseReferences<_$AppDb, $ChangeRowsTable, ChangeRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ChangeRowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDb,
    $ChangeRowsTable,
    ChangeRow,
    $$ChangeRowsTableFilterComposer,
    $$ChangeRowsTableOrderingComposer,
    $$ChangeRowsTableAnnotationComposer,
    $$ChangeRowsTableCreateCompanionBuilder,
    $$ChangeRowsTableUpdateCompanionBuilder,
    (ChangeRow, BaseReferences<_$AppDb, $ChangeRowsTable, ChangeRow>),
    ChangeRow,
    PrefetchHooks Function()>;
typedef $$ProfileRowTableCreateCompanionBuilder = ProfileRowCompanion Function({
  Value<int> id,
  Value<String?> fullName,
  Value<String?> login,
  Value<String?> groupCode,
  Value<String?> authMethod,
  required int updatedAtMs,
});
typedef $$ProfileRowTableUpdateCompanionBuilder = ProfileRowCompanion Function({
  Value<int> id,
  Value<String?> fullName,
  Value<String?> login,
  Value<String?> groupCode,
  Value<String?> authMethod,
  Value<int> updatedAtMs,
});

class $$ProfileRowTableFilterComposer
    extends Composer<_$AppDb, $ProfileRowTable> {
  $$ProfileRowTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fullName => $composableBuilder(
      column: $table.fullName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get login => $composableBuilder(
      column: $table.login, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupCode => $composableBuilder(
      column: $table.groupCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authMethod => $composableBuilder(
      column: $table.authMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnFilters(column));
}

class $$ProfileRowTableOrderingComposer
    extends Composer<_$AppDb, $ProfileRowTable> {
  $$ProfileRowTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fullName => $composableBuilder(
      column: $table.fullName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get login => $composableBuilder(
      column: $table.login, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get groupCode => $composableBuilder(
      column: $table.groupCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authMethod => $composableBuilder(
      column: $table.authMethod, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => ColumnOrderings(column));
}

class $$ProfileRowTableAnnotationComposer
    extends Composer<_$AppDb, $ProfileRowTable> {
  $$ProfileRowTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get login =>
      $composableBuilder(column: $table.login, builder: (column) => column);

  GeneratedColumn<String> get groupCode =>
      $composableBuilder(column: $table.groupCode, builder: (column) => column);

  GeneratedColumn<String> get authMethod => $composableBuilder(
      column: $table.authMethod, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
      column: $table.updatedAtMs, builder: (column) => column);
}

class $$ProfileRowTableTableManager extends RootTableManager<
    _$AppDb,
    $ProfileRowTable,
    ProfileRowData,
    $$ProfileRowTableFilterComposer,
    $$ProfileRowTableOrderingComposer,
    $$ProfileRowTableAnnotationComposer,
    $$ProfileRowTableCreateCompanionBuilder,
    $$ProfileRowTableUpdateCompanionBuilder,
    (ProfileRowData, BaseReferences<_$AppDb, $ProfileRowTable, ProfileRowData>),
    ProfileRowData,
    PrefetchHooks Function()> {
  $$ProfileRowTableTableManager(_$AppDb db, $ProfileRowTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfileRowTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfileRowTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfileRowTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> fullName = const Value.absent(),
            Value<String?> login = const Value.absent(),
            Value<String?> groupCode = const Value.absent(),
            Value<String?> authMethod = const Value.absent(),
            Value<int> updatedAtMs = const Value.absent(),
          }) =>
              ProfileRowCompanion(
            id: id,
            fullName: fullName,
            login: login,
            groupCode: groupCode,
            authMethod: authMethod,
            updatedAtMs: updatedAtMs,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> fullName = const Value.absent(),
            Value<String?> login = const Value.absent(),
            Value<String?> groupCode = const Value.absent(),
            Value<String?> authMethod = const Value.absent(),
            required int updatedAtMs,
          }) =>
              ProfileRowCompanion.insert(
            id: id,
            fullName: fullName,
            login: login,
            groupCode: groupCode,
            authMethod: authMethod,
            updatedAtMs: updatedAtMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ProfileRowTable, ProfileRowData>(table),
                    BaseReferences<_$AppDb, $ProfileRowTable, ProfileRowData>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ProfileRowTableProcessedTableManager = ProcessedTableManager<
    _$AppDb,
    $ProfileRowTable,
    ProfileRowData,
    $$ProfileRowTableFilterComposer,
    $$ProfileRowTableOrderingComposer,
    $$ProfileRowTableAnnotationComposer,
    $$ProfileRowTableCreateCompanionBuilder,
    $$ProfileRowTableUpdateCompanionBuilder,
    (ProfileRowData, BaseReferences<_$AppDb, $ProfileRowTable, ProfileRowData>),
    ProfileRowData,
    PrefetchHooks Function()>;
typedef $$WeekSourcesTableCreateCompanionBuilder = WeekSourcesCompanion
    Function({
  required String weekStart,
  required String url,
  Value<String?> etag,
  required int fetchedMs,
  Value<int> rowid,
});
typedef $$WeekSourcesTableUpdateCompanionBuilder = WeekSourcesCompanion
    Function({
  Value<String> weekStart,
  Value<String> url,
  Value<String?> etag,
  Value<int> fetchedMs,
  Value<int> rowid,
});

class $$WeekSourcesTableFilterComposer
    extends Composer<_$AppDb, $WeekSourcesTable> {
  $$WeekSourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get weekStart => $composableBuilder(
      column: $table.weekStart, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get url => $composableBuilder(
      column: $table.url, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get etag => $composableBuilder(
      column: $table.etag, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fetchedMs => $composableBuilder(
      column: $table.fetchedMs, builder: (column) => ColumnFilters(column));
}

class $$WeekSourcesTableOrderingComposer
    extends Composer<_$AppDb, $WeekSourcesTable> {
  $$WeekSourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get weekStart => $composableBuilder(
      column: $table.weekStart, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get url => $composableBuilder(
      column: $table.url, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get etag => $composableBuilder(
      column: $table.etag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fetchedMs => $composableBuilder(
      column: $table.fetchedMs, builder: (column) => ColumnOrderings(column));
}

class $$WeekSourcesTableAnnotationComposer
    extends Composer<_$AppDb, $WeekSourcesTable> {
  $$WeekSourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get weekStart =>
      $composableBuilder(column: $table.weekStart, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => column);

  GeneratedColumn<int> get fetchedMs =>
      $composableBuilder(column: $table.fetchedMs, builder: (column) => column);
}

class $$WeekSourcesTableTableManager extends RootTableManager<
    _$AppDb,
    $WeekSourcesTable,
    WeekSource,
    $$WeekSourcesTableFilterComposer,
    $$WeekSourcesTableOrderingComposer,
    $$WeekSourcesTableAnnotationComposer,
    $$WeekSourcesTableCreateCompanionBuilder,
    $$WeekSourcesTableUpdateCompanionBuilder,
    (WeekSource, BaseReferences<_$AppDb, $WeekSourcesTable, WeekSource>),
    WeekSource,
    PrefetchHooks Function()> {
  $$WeekSourcesTableTableManager(_$AppDb db, $WeekSourcesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeekSourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeekSourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeekSourcesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> weekStart = const Value.absent(),
            Value<String> url = const Value.absent(),
            Value<String?> etag = const Value.absent(),
            Value<int> fetchedMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WeekSourcesCompanion(
            weekStart: weekStart,
            url: url,
            etag: etag,
            fetchedMs: fetchedMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String weekStart,
            required String url,
            Value<String?> etag = const Value.absent(),
            required int fetchedMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              WeekSourcesCompanion.insert(
            weekStart: weekStart,
            url: url,
            etag: etag,
            fetchedMs: fetchedMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$WeekSourcesTable, WeekSource>(table),
                    BaseReferences<_$AppDb, $WeekSourcesTable, WeekSource>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$WeekSourcesTableProcessedTableManager = ProcessedTableManager<
    _$AppDb,
    $WeekSourcesTable,
    WeekSource,
    $$WeekSourcesTableFilterComposer,
    $$WeekSourcesTableOrderingComposer,
    $$WeekSourcesTableAnnotationComposer,
    $$WeekSourcesTableCreateCompanionBuilder,
    $$WeekSourcesTableUpdateCompanionBuilder,
    (WeekSource, BaseReferences<_$AppDb, $WeekSourcesTable, WeekSource>),
    WeekSource,
    PrefetchHooks Function()>;

class $AppDbManager {
  final _$AppDb _db;
  $AppDbManager(this._db);
  $$LessonRowsTableTableManager get lessonRows =>
      $$LessonRowsTableTableManager(_db, _db.lessonRows);
  $$GroupCodesTableTableManager get groupCodes =>
      $$GroupCodesTableTableManager(_db, _db.groupCodes);
  $$SyncStateTableTableManager get syncState =>
      $$SyncStateTableTableManager(_db, _db.syncState);
  $$ChangeRowsTableTableManager get changeRows =>
      $$ChangeRowsTableTableManager(_db, _db.changeRows);
  $$ProfileRowTableTableManager get profileRow =>
      $$ProfileRowTableTableManager(_db, _db.profileRow);
  $$WeekSourcesTableTableManager get weekSources =>
      $$WeekSourcesTableTableManager(_db, _db.weekSources);
}
