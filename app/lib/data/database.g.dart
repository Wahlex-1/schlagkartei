// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SyncProbesTable extends SyncProbes with TableInfo<$SyncProbesTable, SyncProbe> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncProbesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta('recordedAt');
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($SyncProbesTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    note,
    recordedAt,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_probes';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncProbe> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    } else if (isInserting) {
      context.missing(_noteMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncProbe map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncProbe(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $SyncProbesTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $SyncProbesTable createAlias(String alias) {
    return $SyncProbesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class SyncProbe extends DataClass implements Insertable<SyncProbe> {
  final String id;
  final String note;
  final DateTime recordedAt;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const SyncProbe({
    required this.id,
    required this.note,
    required this.recordedAt,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['note'] = Variable<String>(note);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>($SyncProbesTable.$convertersyncState.toSql(syncState));
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  SyncProbesCompanion toCompanion(bool nullToAbsent) {
    return SyncProbesCompanion(
      id: Value(id),
      note: Value(note),
      recordedAt: Value(recordedAt),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory SyncProbe.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncProbe(
      id: serializer.fromJson<String>(json['id']),
      note: serializer.fromJson<String>(json['note']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $SyncProbesTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'note': serializer.toJson<String>(note),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $SyncProbesTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  SyncProbe copyWith({
    String? id,
    String? note,
    DateTime? recordedAt,
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => SyncProbe(
    id: id ?? this.id,
    note: note ?? this.note,
    recordedAt: recordedAt ?? this.recordedAt,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  SyncProbe copyWithCompanion(SyncProbesCompanion data) {
    return SyncProbe(
      id: data.id.present ? data.id.value : this.id,
      note: data.note.present ? data.note.value : this.note,
      recordedAt: data.recordedAt.present ? data.recordedAt.value : this.recordedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncProbe(')
          ..write('id: $id, ')
          ..write('note: $note, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    note,
    recordedAt,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncProbe &&
          other.id == this.id &&
          other.note == this.note &&
          other.recordedAt == this.recordedAt &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class SyncProbesCompanion extends UpdateCompanion<SyncProbe> {
  final Value<String> id;
  final Value<String> note;
  final Value<DateTime> recordedAt;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const SyncProbesCompanion({
    this.id = const Value.absent(),
    this.note = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncProbesCompanion.insert({
    required String id,
    required String note,
    required DateTime recordedAt,
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       note = Value(note),
       recordedAt = Value(recordedAt),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<SyncProbe> custom({
    Expression<String>? id,
    Expression<String>? note,
    Expression<DateTime>? recordedAt,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (note != null) 'note': note,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncProbesCompanion copyWith({
    Value<String>? id,
    Value<String>? note,
    Value<DateTime>? recordedAt,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return SyncProbesCompanion(
      id: id ?? this.id,
      note: note ?? this.note,
      recordedAt: recordedAt ?? this.recordedAt,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $SyncProbesTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncProbesCompanion(')
          ..write('id: $id, ')
          ..write('note: $note, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalUsersTable extends LocalUsers with TableInfo<$LocalUsersTable, LocalUser> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalUsersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta('displayName');
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _canLeadCrewMeta = const VerificationMeta('canLeadCrew');
  @override
  late final GeneratedColumn<bool> canLeadCrew = GeneratedColumn<bool>(
    'can_lead_crew',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("can_lead_crew" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    role,
    language,
    canLeadCrew,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_users';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalUser> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(data['display_name']!, _displayNameMeta),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('role')) {
      context.handle(_roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('can_lead_crew')) {
      context.handle(
        _canLeadCrewMeta,
        canLeadCrew.isAcceptableOrUnknown(data['can_lead_crew']!, _canLeadCrewMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalUser map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalUser(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      role: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      canLeadCrew: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}can_lead_crew'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalUsersTable createAlias(String alias) {
    return $LocalUsersTable(attachedDatabase, alias);
  }
}

class LocalUser extends DataClass implements Insertable<LocalUser> {
  final String id;
  final String displayName;
  final String role;
  final String language;
  final bool canLeadCrew;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalUser({
    required this.id,
    required this.displayName,
    required this.role,
    required this.language,
    required this.canLeadCrew,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['role'] = Variable<String>(role);
    map['language'] = Variable<String>(language);
    map['can_lead_crew'] = Variable<bool>(canLeadCrew);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalUsersCompanion toCompanion(bool nullToAbsent) {
    return LocalUsersCompanion(
      id: Value(id),
      displayName: Value(displayName),
      role: Value(role),
      language: Value(language),
      canLeadCrew: Value(canLeadCrew),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalUser.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalUser(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      role: serializer.fromJson<String>(json['role']),
      language: serializer.fromJson<String>(json['language']),
      canLeadCrew: serializer.fromJson<bool>(json['canLeadCrew']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'role': serializer.toJson<String>(role),
      'language': serializer.toJson<String>(language),
      'canLeadCrew': serializer.toJson<bool>(canLeadCrew),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalUser copyWith({
    String? id,
    String? displayName,
    String? role,
    String? language,
    bool? canLeadCrew,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalUser(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    language: language ?? this.language,
    canLeadCrew: canLeadCrew ?? this.canLeadCrew,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalUser copyWithCompanion(LocalUsersCompanion data) {
    return LocalUser(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present ? data.displayName.value : this.displayName,
      role: data.role.present ? data.role.value : this.role,
      language: data.language.present ? data.language.value : this.language,
      canLeadCrew: data.canLeadCrew.present ? data.canLeadCrew.value : this.canLeadCrew,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalUser(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('language: $language, ')
          ..write('canLeadCrew: $canLeadCrew, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, displayName, role, language, canLeadCrew, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalUser &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.role == this.role &&
          other.language == this.language &&
          other.canLeadCrew == this.canLeadCrew &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalUsersCompanion extends UpdateCompanion<LocalUser> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> role;
  final Value<String> language;
  final Value<bool> canLeadCrew;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalUsersCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.role = const Value.absent(),
    this.language = const Value.absent(),
    this.canLeadCrew = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalUsersCompanion.insert({
    required String id,
    required String displayName,
    required String role,
    required String language,
    this.canLeadCrew = const Value.absent(),
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       role = Value(role),
       language = Value(language),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalUser> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? role,
    Expression<String>? language,
    Expression<bool>? canLeadCrew,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (role != null) 'role': role,
      if (language != null) 'language': language,
      if (canLeadCrew != null) 'can_lead_crew': canLeadCrew,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalUsersCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? role,
    Value<String>? language,
    Value<bool>? canLeadCrew,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalUsersCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      language: language ?? this.language,
      canLeadCrew: canLeadCrew ?? this.canLeadCrew,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (canLeadCrew.present) {
      map['can_lead_crew'] = Variable<bool>(canLeadCrew.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalUsersCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('language: $language, ')
          ..write('canLeadCrew: $canLeadCrew, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalVarietiesTable extends LocalVarieties
    with TableInfo<$LocalVarietiesTable, LocalVariety> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalVarietiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, color, active, version, serverSeq];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_varieties';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalVariety> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(_colorMeta, color.isAcceptableOrUnknown(data['color']!, _colorMeta));
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalVariety map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalVariety(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalVarietiesTable createAlias(String alias) {
    return $LocalVarietiesTable(attachedDatabase, alias);
  }
}

class LocalVariety extends DataClass implements Insertable<LocalVariety> {
  final String id;
  final String name;
  final String color;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalVariety({
    required this.id,
    required this.name,
    required this.color,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<String>(color);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalVarietiesCompanion toCompanion(bool nullToAbsent) {
    return LocalVarietiesCompanion(
      id: Value(id),
      name: Value(name),
      color: Value(color),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalVariety.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalVariety(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String>(json['color']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String>(color),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalVariety copyWith({
    String? id,
    String? name,
    String? color,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalVariety(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalVariety copyWithCompanion(LocalVarietiesCompanion data) {
    return LocalVariety(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalVariety(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, color, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalVariety &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalVarietiesCompanion extends UpdateCompanion<LocalVariety> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> color;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalVarietiesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalVarietiesCompanion.insert({
    required String id,
    required String name,
    required String color,
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       color = Value(color),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalVariety> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalVarietiesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? color,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalVarietiesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalVarietiesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPlotsTable extends LocalPlots with TableInfo<$LocalPlotsTable, LocalPlot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPlotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldNameMeta = const VerificationMeta('fieldName');
  @override
  late final GeneratedColumn<String> fieldName = GeneratedColumn<String>(
    'field_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fieldLabelMeta = const VerificationMeta('fieldLabel');
  @override
  late final GeneratedColumn<String> fieldLabel = GeneratedColumn<String>(
    'field_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _geometryMeta = const VerificationMeta('geometry');
  @override
  late final GeneratedColumn<String> geometry = GeneratedColumn<String>(
    'geometry',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _areaM2CalcMeta = const VerificationMeta('areaM2Calc');
  @override
  late final GeneratedColumn<double> areaM2Calc = GeneratedColumn<double>(
    'area_m2_calc',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _areaM2OfficialMeta = const VerificationMeta('areaM2Official');
  @override
  late final GeneratedColumn<double> areaM2Official = GeneratedColumn<double>(
    'area_m2_official',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _varietyIdMeta = const VerificationMeta('varietyId');
  @override
  late final GeneratedColumn<String> varietyId = GeneratedColumn<String>(
    'variety_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rootstockMeta = const VerificationMeta('rootstock');
  @override
  late final GeneratedColumn<String> rootstock = GeneratedColumn<String>(
    'rootstock',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plantingYearMeta = const VerificationMeta('plantingYear');
  @override
  late final GeneratedColumn<int> plantingYear = GeneratedColumn<int>(
    'planting_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowSpacingMMeta = const VerificationMeta('rowSpacingM');
  @override
  late final GeneratedColumn<double> rowSpacingM = GeneratedColumn<double>(
    'row_spacing_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vineSpacingMMeta = const VerificationMeta('vineSpacingM');
  @override
  late final GeneratedColumn<double> vineSpacingM = GeneratedColumn<double>(
    'vine_spacing_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowCountMeta = const VerificationMeta('rowCount');
  @override
  late final GeneratedColumn<int> rowCount = GeneratedColumn<int>(
    'row_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowAzimuthDegMeta = const VerificationMeta('rowAzimuthDeg');
  @override
  late final GeneratedColumn<double> rowAzimuthDeg = GeneratedColumn<double>(
    'row_azimuth_deg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trainingSystemMeta = const VerificationMeta('trainingSystem');
  @override
  late final GeneratedColumn<String> trainingSystem = GeneratedColumn<String>(
    'training_system',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cropEppoCodeMeta = const VerificationMeta('cropEppoCode');
  @override
  late final GeneratedColumn<String> cropEppoCode = GeneratedColumn<String>(
    'crop_eppo_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta('validFrom');
  @override
  late final GeneratedColumn<DateTime> validFrom = GeneratedColumn<DateTime>(
    'valid_from',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _validToMeta = const VerificationMeta('validTo');
  @override
  late final GeneratedColumn<DateTime> validTo = GeneratedColumn<DateTime>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _predecessorIdMeta = const VerificationMeta('predecessorId');
  @override
  late final GeneratedColumn<String> predecessorId = GeneratedColumn<String>(
    'predecessor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _geometryNeedsReviewMeta = const VerificationMeta(
    'geometryNeedsReview',
  );
  @override
  late final GeneratedColumn<bool> geometryNeedsReview = GeneratedColumn<bool>(
    'geometry_needs_review',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("geometry_needs_review" IN (0, 1))',
    ),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    fieldName,
    fieldLabel,
    kind,
    geometry,
    areaM2Calc,
    areaM2Official,
    varietyId,
    rootstock,
    plantingYear,
    rowSpacingM,
    vineSpacingM,
    rowCount,
    rowAzimuthDeg,
    trainingSystem,
    cropEppoCode,
    status,
    validFrom,
    validTo,
    predecessorId,
    geometryNeedsReview,
    notes,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_plots';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPlot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('field_name')) {
      context.handle(
        _fieldNameMeta,
        fieldName.isAcceptableOrUnknown(data['field_name']!, _fieldNameMeta),
      );
    }
    if (data.containsKey('field_label')) {
      context.handle(
        _fieldLabelMeta,
        fieldLabel.isAcceptableOrUnknown(data['field_label']!, _fieldLabelMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('geometry')) {
      context.handle(
        _geometryMeta,
        geometry.isAcceptableOrUnknown(data['geometry']!, _geometryMeta),
      );
    } else if (isInserting) {
      context.missing(_geometryMeta);
    }
    if (data.containsKey('area_m2_calc')) {
      context.handle(
        _areaM2CalcMeta,
        areaM2Calc.isAcceptableOrUnknown(data['area_m2_calc']!, _areaM2CalcMeta),
      );
    } else if (isInserting) {
      context.missing(_areaM2CalcMeta);
    }
    if (data.containsKey('area_m2_official')) {
      context.handle(
        _areaM2OfficialMeta,
        areaM2Official.isAcceptableOrUnknown(data['area_m2_official']!, _areaM2OfficialMeta),
      );
    }
    if (data.containsKey('variety_id')) {
      context.handle(
        _varietyIdMeta,
        varietyId.isAcceptableOrUnknown(data['variety_id']!, _varietyIdMeta),
      );
    }
    if (data.containsKey('rootstock')) {
      context.handle(
        _rootstockMeta,
        rootstock.isAcceptableOrUnknown(data['rootstock']!, _rootstockMeta),
      );
    }
    if (data.containsKey('planting_year')) {
      context.handle(
        _plantingYearMeta,
        plantingYear.isAcceptableOrUnknown(data['planting_year']!, _plantingYearMeta),
      );
    }
    if (data.containsKey('row_spacing_m')) {
      context.handle(
        _rowSpacingMMeta,
        rowSpacingM.isAcceptableOrUnknown(data['row_spacing_m']!, _rowSpacingMMeta),
      );
    }
    if (data.containsKey('vine_spacing_m')) {
      context.handle(
        _vineSpacingMMeta,
        vineSpacingM.isAcceptableOrUnknown(data['vine_spacing_m']!, _vineSpacingMMeta),
      );
    }
    if (data.containsKey('row_count')) {
      context.handle(
        _rowCountMeta,
        rowCount.isAcceptableOrUnknown(data['row_count']!, _rowCountMeta),
      );
    }
    if (data.containsKey('row_azimuth_deg')) {
      context.handle(
        _rowAzimuthDegMeta,
        rowAzimuthDeg.isAcceptableOrUnknown(data['row_azimuth_deg']!, _rowAzimuthDegMeta),
      );
    }
    if (data.containsKey('training_system')) {
      context.handle(
        _trainingSystemMeta,
        trainingSystem.isAcceptableOrUnknown(data['training_system']!, _trainingSystemMeta),
      );
    }
    if (data.containsKey('crop_eppo_code')) {
      context.handle(
        _cropEppoCodeMeta,
        cropEppoCode.isAcceptableOrUnknown(data['crop_eppo_code']!, _cropEppoCodeMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    } else if (isInserting) {
      context.missing(_validFromMeta);
    }
    if (data.containsKey('valid_to')) {
      context.handle(_validToMeta, validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta));
    }
    if (data.containsKey('predecessor_id')) {
      context.handle(
        _predecessorIdMeta,
        predecessorId.isAcceptableOrUnknown(data['predecessor_id']!, _predecessorIdMeta),
      );
    }
    if (data.containsKey('geometry_needs_review')) {
      context.handle(
        _geometryNeedsReviewMeta,
        geometryNeedsReview.isAcceptableOrUnknown(
          data['geometry_needs_review']!,
          _geometryNeedsReviewMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_geometryNeedsReviewMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPlot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPlot(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      fieldName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_name'],
      ),
      fieldLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_label'],
      ),
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      geometry: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}geometry'],
      )!,
      areaM2Calc: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}area_m2_calc'],
      )!,
      areaM2Official: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}area_m2_official'],
      ),
      varietyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variety_id'],
      ),
      rootstock: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rootstock'],
      ),
      plantingYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planting_year'],
      ),
      rowSpacingM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}row_spacing_m'],
      ),
      vineSpacingM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}vine_spacing_m'],
      ),
      rowCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_count'],
      ),
      rowAzimuthDeg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}row_azimuth_deg'],
      ),
      trainingSystem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}training_system'],
      ),
      cropEppoCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}crop_eppo_code'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}valid_from'],
      )!,
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}valid_to'],
      ),
      predecessorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}predecessor_id'],
      ),
      geometryNeedsReview: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}geometry_needs_review'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalPlotsTable createAlias(String alias) {
    return $LocalPlotsTable(attachedDatabase, alias);
  }
}

class LocalPlot extends DataClass implements Insertable<LocalPlot> {
  final String id;
  final String name;
  final String? fieldName;
  final String? fieldLabel;
  final String kind;
  final String geometry;
  final double areaM2Calc;
  final double? areaM2Official;
  final String? varietyId;
  final String? rootstock;
  final int? plantingYear;
  final double? rowSpacingM;
  final double? vineSpacingM;
  final int? rowCount;
  final double? rowAzimuthDeg;
  final String? trainingSystem;
  final String? cropEppoCode;
  final String status;
  final DateTime validFrom;
  final DateTime? validTo;
  final String? predecessorId;
  final bool geometryNeedsReview;
  final String? notes;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalPlot({
    required this.id,
    required this.name,
    this.fieldName,
    this.fieldLabel,
    required this.kind,
    required this.geometry,
    required this.areaM2Calc,
    this.areaM2Official,
    this.varietyId,
    this.rootstock,
    this.plantingYear,
    this.rowSpacingM,
    this.vineSpacingM,
    this.rowCount,
    this.rowAzimuthDeg,
    this.trainingSystem,
    this.cropEppoCode,
    required this.status,
    required this.validFrom,
    this.validTo,
    this.predecessorId,
    required this.geometryNeedsReview,
    this.notes,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || fieldName != null) {
      map['field_name'] = Variable<String>(fieldName);
    }
    if (!nullToAbsent || fieldLabel != null) {
      map['field_label'] = Variable<String>(fieldLabel);
    }
    map['kind'] = Variable<String>(kind);
    map['geometry'] = Variable<String>(geometry);
    map['area_m2_calc'] = Variable<double>(areaM2Calc);
    if (!nullToAbsent || areaM2Official != null) {
      map['area_m2_official'] = Variable<double>(areaM2Official);
    }
    if (!nullToAbsent || varietyId != null) {
      map['variety_id'] = Variable<String>(varietyId);
    }
    if (!nullToAbsent || rootstock != null) {
      map['rootstock'] = Variable<String>(rootstock);
    }
    if (!nullToAbsent || plantingYear != null) {
      map['planting_year'] = Variable<int>(plantingYear);
    }
    if (!nullToAbsent || rowSpacingM != null) {
      map['row_spacing_m'] = Variable<double>(rowSpacingM);
    }
    if (!nullToAbsent || vineSpacingM != null) {
      map['vine_spacing_m'] = Variable<double>(vineSpacingM);
    }
    if (!nullToAbsent || rowCount != null) {
      map['row_count'] = Variable<int>(rowCount);
    }
    if (!nullToAbsent || rowAzimuthDeg != null) {
      map['row_azimuth_deg'] = Variable<double>(rowAzimuthDeg);
    }
    if (!nullToAbsent || trainingSystem != null) {
      map['training_system'] = Variable<String>(trainingSystem);
    }
    if (!nullToAbsent || cropEppoCode != null) {
      map['crop_eppo_code'] = Variable<String>(cropEppoCode);
    }
    map['status'] = Variable<String>(status);
    map['valid_from'] = Variable<DateTime>(validFrom);
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<DateTime>(validTo);
    }
    if (!nullToAbsent || predecessorId != null) {
      map['predecessor_id'] = Variable<String>(predecessorId);
    }
    map['geometry_needs_review'] = Variable<bool>(geometryNeedsReview);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalPlotsCompanion toCompanion(bool nullToAbsent) {
    return LocalPlotsCompanion(
      id: Value(id),
      name: Value(name),
      fieldName: fieldName == null && nullToAbsent ? const Value.absent() : Value(fieldName),
      fieldLabel: fieldLabel == null && nullToAbsent ? const Value.absent() : Value(fieldLabel),
      kind: Value(kind),
      geometry: Value(geometry),
      areaM2Calc: Value(areaM2Calc),
      areaM2Official: areaM2Official == null && nullToAbsent
          ? const Value.absent()
          : Value(areaM2Official),
      varietyId: varietyId == null && nullToAbsent ? const Value.absent() : Value(varietyId),
      rootstock: rootstock == null && nullToAbsent ? const Value.absent() : Value(rootstock),
      plantingYear: plantingYear == null && nullToAbsent
          ? const Value.absent()
          : Value(plantingYear),
      rowSpacingM: rowSpacingM == null && nullToAbsent ? const Value.absent() : Value(rowSpacingM),
      vineSpacingM: vineSpacingM == null && nullToAbsent
          ? const Value.absent()
          : Value(vineSpacingM),
      rowCount: rowCount == null && nullToAbsent ? const Value.absent() : Value(rowCount),
      rowAzimuthDeg: rowAzimuthDeg == null && nullToAbsent
          ? const Value.absent()
          : Value(rowAzimuthDeg),
      trainingSystem: trainingSystem == null && nullToAbsent
          ? const Value.absent()
          : Value(trainingSystem),
      cropEppoCode: cropEppoCode == null && nullToAbsent
          ? const Value.absent()
          : Value(cropEppoCode),
      status: Value(status),
      validFrom: Value(validFrom),
      validTo: validTo == null && nullToAbsent ? const Value.absent() : Value(validTo),
      predecessorId: predecessorId == null && nullToAbsent
          ? const Value.absent()
          : Value(predecessorId),
      geometryNeedsReview: Value(geometryNeedsReview),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalPlot.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPlot(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      fieldName: serializer.fromJson<String?>(json['fieldName']),
      fieldLabel: serializer.fromJson<String?>(json['fieldLabel']),
      kind: serializer.fromJson<String>(json['kind']),
      geometry: serializer.fromJson<String>(json['geometry']),
      areaM2Calc: serializer.fromJson<double>(json['areaM2Calc']),
      areaM2Official: serializer.fromJson<double?>(json['areaM2Official']),
      varietyId: serializer.fromJson<String?>(json['varietyId']),
      rootstock: serializer.fromJson<String?>(json['rootstock']),
      plantingYear: serializer.fromJson<int?>(json['plantingYear']),
      rowSpacingM: serializer.fromJson<double?>(json['rowSpacingM']),
      vineSpacingM: serializer.fromJson<double?>(json['vineSpacingM']),
      rowCount: serializer.fromJson<int?>(json['rowCount']),
      rowAzimuthDeg: serializer.fromJson<double?>(json['rowAzimuthDeg']),
      trainingSystem: serializer.fromJson<String?>(json['trainingSystem']),
      cropEppoCode: serializer.fromJson<String?>(json['cropEppoCode']),
      status: serializer.fromJson<String>(json['status']),
      validFrom: serializer.fromJson<DateTime>(json['validFrom']),
      validTo: serializer.fromJson<DateTime?>(json['validTo']),
      predecessorId: serializer.fromJson<String?>(json['predecessorId']),
      geometryNeedsReview: serializer.fromJson<bool>(json['geometryNeedsReview']),
      notes: serializer.fromJson<String?>(json['notes']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'fieldName': serializer.toJson<String?>(fieldName),
      'fieldLabel': serializer.toJson<String?>(fieldLabel),
      'kind': serializer.toJson<String>(kind),
      'geometry': serializer.toJson<String>(geometry),
      'areaM2Calc': serializer.toJson<double>(areaM2Calc),
      'areaM2Official': serializer.toJson<double?>(areaM2Official),
      'varietyId': serializer.toJson<String?>(varietyId),
      'rootstock': serializer.toJson<String?>(rootstock),
      'plantingYear': serializer.toJson<int?>(plantingYear),
      'rowSpacingM': serializer.toJson<double?>(rowSpacingM),
      'vineSpacingM': serializer.toJson<double?>(vineSpacingM),
      'rowCount': serializer.toJson<int?>(rowCount),
      'rowAzimuthDeg': serializer.toJson<double?>(rowAzimuthDeg),
      'trainingSystem': serializer.toJson<String?>(trainingSystem),
      'cropEppoCode': serializer.toJson<String?>(cropEppoCode),
      'status': serializer.toJson<String>(status),
      'validFrom': serializer.toJson<DateTime>(validFrom),
      'validTo': serializer.toJson<DateTime?>(validTo),
      'predecessorId': serializer.toJson<String?>(predecessorId),
      'geometryNeedsReview': serializer.toJson<bool>(geometryNeedsReview),
      'notes': serializer.toJson<String?>(notes),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalPlot copyWith({
    String? id,
    String? name,
    Value<String?> fieldName = const Value.absent(),
    Value<String?> fieldLabel = const Value.absent(),
    String? kind,
    String? geometry,
    double? areaM2Calc,
    Value<double?> areaM2Official = const Value.absent(),
    Value<String?> varietyId = const Value.absent(),
    Value<String?> rootstock = const Value.absent(),
    Value<int?> plantingYear = const Value.absent(),
    Value<double?> rowSpacingM = const Value.absent(),
    Value<double?> vineSpacingM = const Value.absent(),
    Value<int?> rowCount = const Value.absent(),
    Value<double?> rowAzimuthDeg = const Value.absent(),
    Value<String?> trainingSystem = const Value.absent(),
    Value<String?> cropEppoCode = const Value.absent(),
    String? status,
    DateTime? validFrom,
    Value<DateTime?> validTo = const Value.absent(),
    Value<String?> predecessorId = const Value.absent(),
    bool? geometryNeedsReview,
    Value<String?> notes = const Value.absent(),
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalPlot(
    id: id ?? this.id,
    name: name ?? this.name,
    fieldName: fieldName.present ? fieldName.value : this.fieldName,
    fieldLabel: fieldLabel.present ? fieldLabel.value : this.fieldLabel,
    kind: kind ?? this.kind,
    geometry: geometry ?? this.geometry,
    areaM2Calc: areaM2Calc ?? this.areaM2Calc,
    areaM2Official: areaM2Official.present ? areaM2Official.value : this.areaM2Official,
    varietyId: varietyId.present ? varietyId.value : this.varietyId,
    rootstock: rootstock.present ? rootstock.value : this.rootstock,
    plantingYear: plantingYear.present ? plantingYear.value : this.plantingYear,
    rowSpacingM: rowSpacingM.present ? rowSpacingM.value : this.rowSpacingM,
    vineSpacingM: vineSpacingM.present ? vineSpacingM.value : this.vineSpacingM,
    rowCount: rowCount.present ? rowCount.value : this.rowCount,
    rowAzimuthDeg: rowAzimuthDeg.present ? rowAzimuthDeg.value : this.rowAzimuthDeg,
    trainingSystem: trainingSystem.present ? trainingSystem.value : this.trainingSystem,
    cropEppoCode: cropEppoCode.present ? cropEppoCode.value : this.cropEppoCode,
    status: status ?? this.status,
    validFrom: validFrom ?? this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
    predecessorId: predecessorId.present ? predecessorId.value : this.predecessorId,
    geometryNeedsReview: geometryNeedsReview ?? this.geometryNeedsReview,
    notes: notes.present ? notes.value : this.notes,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalPlot copyWithCompanion(LocalPlotsCompanion data) {
    return LocalPlot(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      fieldName: data.fieldName.present ? data.fieldName.value : this.fieldName,
      fieldLabel: data.fieldLabel.present ? data.fieldLabel.value : this.fieldLabel,
      kind: data.kind.present ? data.kind.value : this.kind,
      geometry: data.geometry.present ? data.geometry.value : this.geometry,
      areaM2Calc: data.areaM2Calc.present ? data.areaM2Calc.value : this.areaM2Calc,
      areaM2Official: data.areaM2Official.present ? data.areaM2Official.value : this.areaM2Official,
      varietyId: data.varietyId.present ? data.varietyId.value : this.varietyId,
      rootstock: data.rootstock.present ? data.rootstock.value : this.rootstock,
      plantingYear: data.plantingYear.present ? data.plantingYear.value : this.plantingYear,
      rowSpacingM: data.rowSpacingM.present ? data.rowSpacingM.value : this.rowSpacingM,
      vineSpacingM: data.vineSpacingM.present ? data.vineSpacingM.value : this.vineSpacingM,
      rowCount: data.rowCount.present ? data.rowCount.value : this.rowCount,
      rowAzimuthDeg: data.rowAzimuthDeg.present ? data.rowAzimuthDeg.value : this.rowAzimuthDeg,
      trainingSystem: data.trainingSystem.present ? data.trainingSystem.value : this.trainingSystem,
      cropEppoCode: data.cropEppoCode.present ? data.cropEppoCode.value : this.cropEppoCode,
      status: data.status.present ? data.status.value : this.status,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
      predecessorId: data.predecessorId.present ? data.predecessorId.value : this.predecessorId,
      geometryNeedsReview: data.geometryNeedsReview.present
          ? data.geometryNeedsReview.value
          : this.geometryNeedsReview,
      notes: data.notes.present ? data.notes.value : this.notes,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlot(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('fieldName: $fieldName, ')
          ..write('fieldLabel: $fieldLabel, ')
          ..write('kind: $kind, ')
          ..write('geometry: $geometry, ')
          ..write('areaM2Calc: $areaM2Calc, ')
          ..write('areaM2Official: $areaM2Official, ')
          ..write('varietyId: $varietyId, ')
          ..write('rootstock: $rootstock, ')
          ..write('plantingYear: $plantingYear, ')
          ..write('rowSpacingM: $rowSpacingM, ')
          ..write('vineSpacingM: $vineSpacingM, ')
          ..write('rowCount: $rowCount, ')
          ..write('rowAzimuthDeg: $rowAzimuthDeg, ')
          ..write('trainingSystem: $trainingSystem, ')
          ..write('cropEppoCode: $cropEppoCode, ')
          ..write('status: $status, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('predecessorId: $predecessorId, ')
          ..write('geometryNeedsReview: $geometryNeedsReview, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    fieldName,
    fieldLabel,
    kind,
    geometry,
    areaM2Calc,
    areaM2Official,
    varietyId,
    rootstock,
    plantingYear,
    rowSpacingM,
    vineSpacingM,
    rowCount,
    rowAzimuthDeg,
    trainingSystem,
    cropEppoCode,
    status,
    validFrom,
    validTo,
    predecessorId,
    geometryNeedsReview,
    notes,
    active,
    version,
    serverSeq,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPlot &&
          other.id == this.id &&
          other.name == this.name &&
          other.fieldName == this.fieldName &&
          other.fieldLabel == this.fieldLabel &&
          other.kind == this.kind &&
          other.geometry == this.geometry &&
          other.areaM2Calc == this.areaM2Calc &&
          other.areaM2Official == this.areaM2Official &&
          other.varietyId == this.varietyId &&
          other.rootstock == this.rootstock &&
          other.plantingYear == this.plantingYear &&
          other.rowSpacingM == this.rowSpacingM &&
          other.vineSpacingM == this.vineSpacingM &&
          other.rowCount == this.rowCount &&
          other.rowAzimuthDeg == this.rowAzimuthDeg &&
          other.trainingSystem == this.trainingSystem &&
          other.cropEppoCode == this.cropEppoCode &&
          other.status == this.status &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo &&
          other.predecessorId == this.predecessorId &&
          other.geometryNeedsReview == this.geometryNeedsReview &&
          other.notes == this.notes &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalPlotsCompanion extends UpdateCompanion<LocalPlot> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> fieldName;
  final Value<String?> fieldLabel;
  final Value<String> kind;
  final Value<String> geometry;
  final Value<double> areaM2Calc;
  final Value<double?> areaM2Official;
  final Value<String?> varietyId;
  final Value<String?> rootstock;
  final Value<int?> plantingYear;
  final Value<double?> rowSpacingM;
  final Value<double?> vineSpacingM;
  final Value<int?> rowCount;
  final Value<double?> rowAzimuthDeg;
  final Value<String?> trainingSystem;
  final Value<String?> cropEppoCode;
  final Value<String> status;
  final Value<DateTime> validFrom;
  final Value<DateTime?> validTo;
  final Value<String?> predecessorId;
  final Value<bool> geometryNeedsReview;
  final Value<String?> notes;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalPlotsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.fieldName = const Value.absent(),
    this.fieldLabel = const Value.absent(),
    this.kind = const Value.absent(),
    this.geometry = const Value.absent(),
    this.areaM2Calc = const Value.absent(),
    this.areaM2Official = const Value.absent(),
    this.varietyId = const Value.absent(),
    this.rootstock = const Value.absent(),
    this.plantingYear = const Value.absent(),
    this.rowSpacingM = const Value.absent(),
    this.vineSpacingM = const Value.absent(),
    this.rowCount = const Value.absent(),
    this.rowAzimuthDeg = const Value.absent(),
    this.trainingSystem = const Value.absent(),
    this.cropEppoCode = const Value.absent(),
    this.status = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
    this.predecessorId = const Value.absent(),
    this.geometryNeedsReview = const Value.absent(),
    this.notes = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPlotsCompanion.insert({
    required String id,
    required String name,
    this.fieldName = const Value.absent(),
    this.fieldLabel = const Value.absent(),
    required String kind,
    required String geometry,
    required double areaM2Calc,
    this.areaM2Official = const Value.absent(),
    this.varietyId = const Value.absent(),
    this.rootstock = const Value.absent(),
    this.plantingYear = const Value.absent(),
    this.rowSpacingM = const Value.absent(),
    this.vineSpacingM = const Value.absent(),
    this.rowCount = const Value.absent(),
    this.rowAzimuthDeg = const Value.absent(),
    this.trainingSystem = const Value.absent(),
    this.cropEppoCode = const Value.absent(),
    required String status,
    required DateTime validFrom,
    this.validTo = const Value.absent(),
    this.predecessorId = const Value.absent(),
    required bool geometryNeedsReview,
    this.notes = const Value.absent(),
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       kind = Value(kind),
       geometry = Value(geometry),
       areaM2Calc = Value(areaM2Calc),
       status = Value(status),
       validFrom = Value(validFrom),
       geometryNeedsReview = Value(geometryNeedsReview),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalPlot> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? fieldName,
    Expression<String>? fieldLabel,
    Expression<String>? kind,
    Expression<String>? geometry,
    Expression<double>? areaM2Calc,
    Expression<double>? areaM2Official,
    Expression<String>? varietyId,
    Expression<String>? rootstock,
    Expression<int>? plantingYear,
    Expression<double>? rowSpacingM,
    Expression<double>? vineSpacingM,
    Expression<int>? rowCount,
    Expression<double>? rowAzimuthDeg,
    Expression<String>? trainingSystem,
    Expression<String>? cropEppoCode,
    Expression<String>? status,
    Expression<DateTime>? validFrom,
    Expression<DateTime>? validTo,
    Expression<String>? predecessorId,
    Expression<bool>? geometryNeedsReview,
    Expression<String>? notes,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (fieldName != null) 'field_name': fieldName,
      if (fieldLabel != null) 'field_label': fieldLabel,
      if (kind != null) 'kind': kind,
      if (geometry != null) 'geometry': geometry,
      if (areaM2Calc != null) 'area_m2_calc': areaM2Calc,
      if (areaM2Official != null) 'area_m2_official': areaM2Official,
      if (varietyId != null) 'variety_id': varietyId,
      if (rootstock != null) 'rootstock': rootstock,
      if (plantingYear != null) 'planting_year': plantingYear,
      if (rowSpacingM != null) 'row_spacing_m': rowSpacingM,
      if (vineSpacingM != null) 'vine_spacing_m': vineSpacingM,
      if (rowCount != null) 'row_count': rowCount,
      if (rowAzimuthDeg != null) 'row_azimuth_deg': rowAzimuthDeg,
      if (trainingSystem != null) 'training_system': trainingSystem,
      if (cropEppoCode != null) 'crop_eppo_code': cropEppoCode,
      if (status != null) 'status': status,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
      if (predecessorId != null) 'predecessor_id': predecessorId,
      if (geometryNeedsReview != null) 'geometry_needs_review': geometryNeedsReview,
      if (notes != null) 'notes': notes,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPlotsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? fieldName,
    Value<String?>? fieldLabel,
    Value<String>? kind,
    Value<String>? geometry,
    Value<double>? areaM2Calc,
    Value<double?>? areaM2Official,
    Value<String?>? varietyId,
    Value<String?>? rootstock,
    Value<int?>? plantingYear,
    Value<double?>? rowSpacingM,
    Value<double?>? vineSpacingM,
    Value<int?>? rowCount,
    Value<double?>? rowAzimuthDeg,
    Value<String?>? trainingSystem,
    Value<String?>? cropEppoCode,
    Value<String>? status,
    Value<DateTime>? validFrom,
    Value<DateTime?>? validTo,
    Value<String?>? predecessorId,
    Value<bool>? geometryNeedsReview,
    Value<String?>? notes,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalPlotsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      fieldName: fieldName ?? this.fieldName,
      fieldLabel: fieldLabel ?? this.fieldLabel,
      kind: kind ?? this.kind,
      geometry: geometry ?? this.geometry,
      areaM2Calc: areaM2Calc ?? this.areaM2Calc,
      areaM2Official: areaM2Official ?? this.areaM2Official,
      varietyId: varietyId ?? this.varietyId,
      rootstock: rootstock ?? this.rootstock,
      plantingYear: plantingYear ?? this.plantingYear,
      rowSpacingM: rowSpacingM ?? this.rowSpacingM,
      vineSpacingM: vineSpacingM ?? this.vineSpacingM,
      rowCount: rowCount ?? this.rowCount,
      rowAzimuthDeg: rowAzimuthDeg ?? this.rowAzimuthDeg,
      trainingSystem: trainingSystem ?? this.trainingSystem,
      cropEppoCode: cropEppoCode ?? this.cropEppoCode,
      status: status ?? this.status,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
      predecessorId: predecessorId ?? this.predecessorId,
      geometryNeedsReview: geometryNeedsReview ?? this.geometryNeedsReview,
      notes: notes ?? this.notes,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (fieldName.present) {
      map['field_name'] = Variable<String>(fieldName.value);
    }
    if (fieldLabel.present) {
      map['field_label'] = Variable<String>(fieldLabel.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (geometry.present) {
      map['geometry'] = Variable<String>(geometry.value);
    }
    if (areaM2Calc.present) {
      map['area_m2_calc'] = Variable<double>(areaM2Calc.value);
    }
    if (areaM2Official.present) {
      map['area_m2_official'] = Variable<double>(areaM2Official.value);
    }
    if (varietyId.present) {
      map['variety_id'] = Variable<String>(varietyId.value);
    }
    if (rootstock.present) {
      map['rootstock'] = Variable<String>(rootstock.value);
    }
    if (plantingYear.present) {
      map['planting_year'] = Variable<int>(plantingYear.value);
    }
    if (rowSpacingM.present) {
      map['row_spacing_m'] = Variable<double>(rowSpacingM.value);
    }
    if (vineSpacingM.present) {
      map['vine_spacing_m'] = Variable<double>(vineSpacingM.value);
    }
    if (rowCount.present) {
      map['row_count'] = Variable<int>(rowCount.value);
    }
    if (rowAzimuthDeg.present) {
      map['row_azimuth_deg'] = Variable<double>(rowAzimuthDeg.value);
    }
    if (trainingSystem.present) {
      map['training_system'] = Variable<String>(trainingSystem.value);
    }
    if (cropEppoCode.present) {
      map['crop_eppo_code'] = Variable<String>(cropEppoCode.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<DateTime>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<DateTime>(validTo.value);
    }
    if (predecessorId.present) {
      map['predecessor_id'] = Variable<String>(predecessorId.value);
    }
    if (geometryNeedsReview.present) {
      map['geometry_needs_review'] = Variable<bool>(geometryNeedsReview.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlotsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('fieldName: $fieldName, ')
          ..write('fieldLabel: $fieldLabel, ')
          ..write('kind: $kind, ')
          ..write('geometry: $geometry, ')
          ..write('areaM2Calc: $areaM2Calc, ')
          ..write('areaM2Official: $areaM2Official, ')
          ..write('varietyId: $varietyId, ')
          ..write('rootstock: $rootstock, ')
          ..write('plantingYear: $plantingYear, ')
          ..write('rowSpacingM: $rowSpacingM, ')
          ..write('vineSpacingM: $vineSpacingM, ')
          ..write('rowCount: $rowCount, ')
          ..write('rowAzimuthDeg: $rowAzimuthDeg, ')
          ..write('trainingSystem: $trainingSystem, ')
          ..write('cropEppoCode: $cropEppoCode, ')
          ..write('status: $status, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('predecessorId: $predecessorId, ')
          ..write('geometryNeedsReview: $geometryNeedsReview, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPlotParcelsTable extends LocalPlotParcels
    with TableInfo<$LocalPlotParcelsTable, LocalPlotParcel> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPlotParcelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plotIdMeta = const VerificationMeta('plotId');
  @override
  late final GeneratedColumn<String> plotId = GeneratedColumn<String>(
    'plot_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cadastralParcelIdMeta = const VerificationMeta(
    'cadastralParcelId',
  );
  @override
  late final GeneratedColumn<String> cadastralParcelId = GeneratedColumn<String>(
    'cadastral_parcel_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _districtNumberMeta = const VerificationMeta('districtNumber');
  @override
  late final GeneratedColumn<String> districtNumber = GeneratedColumn<String>(
    'district_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _districtMeta = const VerificationMeta('district');
  @override
  late final GeneratedColumn<String> district = GeneratedColumn<String>(
    'district',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flurMeta = const VerificationMeta('flur');
  @override
  late final GeneratedColumn<int> flur = GeneratedColumn<int>(
    'flur',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parcelNumberMeta = const VerificationMeta('parcelNumber');
  @override
  late final GeneratedColumn<String> parcelNumber = GeneratedColumn<String>(
    'parcel_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parcelAreaM2Meta = const VerificationMeta('parcelAreaM2');
  @override
  late final GeneratedColumn<double> parcelAreaM2 = GeneratedColumn<double>(
    'parcel_area_m2',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shareM2Meta = const VerificationMeta('shareM2');
  @override
  late final GeneratedColumn<double> shareM2 = GeneratedColumn<double>(
    'share_m2',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siteNameMeta = const VerificationMeta('siteName');
  @override
  late final GeneratedColumn<String> siteName = GeneratedColumn<String>(
    'site_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _siteNumberMeta = const VerificationMeta('siteNumber');
  @override
  late final GeneratedColumn<String> siteNumber = GeneratedColumn<String>(
    'site_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownedMeta = const VerificationMeta('owned');
  @override
  late final GeneratedColumn<bool> owned = GeneratedColumn<bool>(
    'owned',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("owned" IN (0, 1))'),
  );
  static const VerificationMeta _cooperativeDeliveryMeta = const VerificationMeta(
    'cooperativeDelivery',
  );
  @override
  late final GeneratedColumn<bool> cooperativeDelivery = GeneratedColumn<bool>(
    'cooperative_delivery',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("cooperative_delivery" IN (0, 1))',
    ),
  );
  static const VerificationMeta _geometryMeta = const VerificationMeta('geometry');
  @override
  late final GeneratedColumn<String> geometry = GeneratedColumn<String>(
    'geometry',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    plotId,
    cadastralParcelId,
    districtNumber,
    district,
    flur,
    parcelNumber,
    parcelAreaM2,
    shareM2,
    siteName,
    siteNumber,
    owned,
    cooperativeDelivery,
    geometry,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_plot_parcels';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPlotParcel> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plot_id')) {
      context.handle(_plotIdMeta, plotId.isAcceptableOrUnknown(data['plot_id']!, _plotIdMeta));
    } else if (isInserting) {
      context.missing(_plotIdMeta);
    }
    if (data.containsKey('cadastral_parcel_id')) {
      context.handle(
        _cadastralParcelIdMeta,
        cadastralParcelId.isAcceptableOrUnknown(
          data['cadastral_parcel_id']!,
          _cadastralParcelIdMeta,
        ),
      );
    }
    if (data.containsKey('district_number')) {
      context.handle(
        _districtNumberMeta,
        districtNumber.isAcceptableOrUnknown(data['district_number']!, _districtNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_districtNumberMeta);
    }
    if (data.containsKey('district')) {
      context.handle(
        _districtMeta,
        district.isAcceptableOrUnknown(data['district']!, _districtMeta),
      );
    } else if (isInserting) {
      context.missing(_districtMeta);
    }
    if (data.containsKey('flur')) {
      context.handle(_flurMeta, flur.isAcceptableOrUnknown(data['flur']!, _flurMeta));
    } else if (isInserting) {
      context.missing(_flurMeta);
    }
    if (data.containsKey('parcel_number')) {
      context.handle(
        _parcelNumberMeta,
        parcelNumber.isAcceptableOrUnknown(data['parcel_number']!, _parcelNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_parcelNumberMeta);
    }
    if (data.containsKey('parcel_area_m2')) {
      context.handle(
        _parcelAreaM2Meta,
        parcelAreaM2.isAcceptableOrUnknown(data['parcel_area_m2']!, _parcelAreaM2Meta),
      );
    }
    if (data.containsKey('share_m2')) {
      context.handle(_shareM2Meta, shareM2.isAcceptableOrUnknown(data['share_m2']!, _shareM2Meta));
    } else if (isInserting) {
      context.missing(_shareM2Meta);
    }
    if (data.containsKey('site_name')) {
      context.handle(
        _siteNameMeta,
        siteName.isAcceptableOrUnknown(data['site_name']!, _siteNameMeta),
      );
    }
    if (data.containsKey('site_number')) {
      context.handle(
        _siteNumberMeta,
        siteNumber.isAcceptableOrUnknown(data['site_number']!, _siteNumberMeta),
      );
    }
    if (data.containsKey('owned')) {
      context.handle(_ownedMeta, owned.isAcceptableOrUnknown(data['owned']!, _ownedMeta));
    }
    if (data.containsKey('cooperative_delivery')) {
      context.handle(
        _cooperativeDeliveryMeta,
        cooperativeDelivery.isAcceptableOrUnknown(
          data['cooperative_delivery']!,
          _cooperativeDeliveryMeta,
        ),
      );
    }
    if (data.containsKey('geometry')) {
      context.handle(
        _geometryMeta,
        geometry.isAcceptableOrUnknown(data['geometry']!, _geometryMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPlotParcel map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPlotParcel(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      plotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_id'],
      )!,
      cadastralParcelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cadastral_parcel_id'],
      ),
      districtNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}district_number'],
      )!,
      district: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}district'],
      )!,
      flur: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}flur'])!,
      parcelNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parcel_number'],
      )!,
      parcelAreaM2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}parcel_area_m2'],
      ),
      shareM2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}share_m2'],
      )!,
      siteName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_name'],
      ),
      siteNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_number'],
      ),
      owned: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}owned']),
      cooperativeDelivery: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}cooperative_delivery'],
      ),
      geometry: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}geometry'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalPlotParcelsTable createAlias(String alias) {
    return $LocalPlotParcelsTable(attachedDatabase, alias);
  }
}

class LocalPlotParcel extends DataClass implements Insertable<LocalPlotParcel> {
  final String id;
  final String plotId;
  final String? cadastralParcelId;
  final String districtNumber;
  final String district;
  final int flur;
  final String parcelNumber;
  final double? parcelAreaM2;
  final double shareM2;
  final String? siteName;
  final String? siteNumber;
  final bool? owned;
  final bool? cooperativeDelivery;
  final String? geometry;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalPlotParcel({
    required this.id,
    required this.plotId,
    this.cadastralParcelId,
    required this.districtNumber,
    required this.district,
    required this.flur,
    required this.parcelNumber,
    this.parcelAreaM2,
    required this.shareM2,
    this.siteName,
    this.siteNumber,
    this.owned,
    this.cooperativeDelivery,
    this.geometry,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plot_id'] = Variable<String>(plotId);
    if (!nullToAbsent || cadastralParcelId != null) {
      map['cadastral_parcel_id'] = Variable<String>(cadastralParcelId);
    }
    map['district_number'] = Variable<String>(districtNumber);
    map['district'] = Variable<String>(district);
    map['flur'] = Variable<int>(flur);
    map['parcel_number'] = Variable<String>(parcelNumber);
    if (!nullToAbsent || parcelAreaM2 != null) {
      map['parcel_area_m2'] = Variable<double>(parcelAreaM2);
    }
    map['share_m2'] = Variable<double>(shareM2);
    if (!nullToAbsent || siteName != null) {
      map['site_name'] = Variable<String>(siteName);
    }
    if (!nullToAbsent || siteNumber != null) {
      map['site_number'] = Variable<String>(siteNumber);
    }
    if (!nullToAbsent || owned != null) {
      map['owned'] = Variable<bool>(owned);
    }
    if (!nullToAbsent || cooperativeDelivery != null) {
      map['cooperative_delivery'] = Variable<bool>(cooperativeDelivery);
    }
    if (!nullToAbsent || geometry != null) {
      map['geometry'] = Variable<String>(geometry);
    }
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalPlotParcelsCompanion toCompanion(bool nullToAbsent) {
    return LocalPlotParcelsCompanion(
      id: Value(id),
      plotId: Value(plotId),
      cadastralParcelId: cadastralParcelId == null && nullToAbsent
          ? const Value.absent()
          : Value(cadastralParcelId),
      districtNumber: Value(districtNumber),
      district: Value(district),
      flur: Value(flur),
      parcelNumber: Value(parcelNumber),
      parcelAreaM2: parcelAreaM2 == null && nullToAbsent
          ? const Value.absent()
          : Value(parcelAreaM2),
      shareM2: Value(shareM2),
      siteName: siteName == null && nullToAbsent ? const Value.absent() : Value(siteName),
      siteNumber: siteNumber == null && nullToAbsent ? const Value.absent() : Value(siteNumber),
      owned: owned == null && nullToAbsent ? const Value.absent() : Value(owned),
      cooperativeDelivery: cooperativeDelivery == null && nullToAbsent
          ? const Value.absent()
          : Value(cooperativeDelivery),
      geometry: geometry == null && nullToAbsent ? const Value.absent() : Value(geometry),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalPlotParcel.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPlotParcel(
      id: serializer.fromJson<String>(json['id']),
      plotId: serializer.fromJson<String>(json['plotId']),
      cadastralParcelId: serializer.fromJson<String?>(json['cadastralParcelId']),
      districtNumber: serializer.fromJson<String>(json['districtNumber']),
      district: serializer.fromJson<String>(json['district']),
      flur: serializer.fromJson<int>(json['flur']),
      parcelNumber: serializer.fromJson<String>(json['parcelNumber']),
      parcelAreaM2: serializer.fromJson<double?>(json['parcelAreaM2']),
      shareM2: serializer.fromJson<double>(json['shareM2']),
      siteName: serializer.fromJson<String?>(json['siteName']),
      siteNumber: serializer.fromJson<String?>(json['siteNumber']),
      owned: serializer.fromJson<bool?>(json['owned']),
      cooperativeDelivery: serializer.fromJson<bool?>(json['cooperativeDelivery']),
      geometry: serializer.fromJson<String?>(json['geometry']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'plotId': serializer.toJson<String>(plotId),
      'cadastralParcelId': serializer.toJson<String?>(cadastralParcelId),
      'districtNumber': serializer.toJson<String>(districtNumber),
      'district': serializer.toJson<String>(district),
      'flur': serializer.toJson<int>(flur),
      'parcelNumber': serializer.toJson<String>(parcelNumber),
      'parcelAreaM2': serializer.toJson<double?>(parcelAreaM2),
      'shareM2': serializer.toJson<double>(shareM2),
      'siteName': serializer.toJson<String?>(siteName),
      'siteNumber': serializer.toJson<String?>(siteNumber),
      'owned': serializer.toJson<bool?>(owned),
      'cooperativeDelivery': serializer.toJson<bool?>(cooperativeDelivery),
      'geometry': serializer.toJson<String?>(geometry),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalPlotParcel copyWith({
    String? id,
    String? plotId,
    Value<String?> cadastralParcelId = const Value.absent(),
    String? districtNumber,
    String? district,
    int? flur,
    String? parcelNumber,
    Value<double?> parcelAreaM2 = const Value.absent(),
    double? shareM2,
    Value<String?> siteName = const Value.absent(),
    Value<String?> siteNumber = const Value.absent(),
    Value<bool?> owned = const Value.absent(),
    Value<bool?> cooperativeDelivery = const Value.absent(),
    Value<String?> geometry = const Value.absent(),
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalPlotParcel(
    id: id ?? this.id,
    plotId: plotId ?? this.plotId,
    cadastralParcelId: cadastralParcelId.present ? cadastralParcelId.value : this.cadastralParcelId,
    districtNumber: districtNumber ?? this.districtNumber,
    district: district ?? this.district,
    flur: flur ?? this.flur,
    parcelNumber: parcelNumber ?? this.parcelNumber,
    parcelAreaM2: parcelAreaM2.present ? parcelAreaM2.value : this.parcelAreaM2,
    shareM2: shareM2 ?? this.shareM2,
    siteName: siteName.present ? siteName.value : this.siteName,
    siteNumber: siteNumber.present ? siteNumber.value : this.siteNumber,
    owned: owned.present ? owned.value : this.owned,
    cooperativeDelivery: cooperativeDelivery.present
        ? cooperativeDelivery.value
        : this.cooperativeDelivery,
    geometry: geometry.present ? geometry.value : this.geometry,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalPlotParcel copyWithCompanion(LocalPlotParcelsCompanion data) {
    return LocalPlotParcel(
      id: data.id.present ? data.id.value : this.id,
      plotId: data.plotId.present ? data.plotId.value : this.plotId,
      cadastralParcelId: data.cadastralParcelId.present
          ? data.cadastralParcelId.value
          : this.cadastralParcelId,
      districtNumber: data.districtNumber.present ? data.districtNumber.value : this.districtNumber,
      district: data.district.present ? data.district.value : this.district,
      flur: data.flur.present ? data.flur.value : this.flur,
      parcelNumber: data.parcelNumber.present ? data.parcelNumber.value : this.parcelNumber,
      parcelAreaM2: data.parcelAreaM2.present ? data.parcelAreaM2.value : this.parcelAreaM2,
      shareM2: data.shareM2.present ? data.shareM2.value : this.shareM2,
      siteName: data.siteName.present ? data.siteName.value : this.siteName,
      siteNumber: data.siteNumber.present ? data.siteNumber.value : this.siteNumber,
      owned: data.owned.present ? data.owned.value : this.owned,
      cooperativeDelivery: data.cooperativeDelivery.present
          ? data.cooperativeDelivery.value
          : this.cooperativeDelivery,
      geometry: data.geometry.present ? data.geometry.value : this.geometry,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlotParcel(')
          ..write('id: $id, ')
          ..write('plotId: $plotId, ')
          ..write('cadastralParcelId: $cadastralParcelId, ')
          ..write('districtNumber: $districtNumber, ')
          ..write('district: $district, ')
          ..write('flur: $flur, ')
          ..write('parcelNumber: $parcelNumber, ')
          ..write('parcelAreaM2: $parcelAreaM2, ')
          ..write('shareM2: $shareM2, ')
          ..write('siteName: $siteName, ')
          ..write('siteNumber: $siteNumber, ')
          ..write('owned: $owned, ')
          ..write('cooperativeDelivery: $cooperativeDelivery, ')
          ..write('geometry: $geometry, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    plotId,
    cadastralParcelId,
    districtNumber,
    district,
    flur,
    parcelNumber,
    parcelAreaM2,
    shareM2,
    siteName,
    siteNumber,
    owned,
    cooperativeDelivery,
    geometry,
    active,
    version,
    serverSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPlotParcel &&
          other.id == this.id &&
          other.plotId == this.plotId &&
          other.cadastralParcelId == this.cadastralParcelId &&
          other.districtNumber == this.districtNumber &&
          other.district == this.district &&
          other.flur == this.flur &&
          other.parcelNumber == this.parcelNumber &&
          other.parcelAreaM2 == this.parcelAreaM2 &&
          other.shareM2 == this.shareM2 &&
          other.siteName == this.siteName &&
          other.siteNumber == this.siteNumber &&
          other.owned == this.owned &&
          other.cooperativeDelivery == this.cooperativeDelivery &&
          other.geometry == this.geometry &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalPlotParcelsCompanion extends UpdateCompanion<LocalPlotParcel> {
  final Value<String> id;
  final Value<String> plotId;
  final Value<String?> cadastralParcelId;
  final Value<String> districtNumber;
  final Value<String> district;
  final Value<int> flur;
  final Value<String> parcelNumber;
  final Value<double?> parcelAreaM2;
  final Value<double> shareM2;
  final Value<String?> siteName;
  final Value<String?> siteNumber;
  final Value<bool?> owned;
  final Value<bool?> cooperativeDelivery;
  final Value<String?> geometry;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalPlotParcelsCompanion({
    this.id = const Value.absent(),
    this.plotId = const Value.absent(),
    this.cadastralParcelId = const Value.absent(),
    this.districtNumber = const Value.absent(),
    this.district = const Value.absent(),
    this.flur = const Value.absent(),
    this.parcelNumber = const Value.absent(),
    this.parcelAreaM2 = const Value.absent(),
    this.shareM2 = const Value.absent(),
    this.siteName = const Value.absent(),
    this.siteNumber = const Value.absent(),
    this.owned = const Value.absent(),
    this.cooperativeDelivery = const Value.absent(),
    this.geometry = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPlotParcelsCompanion.insert({
    required String id,
    required String plotId,
    this.cadastralParcelId = const Value.absent(),
    required String districtNumber,
    required String district,
    required int flur,
    required String parcelNumber,
    this.parcelAreaM2 = const Value.absent(),
    required double shareM2,
    this.siteName = const Value.absent(),
    this.siteNumber = const Value.absent(),
    this.owned = const Value.absent(),
    this.cooperativeDelivery = const Value.absent(),
    this.geometry = const Value.absent(),
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       plotId = Value(plotId),
       districtNumber = Value(districtNumber),
       district = Value(district),
       flur = Value(flur),
       parcelNumber = Value(parcelNumber),
       shareM2 = Value(shareM2),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalPlotParcel> custom({
    Expression<String>? id,
    Expression<String>? plotId,
    Expression<String>? cadastralParcelId,
    Expression<String>? districtNumber,
    Expression<String>? district,
    Expression<int>? flur,
    Expression<String>? parcelNumber,
    Expression<double>? parcelAreaM2,
    Expression<double>? shareM2,
    Expression<String>? siteName,
    Expression<String>? siteNumber,
    Expression<bool>? owned,
    Expression<bool>? cooperativeDelivery,
    Expression<String>? geometry,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plotId != null) 'plot_id': plotId,
      if (cadastralParcelId != null) 'cadastral_parcel_id': cadastralParcelId,
      if (districtNumber != null) 'district_number': districtNumber,
      if (district != null) 'district': district,
      if (flur != null) 'flur': flur,
      if (parcelNumber != null) 'parcel_number': parcelNumber,
      if (parcelAreaM2 != null) 'parcel_area_m2': parcelAreaM2,
      if (shareM2 != null) 'share_m2': shareM2,
      if (siteName != null) 'site_name': siteName,
      if (siteNumber != null) 'site_number': siteNumber,
      if (owned != null) 'owned': owned,
      if (cooperativeDelivery != null) 'cooperative_delivery': cooperativeDelivery,
      if (geometry != null) 'geometry': geometry,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPlotParcelsCompanion copyWith({
    Value<String>? id,
    Value<String>? plotId,
    Value<String?>? cadastralParcelId,
    Value<String>? districtNumber,
    Value<String>? district,
    Value<int>? flur,
    Value<String>? parcelNumber,
    Value<double?>? parcelAreaM2,
    Value<double>? shareM2,
    Value<String?>? siteName,
    Value<String?>? siteNumber,
    Value<bool?>? owned,
    Value<bool?>? cooperativeDelivery,
    Value<String?>? geometry,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalPlotParcelsCompanion(
      id: id ?? this.id,
      plotId: plotId ?? this.plotId,
      cadastralParcelId: cadastralParcelId ?? this.cadastralParcelId,
      districtNumber: districtNumber ?? this.districtNumber,
      district: district ?? this.district,
      flur: flur ?? this.flur,
      parcelNumber: parcelNumber ?? this.parcelNumber,
      parcelAreaM2: parcelAreaM2 ?? this.parcelAreaM2,
      shareM2: shareM2 ?? this.shareM2,
      siteName: siteName ?? this.siteName,
      siteNumber: siteNumber ?? this.siteNumber,
      owned: owned ?? this.owned,
      cooperativeDelivery: cooperativeDelivery ?? this.cooperativeDelivery,
      geometry: geometry ?? this.geometry,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (plotId.present) {
      map['plot_id'] = Variable<String>(plotId.value);
    }
    if (cadastralParcelId.present) {
      map['cadastral_parcel_id'] = Variable<String>(cadastralParcelId.value);
    }
    if (districtNumber.present) {
      map['district_number'] = Variable<String>(districtNumber.value);
    }
    if (district.present) {
      map['district'] = Variable<String>(district.value);
    }
    if (flur.present) {
      map['flur'] = Variable<int>(flur.value);
    }
    if (parcelNumber.present) {
      map['parcel_number'] = Variable<String>(parcelNumber.value);
    }
    if (parcelAreaM2.present) {
      map['parcel_area_m2'] = Variable<double>(parcelAreaM2.value);
    }
    if (shareM2.present) {
      map['share_m2'] = Variable<double>(shareM2.value);
    }
    if (siteName.present) {
      map['site_name'] = Variable<String>(siteName.value);
    }
    if (siteNumber.present) {
      map['site_number'] = Variable<String>(siteNumber.value);
    }
    if (owned.present) {
      map['owned'] = Variable<bool>(owned.value);
    }
    if (cooperativeDelivery.present) {
      map['cooperative_delivery'] = Variable<bool>(cooperativeDelivery.value);
    }
    if (geometry.present) {
      map['geometry'] = Variable<String>(geometry.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlotParcelsCompanion(')
          ..write('id: $id, ')
          ..write('plotId: $plotId, ')
          ..write('cadastralParcelId: $cadastralParcelId, ')
          ..write('districtNumber: $districtNumber, ')
          ..write('district: $district, ')
          ..write('flur: $flur, ')
          ..write('parcelNumber: $parcelNumber, ')
          ..write('parcelAreaM2: $parcelAreaM2, ')
          ..write('shareM2: $shareM2, ')
          ..write('siteName: $siteName, ')
          ..write('siteNumber: $siteNumber, ')
          ..write('owned: $owned, ')
          ..write('cooperativeDelivery: $cooperativeDelivery, ')
          ..write('geometry: $geometry, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPlotCropsTable extends LocalPlotCrops
    with TableInfo<$LocalPlotCropsTable, LocalPlotCrop> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPlotCropsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plotIdMeta = const VerificationMeta('plotId');
  @override
  late final GeneratedColumn<String> plotId = GeneratedColumn<String>(
    'plot_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seasonMeta = const VerificationMeta('season');
  @override
  late final GeneratedColumn<int> season = GeneratedColumn<int>(
    'season',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cropEppoCodeMeta = const VerificationMeta('cropEppoCode');
  @override
  late final GeneratedColumn<String> cropEppoCode = GeneratedColumn<String>(
    'crop_eppo_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cropNameMeta = const VerificationMeta('cropName');
  @override
  late final GeneratedColumn<String> cropName = GeneratedColumn<String>(
    'crop_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    plotId,
    season,
    cropEppoCode,
    cropName,
    notes,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_plot_crops';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPlotCrop> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plot_id')) {
      context.handle(_plotIdMeta, plotId.isAcceptableOrUnknown(data['plot_id']!, _plotIdMeta));
    } else if (isInserting) {
      context.missing(_plotIdMeta);
    }
    if (data.containsKey('season')) {
      context.handle(_seasonMeta, season.isAcceptableOrUnknown(data['season']!, _seasonMeta));
    } else if (isInserting) {
      context.missing(_seasonMeta);
    }
    if (data.containsKey('crop_eppo_code')) {
      context.handle(
        _cropEppoCodeMeta,
        cropEppoCode.isAcceptableOrUnknown(data['crop_eppo_code']!, _cropEppoCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_cropEppoCodeMeta);
    }
    if (data.containsKey('crop_name')) {
      context.handle(
        _cropNameMeta,
        cropName.isAcceptableOrUnknown(data['crop_name']!, _cropNameMeta),
      );
    } else if (isInserting) {
      context.missing(_cropNameMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPlotCrop map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPlotCrop(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      plotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_id'],
      )!,
      season: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}season'],
      )!,
      cropEppoCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}crop_eppo_code'],
      )!,
      cropName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}crop_name'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalPlotCropsTable createAlias(String alias) {
    return $LocalPlotCropsTable(attachedDatabase, alias);
  }
}

class LocalPlotCrop extends DataClass implements Insertable<LocalPlotCrop> {
  final String id;
  final String plotId;
  final int season;
  final String cropEppoCode;
  final String cropName;
  final String? notes;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalPlotCrop({
    required this.id,
    required this.plotId,
    required this.season,
    required this.cropEppoCode,
    required this.cropName,
    this.notes,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plot_id'] = Variable<String>(plotId);
    map['season'] = Variable<int>(season);
    map['crop_eppo_code'] = Variable<String>(cropEppoCode);
    map['crop_name'] = Variable<String>(cropName);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalPlotCropsCompanion toCompanion(bool nullToAbsent) {
    return LocalPlotCropsCompanion(
      id: Value(id),
      plotId: Value(plotId),
      season: Value(season),
      cropEppoCode: Value(cropEppoCode),
      cropName: Value(cropName),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalPlotCrop.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPlotCrop(
      id: serializer.fromJson<String>(json['id']),
      plotId: serializer.fromJson<String>(json['plotId']),
      season: serializer.fromJson<int>(json['season']),
      cropEppoCode: serializer.fromJson<String>(json['cropEppoCode']),
      cropName: serializer.fromJson<String>(json['cropName']),
      notes: serializer.fromJson<String?>(json['notes']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'plotId': serializer.toJson<String>(plotId),
      'season': serializer.toJson<int>(season),
      'cropEppoCode': serializer.toJson<String>(cropEppoCode),
      'cropName': serializer.toJson<String>(cropName),
      'notes': serializer.toJson<String?>(notes),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalPlotCrop copyWith({
    String? id,
    String? plotId,
    int? season,
    String? cropEppoCode,
    String? cropName,
    Value<String?> notes = const Value.absent(),
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalPlotCrop(
    id: id ?? this.id,
    plotId: plotId ?? this.plotId,
    season: season ?? this.season,
    cropEppoCode: cropEppoCode ?? this.cropEppoCode,
    cropName: cropName ?? this.cropName,
    notes: notes.present ? notes.value : this.notes,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalPlotCrop copyWithCompanion(LocalPlotCropsCompanion data) {
    return LocalPlotCrop(
      id: data.id.present ? data.id.value : this.id,
      plotId: data.plotId.present ? data.plotId.value : this.plotId,
      season: data.season.present ? data.season.value : this.season,
      cropEppoCode: data.cropEppoCode.present ? data.cropEppoCode.value : this.cropEppoCode,
      cropName: data.cropName.present ? data.cropName.value : this.cropName,
      notes: data.notes.present ? data.notes.value : this.notes,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlotCrop(')
          ..write('id: $id, ')
          ..write('plotId: $plotId, ')
          ..write('season: $season, ')
          ..write('cropEppoCode: $cropEppoCode, ')
          ..write('cropName: $cropName, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, plotId, season, cropEppoCode, cropName, notes, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPlotCrop &&
          other.id == this.id &&
          other.plotId == this.plotId &&
          other.season == this.season &&
          other.cropEppoCode == this.cropEppoCode &&
          other.cropName == this.cropName &&
          other.notes == this.notes &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalPlotCropsCompanion extends UpdateCompanion<LocalPlotCrop> {
  final Value<String> id;
  final Value<String> plotId;
  final Value<int> season;
  final Value<String> cropEppoCode;
  final Value<String> cropName;
  final Value<String?> notes;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalPlotCropsCompanion({
    this.id = const Value.absent(),
    this.plotId = const Value.absent(),
    this.season = const Value.absent(),
    this.cropEppoCode = const Value.absent(),
    this.cropName = const Value.absent(),
    this.notes = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPlotCropsCompanion.insert({
    required String id,
    required String plotId,
    required int season,
    required String cropEppoCode,
    required String cropName,
    this.notes = const Value.absent(),
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       plotId = Value(plotId),
       season = Value(season),
       cropEppoCode = Value(cropEppoCode),
       cropName = Value(cropName),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalPlotCrop> custom({
    Expression<String>? id,
    Expression<String>? plotId,
    Expression<int>? season,
    Expression<String>? cropEppoCode,
    Expression<String>? cropName,
    Expression<String>? notes,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plotId != null) 'plot_id': plotId,
      if (season != null) 'season': season,
      if (cropEppoCode != null) 'crop_eppo_code': cropEppoCode,
      if (cropName != null) 'crop_name': cropName,
      if (notes != null) 'notes': notes,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPlotCropsCompanion copyWith({
    Value<String>? id,
    Value<String>? plotId,
    Value<int>? season,
    Value<String>? cropEppoCode,
    Value<String>? cropName,
    Value<String?>? notes,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalPlotCropsCompanion(
      id: id ?? this.id,
      plotId: plotId ?? this.plotId,
      season: season ?? this.season,
      cropEppoCode: cropEppoCode ?? this.cropEppoCode,
      cropName: cropName ?? this.cropName,
      notes: notes ?? this.notes,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (plotId.present) {
      map['plot_id'] = Variable<String>(plotId.value);
    }
    if (season.present) {
      map['season'] = Variable<int>(season.value);
    }
    if (cropEppoCode.present) {
      map['crop_eppo_code'] = Variable<String>(cropEppoCode.value);
    }
    if (cropName.present) {
      map['crop_name'] = Variable<String>(cropName.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlotCropsCompanion(')
          ..write('id: $id, ')
          ..write('plotId: $plotId, ')
          ..write('season: $season, ')
          ..write('cropEppoCode: $cropEppoCode, ')
          ..write('cropName: $cropName, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPlotGroupsTable extends LocalPlotGroups
    with TableInfo<$LocalPlotGroupsTable, LocalPlotGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPlotGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plotIdsMeta = const VerificationMeta('plotIds');
  @override
  late final GeneratedColumn<String> plotIds = GeneratedColumn<String>(
    'plot_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, color, plotIds, active, version, serverSeq];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_plot_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPlotGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(_colorMeta, color.isAcceptableOrUnknown(data['color']!, _colorMeta));
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('plot_ids')) {
      context.handle(_plotIdsMeta, plotIds.isAcceptableOrUnknown(data['plot_ids']!, _plotIdsMeta));
    } else if (isInserting) {
      context.missing(_plotIdsMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPlotGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPlotGroup(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      plotIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_ids'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalPlotGroupsTable createAlias(String alias) {
    return $LocalPlotGroupsTable(attachedDatabase, alias);
  }
}

class LocalPlotGroup extends DataClass implements Insertable<LocalPlotGroup> {
  final String id;
  final String name;
  final String color;
  final String plotIds;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalPlotGroup({
    required this.id,
    required this.name,
    required this.color,
    required this.plotIds,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<String>(color);
    map['plot_ids'] = Variable<String>(plotIds);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalPlotGroupsCompanion toCompanion(bool nullToAbsent) {
    return LocalPlotGroupsCompanion(
      id: Value(id),
      name: Value(name),
      color: Value(color),
      plotIds: Value(plotIds),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalPlotGroup.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPlotGroup(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String>(json['color']),
      plotIds: serializer.fromJson<String>(json['plotIds']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String>(color),
      'plotIds': serializer.toJson<String>(plotIds),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalPlotGroup copyWith({
    String? id,
    String? name,
    String? color,
    String? plotIds,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalPlotGroup(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    plotIds: plotIds ?? this.plotIds,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalPlotGroup copyWithCompanion(LocalPlotGroupsCompanion data) {
    return LocalPlotGroup(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      plotIds: data.plotIds.present ? data.plotIds.value : this.plotIds,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlotGroup(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('plotIds: $plotIds, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, color, plotIds, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPlotGroup &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.plotIds == this.plotIds &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalPlotGroupsCompanion extends UpdateCompanion<LocalPlotGroup> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> color;
  final Value<String> plotIds;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalPlotGroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.plotIds = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPlotGroupsCompanion.insert({
    required String id,
    required String name,
    required String color,
    required String plotIds,
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       color = Value(color),
       plotIds = Value(plotIds),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalPlotGroup> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<String>? plotIds,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (plotIds != null) 'plot_ids': plotIds,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPlotGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? color,
    Value<String>? plotIds,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalPlotGroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      plotIds: plotIds ?? this.plotIds,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (plotIds.present) {
      map['plot_ids'] = Variable<String>(plotIds.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlotGroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('plotIds: $plotIds, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalProductsTable extends LocalProducts with TableInfo<$LocalProductsTable, LocalProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _registrationNumberMeta = const VerificationMeta(
    'registrationNumber',
  );
  @override
  late final GeneratedColumn<String> registrationNumber = GeneratedColumn<String>(
    'registration_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _approvalStatusMeta = const VerificationMeta('approvalStatus');
  @override
  late final GeneratedColumn<String> approvalStatus = GeneratedColumn<String>(
    'approval_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _authorizedUntilMeta = const VerificationMeta('authorizedUntil');
  @override
  late final GeneratedColumn<DateTime> authorizedUntil = GeneratedColumn<DateTime>(
    'authorized_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _useByMeta = const VerificationMeta('useBy');
  @override
  late final GeneratedColumn<DateTime> useBy = GeneratedColumn<DateTime>(
    'use_by',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    name,
    registrationNumber,
    unit,
    approvalStatus,
    authorizedUntil,
    useBy,
    data,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_products';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProduct> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('registration_number')) {
      context.handle(
        _registrationNumberMeta,
        registrationNumber.isAcceptableOrUnknown(
          data['registration_number']!,
          _registrationNumberMeta,
        ),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(_unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('approval_status')) {
      context.handle(
        _approvalStatusMeta,
        approvalStatus.isAcceptableOrUnknown(data['approval_status']!, _approvalStatusMeta),
      );
    }
    if (data.containsKey('authorized_until')) {
      context.handle(
        _authorizedUntilMeta,
        authorizedUntil.isAcceptableOrUnknown(data['authorized_until']!, _authorizedUntilMeta),
      );
    }
    if (data.containsKey('use_by')) {
      context.handle(_useByMeta, useBy.isAcceptableOrUnknown(data['use_by']!, _useByMeta));
    }
    if (data.containsKey('data')) {
      context.handle(_dataMeta, this.data.isAcceptableOrUnknown(data['data']!, _dataMeta));
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProduct(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      registrationNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}registration_number'],
      ),
      unit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      approvalStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}approval_status'],
      ),
      authorizedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}authorized_until'],
      ),
      useBy: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}use_by'],
      ),
      data: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}data'])!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalProductsTable createAlias(String alias) {
    return $LocalProductsTable(attachedDatabase, alias);
  }
}

class LocalProduct extends DataClass implements Insertable<LocalProduct> {
  final String id;
  final String kind;
  final String name;
  final String? registrationNumber;
  final String unit;
  final String? approvalStatus;
  final DateTime? authorizedUntil;
  final DateTime? useBy;
  final String data;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalProduct({
    required this.id,
    required this.kind,
    required this.name,
    this.registrationNumber,
    required this.unit,
    this.approvalStatus,
    this.authorizedUntil,
    this.useBy,
    required this.data,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || registrationNumber != null) {
      map['registration_number'] = Variable<String>(registrationNumber);
    }
    map['unit'] = Variable<String>(unit);
    if (!nullToAbsent || approvalStatus != null) {
      map['approval_status'] = Variable<String>(approvalStatus);
    }
    if (!nullToAbsent || authorizedUntil != null) {
      map['authorized_until'] = Variable<DateTime>(authorizedUntil);
    }
    if (!nullToAbsent || useBy != null) {
      map['use_by'] = Variable<DateTime>(useBy);
    }
    map['data'] = Variable<String>(data);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalProductsCompanion toCompanion(bool nullToAbsent) {
    return LocalProductsCompanion(
      id: Value(id),
      kind: Value(kind),
      name: Value(name),
      registrationNumber: registrationNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(registrationNumber),
      unit: Value(unit),
      approvalStatus: approvalStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(approvalStatus),
      authorizedUntil: authorizedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(authorizedUntil),
      useBy: useBy == null && nullToAbsent ? const Value.absent() : Value(useBy),
      data: Value(data),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalProduct.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProduct(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      registrationNumber: serializer.fromJson<String?>(json['registrationNumber']),
      unit: serializer.fromJson<String>(json['unit']),
      approvalStatus: serializer.fromJson<String?>(json['approvalStatus']),
      authorizedUntil: serializer.fromJson<DateTime?>(json['authorizedUntil']),
      useBy: serializer.fromJson<DateTime?>(json['useBy']),
      data: serializer.fromJson<String>(json['data']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'registrationNumber': serializer.toJson<String?>(registrationNumber),
      'unit': serializer.toJson<String>(unit),
      'approvalStatus': serializer.toJson<String?>(approvalStatus),
      'authorizedUntil': serializer.toJson<DateTime?>(authorizedUntil),
      'useBy': serializer.toJson<DateTime?>(useBy),
      'data': serializer.toJson<String>(data),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalProduct copyWith({
    String? id,
    String? kind,
    String? name,
    Value<String?> registrationNumber = const Value.absent(),
    String? unit,
    Value<String?> approvalStatus = const Value.absent(),
    Value<DateTime?> authorizedUntil = const Value.absent(),
    Value<DateTime?> useBy = const Value.absent(),
    String? data,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalProduct(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    registrationNumber: registrationNumber.present
        ? registrationNumber.value
        : this.registrationNumber,
    unit: unit ?? this.unit,
    approvalStatus: approvalStatus.present ? approvalStatus.value : this.approvalStatus,
    authorizedUntil: authorizedUntil.present ? authorizedUntil.value : this.authorizedUntil,
    useBy: useBy.present ? useBy.value : this.useBy,
    data: data ?? this.data,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalProduct copyWithCompanion(LocalProductsCompanion data) {
    return LocalProduct(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      registrationNumber: data.registrationNumber.present
          ? data.registrationNumber.value
          : this.registrationNumber,
      unit: data.unit.present ? data.unit.value : this.unit,
      approvalStatus: data.approvalStatus.present ? data.approvalStatus.value : this.approvalStatus,
      authorizedUntil: data.authorizedUntil.present
          ? data.authorizedUntil.value
          : this.authorizedUntil,
      useBy: data.useBy.present ? data.useBy.value : this.useBy,
      data: data.data.present ? data.data.value : this.data,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProduct(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('registrationNumber: $registrationNumber, ')
          ..write('unit: $unit, ')
          ..write('approvalStatus: $approvalStatus, ')
          ..write('authorizedUntil: $authorizedUntil, ')
          ..write('useBy: $useBy, ')
          ..write('data: $data, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    name,
    registrationNumber,
    unit,
    approvalStatus,
    authorizedUntil,
    useBy,
    data,
    active,
    version,
    serverSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProduct &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.registrationNumber == this.registrationNumber &&
          other.unit == this.unit &&
          other.approvalStatus == this.approvalStatus &&
          other.authorizedUntil == this.authorizedUntil &&
          other.useBy == this.useBy &&
          other.data == this.data &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalProductsCompanion extends UpdateCompanion<LocalProduct> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> name;
  final Value<String?> registrationNumber;
  final Value<String> unit;
  final Value<String?> approvalStatus;
  final Value<DateTime?> authorizedUntil;
  final Value<DateTime?> useBy;
  final Value<String> data;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalProductsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.registrationNumber = const Value.absent(),
    this.unit = const Value.absent(),
    this.approvalStatus = const Value.absent(),
    this.authorizedUntil = const Value.absent(),
    this.useBy = const Value.absent(),
    this.data = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProductsCompanion.insert({
    required String id,
    required String kind,
    required String name,
    this.registrationNumber = const Value.absent(),
    required String unit,
    this.approvalStatus = const Value.absent(),
    this.authorizedUntil = const Value.absent(),
    this.useBy = const Value.absent(),
    required String data,
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       name = Value(name),
       unit = Value(unit),
       data = Value(data),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalProduct> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? registrationNumber,
    Expression<String>? unit,
    Expression<String>? approvalStatus,
    Expression<DateTime>? authorizedUntil,
    Expression<DateTime>? useBy,
    Expression<String>? data,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (registrationNumber != null) 'registration_number': registrationNumber,
      if (unit != null) 'unit': unit,
      if (approvalStatus != null) 'approval_status': approvalStatus,
      if (authorizedUntil != null) 'authorized_until': authorizedUntil,
      if (useBy != null) 'use_by': useBy,
      if (data != null) 'data': data,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? name,
    Value<String?>? registrationNumber,
    Value<String>? unit,
    Value<String?>? approvalStatus,
    Value<DateTime?>? authorizedUntil,
    Value<DateTime?>? useBy,
    Value<String>? data,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalProductsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      unit: unit ?? this.unit,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      authorizedUntil: authorizedUntil ?? this.authorizedUntil,
      useBy: useBy ?? this.useBy,
      data: data ?? this.data,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (registrationNumber.present) {
      map['registration_number'] = Variable<String>(registrationNumber.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (approvalStatus.present) {
      map['approval_status'] = Variable<String>(approvalStatus.value);
    }
    if (authorizedUntil.present) {
      map['authorized_until'] = Variable<DateTime>(authorizedUntil.value);
    }
    if (useBy.present) {
      map['use_by'] = Variable<DateTime>(useBy.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProductsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('registrationNumber: $registrationNumber, ')
          ..write('unit: $unit, ')
          ..write('approvalStatus: $approvalStatus, ')
          ..write('authorizedUntil: $authorizedUntil, ')
          ..write('useBy: $useBy, ')
          ..write('data: $data, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalStockMovementsTable extends LocalStockMovements
    with TableInfo<$LocalStockMovementsTable, LocalStockMovement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalStockMovementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageCountMeta = const VerificationMeta('packageCount');
  @override
  late final GeneratedColumn<int> packageCount = GeneratedColumn<int>(
    'package_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageSizeMeta = const VerificationMeta('packageSize');
  @override
  late final GeneratedColumn<double> packageSize = GeneratedColumn<double>(
    'package_size',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitPriceMeta = const VerificationMeta('unitPrice');
  @override
  late final GeneratedColumn<double> unitPrice = GeneratedColumn<double>(
    'unit_price',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countedQuantityMeta = const VerificationMeta('countedQuantity');
  @override
  late final GeneratedColumn<double> countedQuantity = GeneratedColumn<double>(
    'counted_quantity',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tsMeta = const VerificationMeta('ts');
  @override
  late final GeneratedColumn<DateTime> ts = GeneratedColumn<DateTime>(
    'ts',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sprayApplicationIdMeta = const VerificationMeta(
    'sprayApplicationId',
  );
  @override
  late final GeneratedColumn<String> sprayApplicationId = GeneratedColumn<String>(
    'spray_application_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalStockMovementsTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    kind,
    quantity,
    packageCount,
    packageSize,
    unitPrice,
    countedQuantity,
    ts,
    notes,
    sprayApplicationId,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_stock_movements';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalStockMovement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('package_count')) {
      context.handle(
        _packageCountMeta,
        packageCount.isAcceptableOrUnknown(data['package_count']!, _packageCountMeta),
      );
    }
    if (data.containsKey('package_size')) {
      context.handle(
        _packageSizeMeta,
        packageSize.isAcceptableOrUnknown(data['package_size']!, _packageSizeMeta),
      );
    }
    if (data.containsKey('unit_price')) {
      context.handle(
        _unitPriceMeta,
        unitPrice.isAcceptableOrUnknown(data['unit_price']!, _unitPriceMeta),
      );
    }
    if (data.containsKey('counted_quantity')) {
      context.handle(
        _countedQuantityMeta,
        countedQuantity.isAcceptableOrUnknown(data['counted_quantity']!, _countedQuantityMeta),
      );
    }
    if (data.containsKey('ts')) {
      context.handle(_tsMeta, ts.isAcceptableOrUnknown(data['ts']!, _tsMeta));
    } else if (isInserting) {
      context.missing(_tsMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('spray_application_id')) {
      context.handle(
        _sprayApplicationIdMeta,
        sprayApplicationId.isAcceptableOrUnknown(
          data['spray_application_id']!,
          _sprayApplicationIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalStockMovement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStockMovement(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      packageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}package_count'],
      ),
      packageSize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}package_size'],
      ),
      unitPrice: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}unit_price'],
      ),
      countedQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}counted_quantity'],
      ),
      ts: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}ts'])!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      sprayApplicationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spray_application_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalStockMovementsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalStockMovementsTable createAlias(String alias) {
    return $LocalStockMovementsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalStockMovement extends DataClass implements Insertable<LocalStockMovement> {
  final String id;
  final String productId;
  final String kind;
  final double quantity;
  final int? packageCount;
  final double? packageSize;
  final double? unitPrice;
  final double? countedQuantity;
  final DateTime ts;
  final String? notes;
  final String? sprayApplicationId;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalStockMovement({
    required this.id,
    required this.productId,
    required this.kind,
    required this.quantity,
    this.packageCount,
    this.packageSize,
    this.unitPrice,
    this.countedQuantity,
    required this.ts,
    this.notes,
    this.sprayApplicationId,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['kind'] = Variable<String>(kind);
    map['quantity'] = Variable<double>(quantity);
    if (!nullToAbsent || packageCount != null) {
      map['package_count'] = Variable<int>(packageCount);
    }
    if (!nullToAbsent || packageSize != null) {
      map['package_size'] = Variable<double>(packageSize);
    }
    if (!nullToAbsent || unitPrice != null) {
      map['unit_price'] = Variable<double>(unitPrice);
    }
    if (!nullToAbsent || countedQuantity != null) {
      map['counted_quantity'] = Variable<double>(countedQuantity);
    }
    map['ts'] = Variable<DateTime>(ts);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || sprayApplicationId != null) {
      map['spray_application_id'] = Variable<String>(sprayApplicationId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalStockMovementsTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalStockMovementsCompanion toCompanion(bool nullToAbsent) {
    return LocalStockMovementsCompanion(
      id: Value(id),
      productId: Value(productId),
      kind: Value(kind),
      quantity: Value(quantity),
      packageCount: packageCount == null && nullToAbsent
          ? const Value.absent()
          : Value(packageCount),
      packageSize: packageSize == null && nullToAbsent ? const Value.absent() : Value(packageSize),
      unitPrice: unitPrice == null && nullToAbsent ? const Value.absent() : Value(unitPrice),
      countedQuantity: countedQuantity == null && nullToAbsent
          ? const Value.absent()
          : Value(countedQuantity),
      ts: Value(ts),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      sprayApplicationId: sprayApplicationId == null && nullToAbsent
          ? const Value.absent()
          : Value(sprayApplicationId),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalStockMovement.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStockMovement(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      kind: serializer.fromJson<String>(json['kind']),
      quantity: serializer.fromJson<double>(json['quantity']),
      packageCount: serializer.fromJson<int?>(json['packageCount']),
      packageSize: serializer.fromJson<double?>(json['packageSize']),
      unitPrice: serializer.fromJson<double?>(json['unitPrice']),
      countedQuantity: serializer.fromJson<double?>(json['countedQuantity']),
      ts: serializer.fromJson<DateTime>(json['ts']),
      notes: serializer.fromJson<String?>(json['notes']),
      sprayApplicationId: serializer.fromJson<String?>(json['sprayApplicationId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalStockMovementsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'kind': serializer.toJson<String>(kind),
      'quantity': serializer.toJson<double>(quantity),
      'packageCount': serializer.toJson<int?>(packageCount),
      'packageSize': serializer.toJson<double?>(packageSize),
      'unitPrice': serializer.toJson<double?>(unitPrice),
      'countedQuantity': serializer.toJson<double?>(countedQuantity),
      'ts': serializer.toJson<DateTime>(ts),
      'notes': serializer.toJson<String?>(notes),
      'sprayApplicationId': serializer.toJson<String?>(sprayApplicationId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalStockMovementsTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalStockMovement copyWith({
    String? id,
    String? productId,
    String? kind,
    double? quantity,
    Value<int?> packageCount = const Value.absent(),
    Value<double?> packageSize = const Value.absent(),
    Value<double?> unitPrice = const Value.absent(),
    Value<double?> countedQuantity = const Value.absent(),
    DateTime? ts,
    Value<String?> notes = const Value.absent(),
    Value<String?> sprayApplicationId = const Value.absent(),
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalStockMovement(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    kind: kind ?? this.kind,
    quantity: quantity ?? this.quantity,
    packageCount: packageCount.present ? packageCount.value : this.packageCount,
    packageSize: packageSize.present ? packageSize.value : this.packageSize,
    unitPrice: unitPrice.present ? unitPrice.value : this.unitPrice,
    countedQuantity: countedQuantity.present ? countedQuantity.value : this.countedQuantity,
    ts: ts ?? this.ts,
    notes: notes.present ? notes.value : this.notes,
    sprayApplicationId: sprayApplicationId.present
        ? sprayApplicationId.value
        : this.sprayApplicationId,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalStockMovement copyWithCompanion(LocalStockMovementsCompanion data) {
    return LocalStockMovement(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      kind: data.kind.present ? data.kind.value : this.kind,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      packageCount: data.packageCount.present ? data.packageCount.value : this.packageCount,
      packageSize: data.packageSize.present ? data.packageSize.value : this.packageSize,
      unitPrice: data.unitPrice.present ? data.unitPrice.value : this.unitPrice,
      countedQuantity: data.countedQuantity.present
          ? data.countedQuantity.value
          : this.countedQuantity,
      ts: data.ts.present ? data.ts.value : this.ts,
      notes: data.notes.present ? data.notes.value : this.notes,
      sprayApplicationId: data.sprayApplicationId.present
          ? data.sprayApplicationId.value
          : this.sprayApplicationId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockMovement(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('kind: $kind, ')
          ..write('quantity: $quantity, ')
          ..write('packageCount: $packageCount, ')
          ..write('packageSize: $packageSize, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('countedQuantity: $countedQuantity, ')
          ..write('ts: $ts, ')
          ..write('notes: $notes, ')
          ..write('sprayApplicationId: $sprayApplicationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    kind,
    quantity,
    packageCount,
    packageSize,
    unitPrice,
    countedQuantity,
    ts,
    notes,
    sprayApplicationId,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStockMovement &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.kind == this.kind &&
          other.quantity == this.quantity &&
          other.packageCount == this.packageCount &&
          other.packageSize == this.packageSize &&
          other.unitPrice == this.unitPrice &&
          other.countedQuantity == this.countedQuantity &&
          other.ts == this.ts &&
          other.notes == this.notes &&
          other.sprayApplicationId == this.sprayApplicationId &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalStockMovementsCompanion extends UpdateCompanion<LocalStockMovement> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> kind;
  final Value<double> quantity;
  final Value<int?> packageCount;
  final Value<double?> packageSize;
  final Value<double?> unitPrice;
  final Value<double?> countedQuantity;
  final Value<DateTime> ts;
  final Value<String?> notes;
  final Value<String?> sprayApplicationId;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalStockMovementsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.kind = const Value.absent(),
    this.quantity = const Value.absent(),
    this.packageCount = const Value.absent(),
    this.packageSize = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.countedQuantity = const Value.absent(),
    this.ts = const Value.absent(),
    this.notes = const Value.absent(),
    this.sprayApplicationId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalStockMovementsCompanion.insert({
    required String id,
    required String productId,
    required String kind,
    required double quantity,
    this.packageCount = const Value.absent(),
    this.packageSize = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.countedQuantity = const Value.absent(),
    required DateTime ts,
    this.notes = const Value.absent(),
    this.sprayApplicationId = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       kind = Value(kind),
       quantity = Value(quantity),
       ts = Value(ts),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalStockMovement> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? kind,
    Expression<double>? quantity,
    Expression<int>? packageCount,
    Expression<double>? packageSize,
    Expression<double>? unitPrice,
    Expression<double>? countedQuantity,
    Expression<DateTime>? ts,
    Expression<String>? notes,
    Expression<String>? sprayApplicationId,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (kind != null) 'kind': kind,
      if (quantity != null) 'quantity': quantity,
      if (packageCount != null) 'package_count': packageCount,
      if (packageSize != null) 'package_size': packageSize,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (countedQuantity != null) 'counted_quantity': countedQuantity,
      if (ts != null) 'ts': ts,
      if (notes != null) 'notes': notes,
      if (sprayApplicationId != null) 'spray_application_id': sprayApplicationId,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalStockMovementsCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? kind,
    Value<double>? quantity,
    Value<int?>? packageCount,
    Value<double?>? packageSize,
    Value<double?>? unitPrice,
    Value<double?>? countedQuantity,
    Value<DateTime>? ts,
    Value<String?>? notes,
    Value<String?>? sprayApplicationId,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalStockMovementsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      kind: kind ?? this.kind,
      quantity: quantity ?? this.quantity,
      packageCount: packageCount ?? this.packageCount,
      packageSize: packageSize ?? this.packageSize,
      unitPrice: unitPrice ?? this.unitPrice,
      countedQuantity: countedQuantity ?? this.countedQuantity,
      ts: ts ?? this.ts,
      notes: notes ?? this.notes,
      sprayApplicationId: sprayApplicationId ?? this.sprayApplicationId,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (packageCount.present) {
      map['package_count'] = Variable<int>(packageCount.value);
    }
    if (packageSize.present) {
      map['package_size'] = Variable<double>(packageSize.value);
    }
    if (unitPrice.present) {
      map['unit_price'] = Variable<double>(unitPrice.value);
    }
    if (countedQuantity.present) {
      map['counted_quantity'] = Variable<double>(countedQuantity.value);
    }
    if (ts.present) {
      map['ts'] = Variable<DateTime>(ts.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (sprayApplicationId.present) {
      map['spray_application_id'] = Variable<String>(sprayApplicationId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalStockMovementsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockMovementsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('kind: $kind, ')
          ..write('quantity: $quantity, ')
          ..write('packageCount: $packageCount, ')
          ..write('packageSize: $packageSize, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('countedQuantity: $countedQuantity, ')
          ..write('ts: $ts, ')
          ..write('notes: $notes, ')
          ..write('sprayApplicationId: $sprayApplicationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSprayPlansTable extends LocalSprayPlans
    with TableInfo<$LocalSprayPlansTable, LocalSprayPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSprayPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plannedDateMeta = const VerificationMeta('plannedDate');
  @override
  late final GeneratedColumn<DateTime> plannedDate = GeneratedColumn<DateTime>(
    'planned_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, plannedDate, status, data, active, version, serverSeq];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_spray_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSprayPlan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('planned_date')) {
      context.handle(
        _plannedDateMeta,
        plannedDate.isAcceptableOrUnknown(data['planned_date']!, _plannedDateMeta),
      );
    } else if (isInserting) {
      context.missing(_plannedDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('data')) {
      context.handle(_dataMeta, this.data.isAcceptableOrUnknown(data['data']!, _dataMeta));
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSprayPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSprayPlan(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      plannedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}planned_date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      data: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}data'])!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalSprayPlansTable createAlias(String alias) {
    return $LocalSprayPlansTable(attachedDatabase, alias);
  }
}

class LocalSprayPlan extends DataClass implements Insertable<LocalSprayPlan> {
  final String id;
  final DateTime plannedDate;
  final String status;
  final String data;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalSprayPlan({
    required this.id,
    required this.plannedDate,
    required this.status,
    required this.data,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['planned_date'] = Variable<DateTime>(plannedDate);
    map['status'] = Variable<String>(status);
    map['data'] = Variable<String>(data);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalSprayPlansCompanion toCompanion(bool nullToAbsent) {
    return LocalSprayPlansCompanion(
      id: Value(id),
      plannedDate: Value(plannedDate),
      status: Value(status),
      data: Value(data),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalSprayPlan.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSprayPlan(
      id: serializer.fromJson<String>(json['id']),
      plannedDate: serializer.fromJson<DateTime>(json['plannedDate']),
      status: serializer.fromJson<String>(json['status']),
      data: serializer.fromJson<String>(json['data']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'plannedDate': serializer.toJson<DateTime>(plannedDate),
      'status': serializer.toJson<String>(status),
      'data': serializer.toJson<String>(data),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalSprayPlan copyWith({
    String? id,
    DateTime? plannedDate,
    String? status,
    String? data,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalSprayPlan(
    id: id ?? this.id,
    plannedDate: plannedDate ?? this.plannedDate,
    status: status ?? this.status,
    data: data ?? this.data,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalSprayPlan copyWithCompanion(LocalSprayPlansCompanion data) {
    return LocalSprayPlan(
      id: data.id.present ? data.id.value : this.id,
      plannedDate: data.plannedDate.present ? data.plannedDate.value : this.plannedDate,
      status: data.status.present ? data.status.value : this.status,
      data: data.data.present ? data.data.value : this.data,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayPlan(')
          ..write('id: $id, ')
          ..write('plannedDate: $plannedDate, ')
          ..write('status: $status, ')
          ..write('data: $data, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, plannedDate, status, data, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSprayPlan &&
          other.id == this.id &&
          other.plannedDate == this.plannedDate &&
          other.status == this.status &&
          other.data == this.data &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalSprayPlansCompanion extends UpdateCompanion<LocalSprayPlan> {
  final Value<String> id;
  final Value<DateTime> plannedDate;
  final Value<String> status;
  final Value<String> data;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalSprayPlansCompanion({
    this.id = const Value.absent(),
    this.plannedDate = const Value.absent(),
    this.status = const Value.absent(),
    this.data = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSprayPlansCompanion.insert({
    required String id,
    required DateTime plannedDate,
    required String status,
    required String data,
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       plannedDate = Value(plannedDate),
       status = Value(status),
       data = Value(data),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalSprayPlan> custom({
    Expression<String>? id,
    Expression<DateTime>? plannedDate,
    Expression<String>? status,
    Expression<String>? data,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plannedDate != null) 'planned_date': plannedDate,
      if (status != null) 'status': status,
      if (data != null) 'data': data,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSprayPlansCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? plannedDate,
    Value<String>? status,
    Value<String>? data,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalSprayPlansCompanion(
      id: id ?? this.id,
      plannedDate: plannedDate ?? this.plannedDate,
      status: status ?? this.status,
      data: data ?? this.data,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (plannedDate.present) {
      map['planned_date'] = Variable<DateTime>(plannedDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayPlansCompanion(')
          ..write('id: $id, ')
          ..write('plannedDate: $plannedDate, ')
          ..write('status: $status, ')
          ..write('data: $data, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSprayPlanItemsTable extends LocalSprayPlanItems
    with TableInfo<$LocalSprayPlanItemsTable, LocalSprayPlanItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSprayPlanItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dosePerHaMeta = const VerificationMeta('dosePerHa');
  @override
  late final GeneratedColumn<double> dosePerHa = GeneratedColumn<double>(
    'dose_per_ha',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    productId,
    dosePerHa,
    position,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_spray_plan_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSprayPlanItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(_planIdMeta, planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta));
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('dose_per_ha')) {
      context.handle(
        _dosePerHaMeta,
        dosePerHa.isAcceptableOrUnknown(data['dose_per_ha']!, _dosePerHaMeta),
      );
    } else if (isInserting) {
      context.missing(_dosePerHaMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSprayPlanItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSprayPlanItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      dosePerHa: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dose_per_ha'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalSprayPlanItemsTable createAlias(String alias) {
    return $LocalSprayPlanItemsTable(attachedDatabase, alias);
  }
}

class LocalSprayPlanItem extends DataClass implements Insertable<LocalSprayPlanItem> {
  final String id;
  final String planId;
  final String productId;
  final double dosePerHa;
  final int position;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalSprayPlanItem({
    required this.id,
    required this.planId,
    required this.productId,
    required this.dosePerHa,
    required this.position,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plan_id'] = Variable<String>(planId);
    map['product_id'] = Variable<String>(productId);
    map['dose_per_ha'] = Variable<double>(dosePerHa);
    map['position'] = Variable<int>(position);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalSprayPlanItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalSprayPlanItemsCompanion(
      id: Value(id),
      planId: Value(planId),
      productId: Value(productId),
      dosePerHa: Value(dosePerHa),
      position: Value(position),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalSprayPlanItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSprayPlanItem(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String>(json['planId']),
      productId: serializer.fromJson<String>(json['productId']),
      dosePerHa: serializer.fromJson<double>(json['dosePerHa']),
      position: serializer.fromJson<int>(json['position']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String>(planId),
      'productId': serializer.toJson<String>(productId),
      'dosePerHa': serializer.toJson<double>(dosePerHa),
      'position': serializer.toJson<int>(position),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalSprayPlanItem copyWith({
    String? id,
    String? planId,
    String? productId,
    double? dosePerHa,
    int? position,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalSprayPlanItem(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    productId: productId ?? this.productId,
    dosePerHa: dosePerHa ?? this.dosePerHa,
    position: position ?? this.position,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalSprayPlanItem copyWithCompanion(LocalSprayPlanItemsCompanion data) {
    return LocalSprayPlanItem(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      productId: data.productId.present ? data.productId.value : this.productId,
      dosePerHa: data.dosePerHa.present ? data.dosePerHa.value : this.dosePerHa,
      position: data.position.present ? data.position.value : this.position,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayPlanItem(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('productId: $productId, ')
          ..write('dosePerHa: $dosePerHa, ')
          ..write('position: $position, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, planId, productId, dosePerHa, position, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSprayPlanItem &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.productId == this.productId &&
          other.dosePerHa == this.dosePerHa &&
          other.position == this.position &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalSprayPlanItemsCompanion extends UpdateCompanion<LocalSprayPlanItem> {
  final Value<String> id;
  final Value<String> planId;
  final Value<String> productId;
  final Value<double> dosePerHa;
  final Value<int> position;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalSprayPlanItemsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.productId = const Value.absent(),
    this.dosePerHa = const Value.absent(),
    this.position = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSprayPlanItemsCompanion.insert({
    required String id,
    required String planId,
    required String productId,
    required double dosePerHa,
    required int position,
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       planId = Value(planId),
       productId = Value(productId),
       dosePerHa = Value(dosePerHa),
       position = Value(position),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalSprayPlanItem> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<String>? productId,
    Expression<double>? dosePerHa,
    Expression<int>? position,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (productId != null) 'product_id': productId,
      if (dosePerHa != null) 'dose_per_ha': dosePerHa,
      if (position != null) 'position': position,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSprayPlanItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? planId,
    Value<String>? productId,
    Value<double>? dosePerHa,
    Value<int>? position,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalSprayPlanItemsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      productId: productId ?? this.productId,
      dosePerHa: dosePerHa ?? this.dosePerHa,
      position: position ?? this.position,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (dosePerHa.present) {
      map['dose_per_ha'] = Variable<double>(dosePerHa.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayPlanItemsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('productId: $productId, ')
          ..write('dosePerHa: $dosePerHa, ')
          ..write('position: $position, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSprayApplicationsTable extends LocalSprayApplications
    with TableInfo<$LocalSprayApplicationsTable, LocalSprayApplication> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSprayApplicationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _applicatorUserIdMeta = const VerificationMeta('applicatorUserId');
  @override
  late final GeneratedColumn<String> applicatorUserId = GeneratedColumn<String>(
    'applicator_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bbchStageMeta = const VerificationMeta('bbchStage');
  @override
  late final GeneratedColumn<String> bbchStage = GeneratedColumn<String>(
    'bbch_stage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _waterLPerHaMeta = const VerificationMeta('waterLPerHa');
  @override
  late final GeneratedColumn<double> waterLPerHa = GeneratedColumn<double>(
    'water_l_per_ha',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plantHeightCmMeta = const VerificationMeta('plantHeightCm');
  @override
  late final GeneratedColumn<double> plantHeightCm = GeneratedColumn<double>(
    'plant_height_cm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weatherNoteMeta = const VerificationMeta('weatherNote');
  @override
  late final GeneratedColumn<String> weatherNote = GeneratedColumn<String>(
    'weather_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalSprayApplicationsTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    applicatorUserId,
    startedAt,
    endedAt,
    bbchStage,
    waterLPerHa,
    plantHeightCm,
    target,
    weatherNote,
    notes,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_spray_applications';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSprayApplication> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(_planIdMeta, planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta));
    }
    if (data.containsKey('applicator_user_id')) {
      context.handle(
        _applicatorUserIdMeta,
        applicatorUserId.isAcceptableOrUnknown(data['applicator_user_id']!, _applicatorUserIdMeta),
      );
    } else if (isInserting) {
      context.missing(_applicatorUserIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta, endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    }
    if (data.containsKey('bbch_stage')) {
      context.handle(
        _bbchStageMeta,
        bbchStage.isAcceptableOrUnknown(data['bbch_stage']!, _bbchStageMeta),
      );
    } else if (isInserting) {
      context.missing(_bbchStageMeta);
    }
    if (data.containsKey('water_l_per_ha')) {
      context.handle(
        _waterLPerHaMeta,
        waterLPerHa.isAcceptableOrUnknown(data['water_l_per_ha']!, _waterLPerHaMeta),
      );
    }
    if (data.containsKey('plant_height_cm')) {
      context.handle(
        _plantHeightCmMeta,
        plantHeightCm.isAcceptableOrUnknown(data['plant_height_cm']!, _plantHeightCmMeta),
      );
    }
    if (data.containsKey('target')) {
      context.handle(_targetMeta, target.isAcceptableOrUnknown(data['target']!, _targetMeta));
    }
    if (data.containsKey('weather_note')) {
      context.handle(
        _weatherNoteMeta,
        weatherNote.isAcceptableOrUnknown(data['weather_note']!, _weatherNoteMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSprayApplication map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSprayApplication(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      ),
      applicatorUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}applicator_user_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      bbchStage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bbch_stage'],
      )!,
      waterLPerHa: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}water_l_per_ha'],
      ),
      plantHeightCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}plant_height_cm'],
      ),
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target'],
      ),
      weatherNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weather_note'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalSprayApplicationsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalSprayApplicationsTable createAlias(String alias) {
    return $LocalSprayApplicationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalSprayApplication extends DataClass implements Insertable<LocalSprayApplication> {
  final String id;
  final String? planId;
  final String applicatorUserId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String bbchStage;
  final double? waterLPerHa;
  final double? plantHeightCm;
  final String? target;
  final String? weatherNote;
  final String? notes;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalSprayApplication({
    required this.id,
    this.planId,
    required this.applicatorUserId,
    required this.startedAt,
    this.endedAt,
    required this.bbchStage,
    this.waterLPerHa,
    this.plantHeightCm,
    this.target,
    this.weatherNote,
    this.notes,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || planId != null) {
      map['plan_id'] = Variable<String>(planId);
    }
    map['applicator_user_id'] = Variable<String>(applicatorUserId);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    map['bbch_stage'] = Variable<String>(bbchStage);
    if (!nullToAbsent || waterLPerHa != null) {
      map['water_l_per_ha'] = Variable<double>(waterLPerHa);
    }
    if (!nullToAbsent || plantHeightCm != null) {
      map['plant_height_cm'] = Variable<double>(plantHeightCm);
    }
    if (!nullToAbsent || target != null) {
      map['target'] = Variable<String>(target);
    }
    if (!nullToAbsent || weatherNote != null) {
      map['weather_note'] = Variable<String>(weatherNote);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalSprayApplicationsTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalSprayApplicationsCompanion toCompanion(bool nullToAbsent) {
    return LocalSprayApplicationsCompanion(
      id: Value(id),
      planId: planId == null && nullToAbsent ? const Value.absent() : Value(planId),
      applicatorUserId: Value(applicatorUserId),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent ? const Value.absent() : Value(endedAt),
      bbchStage: Value(bbchStage),
      waterLPerHa: waterLPerHa == null && nullToAbsent ? const Value.absent() : Value(waterLPerHa),
      plantHeightCm: plantHeightCm == null && nullToAbsent
          ? const Value.absent()
          : Value(plantHeightCm),
      target: target == null && nullToAbsent ? const Value.absent() : Value(target),
      weatherNote: weatherNote == null && nullToAbsent ? const Value.absent() : Value(weatherNote),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalSprayApplication.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSprayApplication(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String?>(json['planId']),
      applicatorUserId: serializer.fromJson<String>(json['applicatorUserId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      bbchStage: serializer.fromJson<String>(json['bbchStage']),
      waterLPerHa: serializer.fromJson<double?>(json['waterLPerHa']),
      plantHeightCm: serializer.fromJson<double?>(json['plantHeightCm']),
      target: serializer.fromJson<String?>(json['target']),
      weatherNote: serializer.fromJson<String?>(json['weatherNote']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalSprayApplicationsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String?>(planId),
      'applicatorUserId': serializer.toJson<String>(applicatorUserId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'bbchStage': serializer.toJson<String>(bbchStage),
      'waterLPerHa': serializer.toJson<double?>(waterLPerHa),
      'plantHeightCm': serializer.toJson<double?>(plantHeightCm),
      'target': serializer.toJson<String?>(target),
      'weatherNote': serializer.toJson<String?>(weatherNote),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalSprayApplicationsTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalSprayApplication copyWith({
    String? id,
    Value<String?> planId = const Value.absent(),
    String? applicatorUserId,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    String? bbchStage,
    Value<double?> waterLPerHa = const Value.absent(),
    Value<double?> plantHeightCm = const Value.absent(),
    Value<String?> target = const Value.absent(),
    Value<String?> weatherNote = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalSprayApplication(
    id: id ?? this.id,
    planId: planId.present ? planId.value : this.planId,
    applicatorUserId: applicatorUserId ?? this.applicatorUserId,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    bbchStage: bbchStage ?? this.bbchStage,
    waterLPerHa: waterLPerHa.present ? waterLPerHa.value : this.waterLPerHa,
    plantHeightCm: plantHeightCm.present ? plantHeightCm.value : this.plantHeightCm,
    target: target.present ? target.value : this.target,
    weatherNote: weatherNote.present ? weatherNote.value : this.weatherNote,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalSprayApplication copyWithCompanion(LocalSprayApplicationsCompanion data) {
    return LocalSprayApplication(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      applicatorUserId: data.applicatorUserId.present
          ? data.applicatorUserId.value
          : this.applicatorUserId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      bbchStage: data.bbchStage.present ? data.bbchStage.value : this.bbchStage,
      waterLPerHa: data.waterLPerHa.present ? data.waterLPerHa.value : this.waterLPerHa,
      plantHeightCm: data.plantHeightCm.present ? data.plantHeightCm.value : this.plantHeightCm,
      target: data.target.present ? data.target.value : this.target,
      weatherNote: data.weatherNote.present ? data.weatherNote.value : this.weatherNote,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayApplication(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('applicatorUserId: $applicatorUserId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('bbchStage: $bbchStage, ')
          ..write('waterLPerHa: $waterLPerHa, ')
          ..write('plantHeightCm: $plantHeightCm, ')
          ..write('target: $target, ')
          ..write('weatherNote: $weatherNote, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    applicatorUserId,
    startedAt,
    endedAt,
    bbchStage,
    waterLPerHa,
    plantHeightCm,
    target,
    weatherNote,
    notes,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSprayApplication &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.applicatorUserId == this.applicatorUserId &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.bbchStage == this.bbchStage &&
          other.waterLPerHa == this.waterLPerHa &&
          other.plantHeightCm == this.plantHeightCm &&
          other.target == this.target &&
          other.weatherNote == this.weatherNote &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalSprayApplicationsCompanion extends UpdateCompanion<LocalSprayApplication> {
  final Value<String> id;
  final Value<String?> planId;
  final Value<String> applicatorUserId;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<String> bbchStage;
  final Value<double?> waterLPerHa;
  final Value<double?> plantHeightCm;
  final Value<String?> target;
  final Value<String?> weatherNote;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalSprayApplicationsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.applicatorUserId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.bbchStage = const Value.absent(),
    this.waterLPerHa = const Value.absent(),
    this.plantHeightCm = const Value.absent(),
    this.target = const Value.absent(),
    this.weatherNote = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSprayApplicationsCompanion.insert({
    required String id,
    this.planId = const Value.absent(),
    required String applicatorUserId,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    required String bbchStage,
    this.waterLPerHa = const Value.absent(),
    this.plantHeightCm = const Value.absent(),
    this.target = const Value.absent(),
    this.weatherNote = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       applicatorUserId = Value(applicatorUserId),
       startedAt = Value(startedAt),
       bbchStage = Value(bbchStage),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalSprayApplication> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<String>? applicatorUserId,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<String>? bbchStage,
    Expression<double>? waterLPerHa,
    Expression<double>? plantHeightCm,
    Expression<String>? target,
    Expression<String>? weatherNote,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (applicatorUserId != null) 'applicator_user_id': applicatorUserId,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (bbchStage != null) 'bbch_stage': bbchStage,
      if (waterLPerHa != null) 'water_l_per_ha': waterLPerHa,
      if (plantHeightCm != null) 'plant_height_cm': plantHeightCm,
      if (target != null) 'target': target,
      if (weatherNote != null) 'weather_note': weatherNote,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSprayApplicationsCompanion copyWith({
    Value<String>? id,
    Value<String?>? planId,
    Value<String>? applicatorUserId,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<String>? bbchStage,
    Value<double?>? waterLPerHa,
    Value<double?>? plantHeightCm,
    Value<String?>? target,
    Value<String?>? weatherNote,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalSprayApplicationsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      applicatorUserId: applicatorUserId ?? this.applicatorUserId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      bbchStage: bbchStage ?? this.bbchStage,
      waterLPerHa: waterLPerHa ?? this.waterLPerHa,
      plantHeightCm: plantHeightCm ?? this.plantHeightCm,
      target: target ?? this.target,
      weatherNote: weatherNote ?? this.weatherNote,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (applicatorUserId.present) {
      map['applicator_user_id'] = Variable<String>(applicatorUserId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (bbchStage.present) {
      map['bbch_stage'] = Variable<String>(bbchStage.value);
    }
    if (waterLPerHa.present) {
      map['water_l_per_ha'] = Variable<double>(waterLPerHa.value);
    }
    if (plantHeightCm.present) {
      map['plant_height_cm'] = Variable<double>(plantHeightCm.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (weatherNote.present) {
      map['weather_note'] = Variable<String>(weatherNote.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalSprayApplicationsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayApplicationsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('applicatorUserId: $applicatorUserId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('bbchStage: $bbchStage, ')
          ..write('waterLPerHa: $waterLPerHa, ')
          ..write('plantHeightCm: $plantHeightCm, ')
          ..write('target: $target, ')
          ..write('weatherNote: $weatherNote, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSprayApplicationPlotsTable extends LocalSprayApplicationPlots
    with TableInfo<$LocalSprayApplicationPlotsTable, LocalSprayApplicationPlot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSprayApplicationPlotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _applicationIdMeta = const VerificationMeta('applicationId');
  @override
  late final GeneratedColumn<String> applicationId = GeneratedColumn<String>(
    'application_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plotIdMeta = const VerificationMeta('plotId');
  @override
  late final GeneratedColumn<String> plotId = GeneratedColumn<String>(
    'plot_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _treatedAreaM2Meta = const VerificationMeta('treatedAreaM2');
  @override
  late final GeneratedColumn<double> treatedAreaM2 = GeneratedColumn<double>(
    'treated_area_m2',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cropEppoCodeMeta = const VerificationMeta('cropEppoCode');
  @override
  late final GeneratedColumn<String> cropEppoCode = GeneratedColumn<String>(
    'crop_eppo_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, applicationId, plotId, treatedAreaM2, cropEppoCode];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_spray_application_plots';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSprayApplicationPlot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('application_id')) {
      context.handle(
        _applicationIdMeta,
        applicationId.isAcceptableOrUnknown(data['application_id']!, _applicationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_applicationIdMeta);
    }
    if (data.containsKey('plot_id')) {
      context.handle(_plotIdMeta, plotId.isAcceptableOrUnknown(data['plot_id']!, _plotIdMeta));
    } else if (isInserting) {
      context.missing(_plotIdMeta);
    }
    if (data.containsKey('treated_area_m2')) {
      context.handle(
        _treatedAreaM2Meta,
        treatedAreaM2.isAcceptableOrUnknown(data['treated_area_m2']!, _treatedAreaM2Meta),
      );
    } else if (isInserting) {
      context.missing(_treatedAreaM2Meta);
    }
    if (data.containsKey('crop_eppo_code')) {
      context.handle(
        _cropEppoCodeMeta,
        cropEppoCode.isAcceptableOrUnknown(data['crop_eppo_code']!, _cropEppoCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_cropEppoCodeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSprayApplicationPlot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSprayApplicationPlot(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      applicationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}application_id'],
      )!,
      plotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_id'],
      )!,
      treatedAreaM2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}treated_area_m2'],
      )!,
      cropEppoCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}crop_eppo_code'],
      )!,
    );
  }

  @override
  $LocalSprayApplicationPlotsTable createAlias(String alias) {
    return $LocalSprayApplicationPlotsTable(attachedDatabase, alias);
  }
}

class LocalSprayApplicationPlot extends DataClass implements Insertable<LocalSprayApplicationPlot> {
  final String id;
  final String applicationId;
  final String plotId;
  final double treatedAreaM2;
  final String cropEppoCode;
  const LocalSprayApplicationPlot({
    required this.id,
    required this.applicationId,
    required this.plotId,
    required this.treatedAreaM2,
    required this.cropEppoCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['application_id'] = Variable<String>(applicationId);
    map['plot_id'] = Variable<String>(plotId);
    map['treated_area_m2'] = Variable<double>(treatedAreaM2);
    map['crop_eppo_code'] = Variable<String>(cropEppoCode);
    return map;
  }

  LocalSprayApplicationPlotsCompanion toCompanion(bool nullToAbsent) {
    return LocalSprayApplicationPlotsCompanion(
      id: Value(id),
      applicationId: Value(applicationId),
      plotId: Value(plotId),
      treatedAreaM2: Value(treatedAreaM2),
      cropEppoCode: Value(cropEppoCode),
    );
  }

  factory LocalSprayApplicationPlot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSprayApplicationPlot(
      id: serializer.fromJson<String>(json['id']),
      applicationId: serializer.fromJson<String>(json['applicationId']),
      plotId: serializer.fromJson<String>(json['plotId']),
      treatedAreaM2: serializer.fromJson<double>(json['treatedAreaM2']),
      cropEppoCode: serializer.fromJson<String>(json['cropEppoCode']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'applicationId': serializer.toJson<String>(applicationId),
      'plotId': serializer.toJson<String>(plotId),
      'treatedAreaM2': serializer.toJson<double>(treatedAreaM2),
      'cropEppoCode': serializer.toJson<String>(cropEppoCode),
    };
  }

  LocalSprayApplicationPlot copyWith({
    String? id,
    String? applicationId,
    String? plotId,
    double? treatedAreaM2,
    String? cropEppoCode,
  }) => LocalSprayApplicationPlot(
    id: id ?? this.id,
    applicationId: applicationId ?? this.applicationId,
    plotId: plotId ?? this.plotId,
    treatedAreaM2: treatedAreaM2 ?? this.treatedAreaM2,
    cropEppoCode: cropEppoCode ?? this.cropEppoCode,
  );
  LocalSprayApplicationPlot copyWithCompanion(LocalSprayApplicationPlotsCompanion data) {
    return LocalSprayApplicationPlot(
      id: data.id.present ? data.id.value : this.id,
      applicationId: data.applicationId.present ? data.applicationId.value : this.applicationId,
      plotId: data.plotId.present ? data.plotId.value : this.plotId,
      treatedAreaM2: data.treatedAreaM2.present ? data.treatedAreaM2.value : this.treatedAreaM2,
      cropEppoCode: data.cropEppoCode.present ? data.cropEppoCode.value : this.cropEppoCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayApplicationPlot(')
          ..write('id: $id, ')
          ..write('applicationId: $applicationId, ')
          ..write('plotId: $plotId, ')
          ..write('treatedAreaM2: $treatedAreaM2, ')
          ..write('cropEppoCode: $cropEppoCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, applicationId, plotId, treatedAreaM2, cropEppoCode);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSprayApplicationPlot &&
          other.id == this.id &&
          other.applicationId == this.applicationId &&
          other.plotId == this.plotId &&
          other.treatedAreaM2 == this.treatedAreaM2 &&
          other.cropEppoCode == this.cropEppoCode);
}

class LocalSprayApplicationPlotsCompanion extends UpdateCompanion<LocalSprayApplicationPlot> {
  final Value<String> id;
  final Value<String> applicationId;
  final Value<String> plotId;
  final Value<double> treatedAreaM2;
  final Value<String> cropEppoCode;
  final Value<int> rowid;
  const LocalSprayApplicationPlotsCompanion({
    this.id = const Value.absent(),
    this.applicationId = const Value.absent(),
    this.plotId = const Value.absent(),
    this.treatedAreaM2 = const Value.absent(),
    this.cropEppoCode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSprayApplicationPlotsCompanion.insert({
    required String id,
    required String applicationId,
    required String plotId,
    required double treatedAreaM2,
    required String cropEppoCode,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       applicationId = Value(applicationId),
       plotId = Value(plotId),
       treatedAreaM2 = Value(treatedAreaM2),
       cropEppoCode = Value(cropEppoCode);
  static Insertable<LocalSprayApplicationPlot> custom({
    Expression<String>? id,
    Expression<String>? applicationId,
    Expression<String>? plotId,
    Expression<double>? treatedAreaM2,
    Expression<String>? cropEppoCode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (applicationId != null) 'application_id': applicationId,
      if (plotId != null) 'plot_id': plotId,
      if (treatedAreaM2 != null) 'treated_area_m2': treatedAreaM2,
      if (cropEppoCode != null) 'crop_eppo_code': cropEppoCode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSprayApplicationPlotsCompanion copyWith({
    Value<String>? id,
    Value<String>? applicationId,
    Value<String>? plotId,
    Value<double>? treatedAreaM2,
    Value<String>? cropEppoCode,
    Value<int>? rowid,
  }) {
    return LocalSprayApplicationPlotsCompanion(
      id: id ?? this.id,
      applicationId: applicationId ?? this.applicationId,
      plotId: plotId ?? this.plotId,
      treatedAreaM2: treatedAreaM2 ?? this.treatedAreaM2,
      cropEppoCode: cropEppoCode ?? this.cropEppoCode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (applicationId.present) {
      map['application_id'] = Variable<String>(applicationId.value);
    }
    if (plotId.present) {
      map['plot_id'] = Variable<String>(plotId.value);
    }
    if (treatedAreaM2.present) {
      map['treated_area_m2'] = Variable<double>(treatedAreaM2.value);
    }
    if (cropEppoCode.present) {
      map['crop_eppo_code'] = Variable<String>(cropEppoCode.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayApplicationPlotsCompanion(')
          ..write('id: $id, ')
          ..write('applicationId: $applicationId, ')
          ..write('plotId: $plotId, ')
          ..write('treatedAreaM2: $treatedAreaM2, ')
          ..write('cropEppoCode: $cropEppoCode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSprayApplicationItemsTable extends LocalSprayApplicationItems
    with TableInfo<$LocalSprayApplicationItemsTable, LocalSprayApplicationItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSprayApplicationItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _applicationIdMeta = const VerificationMeta('applicationId');
  @override
  late final GeneratedColumn<String> applicationId = GeneratedColumn<String>(
    'application_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dosePerHaMeta = const VerificationMeta('dosePerHa');
  @override
  late final GeneratedColumn<double> dosePerHa = GeneratedColumn<double>(
    'dose_per_ha',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalQuantityMeta = const VerificationMeta('totalQuantity');
  @override
  late final GeneratedColumn<double> totalQuantity = GeneratedColumn<double>(
    'total_quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productNameMeta = const VerificationMeta('productName');
  @override
  late final GeneratedColumn<String> productName = GeneratedColumn<String>(
    'product_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _registrationNumberMeta = const VerificationMeta(
    'registrationNumber',
  );
  @override
  late final GeneratedColumn<String> registrationNumber = GeneratedColumn<String>(
    'registration_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    applicationId,
    productId,
    dosePerHa,
    totalQuantity,
    productName,
    registrationNumber,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_spray_application_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSprayApplicationItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('application_id')) {
      context.handle(
        _applicationIdMeta,
        applicationId.isAcceptableOrUnknown(data['application_id']!, _applicationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_applicationIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('dose_per_ha')) {
      context.handle(
        _dosePerHaMeta,
        dosePerHa.isAcceptableOrUnknown(data['dose_per_ha']!, _dosePerHaMeta),
      );
    } else if (isInserting) {
      context.missing(_dosePerHaMeta);
    }
    if (data.containsKey('total_quantity')) {
      context.handle(
        _totalQuantityMeta,
        totalQuantity.isAcceptableOrUnknown(data['total_quantity']!, _totalQuantityMeta),
      );
    } else if (isInserting) {
      context.missing(_totalQuantityMeta);
    }
    if (data.containsKey('product_name')) {
      context.handle(
        _productNameMeta,
        productName.isAcceptableOrUnknown(data['product_name']!, _productNameMeta),
      );
    }
    if (data.containsKey('registration_number')) {
      context.handle(
        _registrationNumberMeta,
        registrationNumber.isAcceptableOrUnknown(
          data['registration_number']!,
          _registrationNumberMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSprayApplicationItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSprayApplicationItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      applicationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}application_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      dosePerHa: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dose_per_ha'],
      )!,
      totalQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_quantity'],
      )!,
      productName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_name'],
      ),
      registrationNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}registration_number'],
      ),
    );
  }

  @override
  $LocalSprayApplicationItemsTable createAlias(String alias) {
    return $LocalSprayApplicationItemsTable(attachedDatabase, alias);
  }
}

class LocalSprayApplicationItem extends DataClass implements Insertable<LocalSprayApplicationItem> {
  final String id;
  final String applicationId;
  final String productId;
  final double dosePerHa;
  final double totalQuantity;
  final String? productName;
  final String? registrationNumber;
  const LocalSprayApplicationItem({
    required this.id,
    required this.applicationId,
    required this.productId,
    required this.dosePerHa,
    required this.totalQuantity,
    this.productName,
    this.registrationNumber,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['application_id'] = Variable<String>(applicationId);
    map['product_id'] = Variable<String>(productId);
    map['dose_per_ha'] = Variable<double>(dosePerHa);
    map['total_quantity'] = Variable<double>(totalQuantity);
    if (!nullToAbsent || productName != null) {
      map['product_name'] = Variable<String>(productName);
    }
    if (!nullToAbsent || registrationNumber != null) {
      map['registration_number'] = Variable<String>(registrationNumber);
    }
    return map;
  }

  LocalSprayApplicationItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalSprayApplicationItemsCompanion(
      id: Value(id),
      applicationId: Value(applicationId),
      productId: Value(productId),
      dosePerHa: Value(dosePerHa),
      totalQuantity: Value(totalQuantity),
      productName: productName == null && nullToAbsent ? const Value.absent() : Value(productName),
      registrationNumber: registrationNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(registrationNumber),
    );
  }

  factory LocalSprayApplicationItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSprayApplicationItem(
      id: serializer.fromJson<String>(json['id']),
      applicationId: serializer.fromJson<String>(json['applicationId']),
      productId: serializer.fromJson<String>(json['productId']),
      dosePerHa: serializer.fromJson<double>(json['dosePerHa']),
      totalQuantity: serializer.fromJson<double>(json['totalQuantity']),
      productName: serializer.fromJson<String?>(json['productName']),
      registrationNumber: serializer.fromJson<String?>(json['registrationNumber']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'applicationId': serializer.toJson<String>(applicationId),
      'productId': serializer.toJson<String>(productId),
      'dosePerHa': serializer.toJson<double>(dosePerHa),
      'totalQuantity': serializer.toJson<double>(totalQuantity),
      'productName': serializer.toJson<String?>(productName),
      'registrationNumber': serializer.toJson<String?>(registrationNumber),
    };
  }

  LocalSprayApplicationItem copyWith({
    String? id,
    String? applicationId,
    String? productId,
    double? dosePerHa,
    double? totalQuantity,
    Value<String?> productName = const Value.absent(),
    Value<String?> registrationNumber = const Value.absent(),
  }) => LocalSprayApplicationItem(
    id: id ?? this.id,
    applicationId: applicationId ?? this.applicationId,
    productId: productId ?? this.productId,
    dosePerHa: dosePerHa ?? this.dosePerHa,
    totalQuantity: totalQuantity ?? this.totalQuantity,
    productName: productName.present ? productName.value : this.productName,
    registrationNumber: registrationNumber.present
        ? registrationNumber.value
        : this.registrationNumber,
  );
  LocalSprayApplicationItem copyWithCompanion(LocalSprayApplicationItemsCompanion data) {
    return LocalSprayApplicationItem(
      id: data.id.present ? data.id.value : this.id,
      applicationId: data.applicationId.present ? data.applicationId.value : this.applicationId,
      productId: data.productId.present ? data.productId.value : this.productId,
      dosePerHa: data.dosePerHa.present ? data.dosePerHa.value : this.dosePerHa,
      totalQuantity: data.totalQuantity.present ? data.totalQuantity.value : this.totalQuantity,
      productName: data.productName.present ? data.productName.value : this.productName,
      registrationNumber: data.registrationNumber.present
          ? data.registrationNumber.value
          : this.registrationNumber,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayApplicationItem(')
          ..write('id: $id, ')
          ..write('applicationId: $applicationId, ')
          ..write('productId: $productId, ')
          ..write('dosePerHa: $dosePerHa, ')
          ..write('totalQuantity: $totalQuantity, ')
          ..write('productName: $productName, ')
          ..write('registrationNumber: $registrationNumber')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    applicationId,
    productId,
    dosePerHa,
    totalQuantity,
    productName,
    registrationNumber,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSprayApplicationItem &&
          other.id == this.id &&
          other.applicationId == this.applicationId &&
          other.productId == this.productId &&
          other.dosePerHa == this.dosePerHa &&
          other.totalQuantity == this.totalQuantity &&
          other.productName == this.productName &&
          other.registrationNumber == this.registrationNumber);
}

class LocalSprayApplicationItemsCompanion extends UpdateCompanion<LocalSprayApplicationItem> {
  final Value<String> id;
  final Value<String> applicationId;
  final Value<String> productId;
  final Value<double> dosePerHa;
  final Value<double> totalQuantity;
  final Value<String?> productName;
  final Value<String?> registrationNumber;
  final Value<int> rowid;
  const LocalSprayApplicationItemsCompanion({
    this.id = const Value.absent(),
    this.applicationId = const Value.absent(),
    this.productId = const Value.absent(),
    this.dosePerHa = const Value.absent(),
    this.totalQuantity = const Value.absent(),
    this.productName = const Value.absent(),
    this.registrationNumber = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSprayApplicationItemsCompanion.insert({
    required String id,
    required String applicationId,
    required String productId,
    required double dosePerHa,
    required double totalQuantity,
    this.productName = const Value.absent(),
    this.registrationNumber = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       applicationId = Value(applicationId),
       productId = Value(productId),
       dosePerHa = Value(dosePerHa),
       totalQuantity = Value(totalQuantity);
  static Insertable<LocalSprayApplicationItem> custom({
    Expression<String>? id,
    Expression<String>? applicationId,
    Expression<String>? productId,
    Expression<double>? dosePerHa,
    Expression<double>? totalQuantity,
    Expression<String>? productName,
    Expression<String>? registrationNumber,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (applicationId != null) 'application_id': applicationId,
      if (productId != null) 'product_id': productId,
      if (dosePerHa != null) 'dose_per_ha': dosePerHa,
      if (totalQuantity != null) 'total_quantity': totalQuantity,
      if (productName != null) 'product_name': productName,
      if (registrationNumber != null) 'registration_number': registrationNumber,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSprayApplicationItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? applicationId,
    Value<String>? productId,
    Value<double>? dosePerHa,
    Value<double>? totalQuantity,
    Value<String?>? productName,
    Value<String?>? registrationNumber,
    Value<int>? rowid,
  }) {
    return LocalSprayApplicationItemsCompanion(
      id: id ?? this.id,
      applicationId: applicationId ?? this.applicationId,
      productId: productId ?? this.productId,
      dosePerHa: dosePerHa ?? this.dosePerHa,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      productName: productName ?? this.productName,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (applicationId.present) {
      map['application_id'] = Variable<String>(applicationId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (dosePerHa.present) {
      map['dose_per_ha'] = Variable<double>(dosePerHa.value);
    }
    if (totalQuantity.present) {
      map['total_quantity'] = Variable<double>(totalQuantity.value);
    }
    if (productName.present) {
      map['product_name'] = Variable<String>(productName.value);
    }
    if (registrationNumber.present) {
      map['registration_number'] = Variable<String>(registrationNumber.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSprayApplicationItemsCompanion(')
          ..write('id: $id, ')
          ..write('applicationId: $applicationId, ')
          ..write('productId: $productId, ')
          ..write('dosePerHa: $dosePerHa, ')
          ..write('totalQuantity: $totalQuantity, ')
          ..write('productName: $productName, ')
          ..write('registrationNumber: $registrationNumber, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalWorkTypesTable extends LocalWorkTypes
    with TableInfo<$LocalWorkTypesTable, LocalWorkType> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalWorkTypesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameL10nMeta = const VerificationMeta('nameL10n');
  @override
  late final GeneratedColumn<String> nameL10n = GeneratedColumn<String>(
    'name_l10n',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countsAreaMeta = const VerificationMeta('countsArea');
  @override
  late final GeneratedColumn<bool> countsArea = GeneratedColumn<bool>(
    'counts_area',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("counts_area" IN (0, 1))'),
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    key,
    nameL10n,
    category,
    countsArea,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_work_types';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalWorkType> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    }
    if (data.containsKey('name_l10n')) {
      context.handle(
        _nameL10nMeta,
        nameL10n.isAcceptableOrUnknown(data['name_l10n']!, _nameL10nMeta),
      );
    } else if (isInserting) {
      context.missing(_nameL10nMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('counts_area')) {
      context.handle(
        _countsAreaMeta,
        countsArea.isAcceptableOrUnknown(data['counts_area']!, _countsAreaMeta),
      );
    } else if (isInserting) {
      context.missing(_countsAreaMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalWorkType map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalWorkType(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key']),
      nameL10n: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_l10n'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      countsArea: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}counts_area'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalWorkTypesTable createAlias(String alias) {
    return $LocalWorkTypesTable(attachedDatabase, alias);
  }
}

class LocalWorkType extends DataClass implements Insertable<LocalWorkType> {
  final String id;
  final String? key;
  final String nameL10n;
  final String category;
  final bool countsArea;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalWorkType({
    required this.id,
    this.key,
    required this.nameL10n,
    required this.category,
    required this.countsArea,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || key != null) {
      map['key'] = Variable<String>(key);
    }
    map['name_l10n'] = Variable<String>(nameL10n);
    map['category'] = Variable<String>(category);
    map['counts_area'] = Variable<bool>(countsArea);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalWorkTypesCompanion toCompanion(bool nullToAbsent) {
    return LocalWorkTypesCompanion(
      id: Value(id),
      key: key == null && nullToAbsent ? const Value.absent() : Value(key),
      nameL10n: Value(nameL10n),
      category: Value(category),
      countsArea: Value(countsArea),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalWorkType.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalWorkType(
      id: serializer.fromJson<String>(json['id']),
      key: serializer.fromJson<String?>(json['key']),
      nameL10n: serializer.fromJson<String>(json['nameL10n']),
      category: serializer.fromJson<String>(json['category']),
      countsArea: serializer.fromJson<bool>(json['countsArea']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'key': serializer.toJson<String?>(key),
      'nameL10n': serializer.toJson<String>(nameL10n),
      'category': serializer.toJson<String>(category),
      'countsArea': serializer.toJson<bool>(countsArea),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalWorkType copyWith({
    String? id,
    Value<String?> key = const Value.absent(),
    String? nameL10n,
    String? category,
    bool? countsArea,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalWorkType(
    id: id ?? this.id,
    key: key.present ? key.value : this.key,
    nameL10n: nameL10n ?? this.nameL10n,
    category: category ?? this.category,
    countsArea: countsArea ?? this.countsArea,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalWorkType copyWithCompanion(LocalWorkTypesCompanion data) {
    return LocalWorkType(
      id: data.id.present ? data.id.value : this.id,
      key: data.key.present ? data.key.value : this.key,
      nameL10n: data.nameL10n.present ? data.nameL10n.value : this.nameL10n,
      category: data.category.present ? data.category.value : this.category,
      countsArea: data.countsArea.present ? data.countsArea.value : this.countsArea,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalWorkType(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('nameL10n: $nameL10n, ')
          ..write('category: $category, ')
          ..write('countsArea: $countsArea, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, key, nameL10n, category, countsArea, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalWorkType &&
          other.id == this.id &&
          other.key == this.key &&
          other.nameL10n == this.nameL10n &&
          other.category == this.category &&
          other.countsArea == this.countsArea &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalWorkTypesCompanion extends UpdateCompanion<LocalWorkType> {
  final Value<String> id;
  final Value<String?> key;
  final Value<String> nameL10n;
  final Value<String> category;
  final Value<bool> countsArea;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalWorkTypesCompanion({
    this.id = const Value.absent(),
    this.key = const Value.absent(),
    this.nameL10n = const Value.absent(),
    this.category = const Value.absent(),
    this.countsArea = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalWorkTypesCompanion.insert({
    required String id,
    this.key = const Value.absent(),
    required String nameL10n,
    required String category,
    required bool countsArea,
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nameL10n = Value(nameL10n),
       category = Value(category),
       countsArea = Value(countsArea),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalWorkType> custom({
    Expression<String>? id,
    Expression<String>? key,
    Expression<String>? nameL10n,
    Expression<String>? category,
    Expression<bool>? countsArea,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (key != null) 'key': key,
      if (nameL10n != null) 'name_l10n': nameL10n,
      if (category != null) 'category': category,
      if (countsArea != null) 'counts_area': countsArea,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalWorkTypesCompanion copyWith({
    Value<String>? id,
    Value<String?>? key,
    Value<String>? nameL10n,
    Value<String>? category,
    Value<bool>? countsArea,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalWorkTypesCompanion(
      id: id ?? this.id,
      key: key ?? this.key,
      nameL10n: nameL10n ?? this.nameL10n,
      category: category ?? this.category,
      countsArea: countsArea ?? this.countsArea,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (nameL10n.present) {
      map['name_l10n'] = Variable<String>(nameL10n.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (countsArea.present) {
      map['counts_area'] = Variable<bool>(countsArea.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalWorkTypesCompanion(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('nameL10n: $nameL10n, ')
          ..write('category: $category, ')
          ..write('countsArea: $countsArea, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMachinesTable extends LocalMachines with TableInfo<$LocalMachinesTable, LocalMachine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMachinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hourMeterStartMeta = const VerificationMeta('hourMeterStart');
  @override
  late final GeneratedColumn<double> hourMeterStart = GeneratedColumn<double>(
    'hour_meter_start',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    hourMeterStart,
    notes,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_machines';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMachine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('hour_meter_start')) {
      context.handle(
        _hourMeterStartMeta,
        hourMeterStart.isAcceptableOrUnknown(data['hour_meter_start']!, _hourMeterStartMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalMachine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMachine(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind']),
      hourMeterStart: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}hour_meter_start'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalMachinesTable createAlias(String alias) {
    return $LocalMachinesTable(attachedDatabase, alias);
  }
}

class LocalMachine extends DataClass implements Insertable<LocalMachine> {
  final String id;
  final String name;
  final String? kind;
  final double? hourMeterStart;
  final String? notes;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalMachine({
    required this.id,
    required this.name,
    this.kind,
    this.hourMeterStart,
    this.notes,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(kind);
    }
    if (!nullToAbsent || hourMeterStart != null) {
      map['hour_meter_start'] = Variable<double>(hourMeterStart);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalMachinesCompanion toCompanion(bool nullToAbsent) {
    return LocalMachinesCompanion(
      id: Value(id),
      name: Value(name),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      hourMeterStart: hourMeterStart == null && nullToAbsent
          ? const Value.absent()
          : Value(hourMeterStart),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalMachine.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMachine(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String?>(json['kind']),
      hourMeterStart: serializer.fromJson<double?>(json['hourMeterStart']),
      notes: serializer.fromJson<String?>(json['notes']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String?>(kind),
      'hourMeterStart': serializer.toJson<double?>(hourMeterStart),
      'notes': serializer.toJson<String?>(notes),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalMachine copyWith({
    String? id,
    String? name,
    Value<String?> kind = const Value.absent(),
    Value<double?> hourMeterStart = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalMachine(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind.present ? kind.value : this.kind,
    hourMeterStart: hourMeterStart.present ? hourMeterStart.value : this.hourMeterStart,
    notes: notes.present ? notes.value : this.notes,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalMachine copyWithCompanion(LocalMachinesCompanion data) {
    return LocalMachine(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      hourMeterStart: data.hourMeterStart.present ? data.hourMeterStart.value : this.hourMeterStart,
      notes: data.notes.present ? data.notes.value : this.notes,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMachine(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('hourMeterStart: $hourMeterStart, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, kind, hourMeterStart, notes, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMachine &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.hourMeterStart == this.hourMeterStart &&
          other.notes == this.notes &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalMachinesCompanion extends UpdateCompanion<LocalMachine> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> kind;
  final Value<double?> hourMeterStart;
  final Value<String?> notes;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalMachinesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.hourMeterStart = const Value.absent(),
    this.notes = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMachinesCompanion.insert({
    required String id,
    required String name,
    this.kind = const Value.absent(),
    this.hourMeterStart = const Value.absent(),
    this.notes = const Value.absent(),
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalMachine> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<double>? hourMeterStart,
    Expression<String>? notes,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (hourMeterStart != null) 'hour_meter_start': hourMeterStart,
      if (notes != null) 'notes': notes,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMachinesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? kind,
    Value<double?>? hourMeterStart,
    Value<String?>? notes,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalMachinesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      hourMeterStart: hourMeterStart ?? this.hourMeterStart,
      notes: notes ?? this.notes,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (hourMeterStart.present) {
      map['hour_meter_start'] = Variable<double>(hourMeterStart.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMachinesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('hourMeterStart: $hourMeterStart, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalWorkSessionsTable extends LocalWorkSessions
    with TableInfo<$LocalWorkSessionsTable, LocalWorkSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalWorkSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _crewUserIdsMeta = const VerificationMeta('crewUserIds');
  @override
  late final GeneratedColumn<String> crewUserIds = GeneratedColumn<String>(
    'crew_user_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _helpersMeta = const VerificationMeta('helpers');
  @override
  late final GeneratedColumn<int> helpers = GeneratedColumn<int>(
    'helpers',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _workTypeIdMeta = const VerificationMeta('workTypeId');
  @override
  late final GeneratedColumn<String> workTypeId = GeneratedColumn<String>(
    'work_type_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _machineIdMeta = const VerificationMeta('machineId');
  @override
  late final GeneratedColumn<String> machineId = GeneratedColumn<String>(
    'machine_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _implementIdMeta = const VerificationMeta('implementId');
  @override
  late final GeneratedColumn<String> implementId = GeneratedColumn<String>(
    'implement_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalWorkSessionsTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    crewUserIds,
    helpers,
    workTypeId,
    machineId,
    implementId,
    taskId,
    startedAt,
    endedAt,
    source,
    note,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_work_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalWorkSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('crew_user_ids')) {
      context.handle(
        _crewUserIdsMeta,
        crewUserIds.isAcceptableOrUnknown(data['crew_user_ids']!, _crewUserIdsMeta),
      );
    } else if (isInserting) {
      context.missing(_crewUserIdsMeta);
    }
    if (data.containsKey('helpers')) {
      context.handle(_helpersMeta, helpers.isAcceptableOrUnknown(data['helpers']!, _helpersMeta));
    }
    if (data.containsKey('work_type_id')) {
      context.handle(
        _workTypeIdMeta,
        workTypeId.isAcceptableOrUnknown(data['work_type_id']!, _workTypeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_workTypeIdMeta);
    }
    if (data.containsKey('machine_id')) {
      context.handle(
        _machineIdMeta,
        machineId.isAcceptableOrUnknown(data['machine_id']!, _machineIdMeta),
      );
    }
    if (data.containsKey('implement_id')) {
      context.handle(
        _implementIdMeta,
        implementId.isAcceptableOrUnknown(data['implement_id']!, _implementIdMeta),
      );
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta, taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta, endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    } else if (isInserting) {
      context.missing(_endedAtMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalWorkSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalWorkSession(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      crewUserIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}crew_user_ids'],
      )!,
      helpers: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}helpers'],
      )!,
      workTypeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_type_id'],
      )!,
      machineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_id'],
      ),
      implementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}implement_id'],
      ),
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalWorkSessionsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalWorkSessionsTable createAlias(String alias) {
    return $LocalWorkSessionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalWorkSession extends DataClass implements Insertable<LocalWorkSession> {
  final String id;
  final String crewUserIds;

  /// Helpers without a name, on the same plots and times (ADR-049).
  final int helpers;
  final String workTypeId;
  final String? machineId;
  final String? implementId;
  final String? taskId;
  final DateTime startedAt;
  final DateTime endedAt;
  final String source;
  final String? note;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalWorkSession({
    required this.id,
    required this.crewUserIds,
    required this.helpers,
    required this.workTypeId,
    this.machineId,
    this.implementId,
    this.taskId,
    required this.startedAt,
    required this.endedAt,
    required this.source,
    this.note,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['crew_user_ids'] = Variable<String>(crewUserIds);
    map['helpers'] = Variable<int>(helpers);
    map['work_type_id'] = Variable<String>(workTypeId);
    if (!nullToAbsent || machineId != null) {
      map['machine_id'] = Variable<String>(machineId);
    }
    if (!nullToAbsent || implementId != null) {
      map['implement_id'] = Variable<String>(implementId);
    }
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    map['started_at'] = Variable<DateTime>(startedAt);
    map['ended_at'] = Variable<DateTime>(endedAt);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalWorkSessionsTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalWorkSessionsCompanion toCompanion(bool nullToAbsent) {
    return LocalWorkSessionsCompanion(
      id: Value(id),
      crewUserIds: Value(crewUserIds),
      helpers: Value(helpers),
      workTypeId: Value(workTypeId),
      machineId: machineId == null && nullToAbsent ? const Value.absent() : Value(machineId),
      implementId: implementId == null && nullToAbsent ? const Value.absent() : Value(implementId),
      taskId: taskId == null && nullToAbsent ? const Value.absent() : Value(taskId),
      startedAt: Value(startedAt),
      endedAt: Value(endedAt),
      source: Value(source),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalWorkSession.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalWorkSession(
      id: serializer.fromJson<String>(json['id']),
      crewUserIds: serializer.fromJson<String>(json['crewUserIds']),
      helpers: serializer.fromJson<int>(json['helpers']),
      workTypeId: serializer.fromJson<String>(json['workTypeId']),
      machineId: serializer.fromJson<String?>(json['machineId']),
      implementId: serializer.fromJson<String?>(json['implementId']),
      taskId: serializer.fromJson<String?>(json['taskId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime>(json['endedAt']),
      source: serializer.fromJson<String>(json['source']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalWorkSessionsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'crewUserIds': serializer.toJson<String>(crewUserIds),
      'helpers': serializer.toJson<int>(helpers),
      'workTypeId': serializer.toJson<String>(workTypeId),
      'machineId': serializer.toJson<String?>(machineId),
      'implementId': serializer.toJson<String?>(implementId),
      'taskId': serializer.toJson<String?>(taskId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime>(endedAt),
      'source': serializer.toJson<String>(source),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalWorkSessionsTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalWorkSession copyWith({
    String? id,
    String? crewUserIds,
    int? helpers,
    String? workTypeId,
    Value<String?> machineId = const Value.absent(),
    Value<String?> implementId = const Value.absent(),
    Value<String?> taskId = const Value.absent(),
    DateTime? startedAt,
    DateTime? endedAt,
    String? source,
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalWorkSession(
    id: id ?? this.id,
    crewUserIds: crewUserIds ?? this.crewUserIds,
    helpers: helpers ?? this.helpers,
    workTypeId: workTypeId ?? this.workTypeId,
    machineId: machineId.present ? machineId.value : this.machineId,
    implementId: implementId.present ? implementId.value : this.implementId,
    taskId: taskId.present ? taskId.value : this.taskId,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt ?? this.endedAt,
    source: source ?? this.source,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalWorkSession copyWithCompanion(LocalWorkSessionsCompanion data) {
    return LocalWorkSession(
      id: data.id.present ? data.id.value : this.id,
      crewUserIds: data.crewUserIds.present ? data.crewUserIds.value : this.crewUserIds,
      helpers: data.helpers.present ? data.helpers.value : this.helpers,
      workTypeId: data.workTypeId.present ? data.workTypeId.value : this.workTypeId,
      machineId: data.machineId.present ? data.machineId.value : this.machineId,
      implementId: data.implementId.present ? data.implementId.value : this.implementId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      source: data.source.present ? data.source.value : this.source,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalWorkSession(')
          ..write('id: $id, ')
          ..write('crewUserIds: $crewUserIds, ')
          ..write('helpers: $helpers, ')
          ..write('workTypeId: $workTypeId, ')
          ..write('machineId: $machineId, ')
          ..write('implementId: $implementId, ')
          ..write('taskId: $taskId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    crewUserIds,
    helpers,
    workTypeId,
    machineId,
    implementId,
    taskId,
    startedAt,
    endedAt,
    source,
    note,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalWorkSession &&
          other.id == this.id &&
          other.crewUserIds == this.crewUserIds &&
          other.helpers == this.helpers &&
          other.workTypeId == this.workTypeId &&
          other.machineId == this.machineId &&
          other.implementId == this.implementId &&
          other.taskId == this.taskId &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.source == this.source &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalWorkSessionsCompanion extends UpdateCompanion<LocalWorkSession> {
  final Value<String> id;
  final Value<String> crewUserIds;
  final Value<int> helpers;
  final Value<String> workTypeId;
  final Value<String?> machineId;
  final Value<String?> implementId;
  final Value<String?> taskId;
  final Value<DateTime> startedAt;
  final Value<DateTime> endedAt;
  final Value<String> source;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalWorkSessionsCompanion({
    this.id = const Value.absent(),
    this.crewUserIds = const Value.absent(),
    this.helpers = const Value.absent(),
    this.workTypeId = const Value.absent(),
    this.machineId = const Value.absent(),
    this.implementId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.source = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalWorkSessionsCompanion.insert({
    required String id,
    required String crewUserIds,
    this.helpers = const Value.absent(),
    required String workTypeId,
    this.machineId = const Value.absent(),
    this.implementId = const Value.absent(),
    this.taskId = const Value.absent(),
    required DateTime startedAt,
    required DateTime endedAt,
    required String source,
    this.note = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       crewUserIds = Value(crewUserIds),
       workTypeId = Value(workTypeId),
       startedAt = Value(startedAt),
       endedAt = Value(endedAt),
       source = Value(source),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalWorkSession> custom({
    Expression<String>? id,
    Expression<String>? crewUserIds,
    Expression<int>? helpers,
    Expression<String>? workTypeId,
    Expression<String>? machineId,
    Expression<String>? implementId,
    Expression<String>? taskId,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<String>? source,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (crewUserIds != null) 'crew_user_ids': crewUserIds,
      if (helpers != null) 'helpers': helpers,
      if (workTypeId != null) 'work_type_id': workTypeId,
      if (machineId != null) 'machine_id': machineId,
      if (implementId != null) 'implement_id': implementId,
      if (taskId != null) 'task_id': taskId,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (source != null) 'source': source,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalWorkSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? crewUserIds,
    Value<int>? helpers,
    Value<String>? workTypeId,
    Value<String?>? machineId,
    Value<String?>? implementId,
    Value<String?>? taskId,
    Value<DateTime>? startedAt,
    Value<DateTime>? endedAt,
    Value<String>? source,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalWorkSessionsCompanion(
      id: id ?? this.id,
      crewUserIds: crewUserIds ?? this.crewUserIds,
      helpers: helpers ?? this.helpers,
      workTypeId: workTypeId ?? this.workTypeId,
      machineId: machineId ?? this.machineId,
      implementId: implementId ?? this.implementId,
      taskId: taskId ?? this.taskId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      source: source ?? this.source,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (crewUserIds.present) {
      map['crew_user_ids'] = Variable<String>(crewUserIds.value);
    }
    if (helpers.present) {
      map['helpers'] = Variable<int>(helpers.value);
    }
    if (workTypeId.present) {
      map['work_type_id'] = Variable<String>(workTypeId.value);
    }
    if (machineId.present) {
      map['machine_id'] = Variable<String>(machineId.value);
    }
    if (implementId.present) {
      map['implement_id'] = Variable<String>(implementId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalWorkSessionsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalWorkSessionsCompanion(')
          ..write('id: $id, ')
          ..write('crewUserIds: $crewUserIds, ')
          ..write('helpers: $helpers, ')
          ..write('workTypeId: $workTypeId, ')
          ..write('machineId: $machineId, ')
          ..write('implementId: $implementId, ')
          ..write('taskId: $taskId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalWorkRecordsTable extends LocalWorkRecords
    with TableInfo<$LocalWorkRecordsTable, LocalWorkRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalWorkRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plotIdMeta = const VerificationMeta('plotId');
  @override
  late final GeneratedColumn<String> plotId = GeneratedColumn<String>(
    'plot_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workedAreaM2Meta = const VerificationMeta('workedAreaM2');
  @override
  late final GeneratedColumn<double> workedAreaM2 = GeneratedColumn<double>(
    'worked_area_m2',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workedRowsMeta = const VerificationMeta('workedRows');
  @override
  late final GeneratedColumn<int> workedRows = GeneratedColumn<int>(
    'worked_rows',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workedSharePctMeta = const VerificationMeta('workedSharePct');
  @override
  late final GeneratedColumn<double> workedSharePct = GeneratedColumn<double>(
    'worked_share_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fieldTimeSMeta = const VerificationMeta('fieldTimeS');
  @override
  late final GeneratedColumn<int> fieldTimeS = GeneratedColumn<int>(
    'field_time_s',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _transitTimeSMeta = const VerificationMeta('transitTimeS');
  @override
  late final GeneratedColumn<int> transitTimeS = GeneratedColumn<int>(
    'transit_time_s',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    userId,
    plotId,
    startedAt,
    endedAt,
    workedAreaM2,
    workedRows,
    workedSharePct,
    fieldTimeS,
    transitTimeS,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_work_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalWorkRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta, userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('plot_id')) {
      context.handle(_plotIdMeta, plotId.isAcceptableOrUnknown(data['plot_id']!, _plotIdMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta, endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    } else if (isInserting) {
      context.missing(_endedAtMeta);
    }
    if (data.containsKey('worked_area_m2')) {
      context.handle(
        _workedAreaM2Meta,
        workedAreaM2.isAcceptableOrUnknown(data['worked_area_m2']!, _workedAreaM2Meta),
      );
    }
    if (data.containsKey('worked_rows')) {
      context.handle(
        _workedRowsMeta,
        workedRows.isAcceptableOrUnknown(data['worked_rows']!, _workedRowsMeta),
      );
    }
    if (data.containsKey('worked_share_pct')) {
      context.handle(
        _workedSharePctMeta,
        workedSharePct.isAcceptableOrUnknown(data['worked_share_pct']!, _workedSharePctMeta),
      );
    }
    if (data.containsKey('field_time_s')) {
      context.handle(
        _fieldTimeSMeta,
        fieldTimeS.isAcceptableOrUnknown(data['field_time_s']!, _fieldTimeSMeta),
      );
    }
    if (data.containsKey('transit_time_s')) {
      context.handle(
        _transitTimeSMeta,
        transitTimeS.isAcceptableOrUnknown(data['transit_time_s']!, _transitTimeSMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalWorkRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalWorkRecord(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      plotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_id'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      )!,
      workedAreaM2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}worked_area_m2'],
      ),
      workedRows: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}worked_rows'],
      ),
      workedSharePct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}worked_share_pct'],
      ),
      fieldTimeS: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}field_time_s'],
      ),
      transitTimeS: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transit_time_s'],
      )!,
    );
  }

  @override
  $LocalWorkRecordsTable createAlias(String alias) {
    return $LocalWorkRecordsTable(attachedDatabase, alias);
  }
}

class LocalWorkRecord extends DataClass implements Insertable<LocalWorkRecord> {
  final String id;
  final String sessionId;
  final String userId;
  final String? plotId;
  final DateTime startedAt;
  final DateTime endedAt;
  final double? workedAreaM2;
  final int? workedRows;
  final double? workedSharePct;

  /// Null: the whole span; from GPS the share of it (ADR-033).
  final int? fieldTimeS;
  final int transitTimeS;
  const LocalWorkRecord({
    required this.id,
    required this.sessionId,
    required this.userId,
    this.plotId,
    required this.startedAt,
    required this.endedAt,
    this.workedAreaM2,
    this.workedRows,
    this.workedSharePct,
    this.fieldTimeS,
    required this.transitTimeS,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || plotId != null) {
      map['plot_id'] = Variable<String>(plotId);
    }
    map['started_at'] = Variable<DateTime>(startedAt);
    map['ended_at'] = Variable<DateTime>(endedAt);
    if (!nullToAbsent || workedAreaM2 != null) {
      map['worked_area_m2'] = Variable<double>(workedAreaM2);
    }
    if (!nullToAbsent || workedRows != null) {
      map['worked_rows'] = Variable<int>(workedRows);
    }
    if (!nullToAbsent || workedSharePct != null) {
      map['worked_share_pct'] = Variable<double>(workedSharePct);
    }
    if (!nullToAbsent || fieldTimeS != null) {
      map['field_time_s'] = Variable<int>(fieldTimeS);
    }
    map['transit_time_s'] = Variable<int>(transitTimeS);
    return map;
  }

  LocalWorkRecordsCompanion toCompanion(bool nullToAbsent) {
    return LocalWorkRecordsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      userId: Value(userId),
      plotId: plotId == null && nullToAbsent ? const Value.absent() : Value(plotId),
      startedAt: Value(startedAt),
      endedAt: Value(endedAt),
      workedAreaM2: workedAreaM2 == null && nullToAbsent
          ? const Value.absent()
          : Value(workedAreaM2),
      workedRows: workedRows == null && nullToAbsent ? const Value.absent() : Value(workedRows),
      workedSharePct: workedSharePct == null && nullToAbsent
          ? const Value.absent()
          : Value(workedSharePct),
      fieldTimeS: fieldTimeS == null && nullToAbsent ? const Value.absent() : Value(fieldTimeS),
      transitTimeS: Value(transitTimeS),
    );
  }

  factory LocalWorkRecord.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalWorkRecord(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      userId: serializer.fromJson<String>(json['userId']),
      plotId: serializer.fromJson<String?>(json['plotId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime>(json['endedAt']),
      workedAreaM2: serializer.fromJson<double?>(json['workedAreaM2']),
      workedRows: serializer.fromJson<int?>(json['workedRows']),
      workedSharePct: serializer.fromJson<double?>(json['workedSharePct']),
      fieldTimeS: serializer.fromJson<int?>(json['fieldTimeS']),
      transitTimeS: serializer.fromJson<int>(json['transitTimeS']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'userId': serializer.toJson<String>(userId),
      'plotId': serializer.toJson<String?>(plotId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime>(endedAt),
      'workedAreaM2': serializer.toJson<double?>(workedAreaM2),
      'workedRows': serializer.toJson<int?>(workedRows),
      'workedSharePct': serializer.toJson<double?>(workedSharePct),
      'fieldTimeS': serializer.toJson<int?>(fieldTimeS),
      'transitTimeS': serializer.toJson<int>(transitTimeS),
    };
  }

  LocalWorkRecord copyWith({
    String? id,
    String? sessionId,
    String? userId,
    Value<String?> plotId = const Value.absent(),
    DateTime? startedAt,
    DateTime? endedAt,
    Value<double?> workedAreaM2 = const Value.absent(),
    Value<int?> workedRows = const Value.absent(),
    Value<double?> workedSharePct = const Value.absent(),
    Value<int?> fieldTimeS = const Value.absent(),
    int? transitTimeS,
  }) => LocalWorkRecord(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    userId: userId ?? this.userId,
    plotId: plotId.present ? plotId.value : this.plotId,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt ?? this.endedAt,
    workedAreaM2: workedAreaM2.present ? workedAreaM2.value : this.workedAreaM2,
    workedRows: workedRows.present ? workedRows.value : this.workedRows,
    workedSharePct: workedSharePct.present ? workedSharePct.value : this.workedSharePct,
    fieldTimeS: fieldTimeS.present ? fieldTimeS.value : this.fieldTimeS,
    transitTimeS: transitTimeS ?? this.transitTimeS,
  );
  LocalWorkRecord copyWithCompanion(LocalWorkRecordsCompanion data) {
    return LocalWorkRecord(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      userId: data.userId.present ? data.userId.value : this.userId,
      plotId: data.plotId.present ? data.plotId.value : this.plotId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      workedAreaM2: data.workedAreaM2.present ? data.workedAreaM2.value : this.workedAreaM2,
      workedRows: data.workedRows.present ? data.workedRows.value : this.workedRows,
      workedSharePct: data.workedSharePct.present ? data.workedSharePct.value : this.workedSharePct,
      fieldTimeS: data.fieldTimeS.present ? data.fieldTimeS.value : this.fieldTimeS,
      transitTimeS: data.transitTimeS.present ? data.transitTimeS.value : this.transitTimeS,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalWorkRecord(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('userId: $userId, ')
          ..write('plotId: $plotId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('workedAreaM2: $workedAreaM2, ')
          ..write('workedRows: $workedRows, ')
          ..write('workedSharePct: $workedSharePct, ')
          ..write('fieldTimeS: $fieldTimeS, ')
          ..write('transitTimeS: $transitTimeS')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    userId,
    plotId,
    startedAt,
    endedAt,
    workedAreaM2,
    workedRows,
    workedSharePct,
    fieldTimeS,
    transitTimeS,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalWorkRecord &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.userId == this.userId &&
          other.plotId == this.plotId &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.workedAreaM2 == this.workedAreaM2 &&
          other.workedRows == this.workedRows &&
          other.workedSharePct == this.workedSharePct &&
          other.fieldTimeS == this.fieldTimeS &&
          other.transitTimeS == this.transitTimeS);
}

class LocalWorkRecordsCompanion extends UpdateCompanion<LocalWorkRecord> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> userId;
  final Value<String?> plotId;
  final Value<DateTime> startedAt;
  final Value<DateTime> endedAt;
  final Value<double?> workedAreaM2;
  final Value<int?> workedRows;
  final Value<double?> workedSharePct;
  final Value<int?> fieldTimeS;
  final Value<int> transitTimeS;
  final Value<int> rowid;
  const LocalWorkRecordsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.userId = const Value.absent(),
    this.plotId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.workedAreaM2 = const Value.absent(),
    this.workedRows = const Value.absent(),
    this.workedSharePct = const Value.absent(),
    this.fieldTimeS = const Value.absent(),
    this.transitTimeS = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalWorkRecordsCompanion.insert({
    required String id,
    required String sessionId,
    required String userId,
    this.plotId = const Value.absent(),
    required DateTime startedAt,
    required DateTime endedAt,
    this.workedAreaM2 = const Value.absent(),
    this.workedRows = const Value.absent(),
    this.workedSharePct = const Value.absent(),
    this.fieldTimeS = const Value.absent(),
    this.transitTimeS = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       userId = Value(userId),
       startedAt = Value(startedAt),
       endedAt = Value(endedAt);
  static Insertable<LocalWorkRecord> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? userId,
    Expression<String>? plotId,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<double>? workedAreaM2,
    Expression<int>? workedRows,
    Expression<double>? workedSharePct,
    Expression<int>? fieldTimeS,
    Expression<int>? transitTimeS,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (userId != null) 'user_id': userId,
      if (plotId != null) 'plot_id': plotId,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (workedAreaM2 != null) 'worked_area_m2': workedAreaM2,
      if (workedRows != null) 'worked_rows': workedRows,
      if (workedSharePct != null) 'worked_share_pct': workedSharePct,
      if (fieldTimeS != null) 'field_time_s': fieldTimeS,
      if (transitTimeS != null) 'transit_time_s': transitTimeS,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalWorkRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? userId,
    Value<String?>? plotId,
    Value<DateTime>? startedAt,
    Value<DateTime>? endedAt,
    Value<double?>? workedAreaM2,
    Value<int?>? workedRows,
    Value<double?>? workedSharePct,
    Value<int?>? fieldTimeS,
    Value<int>? transitTimeS,
    Value<int>? rowid,
  }) {
    return LocalWorkRecordsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      userId: userId ?? this.userId,
      plotId: plotId ?? this.plotId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      workedAreaM2: workedAreaM2 ?? this.workedAreaM2,
      workedRows: workedRows ?? this.workedRows,
      workedSharePct: workedSharePct ?? this.workedSharePct,
      fieldTimeS: fieldTimeS ?? this.fieldTimeS,
      transitTimeS: transitTimeS ?? this.transitTimeS,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (plotId.present) {
      map['plot_id'] = Variable<String>(plotId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (workedAreaM2.present) {
      map['worked_area_m2'] = Variable<double>(workedAreaM2.value);
    }
    if (workedRows.present) {
      map['worked_rows'] = Variable<int>(workedRows.value);
    }
    if (workedSharePct.present) {
      map['worked_share_pct'] = Variable<double>(workedSharePct.value);
    }
    if (fieldTimeS.present) {
      map['field_time_s'] = Variable<int>(fieldTimeS.value);
    }
    if (transitTimeS.present) {
      map['transit_time_s'] = Variable<int>(transitTimeS.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalWorkRecordsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('userId: $userId, ')
          ..write('plotId: $plotId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('workedAreaM2: $workedAreaM2, ')
          ..write('workedRows: $workedRows, ')
          ..write('workedSharePct: $workedSharePct, ')
          ..write('fieldTimeS: $fieldTimeS, ')
          ..write('transitTimeS: $transitTimeS, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalTasksTable extends LocalTasks with TableInfo<$LocalTasksTable, LocalTask> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workTypeIdMeta = const VerificationMeta('workTypeId');
  @override
  late final GeneratedColumn<String> workTypeId = GeneratedColumn<String>(
    'work_type_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plotIdsMeta = const VerificationMeta('plotIds');
  @override
  late final GeneratedColumn<String> plotIds = GeneratedColumn<String>(
    'plot_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta('priority');
  @override
  late final GeneratedColumn<String> priority = GeneratedColumn<String>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assignedUserIdsMeta = const VerificationMeta('assignedUserIds');
  @override
  late final GeneratedColumn<String> assignedUserIds = GeneratedColumn<String>(
    'assigned_user_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sprayPlanIdMeta = const VerificationMeta('sprayPlanId');
  @override
  late final GeneratedColumn<String> sprayPlanId = GeneratedColumn<String>(
    'spray_plan_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    workTypeId,
    plotIds,
    dueDate,
    priority,
    assignedUserIds,
    notes,
    sprayPlanId,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTask> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    }
    if (data.containsKey('work_type_id')) {
      context.handle(
        _workTypeIdMeta,
        workTypeId.isAcceptableOrUnknown(data['work_type_id']!, _workTypeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_workTypeIdMeta);
    }
    if (data.containsKey('plot_ids')) {
      context.handle(_plotIdsMeta, plotIds.isAcceptableOrUnknown(data['plot_ids']!, _plotIdsMeta));
    } else if (isInserting) {
      context.missing(_plotIdsMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta, dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    } else if (isInserting) {
      context.missing(_priorityMeta);
    }
    if (data.containsKey('assigned_user_ids')) {
      context.handle(
        _assignedUserIdsMeta,
        assignedUserIds.isAcceptableOrUnknown(data['assigned_user_ids']!, _assignedUserIdsMeta),
      );
    } else if (isInserting) {
      context.missing(_assignedUserIdsMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('spray_plan_id')) {
      context.handle(
        _sprayPlanIdMeta,
        sprayPlanId.isAcceptableOrUnknown(data['spray_plan_id']!, _sprayPlanIdMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTask map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTask(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      workTypeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_type_id'],
      )!,
      plotIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_ids'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority'],
      )!,
      assignedUserIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assigned_user_ids'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      sprayPlanId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spray_plan_id'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalTasksTable createAlias(String alias) {
    return $LocalTasksTable(attachedDatabase, alias);
  }
}

class LocalTask extends DataClass implements Insertable<LocalTask> {
  final String id;
  final String? title;
  final String workTypeId;
  final String plotIds;
  final DateTime? dueDate;
  final String priority;
  final String assignedUserIds;
  final String? notes;
  final String? sprayPlanId;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalTask({
    required this.id,
    this.title,
    required this.workTypeId,
    required this.plotIds,
    this.dueDate,
    required this.priority,
    required this.assignedUserIds,
    this.notes,
    this.sprayPlanId,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['work_type_id'] = Variable<String>(workTypeId);
    map['plot_ids'] = Variable<String>(plotIds);
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    map['priority'] = Variable<String>(priority);
    map['assigned_user_ids'] = Variable<String>(assignedUserIds);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || sprayPlanId != null) {
      map['spray_plan_id'] = Variable<String>(sprayPlanId);
    }
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalTasksCompanion toCompanion(bool nullToAbsent) {
    return LocalTasksCompanion(
      id: Value(id),
      title: title == null && nullToAbsent ? const Value.absent() : Value(title),
      workTypeId: Value(workTypeId),
      plotIds: Value(plotIds),
      dueDate: dueDate == null && nullToAbsent ? const Value.absent() : Value(dueDate),
      priority: Value(priority),
      assignedUserIds: Value(assignedUserIds),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      sprayPlanId: sprayPlanId == null && nullToAbsent ? const Value.absent() : Value(sprayPlanId),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalTask.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTask(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String?>(json['title']),
      workTypeId: serializer.fromJson<String>(json['workTypeId']),
      plotIds: serializer.fromJson<String>(json['plotIds']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      priority: serializer.fromJson<String>(json['priority']),
      assignedUserIds: serializer.fromJson<String>(json['assignedUserIds']),
      notes: serializer.fromJson<String?>(json['notes']),
      sprayPlanId: serializer.fromJson<String?>(json['sprayPlanId']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String?>(title),
      'workTypeId': serializer.toJson<String>(workTypeId),
      'plotIds': serializer.toJson<String>(plotIds),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'priority': serializer.toJson<String>(priority),
      'assignedUserIds': serializer.toJson<String>(assignedUserIds),
      'notes': serializer.toJson<String?>(notes),
      'sprayPlanId': serializer.toJson<String?>(sprayPlanId),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalTask copyWith({
    String? id,
    Value<String?> title = const Value.absent(),
    String? workTypeId,
    String? plotIds,
    Value<DateTime?> dueDate = const Value.absent(),
    String? priority,
    String? assignedUserIds,
    Value<String?> notes = const Value.absent(),
    Value<String?> sprayPlanId = const Value.absent(),
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalTask(
    id: id ?? this.id,
    title: title.present ? title.value : this.title,
    workTypeId: workTypeId ?? this.workTypeId,
    plotIds: plotIds ?? this.plotIds,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    priority: priority ?? this.priority,
    assignedUserIds: assignedUserIds ?? this.assignedUserIds,
    notes: notes.present ? notes.value : this.notes,
    sprayPlanId: sprayPlanId.present ? sprayPlanId.value : this.sprayPlanId,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalTask copyWithCompanion(LocalTasksCompanion data) {
    return LocalTask(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      workTypeId: data.workTypeId.present ? data.workTypeId.value : this.workTypeId,
      plotIds: data.plotIds.present ? data.plotIds.value : this.plotIds,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      priority: data.priority.present ? data.priority.value : this.priority,
      assignedUserIds: data.assignedUserIds.present
          ? data.assignedUserIds.value
          : this.assignedUserIds,
      notes: data.notes.present ? data.notes.value : this.notes,
      sprayPlanId: data.sprayPlanId.present ? data.sprayPlanId.value : this.sprayPlanId,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTask(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('workTypeId: $workTypeId, ')
          ..write('plotIds: $plotIds, ')
          ..write('dueDate: $dueDate, ')
          ..write('priority: $priority, ')
          ..write('assignedUserIds: $assignedUserIds, ')
          ..write('notes: $notes, ')
          ..write('sprayPlanId: $sprayPlanId, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    workTypeId,
    plotIds,
    dueDate,
    priority,
    assignedUserIds,
    notes,
    sprayPlanId,
    active,
    version,
    serverSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTask &&
          other.id == this.id &&
          other.title == this.title &&
          other.workTypeId == this.workTypeId &&
          other.plotIds == this.plotIds &&
          other.dueDate == this.dueDate &&
          other.priority == this.priority &&
          other.assignedUserIds == this.assignedUserIds &&
          other.notes == this.notes &&
          other.sprayPlanId == this.sprayPlanId &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalTasksCompanion extends UpdateCompanion<LocalTask> {
  final Value<String> id;
  final Value<String?> title;
  final Value<String> workTypeId;
  final Value<String> plotIds;
  final Value<DateTime?> dueDate;
  final Value<String> priority;
  final Value<String> assignedUserIds;
  final Value<String?> notes;
  final Value<String?> sprayPlanId;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalTasksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.workTypeId = const Value.absent(),
    this.plotIds = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.priority = const Value.absent(),
    this.assignedUserIds = const Value.absent(),
    this.notes = const Value.absent(),
    this.sprayPlanId = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTasksCompanion.insert({
    required String id,
    this.title = const Value.absent(),
    required String workTypeId,
    required String plotIds,
    this.dueDate = const Value.absent(),
    required String priority,
    required String assignedUserIds,
    this.notes = const Value.absent(),
    this.sprayPlanId = const Value.absent(),
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workTypeId = Value(workTypeId),
       plotIds = Value(plotIds),
       priority = Value(priority),
       assignedUserIds = Value(assignedUserIds),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalTask> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? workTypeId,
    Expression<String>? plotIds,
    Expression<DateTime>? dueDate,
    Expression<String>? priority,
    Expression<String>? assignedUserIds,
    Expression<String>? notes,
    Expression<String>? sprayPlanId,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (workTypeId != null) 'work_type_id': workTypeId,
      if (plotIds != null) 'plot_ids': plotIds,
      if (dueDate != null) 'due_date': dueDate,
      if (priority != null) 'priority': priority,
      if (assignedUserIds != null) 'assigned_user_ids': assignedUserIds,
      if (notes != null) 'notes': notes,
      if (sprayPlanId != null) 'spray_plan_id': sprayPlanId,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTasksCompanion copyWith({
    Value<String>? id,
    Value<String?>? title,
    Value<String>? workTypeId,
    Value<String>? plotIds,
    Value<DateTime?>? dueDate,
    Value<String>? priority,
    Value<String>? assignedUserIds,
    Value<String?>? notes,
    Value<String?>? sprayPlanId,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalTasksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      workTypeId: workTypeId ?? this.workTypeId,
      plotIds: plotIds ?? this.plotIds,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      assignedUserIds: assignedUserIds ?? this.assignedUserIds,
      notes: notes ?? this.notes,
      sprayPlanId: sprayPlanId ?? this.sprayPlanId,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (workTypeId.present) {
      map['work_type_id'] = Variable<String>(workTypeId.value);
    }
    if (plotIds.present) {
      map['plot_ids'] = Variable<String>(plotIds.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(priority.value);
    }
    if (assignedUserIds.present) {
      map['assigned_user_ids'] = Variable<String>(assignedUserIds.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (sprayPlanId.present) {
      map['spray_plan_id'] = Variable<String>(sprayPlanId.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTasksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('workTypeId: $workTypeId, ')
          ..write('plotIds: $plotIds, ')
          ..write('dueDate: $dueDate, ')
          ..write('priority: $priority, ')
          ..write('assignedUserIds: $assignedUserIds, ')
          ..write('notes: $notes, ')
          ..write('sprayPlanId: $sprayPlanId, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalTaskEventsTable extends LocalTaskEvents
    with TableInfo<$LocalTaskEventsTable, LocalTaskEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTaskEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plotIdMeta = const VerificationMeta('plotId');
  @override
  late final GeneratedColumn<String> plotId = GeneratedColumn<String>(
    'plot_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tsMeta = const VerificationMeta('ts');
  @override
  late final GeneratedColumn<DateTime> ts = GeneratedColumn<DateTime>(
    'ts',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventTextMeta = const VerificationMeta('eventText');
  @override
  late final GeneratedColumn<String> eventText = GeneratedColumn<String>(
    'text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalTaskEventsTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    taskId,
    kind,
    plotId,
    ts,
    eventText,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_task_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTaskEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta, taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('plot_id')) {
      context.handle(_plotIdMeta, plotId.isAcceptableOrUnknown(data['plot_id']!, _plotIdMeta));
    }
    if (data.containsKey('ts')) {
      context.handle(_tsMeta, ts.isAcceptableOrUnknown(data['ts']!, _tsMeta));
    } else if (isInserting) {
      context.missing(_tsMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _eventTextMeta,
        eventText.isAcceptableOrUnknown(data['text']!, _eventTextMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTaskEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTaskEvent(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      plotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_id'],
      ),
      ts: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}ts'])!,
      eventText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalTaskEventsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalTaskEventsTable createAlias(String alias) {
    return $LocalTaskEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalTaskEvent extends DataClass implements Insertable<LocalTaskEvent> {
  final String id;
  final String taskId;
  final String kind;
  final String? plotId;
  final DateTime ts;
  final String? eventText;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalTaskEvent({
    required this.id,
    required this.taskId,
    required this.kind,
    this.plotId,
    required this.ts,
    this.eventText,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || plotId != null) {
      map['plot_id'] = Variable<String>(plotId);
    }
    map['ts'] = Variable<DateTime>(ts);
    if (!nullToAbsent || eventText != null) {
      map['text'] = Variable<String>(eventText);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalTaskEventsTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalTaskEventsCompanion toCompanion(bool nullToAbsent) {
    return LocalTaskEventsCompanion(
      id: Value(id),
      taskId: Value(taskId),
      kind: Value(kind),
      plotId: plotId == null && nullToAbsent ? const Value.absent() : Value(plotId),
      ts: Value(ts),
      eventText: eventText == null && nullToAbsent ? const Value.absent() : Value(eventText),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalTaskEvent.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTaskEvent(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['taskId']),
      kind: serializer.fromJson<String>(json['kind']),
      plotId: serializer.fromJson<String?>(json['plotId']),
      ts: serializer.fromJson<DateTime>(json['ts']),
      eventText: serializer.fromJson<String?>(json['eventText']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalTaskEventsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taskId': serializer.toJson<String>(taskId),
      'kind': serializer.toJson<String>(kind),
      'plotId': serializer.toJson<String?>(plotId),
      'ts': serializer.toJson<DateTime>(ts),
      'eventText': serializer.toJson<String?>(eventText),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalTaskEventsTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalTaskEvent copyWith({
    String? id,
    String? taskId,
    String? kind,
    Value<String?> plotId = const Value.absent(),
    DateTime? ts,
    Value<String?> eventText = const Value.absent(),
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalTaskEvent(
    id: id ?? this.id,
    taskId: taskId ?? this.taskId,
    kind: kind ?? this.kind,
    plotId: plotId.present ? plotId.value : this.plotId,
    ts: ts ?? this.ts,
    eventText: eventText.present ? eventText.value : this.eventText,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalTaskEvent copyWithCompanion(LocalTaskEventsCompanion data) {
    return LocalTaskEvent(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      kind: data.kind.present ? data.kind.value : this.kind,
      plotId: data.plotId.present ? data.plotId.value : this.plotId,
      ts: data.ts.present ? data.ts.value : this.ts,
      eventText: data.eventText.present ? data.eventText.value : this.eventText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTaskEvent(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('kind: $kind, ')
          ..write('plotId: $plotId, ')
          ..write('ts: $ts, ')
          ..write('eventText: $eventText, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    taskId,
    kind,
    plotId,
    ts,
    eventText,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTaskEvent &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.kind == this.kind &&
          other.plotId == this.plotId &&
          other.ts == this.ts &&
          other.eventText == this.eventText &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalTaskEventsCompanion extends UpdateCompanion<LocalTaskEvent> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<String> kind;
  final Value<String?> plotId;
  final Value<DateTime> ts;
  final Value<String?> eventText;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalTaskEventsCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.kind = const Value.absent(),
    this.plotId = const Value.absent(),
    this.ts = const Value.absent(),
    this.eventText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTaskEventsCompanion.insert({
    required String id,
    required String taskId,
    required String kind,
    this.plotId = const Value.absent(),
    required DateTime ts,
    this.eventText = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       kind = Value(kind),
       ts = Value(ts),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalTaskEvent> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<String>? kind,
    Expression<String>? plotId,
    Expression<DateTime>? ts,
    Expression<String>? eventText,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (kind != null) 'kind': kind,
      if (plotId != null) 'plot_id': plotId,
      if (ts != null) 'ts': ts,
      if (eventText != null) 'text': eventText,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTaskEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? taskId,
    Value<String>? kind,
    Value<String?>? plotId,
    Value<DateTime>? ts,
    Value<String?>? eventText,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalTaskEventsCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      kind: kind ?? this.kind,
      plotId: plotId ?? this.plotId,
      ts: ts ?? this.ts,
      eventText: eventText ?? this.eventText,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (plotId.present) {
      map['plot_id'] = Variable<String>(plotId.value);
    }
    if (ts.present) {
      map['ts'] = Variable<DateTime>(ts.value);
    }
    if (eventText.present) {
      map['text'] = Variable<String>(eventText.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalTaskEventsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTaskEventsCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('kind: $kind, ')
          ..write('plotId: $plotId, ')
          ..write('ts: $ts, ')
          ..write('eventText: $eventText, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalTrackPointsTable extends LocalTrackPoints
    with TableInfo<$LocalTrackPointsTable, LocalTrackPoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTrackPointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tsMeta = const VerificationMeta('ts');
  @override
  late final GeneratedColumn<DateTime> ts = GeneratedColumn<DateTime>(
    'ts',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accuracyMMeta = const VerificationMeta('accuracyM');
  @override
  late final GeneratedColumn<double> accuracyM = GeneratedColumn<double>(
    'accuracy_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedMpsMeta = const VerificationMeta('speedMps');
  @override
  late final GeneratedColumn<double> speedMps = GeneratedColumn<double>(
    'speed_mps',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, sessionId, ts, lat, lon, accuracyM, speedMps];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_track_points';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTrackPoint> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('ts')) {
      context.handle(_tsMeta, ts.isAcceptableOrUnknown(data['ts']!, _tsMeta));
    } else if (isInserting) {
      context.missing(_tsMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(_latMeta, lat.isAcceptableOrUnknown(data['lat']!, _latMeta));
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(_lonMeta, lon.isAcceptableOrUnknown(data['lon']!, _lonMeta));
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('accuracy_m')) {
      context.handle(
        _accuracyMMeta,
        accuracyM.isAcceptableOrUnknown(data['accuracy_m']!, _accuracyMMeta),
      );
    } else if (isInserting) {
      context.missing(_accuracyMMeta);
    }
    if (data.containsKey('speed_mps')) {
      context.handle(
        _speedMpsMeta,
        speedMps.isAcceptableOrUnknown(data['speed_mps']!, _speedMpsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTrackPoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTrackPoint(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      ts: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}ts'])!,
      lat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lat'])!,
      lon: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lon'])!,
      accuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accuracy_m'],
      )!,
      speedMps: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed_mps'],
      ),
    );
  }

  @override
  $LocalTrackPointsTable createAlias(String alias) {
    return $LocalTrackPointsTable(attachedDatabase, alias);
  }
}

class LocalTrackPoint extends DataClass implements Insertable<LocalTrackPoint> {
  final int id;
  final String sessionId;
  final DateTime ts;
  final double lat;
  final double lon;
  final double accuracyM;
  final double? speedMps;
  const LocalTrackPoint({
    required this.id,
    required this.sessionId,
    required this.ts,
    required this.lat,
    required this.lon,
    required this.accuracyM,
    this.speedMps,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['ts'] = Variable<DateTime>(ts);
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['accuracy_m'] = Variable<double>(accuracyM);
    if (!nullToAbsent || speedMps != null) {
      map['speed_mps'] = Variable<double>(speedMps);
    }
    return map;
  }

  LocalTrackPointsCompanion toCompanion(bool nullToAbsent) {
    return LocalTrackPointsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      ts: Value(ts),
      lat: Value(lat),
      lon: Value(lon),
      accuracyM: Value(accuracyM),
      speedMps: speedMps == null && nullToAbsent ? const Value.absent() : Value(speedMps),
    );
  }

  factory LocalTrackPoint.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTrackPoint(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      ts: serializer.fromJson<DateTime>(json['ts']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      accuracyM: serializer.fromJson<double>(json['accuracyM']),
      speedMps: serializer.fromJson<double?>(json['speedMps']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'ts': serializer.toJson<DateTime>(ts),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'accuracyM': serializer.toJson<double>(accuracyM),
      'speedMps': serializer.toJson<double?>(speedMps),
    };
  }

  LocalTrackPoint copyWith({
    int? id,
    String? sessionId,
    DateTime? ts,
    double? lat,
    double? lon,
    double? accuracyM,
    Value<double?> speedMps = const Value.absent(),
  }) => LocalTrackPoint(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    ts: ts ?? this.ts,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    accuracyM: accuracyM ?? this.accuracyM,
    speedMps: speedMps.present ? speedMps.value : this.speedMps,
  );
  LocalTrackPoint copyWithCompanion(LocalTrackPointsCompanion data) {
    return LocalTrackPoint(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      ts: data.ts.present ? data.ts.value : this.ts,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      accuracyM: data.accuracyM.present ? data.accuracyM.value : this.accuracyM,
      speedMps: data.speedMps.present ? data.speedMps.value : this.speedMps,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrackPoint(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('ts: $ts, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('accuracyM: $accuracyM, ')
          ..write('speedMps: $speedMps')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sessionId, ts, lat, lon, accuracyM, speedMps);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTrackPoint &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.ts == this.ts &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.accuracyM == this.accuracyM &&
          other.speedMps == this.speedMps);
}

class LocalTrackPointsCompanion extends UpdateCompanion<LocalTrackPoint> {
  final Value<int> id;
  final Value<String> sessionId;
  final Value<DateTime> ts;
  final Value<double> lat;
  final Value<double> lon;
  final Value<double> accuracyM;
  final Value<double?> speedMps;
  const LocalTrackPointsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.ts = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.accuracyM = const Value.absent(),
    this.speedMps = const Value.absent(),
  });
  LocalTrackPointsCompanion.insert({
    this.id = const Value.absent(),
    required String sessionId,
    required DateTime ts,
    required double lat,
    required double lon,
    required double accuracyM,
    this.speedMps = const Value.absent(),
  }) : sessionId = Value(sessionId),
       ts = Value(ts),
       lat = Value(lat),
       lon = Value(lon),
       accuracyM = Value(accuracyM);
  static Insertable<LocalTrackPoint> custom({
    Expression<int>? id,
    Expression<String>? sessionId,
    Expression<DateTime>? ts,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<double>? accuracyM,
    Expression<double>? speedMps,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (ts != null) 'ts': ts,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (accuracyM != null) 'accuracy_m': accuracyM,
      if (speedMps != null) 'speed_mps': speedMps,
    });
  }

  LocalTrackPointsCompanion copyWith({
    Value<int>? id,
    Value<String>? sessionId,
    Value<DateTime>? ts,
    Value<double>? lat,
    Value<double>? lon,
    Value<double>? accuracyM,
    Value<double?>? speedMps,
  }) {
    return LocalTrackPointsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      ts: ts ?? this.ts,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      accuracyM: accuracyM ?? this.accuracyM,
      speedMps: speedMps ?? this.speedMps,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (ts.present) {
      map['ts'] = Variable<DateTime>(ts.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (accuracyM.present) {
      map['accuracy_m'] = Variable<double>(accuracyM.value);
    }
    if (speedMps.present) {
      map['speed_mps'] = Variable<double>(speedMps.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrackPointsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('ts: $ts, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('accuracyM: $accuracyM, ')
          ..write('speedMps: $speedMps')
          ..write(')'))
        .toString();
  }
}

class $LocalAlertSubtypesTable extends LocalAlertSubtypes
    with TableInfo<$LocalAlertSubtypesTable, LocalAlertSubtype> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAlertSubtypesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameL10nMeta = const VerificationMeta('nameL10n');
  @override
  late final GeneratedColumn<String> nameL10n = GeneratedColumn<String>(
    'name_l10n',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    category,
    nameL10n,
    sortOrder,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_alert_subtypes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAlertSubtype> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('name_l10n')) {
      context.handle(
        _nameL10nMeta,
        nameL10n.isAcceptableOrUnknown(data['name_l10n']!, _nameL10nMeta),
      );
    } else if (isInserting) {
      context.missing(_nameL10nMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAlertSubtype map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAlertSubtype(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      nameL10n: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_l10n'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalAlertSubtypesTable createAlias(String alias) {
    return $LocalAlertSubtypesTable(attachedDatabase, alias);
  }
}

class LocalAlertSubtype extends DataClass implements Insertable<LocalAlertSubtype> {
  final String id;
  final String category;
  final String nameL10n;
  final int sortOrder;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalAlertSubtype({
    required this.id,
    required this.category,
    required this.nameL10n,
    required this.sortOrder,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['category'] = Variable<String>(category);
    map['name_l10n'] = Variable<String>(nameL10n);
    map['sort_order'] = Variable<int>(sortOrder);
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalAlertSubtypesCompanion toCompanion(bool nullToAbsent) {
    return LocalAlertSubtypesCompanion(
      id: Value(id),
      category: Value(category),
      nameL10n: Value(nameL10n),
      sortOrder: Value(sortOrder),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalAlertSubtype.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAlertSubtype(
      id: serializer.fromJson<String>(json['id']),
      category: serializer.fromJson<String>(json['category']),
      nameL10n: serializer.fromJson<String>(json['nameL10n']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'category': serializer.toJson<String>(category),
      'nameL10n': serializer.toJson<String>(nameL10n),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalAlertSubtype copyWith({
    String? id,
    String? category,
    String? nameL10n,
    int? sortOrder,
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalAlertSubtype(
    id: id ?? this.id,
    category: category ?? this.category,
    nameL10n: nameL10n ?? this.nameL10n,
    sortOrder: sortOrder ?? this.sortOrder,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalAlertSubtype copyWithCompanion(LocalAlertSubtypesCompanion data) {
    return LocalAlertSubtype(
      id: data.id.present ? data.id.value : this.id,
      category: data.category.present ? data.category.value : this.category,
      nameL10n: data.nameL10n.present ? data.nameL10n.value : this.nameL10n,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlertSubtype(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('nameL10n: $nameL10n, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, category, nameL10n, sortOrder, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAlertSubtype &&
          other.id == this.id &&
          other.category == this.category &&
          other.nameL10n == this.nameL10n &&
          other.sortOrder == this.sortOrder &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalAlertSubtypesCompanion extends UpdateCompanion<LocalAlertSubtype> {
  final Value<String> id;
  final Value<String> category;
  final Value<String> nameL10n;
  final Value<int> sortOrder;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalAlertSubtypesCompanion({
    this.id = const Value.absent(),
    this.category = const Value.absent(),
    this.nameL10n = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAlertSubtypesCompanion.insert({
    required String id,
    required String category,
    required String nameL10n,
    required int sortOrder,
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       category = Value(category),
       nameL10n = Value(nameL10n),
       sortOrder = Value(sortOrder),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalAlertSubtype> custom({
    Expression<String>? id,
    Expression<String>? category,
    Expression<String>? nameL10n,
    Expression<int>? sortOrder,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (category != null) 'category': category,
      if (nameL10n != null) 'name_l10n': nameL10n,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAlertSubtypesCompanion copyWith({
    Value<String>? id,
    Value<String>? category,
    Value<String>? nameL10n,
    Value<int>? sortOrder,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalAlertSubtypesCompanion(
      id: id ?? this.id,
      category: category ?? this.category,
      nameL10n: nameL10n ?? this.nameL10n,
      sortOrder: sortOrder ?? this.sortOrder,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (nameL10n.present) {
      map['name_l10n'] = Variable<String>(nameL10n.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlertSubtypesCompanion(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('nameL10n: $nameL10n, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAlertsTable extends LocalAlerts with TableInfo<$LocalAlertsTable, LocalAlert> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAlertsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tsMeta = const VerificationMeta('ts');
  @override
  late final GeneratedColumn<DateTime> ts = GeneratedColumn<DateTime>(
    'ts',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plotIdMeta = const VerificationMeta('plotId');
  @override
  late final GeneratedColumn<String> plotId = GeneratedColumn<String>(
    'plot_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtypeIdMeta = const VerificationMeta('subtypeId');
  @override
  late final GeneratedColumn<String> subtypeId = GeneratedColumn<String>(
    'subtype_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subtypeTextMeta = const VerificationMeta('subtypeText');
  @override
  late final GeneratedColumn<String> subtypeText = GeneratedColumn<String>(
    'subtype_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta('severity');
  @override
  late final GeneratedColumn<int> severity = GeneratedColumn<int>(
    'severity',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _incidencePctMeta = const VerificationMeta('incidencePct');
  @override
  late final GeneratedColumn<double> incidencePct = GeneratedColumn<double>(
    'incidence_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalAlertsTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ts,
    lat,
    lon,
    plotId,
    category,
    subtypeId,
    subtypeText,
    severity,
    incidencePct,
    description,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_alerts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAlert> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ts')) {
      context.handle(_tsMeta, ts.isAcceptableOrUnknown(data['ts']!, _tsMeta));
    } else if (isInserting) {
      context.missing(_tsMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(_latMeta, lat.isAcceptableOrUnknown(data['lat']!, _latMeta));
    }
    if (data.containsKey('lon')) {
      context.handle(_lonMeta, lon.isAcceptableOrUnknown(data['lon']!, _lonMeta));
    }
    if (data.containsKey('plot_id')) {
      context.handle(_plotIdMeta, plotId.isAcceptableOrUnknown(data['plot_id']!, _plotIdMeta));
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('subtype_id')) {
      context.handle(
        _subtypeIdMeta,
        subtypeId.isAcceptableOrUnknown(data['subtype_id']!, _subtypeIdMeta),
      );
    }
    if (data.containsKey('subtype_text')) {
      context.handle(
        _subtypeTextMeta,
        subtypeText.isAcceptableOrUnknown(data['subtype_text']!, _subtypeTextMeta),
      );
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    }
    if (data.containsKey('incidence_pct')) {
      context.handle(
        _incidencePctMeta,
        incidencePct.isAcceptableOrUnknown(data['incidence_pct']!, _incidencePctMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(data['description']!, _descriptionMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAlert map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAlert(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      ts: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}ts'])!,
      lat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lat']),
      lon: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lon']),
      plotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plot_id'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      subtypeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtype_id'],
      ),
      subtypeText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtype_text'],
      ),
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}severity'],
      ),
      incidencePct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}incidence_pct'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalAlertsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalAlertsTable createAlias(String alias) {
    return $LocalAlertsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalAlert extends DataClass implements Insertable<LocalAlert> {
  final String id;
  final DateTime ts;
  final double? lat;
  final double? lon;
  final String? plotId;
  final String category;
  final String? subtypeId;
  final String? subtypeText;
  final int? severity;
  final double? incidencePct;
  final String? description;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalAlert({
    required this.id,
    required this.ts,
    this.lat,
    this.lon,
    this.plotId,
    required this.category,
    this.subtypeId,
    this.subtypeText,
    this.severity,
    this.incidencePct,
    this.description,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['ts'] = Variable<DateTime>(ts);
    if (!nullToAbsent || lat != null) {
      map['lat'] = Variable<double>(lat);
    }
    if (!nullToAbsent || lon != null) {
      map['lon'] = Variable<double>(lon);
    }
    if (!nullToAbsent || plotId != null) {
      map['plot_id'] = Variable<String>(plotId);
    }
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || subtypeId != null) {
      map['subtype_id'] = Variable<String>(subtypeId);
    }
    if (!nullToAbsent || subtypeText != null) {
      map['subtype_text'] = Variable<String>(subtypeText);
    }
    if (!nullToAbsent || severity != null) {
      map['severity'] = Variable<int>(severity);
    }
    if (!nullToAbsent || incidencePct != null) {
      map['incidence_pct'] = Variable<double>(incidencePct);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>($LocalAlertsTable.$convertersyncState.toSql(syncState));
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalAlertsCompanion toCompanion(bool nullToAbsent) {
    return LocalAlertsCompanion(
      id: Value(id),
      ts: Value(ts),
      lat: lat == null && nullToAbsent ? const Value.absent() : Value(lat),
      lon: lon == null && nullToAbsent ? const Value.absent() : Value(lon),
      plotId: plotId == null && nullToAbsent ? const Value.absent() : Value(plotId),
      category: Value(category),
      subtypeId: subtypeId == null && nullToAbsent ? const Value.absent() : Value(subtypeId),
      subtypeText: subtypeText == null && nullToAbsent ? const Value.absent() : Value(subtypeText),
      severity: severity == null && nullToAbsent ? const Value.absent() : Value(severity),
      incidencePct: incidencePct == null && nullToAbsent
          ? const Value.absent()
          : Value(incidencePct),
      description: description == null && nullToAbsent ? const Value.absent() : Value(description),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalAlert.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAlert(
      id: serializer.fromJson<String>(json['id']),
      ts: serializer.fromJson<DateTime>(json['ts']),
      lat: serializer.fromJson<double?>(json['lat']),
      lon: serializer.fromJson<double?>(json['lon']),
      plotId: serializer.fromJson<String?>(json['plotId']),
      category: serializer.fromJson<String>(json['category']),
      subtypeId: serializer.fromJson<String?>(json['subtypeId']),
      subtypeText: serializer.fromJson<String?>(json['subtypeText']),
      severity: serializer.fromJson<int?>(json['severity']),
      incidencePct: serializer.fromJson<double?>(json['incidencePct']),
      description: serializer.fromJson<String?>(json['description']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalAlertsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ts': serializer.toJson<DateTime>(ts),
      'lat': serializer.toJson<double?>(lat),
      'lon': serializer.toJson<double?>(lon),
      'plotId': serializer.toJson<String?>(plotId),
      'category': serializer.toJson<String>(category),
      'subtypeId': serializer.toJson<String?>(subtypeId),
      'subtypeText': serializer.toJson<String?>(subtypeText),
      'severity': serializer.toJson<int?>(severity),
      'incidencePct': serializer.toJson<double?>(incidencePct),
      'description': serializer.toJson<String?>(description),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalAlertsTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalAlert copyWith({
    String? id,
    DateTime? ts,
    Value<double?> lat = const Value.absent(),
    Value<double?> lon = const Value.absent(),
    Value<String?> plotId = const Value.absent(),
    String? category,
    Value<String?> subtypeId = const Value.absent(),
    Value<String?> subtypeText = const Value.absent(),
    Value<int?> severity = const Value.absent(),
    Value<double?> incidencePct = const Value.absent(),
    Value<String?> description = const Value.absent(),
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalAlert(
    id: id ?? this.id,
    ts: ts ?? this.ts,
    lat: lat.present ? lat.value : this.lat,
    lon: lon.present ? lon.value : this.lon,
    plotId: plotId.present ? plotId.value : this.plotId,
    category: category ?? this.category,
    subtypeId: subtypeId.present ? subtypeId.value : this.subtypeId,
    subtypeText: subtypeText.present ? subtypeText.value : this.subtypeText,
    severity: severity.present ? severity.value : this.severity,
    incidencePct: incidencePct.present ? incidencePct.value : this.incidencePct,
    description: description.present ? description.value : this.description,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalAlert copyWithCompanion(LocalAlertsCompanion data) {
    return LocalAlert(
      id: data.id.present ? data.id.value : this.id,
      ts: data.ts.present ? data.ts.value : this.ts,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      plotId: data.plotId.present ? data.plotId.value : this.plotId,
      category: data.category.present ? data.category.value : this.category,
      subtypeId: data.subtypeId.present ? data.subtypeId.value : this.subtypeId,
      subtypeText: data.subtypeText.present ? data.subtypeText.value : this.subtypeText,
      severity: data.severity.present ? data.severity.value : this.severity,
      incidencePct: data.incidencePct.present ? data.incidencePct.value : this.incidencePct,
      description: data.description.present ? data.description.value : this.description,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlert(')
          ..write('id: $id, ')
          ..write('ts: $ts, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('plotId: $plotId, ')
          ..write('category: $category, ')
          ..write('subtypeId: $subtypeId, ')
          ..write('subtypeText: $subtypeText, ')
          ..write('severity: $severity, ')
          ..write('incidencePct: $incidencePct, ')
          ..write('description: $description, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ts,
    lat,
    lon,
    plotId,
    category,
    subtypeId,
    subtypeText,
    severity,
    incidencePct,
    description,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAlert &&
          other.id == this.id &&
          other.ts == this.ts &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.plotId == this.plotId &&
          other.category == this.category &&
          other.subtypeId == this.subtypeId &&
          other.subtypeText == this.subtypeText &&
          other.severity == this.severity &&
          other.incidencePct == this.incidencePct &&
          other.description == this.description &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalAlertsCompanion extends UpdateCompanion<LocalAlert> {
  final Value<String> id;
  final Value<DateTime> ts;
  final Value<double?> lat;
  final Value<double?> lon;
  final Value<String?> plotId;
  final Value<String> category;
  final Value<String?> subtypeId;
  final Value<String?> subtypeText;
  final Value<int?> severity;
  final Value<double?> incidencePct;
  final Value<String?> description;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalAlertsCompanion({
    this.id = const Value.absent(),
    this.ts = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.plotId = const Value.absent(),
    this.category = const Value.absent(),
    this.subtypeId = const Value.absent(),
    this.subtypeText = const Value.absent(),
    this.severity = const Value.absent(),
    this.incidencePct = const Value.absent(),
    this.description = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAlertsCompanion.insert({
    required String id,
    required DateTime ts,
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.plotId = const Value.absent(),
    required String category,
    this.subtypeId = const Value.absent(),
    this.subtypeText = const Value.absent(),
    this.severity = const Value.absent(),
    this.incidencePct = const Value.absent(),
    this.description = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ts = Value(ts),
       category = Value(category),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalAlert> custom({
    Expression<String>? id,
    Expression<DateTime>? ts,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? plotId,
    Expression<String>? category,
    Expression<String>? subtypeId,
    Expression<String>? subtypeText,
    Expression<int>? severity,
    Expression<double>? incidencePct,
    Expression<String>? description,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ts != null) 'ts': ts,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (plotId != null) 'plot_id': plotId,
      if (category != null) 'category': category,
      if (subtypeId != null) 'subtype_id': subtypeId,
      if (subtypeText != null) 'subtype_text': subtypeText,
      if (severity != null) 'severity': severity,
      if (incidencePct != null) 'incidence_pct': incidencePct,
      if (description != null) 'description': description,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAlertsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? ts,
    Value<double?>? lat,
    Value<double?>? lon,
    Value<String?>? plotId,
    Value<String>? category,
    Value<String?>? subtypeId,
    Value<String?>? subtypeText,
    Value<int?>? severity,
    Value<double?>? incidencePct,
    Value<String?>? description,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalAlertsCompanion(
      id: id ?? this.id,
      ts: ts ?? this.ts,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      plotId: plotId ?? this.plotId,
      category: category ?? this.category,
      subtypeId: subtypeId ?? this.subtypeId,
      subtypeText: subtypeText ?? this.subtypeText,
      severity: severity ?? this.severity,
      incidencePct: incidencePct ?? this.incidencePct,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ts.present) {
      map['ts'] = Variable<DateTime>(ts.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (plotId.present) {
      map['plot_id'] = Variable<String>(plotId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (subtypeId.present) {
      map['subtype_id'] = Variable<String>(subtypeId.value);
    }
    if (subtypeText.present) {
      map['subtype_text'] = Variable<String>(subtypeText.value);
    }
    if (severity.present) {
      map['severity'] = Variable<int>(severity.value);
    }
    if (incidencePct.present) {
      map['incidence_pct'] = Variable<double>(incidencePct.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalAlertsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlertsCompanion(')
          ..write('id: $id, ')
          ..write('ts: $ts, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('plotId: $plotId, ')
          ..write('category: $category, ')
          ..write('subtypeId: $subtypeId, ')
          ..write('subtypeText: $subtypeText, ')
          ..write('severity: $severity, ')
          ..write('incidencePct: $incidencePct, ')
          ..write('description: $description, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAlertEventsTable extends LocalAlertEvents
    with TableInfo<$LocalAlertEventsTable, LocalAlertEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAlertEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alertIdMeta = const VerificationMeta('alertId');
  @override
  late final GeneratedColumn<String> alertId = GeneratedColumn<String>(
    'alert_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tsMeta = const VerificationMeta('ts');
  @override
  late final GeneratedColumn<DateTime> ts = GeneratedColumn<DateTime>(
    'ts',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventTextMeta = const VerificationMeta('eventText');
  @override
  late final GeneratedColumn<String> eventText = GeneratedColumn<String>(
    'text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalAlertEventsTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    alertId,
    kind,
    ts,
    eventText,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_alert_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAlertEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('alert_id')) {
      context.handle(_alertIdMeta, alertId.isAcceptableOrUnknown(data['alert_id']!, _alertIdMeta));
    } else if (isInserting) {
      context.missing(_alertIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('ts')) {
      context.handle(_tsMeta, ts.isAcceptableOrUnknown(data['ts']!, _tsMeta));
    } else if (isInserting) {
      context.missing(_tsMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _eventTextMeta,
        eventText.isAcceptableOrUnknown(data['text']!, _eventTextMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAlertEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAlertEvent(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      alertId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alert_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ts: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}ts'])!,
      eventText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalAlertEventsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalAlertEventsTable createAlias(String alias) {
    return $LocalAlertEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalAlertEvent extends DataClass implements Insertable<LocalAlertEvent> {
  final String id;
  final String alertId;
  final String kind;
  final DateTime ts;
  final String? eventText;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalAlertEvent({
    required this.id,
    required this.alertId,
    required this.kind,
    required this.ts,
    this.eventText,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['alert_id'] = Variable<String>(alertId);
    map['kind'] = Variable<String>(kind);
    map['ts'] = Variable<DateTime>(ts);
    if (!nullToAbsent || eventText != null) {
      map['text'] = Variable<String>(eventText);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalAlertEventsTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalAlertEventsCompanion toCompanion(bool nullToAbsent) {
    return LocalAlertEventsCompanion(
      id: Value(id),
      alertId: Value(alertId),
      kind: Value(kind),
      ts: Value(ts),
      eventText: eventText == null && nullToAbsent ? const Value.absent() : Value(eventText),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalAlertEvent.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAlertEvent(
      id: serializer.fromJson<String>(json['id']),
      alertId: serializer.fromJson<String>(json['alertId']),
      kind: serializer.fromJson<String>(json['kind']),
      ts: serializer.fromJson<DateTime>(json['ts']),
      eventText: serializer.fromJson<String?>(json['eventText']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalAlertEventsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'alertId': serializer.toJson<String>(alertId),
      'kind': serializer.toJson<String>(kind),
      'ts': serializer.toJson<DateTime>(ts),
      'eventText': serializer.toJson<String?>(eventText),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalAlertEventsTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalAlertEvent copyWith({
    String? id,
    String? alertId,
    String? kind,
    DateTime? ts,
    Value<String?> eventText = const Value.absent(),
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalAlertEvent(
    id: id ?? this.id,
    alertId: alertId ?? this.alertId,
    kind: kind ?? this.kind,
    ts: ts ?? this.ts,
    eventText: eventText.present ? eventText.value : this.eventText,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalAlertEvent copyWithCompanion(LocalAlertEventsCompanion data) {
    return LocalAlertEvent(
      id: data.id.present ? data.id.value : this.id,
      alertId: data.alertId.present ? data.alertId.value : this.alertId,
      kind: data.kind.present ? data.kind.value : this.kind,
      ts: data.ts.present ? data.ts.value : this.ts,
      eventText: data.eventText.present ? data.eventText.value : this.eventText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlertEvent(')
          ..write('id: $id, ')
          ..write('alertId: $alertId, ')
          ..write('kind: $kind, ')
          ..write('ts: $ts, ')
          ..write('eventText: $eventText, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    alertId,
    kind,
    ts,
    eventText,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAlertEvent &&
          other.id == this.id &&
          other.alertId == this.alertId &&
          other.kind == this.kind &&
          other.ts == this.ts &&
          other.eventText == this.eventText &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalAlertEventsCompanion extends UpdateCompanion<LocalAlertEvent> {
  final Value<String> id;
  final Value<String> alertId;
  final Value<String> kind;
  final Value<DateTime> ts;
  final Value<String?> eventText;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalAlertEventsCompanion({
    this.id = const Value.absent(),
    this.alertId = const Value.absent(),
    this.kind = const Value.absent(),
    this.ts = const Value.absent(),
    this.eventText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAlertEventsCompanion.insert({
    required String id,
    required String alertId,
    required String kind,
    required DateTime ts,
    this.eventText = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       alertId = Value(alertId),
       kind = Value(kind),
       ts = Value(ts),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalAlertEvent> custom({
    Expression<String>? id,
    Expression<String>? alertId,
    Expression<String>? kind,
    Expression<DateTime>? ts,
    Expression<String>? eventText,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (alertId != null) 'alert_id': alertId,
      if (kind != null) 'kind': kind,
      if (ts != null) 'ts': ts,
      if (eventText != null) 'text': eventText,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAlertEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? alertId,
    Value<String>? kind,
    Value<DateTime>? ts,
    Value<String?>? eventText,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalAlertEventsCompanion(
      id: id ?? this.id,
      alertId: alertId ?? this.alertId,
      kind: kind ?? this.kind,
      ts: ts ?? this.ts,
      eventText: eventText ?? this.eventText,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (alertId.present) {
      map['alert_id'] = Variable<String>(alertId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (ts.present) {
      map['ts'] = Variable<DateTime>(ts.value);
    }
    if (eventText.present) {
      map['text'] = Variable<String>(eventText.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalAlertEventsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlertEventsCompanion(')
          ..write('id: $id, ')
          ..write('alertId: $alertId, ')
          ..write('kind: $kind, ')
          ..write('ts: $ts, ')
          ..write('eventText: $eventText, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAlertPhotosTable extends LocalAlertPhotos
    with TableInfo<$LocalAlertPhotosTable, LocalAlertPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAlertPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alertIdMeta = const VerificationMeta('alertId');
  @override
  late final GeneratedColumn<String> alertId = GeneratedColumn<String>(
    'alert_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentTypeMeta = const VerificationMeta('contentType');
  @override
  late final GeneratedColumn<String> contentType = GeneratedColumn<String>(
    'content_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta('sizeBytes');
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta('uploaded');
  @override
  late final GeneratedColumn<bool> uploaded = GeneratedColumn<bool>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("uploaded" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalAlertPhotosTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    alertId,
    sha256,
    contentType,
    sizeBytes,
    width,
    height,
    uploaded,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_alert_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAlertPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('alert_id')) {
      context.handle(_alertIdMeta, alertId.isAcceptableOrUnknown(data['alert_id']!, _alertIdMeta));
    } else if (isInserting) {
      context.missing(_alertIdMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(_sha256Meta, sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta));
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('content_type')) {
      context.handle(
        _contentTypeMeta,
        contentType.isAcceptableOrUnknown(data['content_type']!, _contentTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_contentTypeMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('width')) {
      context.handle(_widthMeta, width.isAcceptableOrUnknown(data['width']!, _widthMeta));
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(_heightMeta, height.isAcceptableOrUnknown(data['height']!, _heightMeta));
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAlertPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAlertPhoto(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      alertId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alert_id'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      contentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_type'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      width: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}width'])!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uploaded'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalAlertPhotosTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalAlertPhotosTable createAlias(String alias) {
    return $LocalAlertPhotosTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalAlertPhoto extends DataClass implements Insertable<LocalAlertPhoto> {
  final String id;
  final String alertId;
  final String sha256;
  final String contentType;
  final int sizeBytes;
  final int width;
  final int height;
  final bool uploaded;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalAlertPhoto({
    required this.id,
    required this.alertId,
    required this.sha256,
    required this.contentType,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.uploaded,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['alert_id'] = Variable<String>(alertId);
    map['sha256'] = Variable<String>(sha256);
    map['content_type'] = Variable<String>(contentType);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    map['uploaded'] = Variable<bool>(uploaded);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalAlertPhotosTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalAlertPhotosCompanion toCompanion(bool nullToAbsent) {
    return LocalAlertPhotosCompanion(
      id: Value(id),
      alertId: Value(alertId),
      sha256: Value(sha256),
      contentType: Value(contentType),
      sizeBytes: Value(sizeBytes),
      width: Value(width),
      height: Value(height),
      uploaded: Value(uploaded),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalAlertPhoto.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAlertPhoto(
      id: serializer.fromJson<String>(json['id']),
      alertId: serializer.fromJson<String>(json['alertId']),
      sha256: serializer.fromJson<String>(json['sha256']),
      contentType: serializer.fromJson<String>(json['contentType']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      uploaded: serializer.fromJson<bool>(json['uploaded']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalAlertPhotosTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'alertId': serializer.toJson<String>(alertId),
      'sha256': serializer.toJson<String>(sha256),
      'contentType': serializer.toJson<String>(contentType),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'uploaded': serializer.toJson<bool>(uploaded),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalAlertPhotosTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalAlertPhoto copyWith({
    String? id,
    String? alertId,
    String? sha256,
    String? contentType,
    int? sizeBytes,
    int? width,
    int? height,
    bool? uploaded,
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalAlertPhoto(
    id: id ?? this.id,
    alertId: alertId ?? this.alertId,
    sha256: sha256 ?? this.sha256,
    contentType: contentType ?? this.contentType,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    width: width ?? this.width,
    height: height ?? this.height,
    uploaded: uploaded ?? this.uploaded,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalAlertPhoto copyWithCompanion(LocalAlertPhotosCompanion data) {
    return LocalAlertPhoto(
      id: data.id.present ? data.id.value : this.id,
      alertId: data.alertId.present ? data.alertId.value : this.alertId,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      contentType: data.contentType.present ? data.contentType.value : this.contentType,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlertPhoto(')
          ..write('id: $id, ')
          ..write('alertId: $alertId, ')
          ..write('sha256: $sha256, ')
          ..write('contentType: $contentType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('uploaded: $uploaded, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    alertId,
    sha256,
    contentType,
    sizeBytes,
    width,
    height,
    uploaded,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAlertPhoto &&
          other.id == this.id &&
          other.alertId == this.alertId &&
          other.sha256 == this.sha256 &&
          other.contentType == this.contentType &&
          other.sizeBytes == this.sizeBytes &&
          other.width == this.width &&
          other.height == this.height &&
          other.uploaded == this.uploaded &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalAlertPhotosCompanion extends UpdateCompanion<LocalAlertPhoto> {
  final Value<String> id;
  final Value<String> alertId;
  final Value<String> sha256;
  final Value<String> contentType;
  final Value<int> sizeBytes;
  final Value<int> width;
  final Value<int> height;
  final Value<bool> uploaded;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalAlertPhotosCompanion({
    this.id = const Value.absent(),
    this.alertId = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.contentType = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAlertPhotosCompanion.insert({
    required String id,
    required String alertId,
    required String sha256,
    required String contentType,
    required int sizeBytes,
    required int width,
    required int height,
    this.uploaded = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       alertId = Value(alertId),
       sha256 = Value(sha256),
       contentType = Value(contentType),
       sizeBytes = Value(sizeBytes),
       width = Value(width),
       height = Value(height),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalAlertPhoto> custom({
    Expression<String>? id,
    Expression<String>? alertId,
    Expression<String>? sha256,
    Expression<String>? contentType,
    Expression<int>? sizeBytes,
    Expression<int>? width,
    Expression<int>? height,
    Expression<bool>? uploaded,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (alertId != null) 'alert_id': alertId,
      if (sha256 != null) 'sha256': sha256,
      if (contentType != null) 'content_type': contentType,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (uploaded != null) 'uploaded': uploaded,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAlertPhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? alertId,
    Value<String>? sha256,
    Value<String>? contentType,
    Value<int>? sizeBytes,
    Value<int>? width,
    Value<int>? height,
    Value<bool>? uploaded,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalAlertPhotosCompanion(
      id: id ?? this.id,
      alertId: alertId ?? this.alertId,
      sha256: sha256 ?? this.sha256,
      contentType: contentType ?? this.contentType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      width: width ?? this.width,
      height: height ?? this.height,
      uploaded: uploaded ?? this.uploaded,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (alertId.present) {
      map['alert_id'] = Variable<String>(alertId.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (contentType.present) {
      map['content_type'] = Variable<String>(contentType.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<bool>(uploaded.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalAlertPhotosTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAlertPhotosCompanion(')
          ..write('id: $id, ')
          ..write('alertId: $alertId, ')
          ..write('sha256: $sha256, ')
          ..write('contentType: $contentType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('uploaded: $uploaded, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMaintenanceItemsTable extends LocalMaintenanceItems
    with TableInfo<$LocalMaintenanceItemsTable, LocalMaintenanceItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMaintenanceItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _machineIdMeta = const VerificationMeta('machineId');
  @override
  late final GeneratedColumn<String> machineId = GeneratedColumn<String>(
    'machine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalHoursMeta = const VerificationMeta('intervalHours');
  @override
  late final GeneratedColumn<double> intervalHours = GeneratedColumn<double>(
    'interval_hours',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta('intervalDays');
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    machineId,
    title,
    intervalHours,
    intervalDays,
    active,
    version,
    serverSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_maintenance_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMaintenanceItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('machine_id')) {
      context.handle(
        _machineIdMeta,
        machineId.isAcceptableOrUnknown(data['machine_id']!, _machineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_machineIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('interval_hours')) {
      context.handle(
        _intervalHoursMeta,
        intervalHours.isAcceptableOrUnknown(data['interval_hours']!, _intervalHoursMeta),
      );
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(data['interval_days']!, _intervalDaysMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_serverSeqMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalMaintenanceItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMaintenanceItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      machineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      intervalHours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}interval_hours'],
      ),
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
    );
  }

  @override
  $LocalMaintenanceItemsTable createAlias(String alias) {
    return $LocalMaintenanceItemsTable(attachedDatabase, alias);
  }
}

class LocalMaintenanceItem extends DataClass implements Insertable<LocalMaintenanceItem> {
  final String id;
  final String machineId;
  final String title;
  final double? intervalHours;
  final int? intervalDays;
  final bool active;
  final int version;
  final int serverSeq;
  const LocalMaintenanceItem({
    required this.id,
    required this.machineId,
    required this.title,
    this.intervalHours,
    this.intervalDays,
    required this.active,
    required this.version,
    required this.serverSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['machine_id'] = Variable<String>(machineId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || intervalHours != null) {
      map['interval_hours'] = Variable<double>(intervalHours);
    }
    if (!nullToAbsent || intervalDays != null) {
      map['interval_days'] = Variable<int>(intervalDays);
    }
    map['active'] = Variable<bool>(active);
    map['version'] = Variable<int>(version);
    map['server_seq'] = Variable<int>(serverSeq);
    return map;
  }

  LocalMaintenanceItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalMaintenanceItemsCompanion(
      id: Value(id),
      machineId: Value(machineId),
      title: Value(title),
      intervalHours: intervalHours == null && nullToAbsent
          ? const Value.absent()
          : Value(intervalHours),
      intervalDays: intervalDays == null && nullToAbsent
          ? const Value.absent()
          : Value(intervalDays),
      active: Value(active),
      version: Value(version),
      serverSeq: Value(serverSeq),
    );
  }

  factory LocalMaintenanceItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMaintenanceItem(
      id: serializer.fromJson<String>(json['id']),
      machineId: serializer.fromJson<String>(json['machineId']),
      title: serializer.fromJson<String>(json['title']),
      intervalHours: serializer.fromJson<double?>(json['intervalHours']),
      intervalDays: serializer.fromJson<int?>(json['intervalDays']),
      active: serializer.fromJson<bool>(json['active']),
      version: serializer.fromJson<int>(json['version']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'machineId': serializer.toJson<String>(machineId),
      'title': serializer.toJson<String>(title),
      'intervalHours': serializer.toJson<double?>(intervalHours),
      'intervalDays': serializer.toJson<int?>(intervalDays),
      'active': serializer.toJson<bool>(active),
      'version': serializer.toJson<int>(version),
      'serverSeq': serializer.toJson<int>(serverSeq),
    };
  }

  LocalMaintenanceItem copyWith({
    String? id,
    String? machineId,
    String? title,
    Value<double?> intervalHours = const Value.absent(),
    Value<int?> intervalDays = const Value.absent(),
    bool? active,
    int? version,
    int? serverSeq,
  }) => LocalMaintenanceItem(
    id: id ?? this.id,
    machineId: machineId ?? this.machineId,
    title: title ?? this.title,
    intervalHours: intervalHours.present ? intervalHours.value : this.intervalHours,
    intervalDays: intervalDays.present ? intervalDays.value : this.intervalDays,
    active: active ?? this.active,
    version: version ?? this.version,
    serverSeq: serverSeq ?? this.serverSeq,
  );
  LocalMaintenanceItem copyWithCompanion(LocalMaintenanceItemsCompanion data) {
    return LocalMaintenanceItem(
      id: data.id.present ? data.id.value : this.id,
      machineId: data.machineId.present ? data.machineId.value : this.machineId,
      title: data.title.present ? data.title.value : this.title,
      intervalHours: data.intervalHours.present ? data.intervalHours.value : this.intervalHours,
      intervalDays: data.intervalDays.present ? data.intervalDays.value : this.intervalDays,
      active: data.active.present ? data.active.value : this.active,
      version: data.version.present ? data.version.value : this.version,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMaintenanceItem(')
          ..write('id: $id, ')
          ..write('machineId: $machineId, ')
          ..write('title: $title, ')
          ..write('intervalHours: $intervalHours, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, machineId, title, intervalHours, intervalDays, active, version, serverSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMaintenanceItem &&
          other.id == this.id &&
          other.machineId == this.machineId &&
          other.title == this.title &&
          other.intervalHours == this.intervalHours &&
          other.intervalDays == this.intervalDays &&
          other.active == this.active &&
          other.version == this.version &&
          other.serverSeq == this.serverSeq);
}

class LocalMaintenanceItemsCompanion extends UpdateCompanion<LocalMaintenanceItem> {
  final Value<String> id;
  final Value<String> machineId;
  final Value<String> title;
  final Value<double?> intervalHours;
  final Value<int?> intervalDays;
  final Value<bool> active;
  final Value<int> version;
  final Value<int> serverSeq;
  final Value<int> rowid;
  const LocalMaintenanceItemsCompanion({
    this.id = const Value.absent(),
    this.machineId = const Value.absent(),
    this.title = const Value.absent(),
    this.intervalHours = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.active = const Value.absent(),
    this.version = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMaintenanceItemsCompanion.insert({
    required String id,
    required String machineId,
    required String title,
    this.intervalHours = const Value.absent(),
    this.intervalDays = const Value.absent(),
    required bool active,
    required int version,
    required int serverSeq,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       machineId = Value(machineId),
       title = Value(title),
       active = Value(active),
       version = Value(version),
       serverSeq = Value(serverSeq);
  static Insertable<LocalMaintenanceItem> custom({
    Expression<String>? id,
    Expression<String>? machineId,
    Expression<String>? title,
    Expression<double>? intervalHours,
    Expression<int>? intervalDays,
    Expression<bool>? active,
    Expression<int>? version,
    Expression<int>? serverSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (machineId != null) 'machine_id': machineId,
      if (title != null) 'title': title,
      if (intervalHours != null) 'interval_hours': intervalHours,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (active != null) 'active': active,
      if (version != null) 'version': version,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMaintenanceItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? machineId,
    Value<String>? title,
    Value<double?>? intervalHours,
    Value<int?>? intervalDays,
    Value<bool>? active,
    Value<int>? version,
    Value<int>? serverSeq,
    Value<int>? rowid,
  }) {
    return LocalMaintenanceItemsCompanion(
      id: id ?? this.id,
      machineId: machineId ?? this.machineId,
      title: title ?? this.title,
      intervalHours: intervalHours ?? this.intervalHours,
      intervalDays: intervalDays ?? this.intervalDays,
      active: active ?? this.active,
      version: version ?? this.version,
      serverSeq: serverSeq ?? this.serverSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (machineId.present) {
      map['machine_id'] = Variable<String>(machineId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (intervalHours.present) {
      map['interval_hours'] = Variable<double>(intervalHours.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMaintenanceItemsCompanion(')
          ..write('id: $id, ')
          ..write('machineId: $machineId, ')
          ..write('title: $title, ')
          ..write('intervalHours: $intervalHours, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('active: $active, ')
          ..write('version: $version, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMachineEventsTable extends LocalMachineEvents
    with TableInfo<$LocalMachineEventsTable, LocalMachineEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMachineEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _machineIdMeta = const VerificationMeta('machineId');
  @override
  late final GeneratedColumn<String> machineId = GeneratedColumn<String>(
    'machine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tsMeta = const VerificationMeta('ts');
  @override
  late final GeneratedColumn<DateTime> ts = GeneratedColumn<DateTime>(
    'ts',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hoursMeta = const VerificationMeta('hours');
  @override
  late final GeneratedColumn<double> hours = GeneratedColumn<double>(
    'hours',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maintenanceItemIdMeta = const VerificationMeta(
    'maintenanceItemId',
  );
  @override
  late final GeneratedColumn<String> maintenanceItemId = GeneratedColumn<String>(
    'maintenance_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _defectIdMeta = const VerificationMeta('defectId');
  @override
  late final GeneratedColumn<String> defectId = GeneratedColumn<String>(
    'defect_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventTextMeta = const VerificationMeta('eventText');
  @override
  late final GeneratedColumn<String> eventText = GeneratedColumn<String>(
    'text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalMachineEventsTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    machineId,
    kind,
    ts,
    hours,
    maintenanceItemId,
    defectId,
    eventText,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_machine_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMachineEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('machine_id')) {
      context.handle(
        _machineIdMeta,
        machineId.isAcceptableOrUnknown(data['machine_id']!, _machineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_machineIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('ts')) {
      context.handle(_tsMeta, ts.isAcceptableOrUnknown(data['ts']!, _tsMeta));
    } else if (isInserting) {
      context.missing(_tsMeta);
    }
    if (data.containsKey('hours')) {
      context.handle(_hoursMeta, hours.isAcceptableOrUnknown(data['hours']!, _hoursMeta));
    }
    if (data.containsKey('maintenance_item_id')) {
      context.handle(
        _maintenanceItemIdMeta,
        maintenanceItemId.isAcceptableOrUnknown(
          data['maintenance_item_id']!,
          _maintenanceItemIdMeta,
        ),
      );
    }
    if (data.containsKey('defect_id')) {
      context.handle(
        _defectIdMeta,
        defectId.isAcceptableOrUnknown(data['defect_id']!, _defectIdMeta),
      );
    }
    if (data.containsKey('text')) {
      context.handle(
        _eventTextMeta,
        eventText.isAcceptableOrUnknown(data['text']!, _eventTextMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalMachineEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMachineEvent(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      machineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ts: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}ts'])!,
      hours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}hours'],
      ),
      maintenanceItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}maintenance_item_id'],
      ),
      defectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}defect_id'],
      ),
      eventText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalMachineEventsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalMachineEventsTable createAlias(String alias) {
    return $LocalMachineEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalMachineEvent extends DataClass implements Insertable<LocalMachineEvent> {
  final String id;
  final String machineId;
  final String kind;
  final DateTime ts;
  final double? hours;
  final String? maintenanceItemId;
  final String? defectId;
  final String? eventText;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalMachineEvent({
    required this.id,
    required this.machineId,
    required this.kind,
    required this.ts,
    this.hours,
    this.maintenanceItemId,
    this.defectId,
    this.eventText,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['machine_id'] = Variable<String>(machineId);
    map['kind'] = Variable<String>(kind);
    map['ts'] = Variable<DateTime>(ts);
    if (!nullToAbsent || hours != null) {
      map['hours'] = Variable<double>(hours);
    }
    if (!nullToAbsent || maintenanceItemId != null) {
      map['maintenance_item_id'] = Variable<String>(maintenanceItemId);
    }
    if (!nullToAbsent || defectId != null) {
      map['defect_id'] = Variable<String>(defectId);
    }
    if (!nullToAbsent || eventText != null) {
      map['text'] = Variable<String>(eventText);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalMachineEventsTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalMachineEventsCompanion toCompanion(bool nullToAbsent) {
    return LocalMachineEventsCompanion(
      id: Value(id),
      machineId: Value(machineId),
      kind: Value(kind),
      ts: Value(ts),
      hours: hours == null && nullToAbsent ? const Value.absent() : Value(hours),
      maintenanceItemId: maintenanceItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(maintenanceItemId),
      defectId: defectId == null && nullToAbsent ? const Value.absent() : Value(defectId),
      eventText: eventText == null && nullToAbsent ? const Value.absent() : Value(eventText),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalMachineEvent.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMachineEvent(
      id: serializer.fromJson<String>(json['id']),
      machineId: serializer.fromJson<String>(json['machineId']),
      kind: serializer.fromJson<String>(json['kind']),
      ts: serializer.fromJson<DateTime>(json['ts']),
      hours: serializer.fromJson<double?>(json['hours']),
      maintenanceItemId: serializer.fromJson<String?>(json['maintenanceItemId']),
      defectId: serializer.fromJson<String?>(json['defectId']),
      eventText: serializer.fromJson<String?>(json['eventText']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalMachineEventsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'machineId': serializer.toJson<String>(machineId),
      'kind': serializer.toJson<String>(kind),
      'ts': serializer.toJson<DateTime>(ts),
      'hours': serializer.toJson<double?>(hours),
      'maintenanceItemId': serializer.toJson<String?>(maintenanceItemId),
      'defectId': serializer.toJson<String?>(defectId),
      'eventText': serializer.toJson<String?>(eventText),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalMachineEventsTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalMachineEvent copyWith({
    String? id,
    String? machineId,
    String? kind,
    DateTime? ts,
    Value<double?> hours = const Value.absent(),
    Value<String?> maintenanceItemId = const Value.absent(),
    Value<String?> defectId = const Value.absent(),
    Value<String?> eventText = const Value.absent(),
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalMachineEvent(
    id: id ?? this.id,
    machineId: machineId ?? this.machineId,
    kind: kind ?? this.kind,
    ts: ts ?? this.ts,
    hours: hours.present ? hours.value : this.hours,
    maintenanceItemId: maintenanceItemId.present ? maintenanceItemId.value : this.maintenanceItemId,
    defectId: defectId.present ? defectId.value : this.defectId,
    eventText: eventText.present ? eventText.value : this.eventText,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalMachineEvent copyWithCompanion(LocalMachineEventsCompanion data) {
    return LocalMachineEvent(
      id: data.id.present ? data.id.value : this.id,
      machineId: data.machineId.present ? data.machineId.value : this.machineId,
      kind: data.kind.present ? data.kind.value : this.kind,
      ts: data.ts.present ? data.ts.value : this.ts,
      hours: data.hours.present ? data.hours.value : this.hours,
      maintenanceItemId: data.maintenanceItemId.present
          ? data.maintenanceItemId.value
          : this.maintenanceItemId,
      defectId: data.defectId.present ? data.defectId.value : this.defectId,
      eventText: data.eventText.present ? data.eventText.value : this.eventText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMachineEvent(')
          ..write('id: $id, ')
          ..write('machineId: $machineId, ')
          ..write('kind: $kind, ')
          ..write('ts: $ts, ')
          ..write('hours: $hours, ')
          ..write('maintenanceItemId: $maintenanceItemId, ')
          ..write('defectId: $defectId, ')
          ..write('eventText: $eventText, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    machineId,
    kind,
    ts,
    hours,
    maintenanceItemId,
    defectId,
    eventText,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMachineEvent &&
          other.id == this.id &&
          other.machineId == this.machineId &&
          other.kind == this.kind &&
          other.ts == this.ts &&
          other.hours == this.hours &&
          other.maintenanceItemId == this.maintenanceItemId &&
          other.defectId == this.defectId &&
          other.eventText == this.eventText &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalMachineEventsCompanion extends UpdateCompanion<LocalMachineEvent> {
  final Value<String> id;
  final Value<String> machineId;
  final Value<String> kind;
  final Value<DateTime> ts;
  final Value<double?> hours;
  final Value<String?> maintenanceItemId;
  final Value<String?> defectId;
  final Value<String?> eventText;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalMachineEventsCompanion({
    this.id = const Value.absent(),
    this.machineId = const Value.absent(),
    this.kind = const Value.absent(),
    this.ts = const Value.absent(),
    this.hours = const Value.absent(),
    this.maintenanceItemId = const Value.absent(),
    this.defectId = const Value.absent(),
    this.eventText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMachineEventsCompanion.insert({
    required String id,
    required String machineId,
    required String kind,
    required DateTime ts,
    this.hours = const Value.absent(),
    this.maintenanceItemId = const Value.absent(),
    this.defectId = const Value.absent(),
    this.eventText = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       machineId = Value(machineId),
       kind = Value(kind),
       ts = Value(ts),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalMachineEvent> custom({
    Expression<String>? id,
    Expression<String>? machineId,
    Expression<String>? kind,
    Expression<DateTime>? ts,
    Expression<double>? hours,
    Expression<String>? maintenanceItemId,
    Expression<String>? defectId,
    Expression<String>? eventText,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (machineId != null) 'machine_id': machineId,
      if (kind != null) 'kind': kind,
      if (ts != null) 'ts': ts,
      if (hours != null) 'hours': hours,
      if (maintenanceItemId != null) 'maintenance_item_id': maintenanceItemId,
      if (defectId != null) 'defect_id': defectId,
      if (eventText != null) 'text': eventText,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMachineEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? machineId,
    Value<String>? kind,
    Value<DateTime>? ts,
    Value<double?>? hours,
    Value<String?>? maintenanceItemId,
    Value<String?>? defectId,
    Value<String?>? eventText,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalMachineEventsCompanion(
      id: id ?? this.id,
      machineId: machineId ?? this.machineId,
      kind: kind ?? this.kind,
      ts: ts ?? this.ts,
      hours: hours ?? this.hours,
      maintenanceItemId: maintenanceItemId ?? this.maintenanceItemId,
      defectId: defectId ?? this.defectId,
      eventText: eventText ?? this.eventText,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (machineId.present) {
      map['machine_id'] = Variable<String>(machineId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (ts.present) {
      map['ts'] = Variable<DateTime>(ts.value);
    }
    if (hours.present) {
      map['hours'] = Variable<double>(hours.value);
    }
    if (maintenanceItemId.present) {
      map['maintenance_item_id'] = Variable<String>(maintenanceItemId.value);
    }
    if (defectId.present) {
      map['defect_id'] = Variable<String>(defectId.value);
    }
    if (eventText.present) {
      map['text'] = Variable<String>(eventText.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalMachineEventsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMachineEventsCompanion(')
          ..write('id: $id, ')
          ..write('machineId: $machineId, ')
          ..write('kind: $kind, ')
          ..write('ts: $ts, ')
          ..write('hours: $hours, ')
          ..write('maintenanceItemId: $maintenanceItemId, ')
          ..write('defectId: $defectId, ')
          ..write('eventText: $eventText, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMachineEventPhotosTable extends LocalMachineEventPhotos
    with TableInfo<$LocalMachineEventPhotosTable, LocalMachineEventPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMachineEventPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _machineEventIdMeta = const VerificationMeta('machineEventId');
  @override
  late final GeneratedColumn<String> machineEventId = GeneratedColumn<String>(
    'machine_event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentTypeMeta = const VerificationMeta('contentType');
  @override
  late final GeneratedColumn<String> contentType = GeneratedColumn<String>(
    'content_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta('sizeBytes');
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta('uploaded');
  @override
  late final GeneratedColumn<bool> uploaded = GeneratedColumn<bool>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("uploaded" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _correctsIdMeta = const VerificationMeta('correctsId');
  @override
  late final GeneratedColumn<String> correctsId = GeneratedColumn<String>(
    'corrects_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReversalMeta = const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<bool> isReversal = GeneratedColumn<bool>(
    'is_reversal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_reversal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta('serverSeq');
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowSyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowSyncState>($LocalMachineEventPhotosTable.$convertersyncState);
  static const VerificationMeta _rejectReasonMeta = const VerificationMeta('rejectReason');
  @override
  late final GeneratedColumn<String> rejectReason = GeneratedColumn<String>(
    'reject_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    machineEventId,
    sha256,
    contentType,
    sizeBytes,
    width,
    height,
    uploaded,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_machine_event_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMachineEventPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('machine_event_id')) {
      context.handle(
        _machineEventIdMeta,
        machineEventId.isAcceptableOrUnknown(data['machine_event_id']!, _machineEventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_machineEventIdMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(_sha256Meta, sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta));
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('content_type')) {
      context.handle(
        _contentTypeMeta,
        contentType.isAcceptableOrUnknown(data['content_type']!, _contentTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_contentTypeMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('width')) {
      context.handle(_widthMeta, width.isAcceptableOrUnknown(data['width']!, _widthMeta));
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(_heightMeta, height.isAcceptableOrUnknown(data['height']!, _heightMeta));
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('corrects_id')) {
      context.handle(
        _correctsIdMeta,
        correctsId.isAcceptableOrUnknown(data['corrects_id']!, _correctsIdMeta),
      );
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
        _isReversalMeta,
        isReversal.isAcceptableOrUnknown(data['is_reversal']!, _isReversalMeta),
      );
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('reject_reason')) {
      context.handle(
        _rejectReasonMeta,
        rejectReason.isAcceptableOrUnknown(data['reject_reason']!, _rejectReasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalMachineEventPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMachineEventPhoto(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      machineEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_event_id'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      contentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_type'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      width: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}width'])!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uploaded'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      correctsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_id'],
      ),
      isReversal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reversal'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      ),
      syncState: $LocalMachineEventPhotosTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reject_reason'],
      ),
    );
  }

  @override
  $LocalMachineEventPhotosTable createAlias(String alias) {
    return $LocalMachineEventPhotosTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowSyncState, String, String> $convertersyncState =
      const EnumNameConverter<RowSyncState>(RowSyncState.values);
}

class LocalMachineEventPhoto extends DataClass implements Insertable<LocalMachineEventPhoto> {
  final String id;
  final String machineEventId;
  final String sha256;
  final String contentType;
  final int sizeBytes;
  final int width;
  final int height;
  final bool uploaded;
  final DateTime createdAt;
  final String createdBy;
  final String? deviceId;
  final String? correctsId;
  final bool isReversal;
  final int? serverSeq;
  final RowSyncState syncState;
  final String? rejectReason;
  const LocalMachineEventPhoto({
    required this.id,
    required this.machineEventId,
    required this.sha256,
    required this.contentType,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.uploaded,
    required this.createdAt,
    required this.createdBy,
    this.deviceId,
    this.correctsId,
    required this.isReversal,
    this.serverSeq,
    required this.syncState,
    this.rejectReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['machine_event_id'] = Variable<String>(machineEventId);
    map['sha256'] = Variable<String>(sha256);
    map['content_type'] = Variable<String>(contentType);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    map['uploaded'] = Variable<bool>(uploaded);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || correctsId != null) {
      map['corrects_id'] = Variable<String>(correctsId);
    }
    map['is_reversal'] = Variable<bool>(isReversal);
    if (!nullToAbsent || serverSeq != null) {
      map['server_seq'] = Variable<int>(serverSeq);
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalMachineEventPhotosTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectReason != null) {
      map['reject_reason'] = Variable<String>(rejectReason);
    }
    return map;
  }

  LocalMachineEventPhotosCompanion toCompanion(bool nullToAbsent) {
    return LocalMachineEventPhotosCompanion(
      id: Value(id),
      machineEventId: Value(machineEventId),
      sha256: Value(sha256),
      contentType: Value(contentType),
      sizeBytes: Value(sizeBytes),
      width: Value(width),
      height: Value(height),
      uploaded: Value(uploaded),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      deviceId: deviceId == null && nullToAbsent ? const Value.absent() : Value(deviceId),
      correctsId: correctsId == null && nullToAbsent ? const Value.absent() : Value(correctsId),
      isReversal: Value(isReversal),
      serverSeq: serverSeq == null && nullToAbsent ? const Value.absent() : Value(serverSeq),
      syncState: Value(syncState),
      rejectReason: rejectReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectReason),
    );
  }

  factory LocalMachineEventPhoto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMachineEventPhoto(
      id: serializer.fromJson<String>(json['id']),
      machineEventId: serializer.fromJson<String>(json['machineEventId']),
      sha256: serializer.fromJson<String>(json['sha256']),
      contentType: serializer.fromJson<String>(json['contentType']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      uploaded: serializer.fromJson<bool>(json['uploaded']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      correctsId: serializer.fromJson<String?>(json['correctsId']),
      isReversal: serializer.fromJson<bool>(json['isReversal']),
      serverSeq: serializer.fromJson<int?>(json['serverSeq']),
      syncState: $LocalMachineEventPhotosTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectReason: serializer.fromJson<String?>(json['rejectReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'machineEventId': serializer.toJson<String>(machineEventId),
      'sha256': serializer.toJson<String>(sha256),
      'contentType': serializer.toJson<String>(contentType),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'uploaded': serializer.toJson<bool>(uploaded),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'deviceId': serializer.toJson<String?>(deviceId),
      'correctsId': serializer.toJson<String?>(correctsId),
      'isReversal': serializer.toJson<bool>(isReversal),
      'serverSeq': serializer.toJson<int?>(serverSeq),
      'syncState': serializer.toJson<String>(
        $LocalMachineEventPhotosTable.$convertersyncState.toJson(syncState),
      ),
      'rejectReason': serializer.toJson<String?>(rejectReason),
    };
  }

  LocalMachineEventPhoto copyWith({
    String? id,
    String? machineEventId,
    String? sha256,
    String? contentType,
    int? sizeBytes,
    int? width,
    int? height,
    bool? uploaded,
    DateTime? createdAt,
    String? createdBy,
    Value<String?> deviceId = const Value.absent(),
    Value<String?> correctsId = const Value.absent(),
    bool? isReversal,
    Value<int?> serverSeq = const Value.absent(),
    RowSyncState? syncState,
    Value<String?> rejectReason = const Value.absent(),
  }) => LocalMachineEventPhoto(
    id: id ?? this.id,
    machineEventId: machineEventId ?? this.machineEventId,
    sha256: sha256 ?? this.sha256,
    contentType: contentType ?? this.contentType,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    width: width ?? this.width,
    height: height ?? this.height,
    uploaded: uploaded ?? this.uploaded,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    correctsId: correctsId.present ? correctsId.value : this.correctsId,
    isReversal: isReversal ?? this.isReversal,
    serverSeq: serverSeq.present ? serverSeq.value : this.serverSeq,
    syncState: syncState ?? this.syncState,
    rejectReason: rejectReason.present ? rejectReason.value : this.rejectReason,
  );
  LocalMachineEventPhoto copyWithCompanion(LocalMachineEventPhotosCompanion data) {
    return LocalMachineEventPhoto(
      id: data.id.present ? data.id.value : this.id,
      machineEventId: data.machineEventId.present ? data.machineEventId.value : this.machineEventId,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      contentType: data.contentType.present ? data.contentType.value : this.contentType,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      correctsId: data.correctsId.present ? data.correctsId.value : this.correctsId,
      isReversal: data.isReversal.present ? data.isReversal.value : this.isReversal,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectReason: data.rejectReason.present ? data.rejectReason.value : this.rejectReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMachineEventPhoto(')
          ..write('id: $id, ')
          ..write('machineEventId: $machineEventId, ')
          ..write('sha256: $sha256, ')
          ..write('contentType: $contentType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('uploaded: $uploaded, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    machineEventId,
    sha256,
    contentType,
    sizeBytes,
    width,
    height,
    uploaded,
    createdAt,
    createdBy,
    deviceId,
    correctsId,
    isReversal,
    serverSeq,
    syncState,
    rejectReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMachineEventPhoto &&
          other.id == this.id &&
          other.machineEventId == this.machineEventId &&
          other.sha256 == this.sha256 &&
          other.contentType == this.contentType &&
          other.sizeBytes == this.sizeBytes &&
          other.width == this.width &&
          other.height == this.height &&
          other.uploaded == this.uploaded &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.deviceId == this.deviceId &&
          other.correctsId == this.correctsId &&
          other.isReversal == this.isReversal &&
          other.serverSeq == this.serverSeq &&
          other.syncState == this.syncState &&
          other.rejectReason == this.rejectReason);
}

class LocalMachineEventPhotosCompanion extends UpdateCompanion<LocalMachineEventPhoto> {
  final Value<String> id;
  final Value<String> machineEventId;
  final Value<String> sha256;
  final Value<String> contentType;
  final Value<int> sizeBytes;
  final Value<int> width;
  final Value<int> height;
  final Value<bool> uploaded;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<String?> deviceId;
  final Value<String?> correctsId;
  final Value<bool> isReversal;
  final Value<int?> serverSeq;
  final Value<RowSyncState> syncState;
  final Value<String?> rejectReason;
  final Value<int> rowid;
  const LocalMachineEventPhotosCompanion({
    this.id = const Value.absent(),
    this.machineEventId = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.contentType = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMachineEventPhotosCompanion.insert({
    required String id,
    required String machineEventId,
    required String sha256,
    required String contentType,
    required int sizeBytes,
    required int width,
    required int height,
    this.uploaded = const Value.absent(),
    required DateTime createdAt,
    required String createdBy,
    this.deviceId = const Value.absent(),
    this.correctsId = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.serverSeq = const Value.absent(),
    required RowSyncState syncState,
    this.rejectReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       machineEventId = Value(machineEventId),
       sha256 = Value(sha256),
       contentType = Value(contentType),
       sizeBytes = Value(sizeBytes),
       width = Value(width),
       height = Value(height),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       syncState = Value(syncState);
  static Insertable<LocalMachineEventPhoto> custom({
    Expression<String>? id,
    Expression<String>? machineEventId,
    Expression<String>? sha256,
    Expression<String>? contentType,
    Expression<int>? sizeBytes,
    Expression<int>? width,
    Expression<int>? height,
    Expression<bool>? uploaded,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<String>? deviceId,
    Expression<String>? correctsId,
    Expression<bool>? isReversal,
    Expression<int>? serverSeq,
    Expression<String>? syncState,
    Expression<String>? rejectReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (machineEventId != null) 'machine_event_id': machineEventId,
      if (sha256 != null) 'sha256': sha256,
      if (contentType != null) 'content_type': contentType,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (uploaded != null) 'uploaded': uploaded,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (deviceId != null) 'device_id': deviceId,
      if (correctsId != null) 'corrects_id': correctsId,
      if (isReversal != null) 'is_reversal': isReversal,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (syncState != null) 'sync_state': syncState,
      if (rejectReason != null) 'reject_reason': rejectReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMachineEventPhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? machineEventId,
    Value<String>? sha256,
    Value<String>? contentType,
    Value<int>? sizeBytes,
    Value<int>? width,
    Value<int>? height,
    Value<bool>? uploaded,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<String?>? deviceId,
    Value<String?>? correctsId,
    Value<bool>? isReversal,
    Value<int?>? serverSeq,
    Value<RowSyncState>? syncState,
    Value<String?>? rejectReason,
    Value<int>? rowid,
  }) {
    return LocalMachineEventPhotosCompanion(
      id: id ?? this.id,
      machineEventId: machineEventId ?? this.machineEventId,
      sha256: sha256 ?? this.sha256,
      contentType: contentType ?? this.contentType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      width: width ?? this.width,
      height: height ?? this.height,
      uploaded: uploaded ?? this.uploaded,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      correctsId: correctsId ?? this.correctsId,
      isReversal: isReversal ?? this.isReversal,
      serverSeq: serverSeq ?? this.serverSeq,
      syncState: syncState ?? this.syncState,
      rejectReason: rejectReason ?? this.rejectReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (machineEventId.present) {
      map['machine_event_id'] = Variable<String>(machineEventId.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (contentType.present) {
      map['content_type'] = Variable<String>(contentType.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<bool>(uploaded.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (correctsId.present) {
      map['corrects_id'] = Variable<String>(correctsId.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<bool>(isReversal.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalMachineEventPhotosTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectReason.present) {
      map['reject_reason'] = Variable<String>(rejectReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMachineEventPhotosCompanion(')
          ..write('id: $id, ')
          ..write('machineEventId: $machineEventId, ')
          ..write('sha256: $sha256, ')
          ..write('contentType: $contentType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('uploaded: $uploaded, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('deviceId: $deviceId, ')
          ..write('correctsId: $correctsId, ')
          ..write('isReversal: $isReversal, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('syncState: $syncState, ')
          ..write('rejectReason: $rejectReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _targetTableMeta = const VerificationMeta('targetTable');
  @override
  late final GeneratedColumn<String> targetTable = GeneratedColumn<String>(
    'target_table',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
    'row_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta('payload');
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OutboxStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OutboxStatus>($OutboxTable.$converterstatus);
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta('attempts');
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    targetTable,
    rowId,
    payload,
    createdAt,
    status,
    reason,
    attempts,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('target_table')) {
      context.handle(
        _targetTableMeta,
        targetTable.isAcceptableOrUnknown(data['target_table']!, _targetTableMeta),
      );
    } else if (isInserting) {
      context.missing(_targetTableMeta);
    }
    if (data.containsKey('row_id')) {
      context.handle(_rowIdMeta, rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta));
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(_payloadMeta, payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta));
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta, reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      targetTable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_table'],
      )!,
      rowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      status: $OutboxTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<OutboxStatus, String, String> $converterstatus =
      const EnumNameConverter<OutboxStatus>(OutboxStatus.values);
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final int id;
  final String targetTable;
  final String rowId;
  final String payload;
  final DateTime createdAt;
  final OutboxStatus status;
  final String? reason;
  final int attempts;
  const OutboxData({
    required this.id,
    required this.targetTable,
    required this.rowId,
    required this.payload,
    required this.createdAt,
    required this.status,
    this.reason,
    required this.attempts,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['target_table'] = Variable<String>(targetTable);
    map['row_id'] = Variable<String>(rowId);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<DateTime>(createdAt);
    {
      map['status'] = Variable<String>($OutboxTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    map['attempts'] = Variable<int>(attempts);
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      id: Value(id),
      targetTable: Value(targetTable),
      rowId: Value(rowId),
      payload: Value(payload),
      createdAt: Value(createdAt),
      status: Value(status),
      reason: reason == null && nullToAbsent ? const Value.absent() : Value(reason),
      attempts: Value(attempts),
    );
  }

  factory OutboxData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(
      id: serializer.fromJson<int>(json['id']),
      targetTable: serializer.fromJson<String>(json['targetTable']),
      rowId: serializer.fromJson<String>(json['rowId']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      status: $OutboxTable.$converterstatus.fromJson(serializer.fromJson<String>(json['status'])),
      reason: serializer.fromJson<String?>(json['reason']),
      attempts: serializer.fromJson<int>(json['attempts']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'targetTable': serializer.toJson<String>(targetTable),
      'rowId': serializer.toJson<String>(rowId),
      'payload': serializer.toJson<String>(payload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'status': serializer.toJson<String>($OutboxTable.$converterstatus.toJson(status)),
      'reason': serializer.toJson<String?>(reason),
      'attempts': serializer.toJson<int>(attempts),
    };
  }

  OutboxData copyWith({
    int? id,
    String? targetTable,
    String? rowId,
    String? payload,
    DateTime? createdAt,
    OutboxStatus? status,
    Value<String?> reason = const Value.absent(),
    int? attempts,
  }) => OutboxData(
    id: id ?? this.id,
    targetTable: targetTable ?? this.targetTable,
    rowId: rowId ?? this.rowId,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    status: status ?? this.status,
    reason: reason.present ? reason.value : this.reason,
    attempts: attempts ?? this.attempts,
  );
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      id: data.id.present ? data.id.value : this.id,
      targetTable: data.targetTable.present ? data.targetTable.value : this.targetTable,
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      status: data.status.present ? data.status.value : this.status,
      reason: data.reason.present ? data.reason.value : this.reason,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('id: $id, ')
          ..write('targetTable: $targetTable, ')
          ..write('rowId: $rowId, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('reason: $reason, ')
          ..write('attempts: $attempts')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, targetTable, rowId, payload, createdAt, status, reason, attempts);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData &&
          other.id == this.id &&
          other.targetTable == this.targetTable &&
          other.rowId == this.rowId &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.status == this.status &&
          other.reason == this.reason &&
          other.attempts == this.attempts);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<int> id;
  final Value<String> targetTable;
  final Value<String> rowId;
  final Value<String> payload;
  final Value<DateTime> createdAt;
  final Value<OutboxStatus> status;
  final Value<String?> reason;
  final Value<int> attempts;
  const OutboxCompanion({
    this.id = const Value.absent(),
    this.targetTable = const Value.absent(),
    this.rowId = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.status = const Value.absent(),
    this.reason = const Value.absent(),
    this.attempts = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.id = const Value.absent(),
    required String targetTable,
    required String rowId,
    required String payload,
    required DateTime createdAt,
    required OutboxStatus status,
    this.reason = const Value.absent(),
    this.attempts = const Value.absent(),
  }) : targetTable = Value(targetTable),
       rowId = Value(rowId),
       payload = Value(payload),
       createdAt = Value(createdAt),
       status = Value(status);
  static Insertable<OutboxData> custom({
    Expression<int>? id,
    Expression<String>? targetTable,
    Expression<String>? rowId,
    Expression<String>? payload,
    Expression<DateTime>? createdAt,
    Expression<String>? status,
    Expression<String>? reason,
    Expression<int>? attempts,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (targetTable != null) 'target_table': targetTable,
      if (rowId != null) 'row_id': rowId,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (status != null) 'status': status,
      if (reason != null) 'reason': reason,
      if (attempts != null) 'attempts': attempts,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? id,
    Value<String>? targetTable,
    Value<String>? rowId,
    Value<String>? payload,
    Value<DateTime>? createdAt,
    Value<OutboxStatus>? status,
    Value<String?>? reason,
    Value<int>? attempts,
  }) {
    return OutboxCompanion(
      id: id ?? this.id,
      targetTable: targetTable ?? this.targetTable,
      rowId: rowId ?? this.rowId,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      attempts: attempts ?? this.attempts,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (targetTable.present) {
      map['target_table'] = Variable<String>(targetTable.value);
    }
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>($OutboxTable.$converterstatus.toSql(status.value));
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('id: $id, ')
          ..write('targetTable: $targetTable, ')
          ..write('rowId: $rowId, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('reason: $reason, ')
          ..write('attempts: $attempts')
          ..write(')'))
        .toString();
  }
}

class $SyncKeyValuesTable extends SyncKeyValues with TableInfo<$SyncKeyValuesTable, SyncKeyValue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncKeyValuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_key_values';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncKeyValue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncKeyValue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncKeyValue(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SyncKeyValuesTable createAlias(String alias) {
    return $SyncKeyValuesTable(attachedDatabase, alias);
  }
}

class SyncKeyValue extends DataClass implements Insertable<SyncKeyValue> {
  final String key;
  final String value;
  const SyncKeyValue({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncKeyValuesCompanion toCompanion(bool nullToAbsent) {
    return SyncKeyValuesCompanion(key: Value(key), value: Value(value));
  }

  factory SyncKeyValue.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncKeyValue(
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

  SyncKeyValue copyWith({String? key, String? value}) =>
      SyncKeyValue(key: key ?? this.key, value: value ?? this.value);
  SyncKeyValue copyWithCompanion(SyncKeyValuesCompanion data) {
    return SyncKeyValue(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncKeyValue(')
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
      (other is SyncKeyValue && other.key == this.key && other.value == this.value);
}

class SyncKeyValuesCompanion extends UpdateCompanion<SyncKeyValue> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncKeyValuesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncKeyValuesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SyncKeyValue> custom({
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

  SyncKeyValuesCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SyncKeyValuesCompanion(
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
    return (StringBuffer('SyncKeyValuesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SyncProbesTable syncProbes = $SyncProbesTable(this);
  late final $LocalUsersTable localUsers = $LocalUsersTable(this);
  late final $LocalVarietiesTable localVarieties = $LocalVarietiesTable(this);
  late final $LocalPlotsTable localPlots = $LocalPlotsTable(this);
  late final $LocalPlotParcelsTable localPlotParcels = $LocalPlotParcelsTable(this);
  late final $LocalPlotCropsTable localPlotCrops = $LocalPlotCropsTable(this);
  late final $LocalPlotGroupsTable localPlotGroups = $LocalPlotGroupsTable(this);
  late final $LocalProductsTable localProducts = $LocalProductsTable(this);
  late final $LocalStockMovementsTable localStockMovements = $LocalStockMovementsTable(this);
  late final $LocalSprayPlansTable localSprayPlans = $LocalSprayPlansTable(this);
  late final $LocalSprayPlanItemsTable localSprayPlanItems = $LocalSprayPlanItemsTable(this);
  late final $LocalSprayApplicationsTable localSprayApplications = $LocalSprayApplicationsTable(
    this,
  );
  late final $LocalSprayApplicationPlotsTable localSprayApplicationPlots =
      $LocalSprayApplicationPlotsTable(this);
  late final $LocalSprayApplicationItemsTable localSprayApplicationItems =
      $LocalSprayApplicationItemsTable(this);
  late final $LocalWorkTypesTable localWorkTypes = $LocalWorkTypesTable(this);
  late final $LocalMachinesTable localMachines = $LocalMachinesTable(this);
  late final $LocalWorkSessionsTable localWorkSessions = $LocalWorkSessionsTable(this);
  late final $LocalWorkRecordsTable localWorkRecords = $LocalWorkRecordsTable(this);
  late final $LocalTasksTable localTasks = $LocalTasksTable(this);
  late final $LocalTaskEventsTable localTaskEvents = $LocalTaskEventsTable(this);
  late final $LocalTrackPointsTable localTrackPoints = $LocalTrackPointsTable(this);
  late final $LocalAlertSubtypesTable localAlertSubtypes = $LocalAlertSubtypesTable(this);
  late final $LocalAlertsTable localAlerts = $LocalAlertsTable(this);
  late final $LocalAlertEventsTable localAlertEvents = $LocalAlertEventsTable(this);
  late final $LocalAlertPhotosTable localAlertPhotos = $LocalAlertPhotosTable(this);
  late final $LocalMaintenanceItemsTable localMaintenanceItems = $LocalMaintenanceItemsTable(this);
  late final $LocalMachineEventsTable localMachineEvents = $LocalMachineEventsTable(this);
  late final $LocalMachineEventPhotosTable localMachineEventPhotos = $LocalMachineEventPhotosTable(
    this,
  );
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $SyncKeyValuesTable syncKeyValues = $SyncKeyValuesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    syncProbes,
    localUsers,
    localVarieties,
    localPlots,
    localPlotParcels,
    localPlotCrops,
    localPlotGroups,
    localProducts,
    localStockMovements,
    localSprayPlans,
    localSprayPlanItems,
    localSprayApplications,
    localSprayApplicationPlots,
    localSprayApplicationItems,
    localWorkTypes,
    localMachines,
    localWorkSessions,
    localWorkRecords,
    localTasks,
    localTaskEvents,
    localTrackPoints,
    localAlertSubtypes,
    localAlerts,
    localAlertEvents,
    localAlertPhotos,
    localMaintenanceItems,
    localMachineEvents,
    localMachineEventPhotos,
    outbox,
    syncKeyValues,
  ];
  @override
  DriftDatabaseOptions get options => const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$SyncProbesTableCreateCompanionBuilder = SyncProbesCompanion Function({
  required String id,
  required String note,
  required DateTime recordedAt,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$SyncProbesTableUpdateCompanionBuilder = SyncProbesCompanion Function({
  Value<String> id,
  Value<String> note,
  Value<DateTime> recordedAt,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$SyncProbesTableFilterComposer extends Composer<_$AppDatabase, $SyncProbesTable> {
  $$SyncProbesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get recordedAt =>
      $composableBuilder(column: $table.recordedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$SyncProbesTableOrderingComposer extends Composer<_$AppDatabase, $SyncProbesTable> {
  $$SyncProbesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get recordedAt =>
      $composableBuilder(column: $table.recordedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$SyncProbesTableAnnotationComposer extends Composer<_$AppDatabase, $SyncProbesTable> {
  $$SyncProbesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt =>
      $composableBuilder(column: $table.recordedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$SyncProbesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncProbesTable,
          SyncProbe,
          $$SyncProbesTableFilterComposer,
          $$SyncProbesTableOrderingComposer,
          $$SyncProbesTableAnnotationComposer,
          $$SyncProbesTableCreateCompanionBuilder,
          $$SyncProbesTableUpdateCompanionBuilder,
          (SyncProbe, BaseReferences<_$AppDatabase, $SyncProbesTable, SyncProbe>),
          SyncProbe,
          PrefetchHooks Function()
        > {
  $$SyncProbesTableTableManager(_$AppDatabase db, $SyncProbesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncProbesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SyncProbesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncProbesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncProbesCompanion(
                id: id,
                note: note,
                recordedAt: recordedAt,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String note,
                required DateTime recordedAt,
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncProbesCompanion.insert(
                id: id,
                note: note,
                recordedAt: recordedAt,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncProbesTable, SyncProbe>(table),
                  BaseReferences<_$AppDatabase, $SyncProbesTable, SyncProbe>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncProbesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncProbesTable,
      SyncProbe,
      $$SyncProbesTableFilterComposer,
      $$SyncProbesTableOrderingComposer,
      $$SyncProbesTableAnnotationComposer,
      $$SyncProbesTableCreateCompanionBuilder,
      $$SyncProbesTableUpdateCompanionBuilder,
      (SyncProbe, BaseReferences<_$AppDatabase, $SyncProbesTable, SyncProbe>),
      SyncProbe,
      PrefetchHooks Function()
    >;
typedef $$LocalUsersTableCreateCompanionBuilder = LocalUsersCompanion Function({
  required String id,
  required String displayName,
  required String role,
  required String language,
  Value<bool> canLeadCrew,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalUsersTableUpdateCompanionBuilder = LocalUsersCompanion Function({
  Value<String> id,
  Value<String> displayName,
  Value<String> role,
  Value<String> language,
  Value<bool> canLeadCrew,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalUsersTableFilterComposer extends Composer<_$AppDatabase, $LocalUsersTable> {
  $$LocalUsersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get canLeadCrew =>
      $composableBuilder(column: $table.canLeadCrew, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalUsersTableOrderingComposer extends Composer<_$AppDatabase, $LocalUsersTable> {
  $$LocalUsersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get canLeadCrew =>
      $composableBuilder(column: $table.canLeadCrew, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalUsersTableAnnotationComposer extends Composer<_$AppDatabase, $LocalUsersTable> {
  $$LocalUsersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<bool> get canLeadCrew =>
      $composableBuilder(column: $table.canLeadCrew, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalUsersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalUsersTable,
          LocalUser,
          $$LocalUsersTableFilterComposer,
          $$LocalUsersTableOrderingComposer,
          $$LocalUsersTableAnnotationComposer,
          $$LocalUsersTableCreateCompanionBuilder,
          $$LocalUsersTableUpdateCompanionBuilder,
          (LocalUser, BaseReferences<_$AppDatabase, $LocalUsersTable, LocalUser>),
          LocalUser,
          PrefetchHooks Function()
        > {
  $$LocalUsersTableTableManager(_$AppDatabase db, $LocalUsersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalUsersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalUsersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalUsersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<bool> canLeadCrew = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalUsersCompanion(
                id: id,
                displayName: displayName,
                role: role,
                language: language,
                canLeadCrew: canLeadCrew,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                required String role,
                required String language,
                Value<bool> canLeadCrew = const Value.absent(),
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalUsersCompanion.insert(
                id: id,
                displayName: displayName,
                role: role,
                language: language,
                canLeadCrew: canLeadCrew,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalUsersTable, LocalUser>(table),
                  BaseReferences<_$AppDatabase, $LocalUsersTable, LocalUser>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalUsersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalUsersTable,
      LocalUser,
      $$LocalUsersTableFilterComposer,
      $$LocalUsersTableOrderingComposer,
      $$LocalUsersTableAnnotationComposer,
      $$LocalUsersTableCreateCompanionBuilder,
      $$LocalUsersTableUpdateCompanionBuilder,
      (LocalUser, BaseReferences<_$AppDatabase, $LocalUsersTable, LocalUser>),
      LocalUser,
      PrefetchHooks Function()
    >;
typedef $$LocalVarietiesTableCreateCompanionBuilder = LocalVarietiesCompanion Function({
  required String id,
  required String name,
  required String color,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalVarietiesTableUpdateCompanionBuilder = LocalVarietiesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> color,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalVarietiesTableFilterComposer extends Composer<_$AppDatabase, $LocalVarietiesTable> {
  $$LocalVarietiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalVarietiesTableOrderingComposer extends Composer<_$AppDatabase, $LocalVarietiesTable> {
  $$LocalVarietiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalVarietiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalVarietiesTable> {
  $$LocalVarietiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalVarietiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalVarietiesTable,
          LocalVariety,
          $$LocalVarietiesTableFilterComposer,
          $$LocalVarietiesTableOrderingComposer,
          $$LocalVarietiesTableAnnotationComposer,
          $$LocalVarietiesTableCreateCompanionBuilder,
          $$LocalVarietiesTableUpdateCompanionBuilder,
          (LocalVariety, BaseReferences<_$AppDatabase, $LocalVarietiesTable, LocalVariety>),
          LocalVariety,
          PrefetchHooks Function()
        > {
  $$LocalVarietiesTableTableManager(_$AppDatabase db, $LocalVarietiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalVarietiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalVarietiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalVarietiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalVarietiesCompanion(
                id: id,
                name: name,
                color: color,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String color,
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalVarietiesCompanion.insert(
                id: id,
                name: name,
                color: color,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalVarietiesTable, LocalVariety>(table),
                  BaseReferences<_$AppDatabase, $LocalVarietiesTable, LocalVariety>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalVarietiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalVarietiesTable,
      LocalVariety,
      $$LocalVarietiesTableFilterComposer,
      $$LocalVarietiesTableOrderingComposer,
      $$LocalVarietiesTableAnnotationComposer,
      $$LocalVarietiesTableCreateCompanionBuilder,
      $$LocalVarietiesTableUpdateCompanionBuilder,
      (LocalVariety, BaseReferences<_$AppDatabase, $LocalVarietiesTable, LocalVariety>),
      LocalVariety,
      PrefetchHooks Function()
    >;
typedef $$LocalPlotsTableCreateCompanionBuilder = LocalPlotsCompanion Function({
  required String id,
  required String name,
  Value<String?> fieldName,
  Value<String?> fieldLabel,
  required String kind,
  required String geometry,
  required double areaM2Calc,
  Value<double?> areaM2Official,
  Value<String?> varietyId,
  Value<String?> rootstock,
  Value<int?> plantingYear,
  Value<double?> rowSpacingM,
  Value<double?> vineSpacingM,
  Value<int?> rowCount,
  Value<double?> rowAzimuthDeg,
  Value<String?> trainingSystem,
  Value<String?> cropEppoCode,
  required String status,
  required DateTime validFrom,
  Value<DateTime?> validTo,
  Value<String?> predecessorId,
  required bool geometryNeedsReview,
  Value<String?> notes,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalPlotsTableUpdateCompanionBuilder = LocalPlotsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> fieldName,
  Value<String?> fieldLabel,
  Value<String> kind,
  Value<String> geometry,
  Value<double> areaM2Calc,
  Value<double?> areaM2Official,
  Value<String?> varietyId,
  Value<String?> rootstock,
  Value<int?> plantingYear,
  Value<double?> rowSpacingM,
  Value<double?> vineSpacingM,
  Value<int?> rowCount,
  Value<double?> rowAzimuthDeg,
  Value<String?> trainingSystem,
  Value<String?> cropEppoCode,
  Value<String> status,
  Value<DateTime> validFrom,
  Value<DateTime?> validTo,
  Value<String?> predecessorId,
  Value<bool> geometryNeedsReview,
  Value<String?> notes,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalPlotsTableFilterComposer extends Composer<_$AppDatabase, $LocalPlotsTable> {
  $$LocalPlotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fieldName =>
      $composableBuilder(column: $table.fieldName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fieldLabel =>
      $composableBuilder(column: $table.fieldLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get geometry =>
      $composableBuilder(column: $table.geometry, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get areaM2Calc =>
      $composableBuilder(column: $table.areaM2Calc, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get areaM2Official =>
      $composableBuilder(column: $table.areaM2Official, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get varietyId =>
      $composableBuilder(column: $table.varietyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rootstock =>
      $composableBuilder(column: $table.rootstock, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get plantingYear =>
      $composableBuilder(column: $table.plantingYear, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get rowSpacingM =>
      $composableBuilder(column: $table.rowSpacingM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get vineSpacingM =>
      $composableBuilder(column: $table.vineSpacingM, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rowCount =>
      $composableBuilder(column: $table.rowCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get rowAzimuthDeg =>
      $composableBuilder(column: $table.rowAzimuthDeg, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get trainingSystem =>
      $composableBuilder(column: $table.trainingSystem, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get predecessorId =>
      $composableBuilder(column: $table.predecessorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get geometryNeedsReview => $composableBuilder(
    column: $table.geometryNeedsReview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalPlotsTableOrderingComposer extends Composer<_$AppDatabase, $LocalPlotsTable> {
  $$LocalPlotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fieldName =>
      $composableBuilder(column: $table.fieldName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fieldLabel =>
      $composableBuilder(column: $table.fieldLabel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get geometry =>
      $composableBuilder(column: $table.geometry, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get areaM2Calc =>
      $composableBuilder(column: $table.areaM2Calc, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get areaM2Official => $composableBuilder(
    column: $table.areaM2Official,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get varietyId =>
      $composableBuilder(column: $table.varietyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rootstock =>
      $composableBuilder(column: $table.rootstock, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get plantingYear =>
      $composableBuilder(column: $table.plantingYear, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get rowSpacingM =>
      $composableBuilder(column: $table.rowSpacingM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get vineSpacingM =>
      $composableBuilder(column: $table.vineSpacingM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rowCount =>
      $composableBuilder(column: $table.rowCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get rowAzimuthDeg => $composableBuilder(
    column: $table.rowAzimuthDeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trainingSystem => $composableBuilder(
    column: $table.trainingSystem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get predecessorId => $composableBuilder(
    column: $table.predecessorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get geometryNeedsReview => $composableBuilder(
    column: $table.geometryNeedsReview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalPlotsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalPlotsTable> {
  $$LocalPlotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get fieldName =>
      $composableBuilder(column: $table.fieldName, builder: (column) => column);

  GeneratedColumn<String> get fieldLabel =>
      $composableBuilder(column: $table.fieldLabel, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get geometry =>
      $composableBuilder(column: $table.geometry, builder: (column) => column);

  GeneratedColumn<double> get areaM2Calc =>
      $composableBuilder(column: $table.areaM2Calc, builder: (column) => column);

  GeneratedColumn<double> get areaM2Official =>
      $composableBuilder(column: $table.areaM2Official, builder: (column) => column);

  GeneratedColumn<String> get varietyId =>
      $composableBuilder(column: $table.varietyId, builder: (column) => column);

  GeneratedColumn<String> get rootstock =>
      $composableBuilder(column: $table.rootstock, builder: (column) => column);

  GeneratedColumn<int> get plantingYear =>
      $composableBuilder(column: $table.plantingYear, builder: (column) => column);

  GeneratedColumn<double> get rowSpacingM =>
      $composableBuilder(column: $table.rowSpacingM, builder: (column) => column);

  GeneratedColumn<double> get vineSpacingM =>
      $composableBuilder(column: $table.vineSpacingM, builder: (column) => column);

  GeneratedColumn<int> get rowCount =>
      $composableBuilder(column: $table.rowCount, builder: (column) => column);

  GeneratedColumn<double> get rowAzimuthDeg =>
      $composableBuilder(column: $table.rowAzimuthDeg, builder: (column) => column);

  GeneratedColumn<String> get trainingSystem =>
      $composableBuilder(column: $table.trainingSystem, builder: (column) => column);

  GeneratedColumn<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<DateTime> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);

  GeneratedColumn<String> get predecessorId =>
      $composableBuilder(column: $table.predecessorId, builder: (column) => column);

  GeneratedColumn<bool> get geometryNeedsReview =>
      $composableBuilder(column: $table.geometryNeedsReview, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalPlotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPlotsTable,
          LocalPlot,
          $$LocalPlotsTableFilterComposer,
          $$LocalPlotsTableOrderingComposer,
          $$LocalPlotsTableAnnotationComposer,
          $$LocalPlotsTableCreateCompanionBuilder,
          $$LocalPlotsTableUpdateCompanionBuilder,
          (LocalPlot, BaseReferences<_$AppDatabase, $LocalPlotsTable, LocalPlot>),
          LocalPlot,
          PrefetchHooks Function()
        > {
  $$LocalPlotsTableTableManager(_$AppDatabase db, $LocalPlotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalPlotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalPlotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPlotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> fieldName = const Value.absent(),
                Value<String?> fieldLabel = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> geometry = const Value.absent(),
                Value<double> areaM2Calc = const Value.absent(),
                Value<double?> areaM2Official = const Value.absent(),
                Value<String?> varietyId = const Value.absent(),
                Value<String?> rootstock = const Value.absent(),
                Value<int?> plantingYear = const Value.absent(),
                Value<double?> rowSpacingM = const Value.absent(),
                Value<double?> vineSpacingM = const Value.absent(),
                Value<int?> rowCount = const Value.absent(),
                Value<double?> rowAzimuthDeg = const Value.absent(),
                Value<String?> trainingSystem = const Value.absent(),
                Value<String?> cropEppoCode = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> validFrom = const Value.absent(),
                Value<DateTime?> validTo = const Value.absent(),
                Value<String?> predecessorId = const Value.absent(),
                Value<bool> geometryNeedsReview = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotsCompanion(
                id: id,
                name: name,
                fieldName: fieldName,
                fieldLabel: fieldLabel,
                kind: kind,
                geometry: geometry,
                areaM2Calc: areaM2Calc,
                areaM2Official: areaM2Official,
                varietyId: varietyId,
                rootstock: rootstock,
                plantingYear: plantingYear,
                rowSpacingM: rowSpacingM,
                vineSpacingM: vineSpacingM,
                rowCount: rowCount,
                rowAzimuthDeg: rowAzimuthDeg,
                trainingSystem: trainingSystem,
                cropEppoCode: cropEppoCode,
                status: status,
                validFrom: validFrom,
                validTo: validTo,
                predecessorId: predecessorId,
                geometryNeedsReview: geometryNeedsReview,
                notes: notes,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> fieldName = const Value.absent(),
                Value<String?> fieldLabel = const Value.absent(),
                required String kind,
                required String geometry,
                required double areaM2Calc,
                Value<double?> areaM2Official = const Value.absent(),
                Value<String?> varietyId = const Value.absent(),
                Value<String?> rootstock = const Value.absent(),
                Value<int?> plantingYear = const Value.absent(),
                Value<double?> rowSpacingM = const Value.absent(),
                Value<double?> vineSpacingM = const Value.absent(),
                Value<int?> rowCount = const Value.absent(),
                Value<double?> rowAzimuthDeg = const Value.absent(),
                Value<String?> trainingSystem = const Value.absent(),
                Value<String?> cropEppoCode = const Value.absent(),
                required String status,
                required DateTime validFrom,
                Value<DateTime?> validTo = const Value.absent(),
                Value<String?> predecessorId = const Value.absent(),
                required bool geometryNeedsReview,
                Value<String?> notes = const Value.absent(),
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotsCompanion.insert(
                id: id,
                name: name,
                fieldName: fieldName,
                fieldLabel: fieldLabel,
                kind: kind,
                geometry: geometry,
                areaM2Calc: areaM2Calc,
                areaM2Official: areaM2Official,
                varietyId: varietyId,
                rootstock: rootstock,
                plantingYear: plantingYear,
                rowSpacingM: rowSpacingM,
                vineSpacingM: vineSpacingM,
                rowCount: rowCount,
                rowAzimuthDeg: rowAzimuthDeg,
                trainingSystem: trainingSystem,
                cropEppoCode: cropEppoCode,
                status: status,
                validFrom: validFrom,
                validTo: validTo,
                predecessorId: predecessorId,
                geometryNeedsReview: geometryNeedsReview,
                notes: notes,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPlotsTable, LocalPlot>(table),
                  BaseReferences<_$AppDatabase, $LocalPlotsTable, LocalPlot>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPlotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPlotsTable,
      LocalPlot,
      $$LocalPlotsTableFilterComposer,
      $$LocalPlotsTableOrderingComposer,
      $$LocalPlotsTableAnnotationComposer,
      $$LocalPlotsTableCreateCompanionBuilder,
      $$LocalPlotsTableUpdateCompanionBuilder,
      (LocalPlot, BaseReferences<_$AppDatabase, $LocalPlotsTable, LocalPlot>),
      LocalPlot,
      PrefetchHooks Function()
    >;
typedef $$LocalPlotParcelsTableCreateCompanionBuilder = LocalPlotParcelsCompanion Function({
  required String id,
  required String plotId,
  Value<String?> cadastralParcelId,
  required String districtNumber,
  required String district,
  required int flur,
  required String parcelNumber,
  Value<double?> parcelAreaM2,
  required double shareM2,
  Value<String?> siteName,
  Value<String?> siteNumber,
  Value<bool?> owned,
  Value<bool?> cooperativeDelivery,
  Value<String?> geometry,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalPlotParcelsTableUpdateCompanionBuilder = LocalPlotParcelsCompanion Function({
  Value<String> id,
  Value<String> plotId,
  Value<String?> cadastralParcelId,
  Value<String> districtNumber,
  Value<String> district,
  Value<int> flur,
  Value<String> parcelNumber,
  Value<double?> parcelAreaM2,
  Value<double> shareM2,
  Value<String?> siteName,
  Value<String?> siteNumber,
  Value<bool?> owned,
  Value<bool?> cooperativeDelivery,
  Value<String?> geometry,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalPlotParcelsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPlotParcelsTable> {
  $$LocalPlotParcelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cadastralParcelId => $composableBuilder(
    column: $table.cadastralParcelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get districtNumber =>
      $composableBuilder(column: $table.districtNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get district =>
      $composableBuilder(column: $table.district, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get flur =>
      $composableBuilder(column: $table.flur, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get parcelNumber =>
      $composableBuilder(column: $table.parcelNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get parcelAreaM2 =>
      $composableBuilder(column: $table.parcelAreaM2, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get shareM2 =>
      $composableBuilder(column: $table.shareM2, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get siteNumber =>
      $composableBuilder(column: $table.siteNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get owned =>
      $composableBuilder(column: $table.owned, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get cooperativeDelivery => $composableBuilder(
    column: $table.cooperativeDelivery,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get geometry =>
      $composableBuilder(column: $table.geometry, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalPlotParcelsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPlotParcelsTable> {
  $$LocalPlotParcelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cadastralParcelId => $composableBuilder(
    column: $table.cadastralParcelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get districtNumber => $composableBuilder(
    column: $table.districtNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get district =>
      $composableBuilder(column: $table.district, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get flur =>
      $composableBuilder(column: $table.flur, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get parcelNumber =>
      $composableBuilder(column: $table.parcelNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get parcelAreaM2 =>
      $composableBuilder(column: $table.parcelAreaM2, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get shareM2 =>
      $composableBuilder(column: $table.shareM2, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get siteNumber =>
      $composableBuilder(column: $table.siteNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get owned =>
      $composableBuilder(column: $table.owned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get cooperativeDelivery => $composableBuilder(
    column: $table.cooperativeDelivery,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get geometry =>
      $composableBuilder(column: $table.geometry, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalPlotParcelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPlotParcelsTable> {
  $$LocalPlotParcelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => column);

  GeneratedColumn<String> get cadastralParcelId =>
      $composableBuilder(column: $table.cadastralParcelId, builder: (column) => column);

  GeneratedColumn<String> get districtNumber =>
      $composableBuilder(column: $table.districtNumber, builder: (column) => column);

  GeneratedColumn<String> get district =>
      $composableBuilder(column: $table.district, builder: (column) => column);

  GeneratedColumn<int> get flur =>
      $composableBuilder(column: $table.flur, builder: (column) => column);

  GeneratedColumn<String> get parcelNumber =>
      $composableBuilder(column: $table.parcelNumber, builder: (column) => column);

  GeneratedColumn<double> get parcelAreaM2 =>
      $composableBuilder(column: $table.parcelAreaM2, builder: (column) => column);

  GeneratedColumn<double> get shareM2 =>
      $composableBuilder(column: $table.shareM2, builder: (column) => column);

  GeneratedColumn<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => column);

  GeneratedColumn<String> get siteNumber =>
      $composableBuilder(column: $table.siteNumber, builder: (column) => column);

  GeneratedColumn<bool> get owned =>
      $composableBuilder(column: $table.owned, builder: (column) => column);

  GeneratedColumn<bool> get cooperativeDelivery =>
      $composableBuilder(column: $table.cooperativeDelivery, builder: (column) => column);

  GeneratedColumn<String> get geometry =>
      $composableBuilder(column: $table.geometry, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalPlotParcelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPlotParcelsTable,
          LocalPlotParcel,
          $$LocalPlotParcelsTableFilterComposer,
          $$LocalPlotParcelsTableOrderingComposer,
          $$LocalPlotParcelsTableAnnotationComposer,
          $$LocalPlotParcelsTableCreateCompanionBuilder,
          $$LocalPlotParcelsTableUpdateCompanionBuilder,
          (LocalPlotParcel, BaseReferences<_$AppDatabase, $LocalPlotParcelsTable, LocalPlotParcel>),
          LocalPlotParcel,
          PrefetchHooks Function()
        > {
  $$LocalPlotParcelsTableTableManager(_$AppDatabase db, $LocalPlotParcelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPlotParcelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPlotParcelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPlotParcelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> plotId = const Value.absent(),
                Value<String?> cadastralParcelId = const Value.absent(),
                Value<String> districtNumber = const Value.absent(),
                Value<String> district = const Value.absent(),
                Value<int> flur = const Value.absent(),
                Value<String> parcelNumber = const Value.absent(),
                Value<double?> parcelAreaM2 = const Value.absent(),
                Value<double> shareM2 = const Value.absent(),
                Value<String?> siteName = const Value.absent(),
                Value<String?> siteNumber = const Value.absent(),
                Value<bool?> owned = const Value.absent(),
                Value<bool?> cooperativeDelivery = const Value.absent(),
                Value<String?> geometry = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotParcelsCompanion(
                id: id,
                plotId: plotId,
                cadastralParcelId: cadastralParcelId,
                districtNumber: districtNumber,
                district: district,
                flur: flur,
                parcelNumber: parcelNumber,
                parcelAreaM2: parcelAreaM2,
                shareM2: shareM2,
                siteName: siteName,
                siteNumber: siteNumber,
                owned: owned,
                cooperativeDelivery: cooperativeDelivery,
                geometry: geometry,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String plotId,
                Value<String?> cadastralParcelId = const Value.absent(),
                required String districtNumber,
                required String district,
                required int flur,
                required String parcelNumber,
                Value<double?> parcelAreaM2 = const Value.absent(),
                required double shareM2,
                Value<String?> siteName = const Value.absent(),
                Value<String?> siteNumber = const Value.absent(),
                Value<bool?> owned = const Value.absent(),
                Value<bool?> cooperativeDelivery = const Value.absent(),
                Value<String?> geometry = const Value.absent(),
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotParcelsCompanion.insert(
                id: id,
                plotId: plotId,
                cadastralParcelId: cadastralParcelId,
                districtNumber: districtNumber,
                district: district,
                flur: flur,
                parcelNumber: parcelNumber,
                parcelAreaM2: parcelAreaM2,
                shareM2: shareM2,
                siteName: siteName,
                siteNumber: siteNumber,
                owned: owned,
                cooperativeDelivery: cooperativeDelivery,
                geometry: geometry,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPlotParcelsTable, LocalPlotParcel>(table),
                  BaseReferences<_$AppDatabase, $LocalPlotParcelsTable, LocalPlotParcel>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPlotParcelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPlotParcelsTable,
      LocalPlotParcel,
      $$LocalPlotParcelsTableFilterComposer,
      $$LocalPlotParcelsTableOrderingComposer,
      $$LocalPlotParcelsTableAnnotationComposer,
      $$LocalPlotParcelsTableCreateCompanionBuilder,
      $$LocalPlotParcelsTableUpdateCompanionBuilder,
      (LocalPlotParcel, BaseReferences<_$AppDatabase, $LocalPlotParcelsTable, LocalPlotParcel>),
      LocalPlotParcel,
      PrefetchHooks Function()
    >;
typedef $$LocalPlotCropsTableCreateCompanionBuilder = LocalPlotCropsCompanion Function({
  required String id,
  required String plotId,
  required int season,
  required String cropEppoCode,
  required String cropName,
  Value<String?> notes,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalPlotCropsTableUpdateCompanionBuilder = LocalPlotCropsCompanion Function({
  Value<String> id,
  Value<String> plotId,
  Value<int> season,
  Value<String> cropEppoCode,
  Value<String> cropName,
  Value<String?> notes,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalPlotCropsTableFilterComposer extends Composer<_$AppDatabase, $LocalPlotCropsTable> {
  $$LocalPlotCropsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get season =>
      $composableBuilder(column: $table.season, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cropName =>
      $composableBuilder(column: $table.cropName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalPlotCropsTableOrderingComposer extends Composer<_$AppDatabase, $LocalPlotCropsTable> {
  $$LocalPlotCropsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get season =>
      $composableBuilder(column: $table.season, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cropName =>
      $composableBuilder(column: $table.cropName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalPlotCropsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPlotCropsTable> {
  $$LocalPlotCropsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => column);

  GeneratedColumn<int> get season =>
      $composableBuilder(column: $table.season, builder: (column) => column);

  GeneratedColumn<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => column);

  GeneratedColumn<String> get cropName =>
      $composableBuilder(column: $table.cropName, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalPlotCropsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPlotCropsTable,
          LocalPlotCrop,
          $$LocalPlotCropsTableFilterComposer,
          $$LocalPlotCropsTableOrderingComposer,
          $$LocalPlotCropsTableAnnotationComposer,
          $$LocalPlotCropsTableCreateCompanionBuilder,
          $$LocalPlotCropsTableUpdateCompanionBuilder,
          (LocalPlotCrop, BaseReferences<_$AppDatabase, $LocalPlotCropsTable, LocalPlotCrop>),
          LocalPlotCrop,
          PrefetchHooks Function()
        > {
  $$LocalPlotCropsTableTableManager(_$AppDatabase db, $LocalPlotCropsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPlotCropsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPlotCropsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPlotCropsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> plotId = const Value.absent(),
                Value<int> season = const Value.absent(),
                Value<String> cropEppoCode = const Value.absent(),
                Value<String> cropName = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotCropsCompanion(
                id: id,
                plotId: plotId,
                season: season,
                cropEppoCode: cropEppoCode,
                cropName: cropName,
                notes: notes,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String plotId,
                required int season,
                required String cropEppoCode,
                required String cropName,
                Value<String?> notes = const Value.absent(),
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotCropsCompanion.insert(
                id: id,
                plotId: plotId,
                season: season,
                cropEppoCode: cropEppoCode,
                cropName: cropName,
                notes: notes,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPlotCropsTable, LocalPlotCrop>(table),
                  BaseReferences<_$AppDatabase, $LocalPlotCropsTable, LocalPlotCrop>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPlotCropsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPlotCropsTable,
      LocalPlotCrop,
      $$LocalPlotCropsTableFilterComposer,
      $$LocalPlotCropsTableOrderingComposer,
      $$LocalPlotCropsTableAnnotationComposer,
      $$LocalPlotCropsTableCreateCompanionBuilder,
      $$LocalPlotCropsTableUpdateCompanionBuilder,
      (LocalPlotCrop, BaseReferences<_$AppDatabase, $LocalPlotCropsTable, LocalPlotCrop>),
      LocalPlotCrop,
      PrefetchHooks Function()
    >;
typedef $$LocalPlotGroupsTableCreateCompanionBuilder = LocalPlotGroupsCompanion Function({
  required String id,
  required String name,
  required String color,
  required String plotIds,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalPlotGroupsTableUpdateCompanionBuilder = LocalPlotGroupsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> color,
  Value<String> plotIds,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalPlotGroupsTableFilterComposer extends Composer<_$AppDatabase, $LocalPlotGroupsTable> {
  $$LocalPlotGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotIds =>
      $composableBuilder(column: $table.plotIds, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalPlotGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPlotGroupsTable> {
  $$LocalPlotGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plotIds =>
      $composableBuilder(column: $table.plotIds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalPlotGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPlotGroupsTable> {
  $$LocalPlotGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get plotIds =>
      $composableBuilder(column: $table.plotIds, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalPlotGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPlotGroupsTable,
          LocalPlotGroup,
          $$LocalPlotGroupsTableFilterComposer,
          $$LocalPlotGroupsTableOrderingComposer,
          $$LocalPlotGroupsTableAnnotationComposer,
          $$LocalPlotGroupsTableCreateCompanionBuilder,
          $$LocalPlotGroupsTableUpdateCompanionBuilder,
          (LocalPlotGroup, BaseReferences<_$AppDatabase, $LocalPlotGroupsTable, LocalPlotGroup>),
          LocalPlotGroup,
          PrefetchHooks Function()
        > {
  $$LocalPlotGroupsTableTableManager(_$AppDatabase db, $LocalPlotGroupsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPlotGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPlotGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPlotGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<String> plotIds = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotGroupsCompanion(
                id: id,
                name: name,
                color: color,
                plotIds: plotIds,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String color,
                required String plotIds,
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalPlotGroupsCompanion.insert(
                id: id,
                name: name,
                color: color,
                plotIds: plotIds,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPlotGroupsTable, LocalPlotGroup>(table),
                  BaseReferences<_$AppDatabase, $LocalPlotGroupsTable, LocalPlotGroup>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPlotGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPlotGroupsTable,
      LocalPlotGroup,
      $$LocalPlotGroupsTableFilterComposer,
      $$LocalPlotGroupsTableOrderingComposer,
      $$LocalPlotGroupsTableAnnotationComposer,
      $$LocalPlotGroupsTableCreateCompanionBuilder,
      $$LocalPlotGroupsTableUpdateCompanionBuilder,
      (LocalPlotGroup, BaseReferences<_$AppDatabase, $LocalPlotGroupsTable, LocalPlotGroup>),
      LocalPlotGroup,
      PrefetchHooks Function()
    >;
typedef $$LocalProductsTableCreateCompanionBuilder = LocalProductsCompanion Function({
  required String id,
  required String kind,
  required String name,
  Value<String?> registrationNumber,
  required String unit,
  Value<String?> approvalStatus,
  Value<DateTime?> authorizedUntil,
  Value<DateTime?> useBy,
  required String data,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalProductsTableUpdateCompanionBuilder = LocalProductsCompanion Function({
  Value<String> id,
  Value<String> kind,
  Value<String> name,
  Value<String?> registrationNumber,
  Value<String> unit,
  Value<String?> approvalStatus,
  Value<DateTime?> authorizedUntil,
  Value<DateTime?> useBy,
  Value<String> data,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalProductsTableFilterComposer extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get registrationNumber => $composableBuilder(
    column: $table.registrationNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get approvalStatus =>
      $composableBuilder(column: $table.approvalStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get authorizedUntil => $composableBuilder(
    column: $table.authorizedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get useBy =>
      $composableBuilder(column: $table.useBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalProductsTableOrderingComposer extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get registrationNumber => $composableBuilder(
    column: $table.registrationNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get approvalStatus => $composableBuilder(
    column: $table.approvalStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get authorizedUntil => $composableBuilder(
    column: $table.authorizedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get useBy =>
      $composableBuilder(column: $table.useBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalProductsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get registrationNumber =>
      $composableBuilder(column: $table.registrationNumber, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get approvalStatus =>
      $composableBuilder(column: $table.approvalStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get authorizedUntil =>
      $composableBuilder(column: $table.authorizedUntil, builder: (column) => column);

  GeneratedColumn<DateTime> get useBy =>
      $composableBuilder(column: $table.useBy, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalProductsTable,
          LocalProduct,
          $$LocalProductsTableFilterComposer,
          $$LocalProductsTableOrderingComposer,
          $$LocalProductsTableAnnotationComposer,
          $$LocalProductsTableCreateCompanionBuilder,
          $$LocalProductsTableUpdateCompanionBuilder,
          (LocalProduct, BaseReferences<_$AppDatabase, $LocalProductsTable, LocalProduct>),
          LocalProduct,
          PrefetchHooks Function()
        > {
  $$LocalProductsTableTableManager(_$AppDatabase db, $LocalProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> registrationNumber = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String?> approvalStatus = const Value.absent(),
                Value<DateTime?> authorizedUntil = const Value.absent(),
                Value<DateTime?> useBy = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProductsCompanion(
                id: id,
                kind: kind,
                name: name,
                registrationNumber: registrationNumber,
                unit: unit,
                approvalStatus: approvalStatus,
                authorizedUntil: authorizedUntil,
                useBy: useBy,
                data: data,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String name,
                Value<String?> registrationNumber = const Value.absent(),
                required String unit,
                Value<String?> approvalStatus = const Value.absent(),
                Value<DateTime?> authorizedUntil = const Value.absent(),
                Value<DateTime?> useBy = const Value.absent(),
                required String data,
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalProductsCompanion.insert(
                id: id,
                kind: kind,
                name: name,
                registrationNumber: registrationNumber,
                unit: unit,
                approvalStatus: approvalStatus,
                authorizedUntil: authorizedUntil,
                useBy: useBy,
                data: data,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalProductsTable, LocalProduct>(table),
                  BaseReferences<_$AppDatabase, $LocalProductsTable, LocalProduct>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalProductsTable,
      LocalProduct,
      $$LocalProductsTableFilterComposer,
      $$LocalProductsTableOrderingComposer,
      $$LocalProductsTableAnnotationComposer,
      $$LocalProductsTableCreateCompanionBuilder,
      $$LocalProductsTableUpdateCompanionBuilder,
      (LocalProduct, BaseReferences<_$AppDatabase, $LocalProductsTable, LocalProduct>),
      LocalProduct,
      PrefetchHooks Function()
    >;
typedef $$LocalStockMovementsTableCreateCompanionBuilder = LocalStockMovementsCompanion Function({
  required String id,
  required String productId,
  required String kind,
  required double quantity,
  Value<int?> packageCount,
  Value<double?> packageSize,
  Value<double?> unitPrice,
  Value<double?> countedQuantity,
  required DateTime ts,
  Value<String?> notes,
  Value<String?> sprayApplicationId,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$LocalStockMovementsTableUpdateCompanionBuilder = LocalStockMovementsCompanion Function({
  Value<String> id,
  Value<String> productId,
  Value<String> kind,
  Value<double> quantity,
  Value<int?> packageCount,
  Value<double?> packageSize,
  Value<double?> unitPrice,
  Value<double?> countedQuantity,
  Value<DateTime> ts,
  Value<String?> notes,
  Value<String?> sprayApplicationId,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$LocalStockMovementsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalStockMovementsTable> {
  $$LocalStockMovementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get packageCount =>
      $composableBuilder(column: $table.packageCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get packageSize =>
      $composableBuilder(column: $table.packageSize, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get countedQuantity => $composableBuilder(
    column: $table.countedQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sprayApplicationId => $composableBuilder(
    column: $table.sprayApplicationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalStockMovementsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalStockMovementsTable> {
  $$LocalStockMovementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get packageCount =>
      $composableBuilder(column: $table.packageCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get packageSize =>
      $composableBuilder(column: $table.packageSize, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get countedQuantity => $composableBuilder(
    column: $table.countedQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sprayApplicationId => $composableBuilder(
    column: $table.sprayApplicationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalStockMovementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalStockMovementsTable> {
  $$LocalStockMovementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get packageCount =>
      $composableBuilder(column: $table.packageCount, builder: (column) => column);

  GeneratedColumn<double> get packageSize =>
      $composableBuilder(column: $table.packageSize, builder: (column) => column);

  GeneratedColumn<double> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => column);

  GeneratedColumn<double> get countedQuantity =>
      $composableBuilder(column: $table.countedQuantity, builder: (column) => column);

  GeneratedColumn<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get sprayApplicationId =>
      $composableBuilder(column: $table.sprayApplicationId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalStockMovementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalStockMovementsTable,
          LocalStockMovement,
          $$LocalStockMovementsTableFilterComposer,
          $$LocalStockMovementsTableOrderingComposer,
          $$LocalStockMovementsTableAnnotationComposer,
          $$LocalStockMovementsTableCreateCompanionBuilder,
          $$LocalStockMovementsTableUpdateCompanionBuilder,
          (
            LocalStockMovement,
            BaseReferences<_$AppDatabase, $LocalStockMovementsTable, LocalStockMovement>,
          ),
          LocalStockMovement,
          PrefetchHooks Function()
        > {
  $$LocalStockMovementsTableTableManager(_$AppDatabase db, $LocalStockMovementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalStockMovementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalStockMovementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalStockMovementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<int?> packageCount = const Value.absent(),
                Value<double?> packageSize = const Value.absent(),
                Value<double?> unitPrice = const Value.absent(),
                Value<double?> countedQuantity = const Value.absent(),
                Value<DateTime> ts = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> sprayApplicationId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalStockMovementsCompanion(
                id: id,
                productId: productId,
                kind: kind,
                quantity: quantity,
                packageCount: packageCount,
                packageSize: packageSize,
                unitPrice: unitPrice,
                countedQuantity: countedQuantity,
                ts: ts,
                notes: notes,
                sprayApplicationId: sprayApplicationId,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String kind,
                required double quantity,
                Value<int?> packageCount = const Value.absent(),
                Value<double?> packageSize = const Value.absent(),
                Value<double?> unitPrice = const Value.absent(),
                Value<double?> countedQuantity = const Value.absent(),
                required DateTime ts,
                Value<String?> notes = const Value.absent(),
                Value<String?> sprayApplicationId = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalStockMovementsCompanion.insert(
                id: id,
                productId: productId,
                kind: kind,
                quantity: quantity,
                packageCount: packageCount,
                packageSize: packageSize,
                unitPrice: unitPrice,
                countedQuantity: countedQuantity,
                ts: ts,
                notes: notes,
                sprayApplicationId: sprayApplicationId,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalStockMovementsTable, LocalStockMovement>(table),
                  BaseReferences<_$AppDatabase, $LocalStockMovementsTable, LocalStockMovement>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalStockMovementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalStockMovementsTable,
      LocalStockMovement,
      $$LocalStockMovementsTableFilterComposer,
      $$LocalStockMovementsTableOrderingComposer,
      $$LocalStockMovementsTableAnnotationComposer,
      $$LocalStockMovementsTableCreateCompanionBuilder,
      $$LocalStockMovementsTableUpdateCompanionBuilder,
      (
        LocalStockMovement,
        BaseReferences<_$AppDatabase, $LocalStockMovementsTable, LocalStockMovement>,
      ),
      LocalStockMovement,
      PrefetchHooks Function()
    >;
typedef $$LocalSprayPlansTableCreateCompanionBuilder = LocalSprayPlansCompanion Function({
  required String id,
  required DateTime plannedDate,
  required String status,
  required String data,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalSprayPlansTableUpdateCompanionBuilder = LocalSprayPlansCompanion Function({
  Value<String> id,
  Value<DateTime> plannedDate,
  Value<String> status,
  Value<String> data,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalSprayPlansTableFilterComposer extends Composer<_$AppDatabase, $LocalSprayPlansTable> {
  $$LocalSprayPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get plannedDate =>
      $composableBuilder(column: $table.plannedDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalSprayPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSprayPlansTable> {
  $$LocalSprayPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get plannedDate =>
      $composableBuilder(column: $table.plannedDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalSprayPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSprayPlansTable> {
  $$LocalSprayPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get plannedDate =>
      $composableBuilder(column: $table.plannedDate, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalSprayPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSprayPlansTable,
          LocalSprayPlan,
          $$LocalSprayPlansTableFilterComposer,
          $$LocalSprayPlansTableOrderingComposer,
          $$LocalSprayPlansTableAnnotationComposer,
          $$LocalSprayPlansTableCreateCompanionBuilder,
          $$LocalSprayPlansTableUpdateCompanionBuilder,
          (LocalSprayPlan, BaseReferences<_$AppDatabase, $LocalSprayPlansTable, LocalSprayPlan>),
          LocalSprayPlan,
          PrefetchHooks Function()
        > {
  $$LocalSprayPlansTableTableManager(_$AppDatabase db, $LocalSprayPlansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSprayPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSprayPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSprayPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> plannedDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayPlansCompanion(
                id: id,
                plannedDate: plannedDate,
                status: status,
                data: data,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime plannedDate,
                required String status,
                required String data,
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayPlansCompanion.insert(
                id: id,
                plannedDate: plannedDate,
                status: status,
                data: data,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSprayPlansTable, LocalSprayPlan>(table),
                  BaseReferences<_$AppDatabase, $LocalSprayPlansTable, LocalSprayPlan>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSprayPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSprayPlansTable,
      LocalSprayPlan,
      $$LocalSprayPlansTableFilterComposer,
      $$LocalSprayPlansTableOrderingComposer,
      $$LocalSprayPlansTableAnnotationComposer,
      $$LocalSprayPlansTableCreateCompanionBuilder,
      $$LocalSprayPlansTableUpdateCompanionBuilder,
      (LocalSprayPlan, BaseReferences<_$AppDatabase, $LocalSprayPlansTable, LocalSprayPlan>),
      LocalSprayPlan,
      PrefetchHooks Function()
    >;
typedef $$LocalSprayPlanItemsTableCreateCompanionBuilder = LocalSprayPlanItemsCompanion Function({
  required String id,
  required String planId,
  required String productId,
  required double dosePerHa,
  required int position,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalSprayPlanItemsTableUpdateCompanionBuilder = LocalSprayPlanItemsCompanion Function({
  Value<String> id,
  Value<String> planId,
  Value<String> productId,
  Value<double> dosePerHa,
  Value<int> position,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalSprayPlanItemsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSprayPlanItemsTable> {
  $$LocalSprayPlanItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get dosePerHa =>
      $composableBuilder(column: $table.dosePerHa, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalSprayPlanItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSprayPlanItemsTable> {
  $$LocalSprayPlanItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get dosePerHa =>
      $composableBuilder(column: $table.dosePerHa, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalSprayPlanItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSprayPlanItemsTable> {
  $$LocalSprayPlanItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<double> get dosePerHa =>
      $composableBuilder(column: $table.dosePerHa, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalSprayPlanItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSprayPlanItemsTable,
          LocalSprayPlanItem,
          $$LocalSprayPlanItemsTableFilterComposer,
          $$LocalSprayPlanItemsTableOrderingComposer,
          $$LocalSprayPlanItemsTableAnnotationComposer,
          $$LocalSprayPlanItemsTableCreateCompanionBuilder,
          $$LocalSprayPlanItemsTableUpdateCompanionBuilder,
          (
            LocalSprayPlanItem,
            BaseReferences<_$AppDatabase, $LocalSprayPlanItemsTable, LocalSprayPlanItem>,
          ),
          LocalSprayPlanItem,
          PrefetchHooks Function()
        > {
  $$LocalSprayPlanItemsTableTableManager(_$AppDatabase db, $LocalSprayPlanItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSprayPlanItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSprayPlanItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSprayPlanItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<double> dosePerHa = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayPlanItemsCompanion(
                id: id,
                planId: planId,
                productId: productId,
                dosePerHa: dosePerHa,
                position: position,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String planId,
                required String productId,
                required double dosePerHa,
                required int position,
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayPlanItemsCompanion.insert(
                id: id,
                planId: planId,
                productId: productId,
                dosePerHa: dosePerHa,
                position: position,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSprayPlanItemsTable, LocalSprayPlanItem>(table),
                  BaseReferences<_$AppDatabase, $LocalSprayPlanItemsTable, LocalSprayPlanItem>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSprayPlanItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSprayPlanItemsTable,
      LocalSprayPlanItem,
      $$LocalSprayPlanItemsTableFilterComposer,
      $$LocalSprayPlanItemsTableOrderingComposer,
      $$LocalSprayPlanItemsTableAnnotationComposer,
      $$LocalSprayPlanItemsTableCreateCompanionBuilder,
      $$LocalSprayPlanItemsTableUpdateCompanionBuilder,
      (
        LocalSprayPlanItem,
        BaseReferences<_$AppDatabase, $LocalSprayPlanItemsTable, LocalSprayPlanItem>,
      ),
      LocalSprayPlanItem,
      PrefetchHooks Function()
    >;
typedef $$LocalSprayApplicationsTableCreateCompanionBuilder =
    LocalSprayApplicationsCompanion Function({
      required String id,
      Value<String?> planId,
      required String applicatorUserId,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      required String bbchStage,
      Value<double?> waterLPerHa,
      Value<double?> plantHeightCm,
      Value<String?> target,
      Value<String?> weatherNote,
      Value<String?> notes,
      required DateTime createdAt,
      required String createdBy,
      Value<String?> deviceId,
      Value<String?> correctsId,
      Value<bool> isReversal,
      Value<int?> serverSeq,
      required RowSyncState syncState,
      Value<String?> rejectReason,
      Value<int> rowid,
    });
typedef $$LocalSprayApplicationsTableUpdateCompanionBuilder =
    LocalSprayApplicationsCompanion Function({
      Value<String> id,
      Value<String?> planId,
      Value<String> applicatorUserId,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<String> bbchStage,
      Value<double?> waterLPerHa,
      Value<double?> plantHeightCm,
      Value<String?> target,
      Value<String?> weatherNote,
      Value<String?> notes,
      Value<DateTime> createdAt,
      Value<String> createdBy,
      Value<String?> deviceId,
      Value<String?> correctsId,
      Value<bool> isReversal,
      Value<int?> serverSeq,
      Value<RowSyncState> syncState,
      Value<String?> rejectReason,
      Value<int> rowid,
    });

class $$LocalSprayApplicationsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationsTable> {
  $$LocalSprayApplicationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get applicatorUserId => $composableBuilder(
    column: $table.applicatorUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bbchStage =>
      $composableBuilder(column: $table.bbchStage, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get waterLPerHa =>
      $composableBuilder(column: $table.waterLPerHa, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get plantHeightCm =>
      $composableBuilder(column: $table.plantHeightCm, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get weatherNote =>
      $composableBuilder(column: $table.weatherNote, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalSprayApplicationsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationsTable> {
  $$LocalSprayApplicationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get applicatorUserId => $composableBuilder(
    column: $table.applicatorUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bbchStage =>
      $composableBuilder(column: $table.bbchStage, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get waterLPerHa =>
      $composableBuilder(column: $table.waterLPerHa, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get plantHeightCm => $composableBuilder(
    column: $table.plantHeightCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get weatherNote =>
      $composableBuilder(column: $table.weatherNote, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalSprayApplicationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationsTable> {
  $$LocalSprayApplicationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<String> get applicatorUserId =>
      $composableBuilder(column: $table.applicatorUserId, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<String> get bbchStage =>
      $composableBuilder(column: $table.bbchStage, builder: (column) => column);

  GeneratedColumn<double> get waterLPerHa =>
      $composableBuilder(column: $table.waterLPerHa, builder: (column) => column);

  GeneratedColumn<double> get plantHeightCm =>
      $composableBuilder(column: $table.plantHeightCm, builder: (column) => column);

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<String> get weatherNote =>
      $composableBuilder(column: $table.weatherNote, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalSprayApplicationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSprayApplicationsTable,
          LocalSprayApplication,
          $$LocalSprayApplicationsTableFilterComposer,
          $$LocalSprayApplicationsTableOrderingComposer,
          $$LocalSprayApplicationsTableAnnotationComposer,
          $$LocalSprayApplicationsTableCreateCompanionBuilder,
          $$LocalSprayApplicationsTableUpdateCompanionBuilder,
          (
            LocalSprayApplication,
            BaseReferences<_$AppDatabase, $LocalSprayApplicationsTable, LocalSprayApplication>,
          ),
          LocalSprayApplication,
          PrefetchHooks Function()
        > {
  $$LocalSprayApplicationsTableTableManager(_$AppDatabase db, $LocalSprayApplicationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSprayApplicationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSprayApplicationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSprayApplicationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> planId = const Value.absent(),
                Value<String> applicatorUserId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<String> bbchStage = const Value.absent(),
                Value<double?> waterLPerHa = const Value.absent(),
                Value<double?> plantHeightCm = const Value.absent(),
                Value<String?> target = const Value.absent(),
                Value<String?> weatherNote = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayApplicationsCompanion(
                id: id,
                planId: planId,
                applicatorUserId: applicatorUserId,
                startedAt: startedAt,
                endedAt: endedAt,
                bbchStage: bbchStage,
                waterLPerHa: waterLPerHa,
                plantHeightCm: plantHeightCm,
                target: target,
                weatherNote: weatherNote,
                notes: notes,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> planId = const Value.absent(),
                required String applicatorUserId,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                required String bbchStage,
                Value<double?> waterLPerHa = const Value.absent(),
                Value<double?> plantHeightCm = const Value.absent(),
                Value<String?> target = const Value.absent(),
                Value<String?> weatherNote = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayApplicationsCompanion.insert(
                id: id,
                planId: planId,
                applicatorUserId: applicatorUserId,
                startedAt: startedAt,
                endedAt: endedAt,
                bbchStage: bbchStage,
                waterLPerHa: waterLPerHa,
                plantHeightCm: plantHeightCm,
                target: target,
                weatherNote: weatherNote,
                notes: notes,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSprayApplicationsTable, LocalSprayApplication>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalSprayApplicationsTable,
                    LocalSprayApplication
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSprayApplicationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSprayApplicationsTable,
      LocalSprayApplication,
      $$LocalSprayApplicationsTableFilterComposer,
      $$LocalSprayApplicationsTableOrderingComposer,
      $$LocalSprayApplicationsTableAnnotationComposer,
      $$LocalSprayApplicationsTableCreateCompanionBuilder,
      $$LocalSprayApplicationsTableUpdateCompanionBuilder,
      (
        LocalSprayApplication,
        BaseReferences<_$AppDatabase, $LocalSprayApplicationsTable, LocalSprayApplication>,
      ),
      LocalSprayApplication,
      PrefetchHooks Function()
    >;
typedef $$LocalSprayApplicationPlotsTableCreateCompanionBuilder =
    LocalSprayApplicationPlotsCompanion Function({
      required String id,
      required String applicationId,
      required String plotId,
      required double treatedAreaM2,
      required String cropEppoCode,
      Value<int> rowid,
    });
typedef $$LocalSprayApplicationPlotsTableUpdateCompanionBuilder =
    LocalSprayApplicationPlotsCompanion Function({
      Value<String> id,
      Value<String> applicationId,
      Value<String> plotId,
      Value<double> treatedAreaM2,
      Value<String> cropEppoCode,
      Value<int> rowid,
    });

class $$LocalSprayApplicationPlotsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationPlotsTable> {
  $$LocalSprayApplicationPlotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get applicationId =>
      $composableBuilder(column: $table.applicationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get treatedAreaM2 =>
      $composableBuilder(column: $table.treatedAreaM2, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => ColumnFilters(column));
}

class $$LocalSprayApplicationPlotsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationPlotsTable> {
  $$LocalSprayApplicationPlotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get applicationId => $composableBuilder(
    column: $table.applicationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get treatedAreaM2 => $composableBuilder(
    column: $table.treatedAreaM2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => ColumnOrderings(column));
}

class $$LocalSprayApplicationPlotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationPlotsTable> {
  $$LocalSprayApplicationPlotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get applicationId =>
      $composableBuilder(column: $table.applicationId, builder: (column) => column);

  GeneratedColumn<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => column);

  GeneratedColumn<double> get treatedAreaM2 =>
      $composableBuilder(column: $table.treatedAreaM2, builder: (column) => column);

  GeneratedColumn<String> get cropEppoCode =>
      $composableBuilder(column: $table.cropEppoCode, builder: (column) => column);
}

class $$LocalSprayApplicationPlotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSprayApplicationPlotsTable,
          LocalSprayApplicationPlot,
          $$LocalSprayApplicationPlotsTableFilterComposer,
          $$LocalSprayApplicationPlotsTableOrderingComposer,
          $$LocalSprayApplicationPlotsTableAnnotationComposer,
          $$LocalSprayApplicationPlotsTableCreateCompanionBuilder,
          $$LocalSprayApplicationPlotsTableUpdateCompanionBuilder,
          (
            LocalSprayApplicationPlot,
            BaseReferences<
              _$AppDatabase,
              $LocalSprayApplicationPlotsTable,
              LocalSprayApplicationPlot
            >,
          ),
          LocalSprayApplicationPlot,
          PrefetchHooks Function()
        > {
  $$LocalSprayApplicationPlotsTableTableManager(
    _$AppDatabase db,
    $LocalSprayApplicationPlotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSprayApplicationPlotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSprayApplicationPlotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSprayApplicationPlotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> applicationId = const Value.absent(),
                Value<String> plotId = const Value.absent(),
                Value<double> treatedAreaM2 = const Value.absent(),
                Value<String> cropEppoCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayApplicationPlotsCompanion(
                id: id,
                applicationId: applicationId,
                plotId: plotId,
                treatedAreaM2: treatedAreaM2,
                cropEppoCode: cropEppoCode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String applicationId,
                required String plotId,
                required double treatedAreaM2,
                required String cropEppoCode,
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayApplicationPlotsCompanion.insert(
                id: id,
                applicationId: applicationId,
                plotId: plotId,
                treatedAreaM2: treatedAreaM2,
                cropEppoCode: cropEppoCode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSprayApplicationPlotsTable, LocalSprayApplicationPlot>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalSprayApplicationPlotsTable,
                    LocalSprayApplicationPlot
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSprayApplicationPlotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSprayApplicationPlotsTable,
      LocalSprayApplicationPlot,
      $$LocalSprayApplicationPlotsTableFilterComposer,
      $$LocalSprayApplicationPlotsTableOrderingComposer,
      $$LocalSprayApplicationPlotsTableAnnotationComposer,
      $$LocalSprayApplicationPlotsTableCreateCompanionBuilder,
      $$LocalSprayApplicationPlotsTableUpdateCompanionBuilder,
      (
        LocalSprayApplicationPlot,
        BaseReferences<_$AppDatabase, $LocalSprayApplicationPlotsTable, LocalSprayApplicationPlot>,
      ),
      LocalSprayApplicationPlot,
      PrefetchHooks Function()
    >;
typedef $$LocalSprayApplicationItemsTableCreateCompanionBuilder =
    LocalSprayApplicationItemsCompanion Function({
      required String id,
      required String applicationId,
      required String productId,
      required double dosePerHa,
      required double totalQuantity,
      Value<String?> productName,
      Value<String?> registrationNumber,
      Value<int> rowid,
    });
typedef $$LocalSprayApplicationItemsTableUpdateCompanionBuilder =
    LocalSprayApplicationItemsCompanion Function({
      Value<String> id,
      Value<String> applicationId,
      Value<String> productId,
      Value<double> dosePerHa,
      Value<double> totalQuantity,
      Value<String?> productName,
      Value<String?> registrationNumber,
      Value<int> rowid,
    });

class $$LocalSprayApplicationItemsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationItemsTable> {
  $$LocalSprayApplicationItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get applicationId =>
      $composableBuilder(column: $table.applicationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get dosePerHa =>
      $composableBuilder(column: $table.dosePerHa, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get totalQuantity =>
      $composableBuilder(column: $table.totalQuantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get productName =>
      $composableBuilder(column: $table.productName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get registrationNumber => $composableBuilder(
    column: $table.registrationNumber,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalSprayApplicationItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationItemsTable> {
  $$LocalSprayApplicationItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get applicationId => $composableBuilder(
    column: $table.applicationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get dosePerHa =>
      $composableBuilder(column: $table.dosePerHa, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get totalQuantity => $composableBuilder(
    column: $table.totalQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productName =>
      $composableBuilder(column: $table.productName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get registrationNumber => $composableBuilder(
    column: $table.registrationNumber,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalSprayApplicationItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSprayApplicationItemsTable> {
  $$LocalSprayApplicationItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get applicationId =>
      $composableBuilder(column: $table.applicationId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<double> get dosePerHa =>
      $composableBuilder(column: $table.dosePerHa, builder: (column) => column);

  GeneratedColumn<double> get totalQuantity =>
      $composableBuilder(column: $table.totalQuantity, builder: (column) => column);

  GeneratedColumn<String> get productName =>
      $composableBuilder(column: $table.productName, builder: (column) => column);

  GeneratedColumn<String> get registrationNumber =>
      $composableBuilder(column: $table.registrationNumber, builder: (column) => column);
}

class $$LocalSprayApplicationItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSprayApplicationItemsTable,
          LocalSprayApplicationItem,
          $$LocalSprayApplicationItemsTableFilterComposer,
          $$LocalSprayApplicationItemsTableOrderingComposer,
          $$LocalSprayApplicationItemsTableAnnotationComposer,
          $$LocalSprayApplicationItemsTableCreateCompanionBuilder,
          $$LocalSprayApplicationItemsTableUpdateCompanionBuilder,
          (
            LocalSprayApplicationItem,
            BaseReferences<
              _$AppDatabase,
              $LocalSprayApplicationItemsTable,
              LocalSprayApplicationItem
            >,
          ),
          LocalSprayApplicationItem,
          PrefetchHooks Function()
        > {
  $$LocalSprayApplicationItemsTableTableManager(
    _$AppDatabase db,
    $LocalSprayApplicationItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSprayApplicationItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSprayApplicationItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSprayApplicationItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> applicationId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<double> dosePerHa = const Value.absent(),
                Value<double> totalQuantity = const Value.absent(),
                Value<String?> productName = const Value.absent(),
                Value<String?> registrationNumber = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayApplicationItemsCompanion(
                id: id,
                applicationId: applicationId,
                productId: productId,
                dosePerHa: dosePerHa,
                totalQuantity: totalQuantity,
                productName: productName,
                registrationNumber: registrationNumber,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String applicationId,
                required String productId,
                required double dosePerHa,
                required double totalQuantity,
                Value<String?> productName = const Value.absent(),
                Value<String?> registrationNumber = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSprayApplicationItemsCompanion.insert(
                id: id,
                applicationId: applicationId,
                productId: productId,
                dosePerHa: dosePerHa,
                totalQuantity: totalQuantity,
                productName: productName,
                registrationNumber: registrationNumber,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSprayApplicationItemsTable, LocalSprayApplicationItem>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalSprayApplicationItemsTable,
                    LocalSprayApplicationItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSprayApplicationItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSprayApplicationItemsTable,
      LocalSprayApplicationItem,
      $$LocalSprayApplicationItemsTableFilterComposer,
      $$LocalSprayApplicationItemsTableOrderingComposer,
      $$LocalSprayApplicationItemsTableAnnotationComposer,
      $$LocalSprayApplicationItemsTableCreateCompanionBuilder,
      $$LocalSprayApplicationItemsTableUpdateCompanionBuilder,
      (
        LocalSprayApplicationItem,
        BaseReferences<_$AppDatabase, $LocalSprayApplicationItemsTable, LocalSprayApplicationItem>,
      ),
      LocalSprayApplicationItem,
      PrefetchHooks Function()
    >;
typedef $$LocalWorkTypesTableCreateCompanionBuilder = LocalWorkTypesCompanion Function({
  required String id,
  Value<String?> key,
  required String nameL10n,
  required String category,
  required bool countsArea,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalWorkTypesTableUpdateCompanionBuilder = LocalWorkTypesCompanion Function({
  Value<String> id,
  Value<String?> key,
  Value<String> nameL10n,
  Value<String> category,
  Value<bool> countsArea,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalWorkTypesTableFilterComposer extends Composer<_$AppDatabase, $LocalWorkTypesTable> {
  $$LocalWorkTypesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nameL10n =>
      $composableBuilder(column: $table.nameL10n, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get countsArea =>
      $composableBuilder(column: $table.countsArea, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalWorkTypesTableOrderingComposer extends Composer<_$AppDatabase, $LocalWorkTypesTable> {
  $$LocalWorkTypesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nameL10n =>
      $composableBuilder(column: $table.nameL10n, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get countsArea =>
      $composableBuilder(column: $table.countsArea, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalWorkTypesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalWorkTypesTable> {
  $$LocalWorkTypesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get nameL10n =>
      $composableBuilder(column: $table.nameL10n, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get countsArea =>
      $composableBuilder(column: $table.countsArea, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalWorkTypesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalWorkTypesTable,
          LocalWorkType,
          $$LocalWorkTypesTableFilterComposer,
          $$LocalWorkTypesTableOrderingComposer,
          $$LocalWorkTypesTableAnnotationComposer,
          $$LocalWorkTypesTableCreateCompanionBuilder,
          $$LocalWorkTypesTableUpdateCompanionBuilder,
          (LocalWorkType, BaseReferences<_$AppDatabase, $LocalWorkTypesTable, LocalWorkType>),
          LocalWorkType,
          PrefetchHooks Function()
        > {
  $$LocalWorkTypesTableTableManager(_$AppDatabase db, $LocalWorkTypesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalWorkTypesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalWorkTypesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalWorkTypesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> key = const Value.absent(),
                Value<String> nameL10n = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> countsArea = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalWorkTypesCompanion(
                id: id,
                key: key,
                nameL10n: nameL10n,
                category: category,
                countsArea: countsArea,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> key = const Value.absent(),
                required String nameL10n,
                required String category,
                required bool countsArea,
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalWorkTypesCompanion.insert(
                id: id,
                key: key,
                nameL10n: nameL10n,
                category: category,
                countsArea: countsArea,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalWorkTypesTable, LocalWorkType>(table),
                  BaseReferences<_$AppDatabase, $LocalWorkTypesTable, LocalWorkType>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalWorkTypesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalWorkTypesTable,
      LocalWorkType,
      $$LocalWorkTypesTableFilterComposer,
      $$LocalWorkTypesTableOrderingComposer,
      $$LocalWorkTypesTableAnnotationComposer,
      $$LocalWorkTypesTableCreateCompanionBuilder,
      $$LocalWorkTypesTableUpdateCompanionBuilder,
      (LocalWorkType, BaseReferences<_$AppDatabase, $LocalWorkTypesTable, LocalWorkType>),
      LocalWorkType,
      PrefetchHooks Function()
    >;
typedef $$LocalMachinesTableCreateCompanionBuilder = LocalMachinesCompanion Function({
  required String id,
  required String name,
  Value<String?> kind,
  Value<double?> hourMeterStart,
  Value<String?> notes,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalMachinesTableUpdateCompanionBuilder = LocalMachinesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> kind,
  Value<double?> hourMeterStart,
  Value<String?> notes,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalMachinesTableFilterComposer extends Composer<_$AppDatabase, $LocalMachinesTable> {
  $$LocalMachinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get hourMeterStart =>
      $composableBuilder(column: $table.hourMeterStart, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalMachinesTableOrderingComposer extends Composer<_$AppDatabase, $LocalMachinesTable> {
  $$LocalMachinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get hourMeterStart => $composableBuilder(
    column: $table.hourMeterStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalMachinesTableAnnotationComposer extends Composer<_$AppDatabase, $LocalMachinesTable> {
  $$LocalMachinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get hourMeterStart =>
      $composableBuilder(column: $table.hourMeterStart, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalMachinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMachinesTable,
          LocalMachine,
          $$LocalMachinesTableFilterComposer,
          $$LocalMachinesTableOrderingComposer,
          $$LocalMachinesTableAnnotationComposer,
          $$LocalMachinesTableCreateCompanionBuilder,
          $$LocalMachinesTableUpdateCompanionBuilder,
          (LocalMachine, BaseReferences<_$AppDatabase, $LocalMachinesTable, LocalMachine>),
          LocalMachine,
          PrefetchHooks Function()
        > {
  $$LocalMachinesTableTableManager(_$AppDatabase db, $LocalMachinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalMachinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMachinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMachinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> kind = const Value.absent(),
                Value<double?> hourMeterStart = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMachinesCompanion(
                id: id,
                name: name,
                kind: kind,
                hourMeterStart: hourMeterStart,
                notes: notes,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> kind = const Value.absent(),
                Value<double?> hourMeterStart = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalMachinesCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                hourMeterStart: hourMeterStart,
                notes: notes,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMachinesTable, LocalMachine>(table),
                  BaseReferences<_$AppDatabase, $LocalMachinesTable, LocalMachine>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalMachinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMachinesTable,
      LocalMachine,
      $$LocalMachinesTableFilterComposer,
      $$LocalMachinesTableOrderingComposer,
      $$LocalMachinesTableAnnotationComposer,
      $$LocalMachinesTableCreateCompanionBuilder,
      $$LocalMachinesTableUpdateCompanionBuilder,
      (LocalMachine, BaseReferences<_$AppDatabase, $LocalMachinesTable, LocalMachine>),
      LocalMachine,
      PrefetchHooks Function()
    >;
typedef $$LocalWorkSessionsTableCreateCompanionBuilder = LocalWorkSessionsCompanion Function({
  required String id,
  required String crewUserIds,
  Value<int> helpers,
  required String workTypeId,
  Value<String?> machineId,
  Value<String?> implementId,
  Value<String?> taskId,
  required DateTime startedAt,
  required DateTime endedAt,
  required String source,
  Value<String?> note,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$LocalWorkSessionsTableUpdateCompanionBuilder = LocalWorkSessionsCompanion Function({
  Value<String> id,
  Value<String> crewUserIds,
  Value<int> helpers,
  Value<String> workTypeId,
  Value<String?> machineId,
  Value<String?> implementId,
  Value<String?> taskId,
  Value<DateTime> startedAt,
  Value<DateTime> endedAt,
  Value<String> source,
  Value<String?> note,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$LocalWorkSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalWorkSessionsTable> {
  $$LocalWorkSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get crewUserIds =>
      $composableBuilder(column: $table.crewUserIds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get helpers =>
      $composableBuilder(column: $table.helpers, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get workTypeId =>
      $composableBuilder(column: $table.workTypeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get implementId =>
      $composableBuilder(column: $table.implementId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalWorkSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalWorkSessionsTable> {
  $$LocalWorkSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get crewUserIds =>
      $composableBuilder(column: $table.crewUserIds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get helpers =>
      $composableBuilder(column: $table.helpers, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get workTypeId =>
      $composableBuilder(column: $table.workTypeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get implementId =>
      $composableBuilder(column: $table.implementId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalWorkSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalWorkSessionsTable> {
  $$LocalWorkSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get crewUserIds =>
      $composableBuilder(column: $table.crewUserIds, builder: (column) => column);

  GeneratedColumn<int> get helpers =>
      $composableBuilder(column: $table.helpers, builder: (column) => column);

  GeneratedColumn<String> get workTypeId =>
      $composableBuilder(column: $table.workTypeId, builder: (column) => column);

  GeneratedColumn<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => column);

  GeneratedColumn<String> get implementId =>
      $composableBuilder(column: $table.implementId, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalWorkSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalWorkSessionsTable,
          LocalWorkSession,
          $$LocalWorkSessionsTableFilterComposer,
          $$LocalWorkSessionsTableOrderingComposer,
          $$LocalWorkSessionsTableAnnotationComposer,
          $$LocalWorkSessionsTableCreateCompanionBuilder,
          $$LocalWorkSessionsTableUpdateCompanionBuilder,
          (
            LocalWorkSession,
            BaseReferences<_$AppDatabase, $LocalWorkSessionsTable, LocalWorkSession>,
          ),
          LocalWorkSession,
          PrefetchHooks Function()
        > {
  $$LocalWorkSessionsTableTableManager(_$AppDatabase db, $LocalWorkSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalWorkSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalWorkSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalWorkSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> crewUserIds = const Value.absent(),
                Value<int> helpers = const Value.absent(),
                Value<String> workTypeId = const Value.absent(),
                Value<String?> machineId = const Value.absent(),
                Value<String?> implementId = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime> endedAt = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalWorkSessionsCompanion(
                id: id,
                crewUserIds: crewUserIds,
                helpers: helpers,
                workTypeId: workTypeId,
                machineId: machineId,
                implementId: implementId,
                taskId: taskId,
                startedAt: startedAt,
                endedAt: endedAt,
                source: source,
                note: note,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String crewUserIds,
                Value<int> helpers = const Value.absent(),
                required String workTypeId,
                Value<String?> machineId = const Value.absent(),
                Value<String?> implementId = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                required DateTime startedAt,
                required DateTime endedAt,
                required String source,
                Value<String?> note = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalWorkSessionsCompanion.insert(
                id: id,
                crewUserIds: crewUserIds,
                helpers: helpers,
                workTypeId: workTypeId,
                machineId: machineId,
                implementId: implementId,
                taskId: taskId,
                startedAt: startedAt,
                endedAt: endedAt,
                source: source,
                note: note,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalWorkSessionsTable, LocalWorkSession>(table),
                  BaseReferences<_$AppDatabase, $LocalWorkSessionsTable, LocalWorkSession>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalWorkSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalWorkSessionsTable,
      LocalWorkSession,
      $$LocalWorkSessionsTableFilterComposer,
      $$LocalWorkSessionsTableOrderingComposer,
      $$LocalWorkSessionsTableAnnotationComposer,
      $$LocalWorkSessionsTableCreateCompanionBuilder,
      $$LocalWorkSessionsTableUpdateCompanionBuilder,
      (LocalWorkSession, BaseReferences<_$AppDatabase, $LocalWorkSessionsTable, LocalWorkSession>),
      LocalWorkSession,
      PrefetchHooks Function()
    >;
typedef $$LocalWorkRecordsTableCreateCompanionBuilder = LocalWorkRecordsCompanion Function({
  required String id,
  required String sessionId,
  required String userId,
  Value<String?> plotId,
  required DateTime startedAt,
  required DateTime endedAt,
  Value<double?> workedAreaM2,
  Value<int?> workedRows,
  Value<double?> workedSharePct,
  Value<int?> fieldTimeS,
  Value<int> transitTimeS,
  Value<int> rowid,
});
typedef $$LocalWorkRecordsTableUpdateCompanionBuilder = LocalWorkRecordsCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<String> userId,
  Value<String?> plotId,
  Value<DateTime> startedAt,
  Value<DateTime> endedAt,
  Value<double?> workedAreaM2,
  Value<int?> workedRows,
  Value<double?> workedSharePct,
  Value<int?> fieldTimeS,
  Value<int> transitTimeS,
  Value<int> rowid,
});

class $$LocalWorkRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalWorkRecordsTable> {
  $$LocalWorkRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get workedAreaM2 =>
      $composableBuilder(column: $table.workedAreaM2, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get workedRows =>
      $composableBuilder(column: $table.workedRows, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get workedSharePct =>
      $composableBuilder(column: $table.workedSharePct, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fieldTimeS =>
      $composableBuilder(column: $table.fieldTimeS, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get transitTimeS =>
      $composableBuilder(column: $table.transitTimeS, builder: (column) => ColumnFilters(column));
}

class $$LocalWorkRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalWorkRecordsTable> {
  $$LocalWorkRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get workedAreaM2 =>
      $composableBuilder(column: $table.workedAreaM2, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get workedRows =>
      $composableBuilder(column: $table.workedRows, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get workedSharePct => $composableBuilder(
    column: $table.workedSharePct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fieldTimeS =>
      $composableBuilder(column: $table.fieldTimeS, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get transitTimeS =>
      $composableBuilder(column: $table.transitTimeS, builder: (column) => ColumnOrderings(column));
}

class $$LocalWorkRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalWorkRecordsTable> {
  $$LocalWorkRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<double> get workedAreaM2 =>
      $composableBuilder(column: $table.workedAreaM2, builder: (column) => column);

  GeneratedColumn<int> get workedRows =>
      $composableBuilder(column: $table.workedRows, builder: (column) => column);

  GeneratedColumn<double> get workedSharePct =>
      $composableBuilder(column: $table.workedSharePct, builder: (column) => column);

  GeneratedColumn<int> get fieldTimeS =>
      $composableBuilder(column: $table.fieldTimeS, builder: (column) => column);

  GeneratedColumn<int> get transitTimeS =>
      $composableBuilder(column: $table.transitTimeS, builder: (column) => column);
}

class $$LocalWorkRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalWorkRecordsTable,
          LocalWorkRecord,
          $$LocalWorkRecordsTableFilterComposer,
          $$LocalWorkRecordsTableOrderingComposer,
          $$LocalWorkRecordsTableAnnotationComposer,
          $$LocalWorkRecordsTableCreateCompanionBuilder,
          $$LocalWorkRecordsTableUpdateCompanionBuilder,
          (LocalWorkRecord, BaseReferences<_$AppDatabase, $LocalWorkRecordsTable, LocalWorkRecord>),
          LocalWorkRecord,
          PrefetchHooks Function()
        > {
  $$LocalWorkRecordsTableTableManager(_$AppDatabase db, $LocalWorkRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalWorkRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalWorkRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalWorkRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> plotId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime> endedAt = const Value.absent(),
                Value<double?> workedAreaM2 = const Value.absent(),
                Value<int?> workedRows = const Value.absent(),
                Value<double?> workedSharePct = const Value.absent(),
                Value<int?> fieldTimeS = const Value.absent(),
                Value<int> transitTimeS = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalWorkRecordsCompanion(
                id: id,
                sessionId: sessionId,
                userId: userId,
                plotId: plotId,
                startedAt: startedAt,
                endedAt: endedAt,
                workedAreaM2: workedAreaM2,
                workedRows: workedRows,
                workedSharePct: workedSharePct,
                fieldTimeS: fieldTimeS,
                transitTimeS: transitTimeS,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String userId,
                Value<String?> plotId = const Value.absent(),
                required DateTime startedAt,
                required DateTime endedAt,
                Value<double?> workedAreaM2 = const Value.absent(),
                Value<int?> workedRows = const Value.absent(),
                Value<double?> workedSharePct = const Value.absent(),
                Value<int?> fieldTimeS = const Value.absent(),
                Value<int> transitTimeS = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalWorkRecordsCompanion.insert(
                id: id,
                sessionId: sessionId,
                userId: userId,
                plotId: plotId,
                startedAt: startedAt,
                endedAt: endedAt,
                workedAreaM2: workedAreaM2,
                workedRows: workedRows,
                workedSharePct: workedSharePct,
                fieldTimeS: fieldTimeS,
                transitTimeS: transitTimeS,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalWorkRecordsTable, LocalWorkRecord>(table),
                  BaseReferences<_$AppDatabase, $LocalWorkRecordsTable, LocalWorkRecord>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalWorkRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalWorkRecordsTable,
      LocalWorkRecord,
      $$LocalWorkRecordsTableFilterComposer,
      $$LocalWorkRecordsTableOrderingComposer,
      $$LocalWorkRecordsTableAnnotationComposer,
      $$LocalWorkRecordsTableCreateCompanionBuilder,
      $$LocalWorkRecordsTableUpdateCompanionBuilder,
      (LocalWorkRecord, BaseReferences<_$AppDatabase, $LocalWorkRecordsTable, LocalWorkRecord>),
      LocalWorkRecord,
      PrefetchHooks Function()
    >;
typedef $$LocalTasksTableCreateCompanionBuilder = LocalTasksCompanion Function({
  required String id,
  Value<String?> title,
  required String workTypeId,
  required String plotIds,
  Value<DateTime?> dueDate,
  required String priority,
  required String assignedUserIds,
  Value<String?> notes,
  Value<String?> sprayPlanId,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalTasksTableUpdateCompanionBuilder = LocalTasksCompanion Function({
  Value<String> id,
  Value<String?> title,
  Value<String> workTypeId,
  Value<String> plotIds,
  Value<DateTime?> dueDate,
  Value<String> priority,
  Value<String> assignedUserIds,
  Value<String?> notes,
  Value<String?> sprayPlanId,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalTasksTableFilterComposer extends Composer<_$AppDatabase, $LocalTasksTable> {
  $$LocalTasksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get workTypeId =>
      $composableBuilder(column: $table.workTypeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotIds =>
      $composableBuilder(column: $table.plotIds, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get assignedUserIds => $composableBuilder(
    column: $table.assignedUserIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sprayPlanId =>
      $composableBuilder(column: $table.sprayPlanId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalTasksTableOrderingComposer extends Composer<_$AppDatabase, $LocalTasksTable> {
  $$LocalTasksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get workTypeId =>
      $composableBuilder(column: $table.workTypeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plotIds =>
      $composableBuilder(column: $table.plotIds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assignedUserIds => $composableBuilder(
    column: $table.assignedUserIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sprayPlanId =>
      $composableBuilder(column: $table.sprayPlanId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalTasksTableAnnotationComposer extends Composer<_$AppDatabase, $LocalTasksTable> {
  $$LocalTasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get workTypeId =>
      $composableBuilder(column: $table.workTypeId, builder: (column) => column);

  GeneratedColumn<String> get plotIds =>
      $composableBuilder(column: $table.plotIds, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<String> get assignedUserIds =>
      $composableBuilder(column: $table.assignedUserIds, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get sprayPlanId =>
      $composableBuilder(column: $table.sprayPlanId, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalTasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalTasksTable,
          LocalTask,
          $$LocalTasksTableFilterComposer,
          $$LocalTasksTableOrderingComposer,
          $$LocalTasksTableAnnotationComposer,
          $$LocalTasksTableCreateCompanionBuilder,
          $$LocalTasksTableUpdateCompanionBuilder,
          (LocalTask, BaseReferences<_$AppDatabase, $LocalTasksTable, LocalTask>),
          LocalTask,
          PrefetchHooks Function()
        > {
  $$LocalTasksTableTableManager(_$AppDatabase db, $LocalTasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalTasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalTasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String> workTypeId = const Value.absent(),
                Value<String> plotIds = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<String> assignedUserIds = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> sprayPlanId = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalTasksCompanion(
                id: id,
                title: title,
                workTypeId: workTypeId,
                plotIds: plotIds,
                dueDate: dueDate,
                priority: priority,
                assignedUserIds: assignedUserIds,
                notes: notes,
                sprayPlanId: sprayPlanId,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> title = const Value.absent(),
                required String workTypeId,
                required String plotIds,
                Value<DateTime?> dueDate = const Value.absent(),
                required String priority,
                required String assignedUserIds,
                Value<String?> notes = const Value.absent(),
                Value<String?> sprayPlanId = const Value.absent(),
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalTasksCompanion.insert(
                id: id,
                title: title,
                workTypeId: workTypeId,
                plotIds: plotIds,
                dueDate: dueDate,
                priority: priority,
                assignedUserIds: assignedUserIds,
                notes: notes,
                sprayPlanId: sprayPlanId,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalTasksTable, LocalTask>(table),
                  BaseReferences<_$AppDatabase, $LocalTasksTable, LocalTask>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalTasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalTasksTable,
      LocalTask,
      $$LocalTasksTableFilterComposer,
      $$LocalTasksTableOrderingComposer,
      $$LocalTasksTableAnnotationComposer,
      $$LocalTasksTableCreateCompanionBuilder,
      $$LocalTasksTableUpdateCompanionBuilder,
      (LocalTask, BaseReferences<_$AppDatabase, $LocalTasksTable, LocalTask>),
      LocalTask,
      PrefetchHooks Function()
    >;
typedef $$LocalTaskEventsTableCreateCompanionBuilder = LocalTaskEventsCompanion Function({
  required String id,
  required String taskId,
  required String kind,
  Value<String?> plotId,
  required DateTime ts,
  Value<String?> eventText,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$LocalTaskEventsTableUpdateCompanionBuilder = LocalTaskEventsCompanion Function({
  Value<String> id,
  Value<String> taskId,
  Value<String> kind,
  Value<String?> plotId,
  Value<DateTime> ts,
  Value<String?> eventText,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$LocalTaskEventsTableFilterComposer extends Composer<_$AppDatabase, $LocalTaskEventsTable> {
  $$LocalTaskEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalTaskEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalTaskEventsTable> {
  $$LocalTaskEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalTaskEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalTaskEventsTable> {
  $$LocalTaskEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => column);

  GeneratedColumn<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => column);

  GeneratedColumn<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalTaskEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalTaskEventsTable,
          LocalTaskEvent,
          $$LocalTaskEventsTableFilterComposer,
          $$LocalTaskEventsTableOrderingComposer,
          $$LocalTaskEventsTableAnnotationComposer,
          $$LocalTaskEventsTableCreateCompanionBuilder,
          $$LocalTaskEventsTableUpdateCompanionBuilder,
          (LocalTaskEvent, BaseReferences<_$AppDatabase, $LocalTaskEventsTable, LocalTaskEvent>),
          LocalTaskEvent,
          PrefetchHooks Function()
        > {
  $$LocalTaskEventsTableTableManager(_$AppDatabase db, $LocalTaskEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTaskEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTaskEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTaskEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> plotId = const Value.absent(),
                Value<DateTime> ts = const Value.absent(),
                Value<String?> eventText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalTaskEventsCompanion(
                id: id,
                taskId: taskId,
                kind: kind,
                plotId: plotId,
                ts: ts,
                eventText: eventText,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String taskId,
                required String kind,
                Value<String?> plotId = const Value.absent(),
                required DateTime ts,
                Value<String?> eventText = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalTaskEventsCompanion.insert(
                id: id,
                taskId: taskId,
                kind: kind,
                plotId: plotId,
                ts: ts,
                eventText: eventText,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalTaskEventsTable, LocalTaskEvent>(table),
                  BaseReferences<_$AppDatabase, $LocalTaskEventsTable, LocalTaskEvent>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalTaskEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalTaskEventsTable,
      LocalTaskEvent,
      $$LocalTaskEventsTableFilterComposer,
      $$LocalTaskEventsTableOrderingComposer,
      $$LocalTaskEventsTableAnnotationComposer,
      $$LocalTaskEventsTableCreateCompanionBuilder,
      $$LocalTaskEventsTableUpdateCompanionBuilder,
      (LocalTaskEvent, BaseReferences<_$AppDatabase, $LocalTaskEventsTable, LocalTaskEvent>),
      LocalTaskEvent,
      PrefetchHooks Function()
    >;
typedef $$LocalTrackPointsTableCreateCompanionBuilder = LocalTrackPointsCompanion Function({
  Value<int> id,
  required String sessionId,
  required DateTime ts,
  required double lat,
  required double lon,
  required double accuracyM,
  Value<double?> speedMps,
});
typedef $$LocalTrackPointsTableUpdateCompanionBuilder = LocalTrackPointsCompanion Function({
  Value<int> id,
  Value<String> sessionId,
  Value<DateTime> ts,
  Value<double> lat,
  Value<double> lon,
  Value<double> accuracyM,
  Value<double?> speedMps,
});

class $$LocalTrackPointsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalTrackPointsTable> {
  $$LocalTrackPointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get speedMps =>
      $composableBuilder(column: $table.speedMps, builder: (column) => ColumnFilters(column));
}

class $$LocalTrackPointsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalTrackPointsTable> {
  $$LocalTrackPointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get speedMps =>
      $composableBuilder(column: $table.speedMps, builder: (column) => ColumnOrderings(column));
}

class $$LocalTrackPointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalTrackPointsTable> {
  $$LocalTrackPointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => column);

  GeneratedColumn<double> get speedMps =>
      $composableBuilder(column: $table.speedMps, builder: (column) => column);
}

class $$LocalTrackPointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalTrackPointsTable,
          LocalTrackPoint,
          $$LocalTrackPointsTableFilterComposer,
          $$LocalTrackPointsTableOrderingComposer,
          $$LocalTrackPointsTableAnnotationComposer,
          $$LocalTrackPointsTableCreateCompanionBuilder,
          $$LocalTrackPointsTableUpdateCompanionBuilder,
          (LocalTrackPoint, BaseReferences<_$AppDatabase, $LocalTrackPointsTable, LocalTrackPoint>),
          LocalTrackPoint,
          PrefetchHooks Function()
        > {
  $$LocalTrackPointsTableTableManager(_$AppDatabase db, $LocalTrackPointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTrackPointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTrackPointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTrackPointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<DateTime> ts = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<double> accuracyM = const Value.absent(),
                Value<double?> speedMps = const Value.absent(),
              }) => LocalTrackPointsCompanion(
                id: id,
                sessionId: sessionId,
                ts: ts,
                lat: lat,
                lon: lon,
                accuracyM: accuracyM,
                speedMps: speedMps,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sessionId,
                required DateTime ts,
                required double lat,
                required double lon,
                required double accuracyM,
                Value<double?> speedMps = const Value.absent(),
              }) => LocalTrackPointsCompanion.insert(
                id: id,
                sessionId: sessionId,
                ts: ts,
                lat: lat,
                lon: lon,
                accuracyM: accuracyM,
                speedMps: speedMps,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalTrackPointsTable, LocalTrackPoint>(table),
                  BaseReferences<_$AppDatabase, $LocalTrackPointsTable, LocalTrackPoint>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalTrackPointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalTrackPointsTable,
      LocalTrackPoint,
      $$LocalTrackPointsTableFilterComposer,
      $$LocalTrackPointsTableOrderingComposer,
      $$LocalTrackPointsTableAnnotationComposer,
      $$LocalTrackPointsTableCreateCompanionBuilder,
      $$LocalTrackPointsTableUpdateCompanionBuilder,
      (LocalTrackPoint, BaseReferences<_$AppDatabase, $LocalTrackPointsTable, LocalTrackPoint>),
      LocalTrackPoint,
      PrefetchHooks Function()
    >;
typedef $$LocalAlertSubtypesTableCreateCompanionBuilder = LocalAlertSubtypesCompanion Function({
  required String id,
  required String category,
  required String nameL10n,
  required int sortOrder,
  required bool active,
  required int version,
  required int serverSeq,
  Value<int> rowid,
});
typedef $$LocalAlertSubtypesTableUpdateCompanionBuilder = LocalAlertSubtypesCompanion Function({
  Value<String> id,
  Value<String> category,
  Value<String> nameL10n,
  Value<int> sortOrder,
  Value<bool> active,
  Value<int> version,
  Value<int> serverSeq,
  Value<int> rowid,
});

class $$LocalAlertSubtypesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalAlertSubtypesTable> {
  $$LocalAlertSubtypesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nameL10n =>
      $composableBuilder(column: $table.nameL10n, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalAlertSubtypesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalAlertSubtypesTable> {
  $$LocalAlertSubtypesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nameL10n =>
      $composableBuilder(column: $table.nameL10n, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalAlertSubtypesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalAlertSubtypesTable> {
  $$LocalAlertSubtypesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get nameL10n =>
      $composableBuilder(column: $table.nameL10n, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalAlertSubtypesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAlertSubtypesTable,
          LocalAlertSubtype,
          $$LocalAlertSubtypesTableFilterComposer,
          $$LocalAlertSubtypesTableOrderingComposer,
          $$LocalAlertSubtypesTableAnnotationComposer,
          $$LocalAlertSubtypesTableCreateCompanionBuilder,
          $$LocalAlertSubtypesTableUpdateCompanionBuilder,
          (
            LocalAlertSubtype,
            BaseReferences<_$AppDatabase, $LocalAlertSubtypesTable, LocalAlertSubtype>,
          ),
          LocalAlertSubtype,
          PrefetchHooks Function()
        > {
  $$LocalAlertSubtypesTableTableManager(_$AppDatabase db, $LocalAlertSubtypesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAlertSubtypesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAlertSubtypesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAlertSubtypesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> nameL10n = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertSubtypesCompanion(
                id: id,
                category: category,
                nameL10n: nameL10n,
                sortOrder: sortOrder,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String category,
                required String nameL10n,
                required int sortOrder,
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertSubtypesCompanion.insert(
                id: id,
                category: category,
                nameL10n: nameL10n,
                sortOrder: sortOrder,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAlertSubtypesTable, LocalAlertSubtype>(table),
                  BaseReferences<_$AppDatabase, $LocalAlertSubtypesTable, LocalAlertSubtype>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAlertSubtypesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAlertSubtypesTable,
      LocalAlertSubtype,
      $$LocalAlertSubtypesTableFilterComposer,
      $$LocalAlertSubtypesTableOrderingComposer,
      $$LocalAlertSubtypesTableAnnotationComposer,
      $$LocalAlertSubtypesTableCreateCompanionBuilder,
      $$LocalAlertSubtypesTableUpdateCompanionBuilder,
      (
        LocalAlertSubtype,
        BaseReferences<_$AppDatabase, $LocalAlertSubtypesTable, LocalAlertSubtype>,
      ),
      LocalAlertSubtype,
      PrefetchHooks Function()
    >;
typedef $$LocalAlertsTableCreateCompanionBuilder = LocalAlertsCompanion Function({
  required String id,
  required DateTime ts,
  Value<double?> lat,
  Value<double?> lon,
  Value<String?> plotId,
  required String category,
  Value<String?> subtypeId,
  Value<String?> subtypeText,
  Value<int?> severity,
  Value<double?> incidencePct,
  Value<String?> description,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$LocalAlertsTableUpdateCompanionBuilder = LocalAlertsCompanion Function({
  Value<String> id,
  Value<DateTime> ts,
  Value<double?> lat,
  Value<double?> lon,
  Value<String?> plotId,
  Value<String> category,
  Value<String?> subtypeId,
  Value<String?> subtypeText,
  Value<int?> severity,
  Value<double?> incidencePct,
  Value<String?> description,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$LocalAlertsTableFilterComposer extends Composer<_$AppDatabase, $LocalAlertsTable> {
  $$LocalAlertsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subtypeId =>
      $composableBuilder(column: $table.subtypeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subtypeText =>
      $composableBuilder(column: $table.subtypeText, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get incidencePct =>
      $composableBuilder(column: $table.incidencePct, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalAlertsTableOrderingComposer extends Composer<_$AppDatabase, $LocalAlertsTable> {
  $$LocalAlertsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subtypeId =>
      $composableBuilder(column: $table.subtypeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subtypeText =>
      $composableBuilder(column: $table.subtypeText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get incidencePct =>
      $composableBuilder(column: $table.incidencePct, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalAlertsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalAlertsTable> {
  $$LocalAlertsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<String> get plotId =>
      $composableBuilder(column: $table.plotId, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get subtypeId =>
      $composableBuilder(column: $table.subtypeId, builder: (column) => column);

  GeneratedColumn<String> get subtypeText =>
      $composableBuilder(column: $table.subtypeText, builder: (column) => column);

  GeneratedColumn<int> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<double> get incidencePct =>
      $composableBuilder(column: $table.incidencePct, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalAlertsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAlertsTable,
          LocalAlert,
          $$LocalAlertsTableFilterComposer,
          $$LocalAlertsTableOrderingComposer,
          $$LocalAlertsTableAnnotationComposer,
          $$LocalAlertsTableCreateCompanionBuilder,
          $$LocalAlertsTableUpdateCompanionBuilder,
          (LocalAlert, BaseReferences<_$AppDatabase, $LocalAlertsTable, LocalAlert>),
          LocalAlert,
          PrefetchHooks Function()
        > {
  $$LocalAlertsTableTableManager(_$AppDatabase db, $LocalAlertsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalAlertsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalAlertsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAlertsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> ts = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lon = const Value.absent(),
                Value<String?> plotId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String?> subtypeId = const Value.absent(),
                Value<String?> subtypeText = const Value.absent(),
                Value<int?> severity = const Value.absent(),
                Value<double?> incidencePct = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertsCompanion(
                id: id,
                ts: ts,
                lat: lat,
                lon: lon,
                plotId: plotId,
                category: category,
                subtypeId: subtypeId,
                subtypeText: subtypeText,
                severity: severity,
                incidencePct: incidencePct,
                description: description,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime ts,
                Value<double?> lat = const Value.absent(),
                Value<double?> lon = const Value.absent(),
                Value<String?> plotId = const Value.absent(),
                required String category,
                Value<String?> subtypeId = const Value.absent(),
                Value<String?> subtypeText = const Value.absent(),
                Value<int?> severity = const Value.absent(),
                Value<double?> incidencePct = const Value.absent(),
                Value<String?> description = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertsCompanion.insert(
                id: id,
                ts: ts,
                lat: lat,
                lon: lon,
                plotId: plotId,
                category: category,
                subtypeId: subtypeId,
                subtypeText: subtypeText,
                severity: severity,
                incidencePct: incidencePct,
                description: description,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAlertsTable, LocalAlert>(table),
                  BaseReferences<_$AppDatabase, $LocalAlertsTable, LocalAlert>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAlertsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAlertsTable,
      LocalAlert,
      $$LocalAlertsTableFilterComposer,
      $$LocalAlertsTableOrderingComposer,
      $$LocalAlertsTableAnnotationComposer,
      $$LocalAlertsTableCreateCompanionBuilder,
      $$LocalAlertsTableUpdateCompanionBuilder,
      (LocalAlert, BaseReferences<_$AppDatabase, $LocalAlertsTable, LocalAlert>),
      LocalAlert,
      PrefetchHooks Function()
    >;
typedef $$LocalAlertEventsTableCreateCompanionBuilder = LocalAlertEventsCompanion Function({
  required String id,
  required String alertId,
  required String kind,
  required DateTime ts,
  Value<String?> eventText,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$LocalAlertEventsTableUpdateCompanionBuilder = LocalAlertEventsCompanion Function({
  Value<String> id,
  Value<String> alertId,
  Value<String> kind,
  Value<DateTime> ts,
  Value<String?> eventText,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$LocalAlertEventsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalAlertEventsTable> {
  $$LocalAlertEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalAlertEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalAlertEventsTable> {
  $$LocalAlertEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalAlertEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalAlertEventsTable> {
  $$LocalAlertEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => column);

  GeneratedColumn<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalAlertEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAlertEventsTable,
          LocalAlertEvent,
          $$LocalAlertEventsTableFilterComposer,
          $$LocalAlertEventsTableOrderingComposer,
          $$LocalAlertEventsTableAnnotationComposer,
          $$LocalAlertEventsTableCreateCompanionBuilder,
          $$LocalAlertEventsTableUpdateCompanionBuilder,
          (LocalAlertEvent, BaseReferences<_$AppDatabase, $LocalAlertEventsTable, LocalAlertEvent>),
          LocalAlertEvent,
          PrefetchHooks Function()
        > {
  $$LocalAlertEventsTableTableManager(_$AppDatabase db, $LocalAlertEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAlertEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAlertEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAlertEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> alertId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<DateTime> ts = const Value.absent(),
                Value<String?> eventText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertEventsCompanion(
                id: id,
                alertId: alertId,
                kind: kind,
                ts: ts,
                eventText: eventText,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String alertId,
                required String kind,
                required DateTime ts,
                Value<String?> eventText = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertEventsCompanion.insert(
                id: id,
                alertId: alertId,
                kind: kind,
                ts: ts,
                eventText: eventText,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAlertEventsTable, LocalAlertEvent>(table),
                  BaseReferences<_$AppDatabase, $LocalAlertEventsTable, LocalAlertEvent>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAlertEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAlertEventsTable,
      LocalAlertEvent,
      $$LocalAlertEventsTableFilterComposer,
      $$LocalAlertEventsTableOrderingComposer,
      $$LocalAlertEventsTableAnnotationComposer,
      $$LocalAlertEventsTableCreateCompanionBuilder,
      $$LocalAlertEventsTableUpdateCompanionBuilder,
      (LocalAlertEvent, BaseReferences<_$AppDatabase, $LocalAlertEventsTable, LocalAlertEvent>),
      LocalAlertEvent,
      PrefetchHooks Function()
    >;
typedef $$LocalAlertPhotosTableCreateCompanionBuilder = LocalAlertPhotosCompanion Function({
  required String id,
  required String alertId,
  required String sha256,
  required String contentType,
  required int sizeBytes,
  required int width,
  required int height,
  Value<bool> uploaded,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$LocalAlertPhotosTableUpdateCompanionBuilder = LocalAlertPhotosCompanion Function({
  Value<String> id,
  Value<String> alertId,
  Value<String> sha256,
  Value<String> contentType,
  Value<int> sizeBytes,
  Value<int> width,
  Value<int> height,
  Value<bool> uploaded,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$LocalAlertPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $LocalAlertPhotosTable> {
  $$LocalAlertPhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalAlertPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalAlertPhotosTable> {
  $$LocalAlertPhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalAlertPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalAlertPhotosTable> {
  $$LocalAlertPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalAlertPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAlertPhotosTable,
          LocalAlertPhoto,
          $$LocalAlertPhotosTableFilterComposer,
          $$LocalAlertPhotosTableOrderingComposer,
          $$LocalAlertPhotosTableAnnotationComposer,
          $$LocalAlertPhotosTableCreateCompanionBuilder,
          $$LocalAlertPhotosTableUpdateCompanionBuilder,
          (LocalAlertPhoto, BaseReferences<_$AppDatabase, $LocalAlertPhotosTable, LocalAlertPhoto>),
          LocalAlertPhoto,
          PrefetchHooks Function()
        > {
  $$LocalAlertPhotosTableTableManager(_$AppDatabase db, $LocalAlertPhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAlertPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAlertPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAlertPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> alertId = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<String> contentType = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertPhotosCompanion(
                id: id,
                alertId: alertId,
                sha256: sha256,
                contentType: contentType,
                sizeBytes: sizeBytes,
                width: width,
                height: height,
                uploaded: uploaded,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String alertId,
                required String sha256,
                required String contentType,
                required int sizeBytes,
                required int width,
                required int height,
                Value<bool> uploaded = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAlertPhotosCompanion.insert(
                id: id,
                alertId: alertId,
                sha256: sha256,
                contentType: contentType,
                sizeBytes: sizeBytes,
                width: width,
                height: height,
                uploaded: uploaded,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAlertPhotosTable, LocalAlertPhoto>(table),
                  BaseReferences<_$AppDatabase, $LocalAlertPhotosTable, LocalAlertPhoto>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAlertPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAlertPhotosTable,
      LocalAlertPhoto,
      $$LocalAlertPhotosTableFilterComposer,
      $$LocalAlertPhotosTableOrderingComposer,
      $$LocalAlertPhotosTableAnnotationComposer,
      $$LocalAlertPhotosTableCreateCompanionBuilder,
      $$LocalAlertPhotosTableUpdateCompanionBuilder,
      (LocalAlertPhoto, BaseReferences<_$AppDatabase, $LocalAlertPhotosTable, LocalAlertPhoto>),
      LocalAlertPhoto,
      PrefetchHooks Function()
    >;
typedef $$LocalMaintenanceItemsTableCreateCompanionBuilder =
    LocalMaintenanceItemsCompanion Function({
      required String id,
      required String machineId,
      required String title,
      Value<double?> intervalHours,
      Value<int?> intervalDays,
      required bool active,
      required int version,
      required int serverSeq,
      Value<int> rowid,
    });
typedef $$LocalMaintenanceItemsTableUpdateCompanionBuilder =
    LocalMaintenanceItemsCompanion Function({
      Value<String> id,
      Value<String> machineId,
      Value<String> title,
      Value<double?> intervalHours,
      Value<int?> intervalDays,
      Value<bool> active,
      Value<int> version,
      Value<int> serverSeq,
      Value<int> rowid,
    });

class $$LocalMaintenanceItemsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalMaintenanceItemsTable> {
  $$LocalMaintenanceItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get intervalHours =>
      $composableBuilder(column: $table.intervalHours, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get intervalDays =>
      $composableBuilder(column: $table.intervalDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));
}

class $$LocalMaintenanceItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalMaintenanceItemsTable> {
  $$LocalMaintenanceItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get intervalHours => $composableBuilder(
    column: $table.intervalHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays =>
      $composableBuilder(column: $table.intervalDays, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));
}

class $$LocalMaintenanceItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalMaintenanceItemsTable> {
  $$LocalMaintenanceItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<double> get intervalHours =>
      $composableBuilder(column: $table.intervalHours, builder: (column) => column);

  GeneratedColumn<int> get intervalDays =>
      $composableBuilder(column: $table.intervalDays, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);
}

class $$LocalMaintenanceItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMaintenanceItemsTable,
          LocalMaintenanceItem,
          $$LocalMaintenanceItemsTableFilterComposer,
          $$LocalMaintenanceItemsTableOrderingComposer,
          $$LocalMaintenanceItemsTableAnnotationComposer,
          $$LocalMaintenanceItemsTableCreateCompanionBuilder,
          $$LocalMaintenanceItemsTableUpdateCompanionBuilder,
          (
            LocalMaintenanceItem,
            BaseReferences<_$AppDatabase, $LocalMaintenanceItemsTable, LocalMaintenanceItem>,
          ),
          LocalMaintenanceItem,
          PrefetchHooks Function()
        > {
  $$LocalMaintenanceItemsTableTableManager(_$AppDatabase db, $LocalMaintenanceItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMaintenanceItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMaintenanceItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMaintenanceItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> machineId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<double?> intervalHours = const Value.absent(),
                Value<int?> intervalDays = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMaintenanceItemsCompanion(
                id: id,
                machineId: machineId,
                title: title,
                intervalHours: intervalHours,
                intervalDays: intervalDays,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String machineId,
                required String title,
                Value<double?> intervalHours = const Value.absent(),
                Value<int?> intervalDays = const Value.absent(),
                required bool active,
                required int version,
                required int serverSeq,
                Value<int> rowid = const Value.absent(),
              }) => LocalMaintenanceItemsCompanion.insert(
                id: id,
                machineId: machineId,
                title: title,
                intervalHours: intervalHours,
                intervalDays: intervalDays,
                active: active,
                version: version,
                serverSeq: serverSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMaintenanceItemsTable, LocalMaintenanceItem>(table),
                  BaseReferences<_$AppDatabase, $LocalMaintenanceItemsTable, LocalMaintenanceItem>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalMaintenanceItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMaintenanceItemsTable,
      LocalMaintenanceItem,
      $$LocalMaintenanceItemsTableFilterComposer,
      $$LocalMaintenanceItemsTableOrderingComposer,
      $$LocalMaintenanceItemsTableAnnotationComposer,
      $$LocalMaintenanceItemsTableCreateCompanionBuilder,
      $$LocalMaintenanceItemsTableUpdateCompanionBuilder,
      (
        LocalMaintenanceItem,
        BaseReferences<_$AppDatabase, $LocalMaintenanceItemsTable, LocalMaintenanceItem>,
      ),
      LocalMaintenanceItem,
      PrefetchHooks Function()
    >;
typedef $$LocalMachineEventsTableCreateCompanionBuilder = LocalMachineEventsCompanion Function({
  required String id,
  required String machineId,
  required String kind,
  required DateTime ts,
  Value<double?> hours,
  Value<String?> maintenanceItemId,
  Value<String?> defectId,
  Value<String?> eventText,
  required DateTime createdAt,
  required String createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  required RowSyncState syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});
typedef $$LocalMachineEventsTableUpdateCompanionBuilder = LocalMachineEventsCompanion Function({
  Value<String> id,
  Value<String> machineId,
  Value<String> kind,
  Value<DateTime> ts,
  Value<double?> hours,
  Value<String?> maintenanceItemId,
  Value<String?> defectId,
  Value<String?> eventText,
  Value<DateTime> createdAt,
  Value<String> createdBy,
  Value<String?> deviceId,
  Value<String?> correctsId,
  Value<bool> isReversal,
  Value<int?> serverSeq,
  Value<RowSyncState> syncState,
  Value<String?> rejectReason,
  Value<int> rowid,
});

class $$LocalMachineEventsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalMachineEventsTable> {
  $$LocalMachineEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get hours =>
      $composableBuilder(column: $table.hours, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get maintenanceItemId => $composableBuilder(
    column: $table.maintenanceItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defectId =>
      $composableBuilder(column: $table.defectId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalMachineEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalMachineEventsTable> {
  $$LocalMachineEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get hours =>
      $composableBuilder(column: $table.hours, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get maintenanceItemId => $composableBuilder(
    column: $table.maintenanceItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defectId =>
      $composableBuilder(column: $table.defectId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalMachineEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalMachineEventsTable> {
  $$LocalMachineEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<DateTime> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => column);

  GeneratedColumn<double> get hours =>
      $composableBuilder(column: $table.hours, builder: (column) => column);

  GeneratedColumn<String> get maintenanceItemId =>
      $composableBuilder(column: $table.maintenanceItemId, builder: (column) => column);

  GeneratedColumn<String> get defectId =>
      $composableBuilder(column: $table.defectId, builder: (column) => column);

  GeneratedColumn<String> get eventText =>
      $composableBuilder(column: $table.eventText, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalMachineEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMachineEventsTable,
          LocalMachineEvent,
          $$LocalMachineEventsTableFilterComposer,
          $$LocalMachineEventsTableOrderingComposer,
          $$LocalMachineEventsTableAnnotationComposer,
          $$LocalMachineEventsTableCreateCompanionBuilder,
          $$LocalMachineEventsTableUpdateCompanionBuilder,
          (
            LocalMachineEvent,
            BaseReferences<_$AppDatabase, $LocalMachineEventsTable, LocalMachineEvent>,
          ),
          LocalMachineEvent,
          PrefetchHooks Function()
        > {
  $$LocalMachineEventsTableTableManager(_$AppDatabase db, $LocalMachineEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMachineEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMachineEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMachineEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> machineId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<DateTime> ts = const Value.absent(),
                Value<double?> hours = const Value.absent(),
                Value<String?> maintenanceItemId = const Value.absent(),
                Value<String?> defectId = const Value.absent(),
                Value<String?> eventText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMachineEventsCompanion(
                id: id,
                machineId: machineId,
                kind: kind,
                ts: ts,
                hours: hours,
                maintenanceItemId: maintenanceItemId,
                defectId: defectId,
                eventText: eventText,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String machineId,
                required String kind,
                required DateTime ts,
                Value<double?> hours = const Value.absent(),
                Value<String?> maintenanceItemId = const Value.absent(),
                Value<String?> defectId = const Value.absent(),
                Value<String?> eventText = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMachineEventsCompanion.insert(
                id: id,
                machineId: machineId,
                kind: kind,
                ts: ts,
                hours: hours,
                maintenanceItemId: maintenanceItemId,
                defectId: defectId,
                eventText: eventText,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMachineEventsTable, LocalMachineEvent>(table),
                  BaseReferences<_$AppDatabase, $LocalMachineEventsTable, LocalMachineEvent>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalMachineEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMachineEventsTable,
      LocalMachineEvent,
      $$LocalMachineEventsTableFilterComposer,
      $$LocalMachineEventsTableOrderingComposer,
      $$LocalMachineEventsTableAnnotationComposer,
      $$LocalMachineEventsTableCreateCompanionBuilder,
      $$LocalMachineEventsTableUpdateCompanionBuilder,
      (
        LocalMachineEvent,
        BaseReferences<_$AppDatabase, $LocalMachineEventsTable, LocalMachineEvent>,
      ),
      LocalMachineEvent,
      PrefetchHooks Function()
    >;
typedef $$LocalMachineEventPhotosTableCreateCompanionBuilder =
    LocalMachineEventPhotosCompanion Function({
      required String id,
      required String machineEventId,
      required String sha256,
      required String contentType,
      required int sizeBytes,
      required int width,
      required int height,
      Value<bool> uploaded,
      required DateTime createdAt,
      required String createdBy,
      Value<String?> deviceId,
      Value<String?> correctsId,
      Value<bool> isReversal,
      Value<int?> serverSeq,
      required RowSyncState syncState,
      Value<String?> rejectReason,
      Value<int> rowid,
    });
typedef $$LocalMachineEventPhotosTableUpdateCompanionBuilder =
    LocalMachineEventPhotosCompanion Function({
      Value<String> id,
      Value<String> machineEventId,
      Value<String> sha256,
      Value<String> contentType,
      Value<int> sizeBytes,
      Value<int> width,
      Value<int> height,
      Value<bool> uploaded,
      Value<DateTime> createdAt,
      Value<String> createdBy,
      Value<String?> deviceId,
      Value<String?> correctsId,
      Value<bool> isReversal,
      Value<int?> serverSeq,
      Value<RowSyncState> syncState,
      Value<String?> rejectReason,
      Value<int> rowid,
    });

class $$LocalMachineEventPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $LocalMachineEventPhotosTable> {
  $$LocalMachineEventPhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get machineEventId =>
      $composableBuilder(column: $table.machineEventId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RowSyncState, RowSyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnFilters(column));
}

class $$LocalMachineEventPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalMachineEventPhotosTable> {
  $$LocalMachineEventPhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get machineEventId => $composableBuilder(
    column: $table.machineEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => ColumnOrderings(column));
}

class $$LocalMachineEventPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalMachineEventPhotosTable> {
  $$LocalMachineEventPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get machineEventId =>
      $composableBuilder(column: $table.machineEventId, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get correctsId =>
      $composableBuilder(column: $table.correctsId, builder: (column) => column);

  GeneratedColumn<bool> get isReversal =>
      $composableBuilder(column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectReason =>
      $composableBuilder(column: $table.rejectReason, builder: (column) => column);
}

class $$LocalMachineEventPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMachineEventPhotosTable,
          LocalMachineEventPhoto,
          $$LocalMachineEventPhotosTableFilterComposer,
          $$LocalMachineEventPhotosTableOrderingComposer,
          $$LocalMachineEventPhotosTableAnnotationComposer,
          $$LocalMachineEventPhotosTableCreateCompanionBuilder,
          $$LocalMachineEventPhotosTableUpdateCompanionBuilder,
          (
            LocalMachineEventPhoto,
            BaseReferences<_$AppDatabase, $LocalMachineEventPhotosTable, LocalMachineEventPhoto>,
          ),
          LocalMachineEventPhoto,
          PrefetchHooks Function()
        > {
  $$LocalMachineEventPhotosTableTableManager(_$AppDatabase db, $LocalMachineEventPhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMachineEventPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMachineEventPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMachineEventPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> machineEventId = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<String> contentType = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                Value<RowSyncState> syncState = const Value.absent(),
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMachineEventPhotosCompanion(
                id: id,
                machineEventId: machineEventId,
                sha256: sha256,
                contentType: contentType,
                sizeBytes: sizeBytes,
                width: width,
                height: height,
                uploaded: uploaded,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String machineEventId,
                required String sha256,
                required String contentType,
                required int sizeBytes,
                required int width,
                required int height,
                Value<bool> uploaded = const Value.absent(),
                required DateTime createdAt,
                required String createdBy,
                Value<String?> deviceId = const Value.absent(),
                Value<String?> correctsId = const Value.absent(),
                Value<bool> isReversal = const Value.absent(),
                Value<int?> serverSeq = const Value.absent(),
                required RowSyncState syncState,
                Value<String?> rejectReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMachineEventPhotosCompanion.insert(
                id: id,
                machineEventId: machineEventId,
                sha256: sha256,
                contentType: contentType,
                sizeBytes: sizeBytes,
                width: width,
                height: height,
                uploaded: uploaded,
                createdAt: createdAt,
                createdBy: createdBy,
                deviceId: deviceId,
                correctsId: correctsId,
                isReversal: isReversal,
                serverSeq: serverSeq,
                syncState: syncState,
                rejectReason: rejectReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMachineEventPhotosTable, LocalMachineEventPhoto>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalMachineEventPhotosTable,
                    LocalMachineEventPhoto
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalMachineEventPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMachineEventPhotosTable,
      LocalMachineEventPhoto,
      $$LocalMachineEventPhotosTableFilterComposer,
      $$LocalMachineEventPhotosTableOrderingComposer,
      $$LocalMachineEventPhotosTableAnnotationComposer,
      $$LocalMachineEventPhotosTableCreateCompanionBuilder,
      $$LocalMachineEventPhotosTableUpdateCompanionBuilder,
      (
        LocalMachineEventPhoto,
        BaseReferences<_$AppDatabase, $LocalMachineEventPhotosTable, LocalMachineEventPhoto>,
      ),
      LocalMachineEventPhoto,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  required String targetTable,
  required String rowId,
  required String payload,
  required DateTime createdAt,
  required OutboxStatus status,
  Value<String?> reason,
  Value<int> attempts,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  Value<String> targetTable,
  Value<String> rowId,
  Value<String> payload,
  Value<DateTime> createdAt,
  Value<OutboxStatus> status,
  Value<String?> reason,
  Value<int> attempts,
});

class $$OutboxTableFilterComposer extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetTable =>
      $composableBuilder(column: $table.targetTable, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<OutboxStatus, OutboxStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => ColumnFilters(column));
}

class $$OutboxTableOrderingComposer extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetTable =>
      $composableBuilder(column: $table.targetTable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => ColumnOrderings(column));
}

class $$OutboxTableAnnotationComposer extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get targetTable =>
      $composableBuilder(column: $table.targetTable, builder: (column) => column);

  GeneratedColumn<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OutboxStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxTable,
          OutboxData,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
          OutboxData,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$AppDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> targetTable = const Value.absent(),
                Value<String> rowId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<OutboxStatus> status = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> attempts = const Value.absent(),
              }) => OutboxCompanion(
                id: id,
                targetTable: targetTable,
                rowId: rowId,
                payload: payload,
                createdAt: createdAt,
                status: status,
                reason: reason,
                attempts: attempts,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String targetTable,
                required String rowId,
                required String payload,
                required DateTime createdAt,
                required OutboxStatus status,
                Value<String?> reason = const Value.absent(),
                Value<int> attempts = const Value.absent(),
              }) => OutboxCompanion.insert(
                id: id,
                targetTable: targetTable,
                rowId: rowId,
                payload: payload,
                createdAt: createdAt,
                status: status,
                reason: reason,
                attempts: attempts,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxData>(table),
                  BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxTable,
      OutboxData,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
      OutboxData,
      PrefetchHooks Function()
    >;
typedef $$SyncKeyValuesTableCreateCompanionBuilder = SyncKeyValuesCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SyncKeyValuesTableUpdateCompanionBuilder = SyncKeyValuesCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncKeyValuesTableFilterComposer extends Composer<_$AppDatabase, $SyncKeyValuesTable> {
  $$SyncKeyValuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SyncKeyValuesTableOrderingComposer extends Composer<_$AppDatabase, $SyncKeyValuesTable> {
  $$SyncKeyValuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SyncKeyValuesTableAnnotationComposer extends Composer<_$AppDatabase, $SyncKeyValuesTable> {
  $$SyncKeyValuesTableAnnotationComposer({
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

class $$SyncKeyValuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncKeyValuesTable,
          SyncKeyValue,
          $$SyncKeyValuesTableFilterComposer,
          $$SyncKeyValuesTableOrderingComposer,
          $$SyncKeyValuesTableAnnotationComposer,
          $$SyncKeyValuesTableCreateCompanionBuilder,
          $$SyncKeyValuesTableUpdateCompanionBuilder,
          (SyncKeyValue, BaseReferences<_$AppDatabase, $SyncKeyValuesTable, SyncKeyValue>),
          SyncKeyValue,
          PrefetchHooks Function()
        > {
  $$SyncKeyValuesTableTableManager(_$AppDatabase db, $SyncKeyValuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncKeyValuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncKeyValuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncKeyValuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncKeyValuesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SyncKeyValuesCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncKeyValuesTable, SyncKeyValue>(table),
                  BaseReferences<_$AppDatabase, $SyncKeyValuesTable, SyncKeyValue>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncKeyValuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncKeyValuesTable,
      SyncKeyValue,
      $$SyncKeyValuesTableFilterComposer,
      $$SyncKeyValuesTableOrderingComposer,
      $$SyncKeyValuesTableAnnotationComposer,
      $$SyncKeyValuesTableCreateCompanionBuilder,
      $$SyncKeyValuesTableUpdateCompanionBuilder,
      (SyncKeyValue, BaseReferences<_$AppDatabase, $SyncKeyValuesTable, SyncKeyValue>),
      SyncKeyValue,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SyncProbesTableTableManager get syncProbes =>
      $$SyncProbesTableTableManager(_db, _db.syncProbes);
  $$LocalUsersTableTableManager get localUsers =>
      $$LocalUsersTableTableManager(_db, _db.localUsers);
  $$LocalVarietiesTableTableManager get localVarieties =>
      $$LocalVarietiesTableTableManager(_db, _db.localVarieties);
  $$LocalPlotsTableTableManager get localPlots =>
      $$LocalPlotsTableTableManager(_db, _db.localPlots);
  $$LocalPlotParcelsTableTableManager get localPlotParcels =>
      $$LocalPlotParcelsTableTableManager(_db, _db.localPlotParcels);
  $$LocalPlotCropsTableTableManager get localPlotCrops =>
      $$LocalPlotCropsTableTableManager(_db, _db.localPlotCrops);
  $$LocalPlotGroupsTableTableManager get localPlotGroups =>
      $$LocalPlotGroupsTableTableManager(_db, _db.localPlotGroups);
  $$LocalProductsTableTableManager get localProducts =>
      $$LocalProductsTableTableManager(_db, _db.localProducts);
  $$LocalStockMovementsTableTableManager get localStockMovements =>
      $$LocalStockMovementsTableTableManager(_db, _db.localStockMovements);
  $$LocalSprayPlansTableTableManager get localSprayPlans =>
      $$LocalSprayPlansTableTableManager(_db, _db.localSprayPlans);
  $$LocalSprayPlanItemsTableTableManager get localSprayPlanItems =>
      $$LocalSprayPlanItemsTableTableManager(_db, _db.localSprayPlanItems);
  $$LocalSprayApplicationsTableTableManager get localSprayApplications =>
      $$LocalSprayApplicationsTableTableManager(_db, _db.localSprayApplications);
  $$LocalSprayApplicationPlotsTableTableManager get localSprayApplicationPlots =>
      $$LocalSprayApplicationPlotsTableTableManager(_db, _db.localSprayApplicationPlots);
  $$LocalSprayApplicationItemsTableTableManager get localSprayApplicationItems =>
      $$LocalSprayApplicationItemsTableTableManager(_db, _db.localSprayApplicationItems);
  $$LocalWorkTypesTableTableManager get localWorkTypes =>
      $$LocalWorkTypesTableTableManager(_db, _db.localWorkTypes);
  $$LocalMachinesTableTableManager get localMachines =>
      $$LocalMachinesTableTableManager(_db, _db.localMachines);
  $$LocalWorkSessionsTableTableManager get localWorkSessions =>
      $$LocalWorkSessionsTableTableManager(_db, _db.localWorkSessions);
  $$LocalWorkRecordsTableTableManager get localWorkRecords =>
      $$LocalWorkRecordsTableTableManager(_db, _db.localWorkRecords);
  $$LocalTasksTableTableManager get localTasks =>
      $$LocalTasksTableTableManager(_db, _db.localTasks);
  $$LocalTaskEventsTableTableManager get localTaskEvents =>
      $$LocalTaskEventsTableTableManager(_db, _db.localTaskEvents);
  $$LocalTrackPointsTableTableManager get localTrackPoints =>
      $$LocalTrackPointsTableTableManager(_db, _db.localTrackPoints);
  $$LocalAlertSubtypesTableTableManager get localAlertSubtypes =>
      $$LocalAlertSubtypesTableTableManager(_db, _db.localAlertSubtypes);
  $$LocalAlertsTableTableManager get localAlerts =>
      $$LocalAlertsTableTableManager(_db, _db.localAlerts);
  $$LocalAlertEventsTableTableManager get localAlertEvents =>
      $$LocalAlertEventsTableTableManager(_db, _db.localAlertEvents);
  $$LocalAlertPhotosTableTableManager get localAlertPhotos =>
      $$LocalAlertPhotosTableTableManager(_db, _db.localAlertPhotos);
  $$LocalMaintenanceItemsTableTableManager get localMaintenanceItems =>
      $$LocalMaintenanceItemsTableTableManager(_db, _db.localMaintenanceItems);
  $$LocalMachineEventsTableTableManager get localMachineEvents =>
      $$LocalMachineEventsTableTableManager(_db, _db.localMachineEvents);
  $$LocalMachineEventPhotosTableTableManager get localMachineEventPhotos =>
      $$LocalMachineEventPhotosTableTableManager(_db, _db.localMachineEventPhotos);
  $$OutboxTableTableManager get outbox => $$OutboxTableTableManager(_db, _db.outbox);
  $$SyncKeyValuesTableTableManager get syncKeyValues =>
      $$SyncKeyValuesTableTableManager(_db, _db.syncKeyValues);
}
