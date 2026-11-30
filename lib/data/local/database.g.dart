// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, SyncOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    operation,
    entity,
    entityId,
    payload,
    status,
    retryCount,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncOutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class SyncOutboxData extends DataClass implements Insertable<SyncOutboxData> {
  final String id;
  final String operation;
  final String entity;
  final String entityId;
  final String payload;
  final String status;
  final int retryCount;
  final DateTime createdAt;
  const SyncOutboxData({
    required this.id,
    required this.operation,
    required this.entity,
    required this.entityId,
    required this.payload,
    required this.status,
    required this.retryCount,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['operation'] = Variable<String>(operation);
    map['entity'] = Variable<String>(entity);
    map['entity_id'] = Variable<String>(entityId);
    map['payload'] = Variable<String>(payload);
    map['status'] = Variable<String>(status);
    map['retry_count'] = Variable<int>(retryCount);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      id: Value(id),
      operation: Value(operation),
      entity: Value(entity),
      entityId: Value(entityId),
      payload: Value(payload),
      status: Value(status),
      retryCount: Value(retryCount),
      createdAt: Value(createdAt),
    );
  }

  factory SyncOutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxData(
      id: serializer.fromJson<String>(json['id']),
      operation: serializer.fromJson<String>(json['operation']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payload: serializer.fromJson<String>(json['payload']),
      status: serializer.fromJson<String>(json['status']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'operation': serializer.toJson<String>(operation),
      'entity': serializer.toJson<String>(entity),
      'entityId': serializer.toJson<String>(entityId),
      'payload': serializer.toJson<String>(payload),
      'status': serializer.toJson<String>(status),
      'retryCount': serializer.toJson<int>(retryCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncOutboxData copyWith({
    String? id,
    String? operation,
    String? entity,
    String? entityId,
    String? payload,
    String? status,
    int? retryCount,
    DateTime? createdAt,
  }) => SyncOutboxData(
    id: id ?? this.id,
    operation: operation ?? this.operation,
    entity: entity ?? this.entity,
    entityId: entityId ?? this.entityId,
    payload: payload ?? this.payload,
    status: status ?? this.status,
    retryCount: retryCount ?? this.retryCount,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncOutboxData copyWithCompanion(SyncOutboxCompanion data) {
    return SyncOutboxData(
      id: data.id.present ? data.id.value : this.id,
      operation: data.operation.present ? data.operation.value : this.operation,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payload: data.payload.present ? data.payload.value : this.payload,
      status: data.status.present ? data.status.value : this.status,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxData(')
          ..write('id: $id, ')
          ..write('operation: $operation, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    operation,
    entity,
    entityId,
    payload,
    status,
    retryCount,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxData &&
          other.id == this.id &&
          other.operation == this.operation &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.payload == this.payload &&
          other.status == this.status &&
          other.retryCount == this.retryCount &&
          other.createdAt == this.createdAt);
}

class SyncOutboxCompanion extends UpdateCompanion<SyncOutboxData> {
  final Value<String> id;
  final Value<String> operation;
  final Value<String> entity;
  final Value<String> entityId;
  final Value<String> payload;
  final Value<String> status;
  final Value<int> retryCount;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SyncOutboxCompanion({
    this.id = const Value.absent(),
    this.operation = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payload = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    required String id,
    required String operation,
    required String entity,
    required String entityId,
    required String payload,
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       operation = Value(operation),
       entity = Value(entity),
       entityId = Value(entityId),
       payload = Value(payload);
  static Insertable<SyncOutboxData> custom({
    Expression<String>? id,
    Expression<String>? operation,
    Expression<String>? entity,
    Expression<String>? entityId,
    Expression<String>? payload,
    Expression<String>? status,
    Expression<int>? retryCount,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (operation != null) 'operation': operation,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entity_id': entityId,
      if (payload != null) 'payload': payload,
      if (status != null) 'status': status,
      if (retryCount != null) 'retry_count': retryCount,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<String>? id,
    Value<String>? operation,
    Value<String>? entity,
    Value<String>? entityId,
    Value<String>? payload,
    Value<String>? status,
    Value<int>? retryCount,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SyncOutboxCompanion(
      id: id ?? this.id,
      operation: operation ?? this.operation,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('id: $id, ')
          ..write('operation: $operation, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFlatsTable extends CachedFlats
    with TableInfo<$CachedFlatsTable, CachedFlat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFlatsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _flatDescriptionMeta = const VerificationMeta(
    'flatDescription',
  );
  @override
  late final GeneratedColumn<String> flatDescription = GeneratedColumn<String>(
    'flat_description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    flatDescription,
    createdBy,
    status,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_flats';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFlat> instance, {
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
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('flat_description')) {
      context.handle(
        _flatDescriptionMeta,
        flatDescription.isAcceptableOrUnknown(
          data['flat_description']!,
          _flatDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedFlat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFlat(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      flatDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_description'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedFlatsTable createAlias(String alias) {
    return $CachedFlatsTable(attachedDatabase, alias);
  }
}

class CachedFlat extends DataClass implements Insertable<CachedFlat> {
  final String id;
  final String name;
  final String? flatDescription;
  final String createdBy;
  final String status;
  final DateTime updatedAt;
  const CachedFlat({
    required this.id,
    required this.name,
    this.flatDescription,
    required this.createdBy,
    required this.status,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || flatDescription != null) {
      map['flat_description'] = Variable<String>(flatDescription);
    }
    map['created_by'] = Variable<String>(createdBy);
    map['status'] = Variable<String>(status);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedFlatsCompanion toCompanion(bool nullToAbsent) {
    return CachedFlatsCompanion(
      id: Value(id),
      name: Value(name),
      flatDescription: flatDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(flatDescription),
      createdBy: Value(createdBy),
      status: Value(status),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedFlat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFlat(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      flatDescription: serializer.fromJson<String?>(json['flatDescription']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      status: serializer.fromJson<String>(json['status']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'flatDescription': serializer.toJson<String?>(flatDescription),
      'createdBy': serializer.toJson<String>(createdBy),
      'status': serializer.toJson<String>(status),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedFlat copyWith({
    String? id,
    String? name,
    Value<String?> flatDescription = const Value.absent(),
    String? createdBy,
    String? status,
    DateTime? updatedAt,
  }) => CachedFlat(
    id: id ?? this.id,
    name: name ?? this.name,
    flatDescription: flatDescription.present
        ? flatDescription.value
        : this.flatDescription,
    createdBy: createdBy ?? this.createdBy,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedFlat copyWithCompanion(CachedFlatsCompanion data) {
    return CachedFlat(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      flatDescription: data.flatDescription.present
          ? data.flatDescription.value
          : this.flatDescription,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      status: data.status.present ? data.status.value : this.status,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFlat(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('flatDescription: $flatDescription, ')
          ..write('createdBy: $createdBy, ')
          ..write('status: $status, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, flatDescription, createdBy, status, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFlat &&
          other.id == this.id &&
          other.name == this.name &&
          other.flatDescription == this.flatDescription &&
          other.createdBy == this.createdBy &&
          other.status == this.status &&
          other.updatedAt == this.updatedAt);
}

class CachedFlatsCompanion extends UpdateCompanion<CachedFlat> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> flatDescription;
  final Value<String> createdBy;
  final Value<String> status;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedFlatsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.flatDescription = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.status = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFlatsCompanion.insert({
    required String id,
    required String name,
    this.flatDescription = const Value.absent(),
    required String createdBy,
    required String status,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdBy = Value(createdBy),
       status = Value(status),
       updatedAt = Value(updatedAt);
  static Insertable<CachedFlat> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? flatDescription,
    Expression<String>? createdBy,
    Expression<String>? status,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (flatDescription != null) 'flat_description': flatDescription,
      if (createdBy != null) 'created_by': createdBy,
      if (status != null) 'status': status,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFlatsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? flatDescription,
    Value<String>? createdBy,
    Value<String>? status,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedFlatsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      flatDescription: flatDescription ?? this.flatDescription,
      createdBy: createdBy ?? this.createdBy,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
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
    if (flatDescription.present) {
      map['flat_description'] = Variable<String>(flatDescription.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFlatsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('flatDescription: $flatDescription, ')
          ..write('createdBy: $createdBy, ')
          ..write('status: $status, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFlatMembersTable extends CachedFlatMembers
    with TableInfo<$CachedFlatMembersTable, CachedFlatMember> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFlatMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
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
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _avatarUrlMeta = const VerificationMeta(
    'avatarUrl',
  );
  @override
  late final GeneratedColumn<String> avatarUrl = GeneratedColumn<String>(
    'avatar_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _upiIdMeta = const VerificationMeta('upiId');
  @override
  late final GeneratedColumn<String> upiId = GeneratedColumn<String>(
    'upi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _joinedAtMeta = const VerificationMeta(
    'joinedAt',
  );
  @override
  late final GeneratedColumn<DateTime> joinedAt = GeneratedColumn<DateTime>(
    'joined_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _leftAtMeta = const VerificationMeta('leftAt');
  @override
  late final GeneratedColumn<DateTime> leftAt = GeneratedColumn<DateTime>(
    'left_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    userId,
    role,
    status,
    fullName,
    avatarUrl,
    upiId,
    joinedAt,
    leftAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_flat_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFlatMember> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('avatar_url')) {
      context.handle(
        _avatarUrlMeta,
        avatarUrl.isAcceptableOrUnknown(data['avatar_url']!, _avatarUrlMeta),
      );
    }
    if (data.containsKey('upi_id')) {
      context.handle(
        _upiIdMeta,
        upiId.isAcceptableOrUnknown(data['upi_id']!, _upiIdMeta),
      );
    }
    if (data.containsKey('joined_at')) {
      context.handle(
        _joinedAtMeta,
        joinedAt.isAcceptableOrUnknown(data['joined_at']!, _joinedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_joinedAtMeta);
    }
    if (data.containsKey('left_at')) {
      context.handle(
        _leftAtMeta,
        leftAt.isAcceptableOrUnknown(data['left_at']!, _leftAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedFlatMember map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFlatMember(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      avatarUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}avatar_url'],
      ),
      upiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upi_id'],
      ),
      joinedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}joined_at'],
      )!,
      leftAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}left_at'],
      ),
    );
  }

  @override
  $CachedFlatMembersTable createAlias(String alias) {
    return $CachedFlatMembersTable(attachedDatabase, alias);
  }
}

class CachedFlatMember extends DataClass
    implements Insertable<CachedFlatMember> {
  final String id;
  final String flatId;
  final String userId;
  final String role;
  final String status;
  final String fullName;
  final String? avatarUrl;
  final String? upiId;
  final DateTime joinedAt;
  final DateTime? leftAt;
  const CachedFlatMember({
    required this.id,
    required this.flatId,
    required this.userId,
    required this.role,
    required this.status,
    required this.fullName,
    this.avatarUrl,
    this.upiId,
    required this.joinedAt,
    this.leftAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['user_id'] = Variable<String>(userId);
    map['role'] = Variable<String>(role);
    map['status'] = Variable<String>(status);
    map['full_name'] = Variable<String>(fullName);
    if (!nullToAbsent || avatarUrl != null) {
      map['avatar_url'] = Variable<String>(avatarUrl);
    }
    if (!nullToAbsent || upiId != null) {
      map['upi_id'] = Variable<String>(upiId);
    }
    map['joined_at'] = Variable<DateTime>(joinedAt);
    if (!nullToAbsent || leftAt != null) {
      map['left_at'] = Variable<DateTime>(leftAt);
    }
    return map;
  }

  CachedFlatMembersCompanion toCompanion(bool nullToAbsent) {
    return CachedFlatMembersCompanion(
      id: Value(id),
      flatId: Value(flatId),
      userId: Value(userId),
      role: Value(role),
      status: Value(status),
      fullName: Value(fullName),
      avatarUrl: avatarUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarUrl),
      upiId: upiId == null && nullToAbsent
          ? const Value.absent()
          : Value(upiId),
      joinedAt: Value(joinedAt),
      leftAt: leftAt == null && nullToAbsent
          ? const Value.absent()
          : Value(leftAt),
    );
  }

  factory CachedFlatMember.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFlatMember(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      userId: serializer.fromJson<String>(json['userId']),
      role: serializer.fromJson<String>(json['role']),
      status: serializer.fromJson<String>(json['status']),
      fullName: serializer.fromJson<String>(json['fullName']),
      avatarUrl: serializer.fromJson<String?>(json['avatarUrl']),
      upiId: serializer.fromJson<String?>(json['upiId']),
      joinedAt: serializer.fromJson<DateTime>(json['joinedAt']),
      leftAt: serializer.fromJson<DateTime?>(json['leftAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'userId': serializer.toJson<String>(userId),
      'role': serializer.toJson<String>(role),
      'status': serializer.toJson<String>(status),
      'fullName': serializer.toJson<String>(fullName),
      'avatarUrl': serializer.toJson<String?>(avatarUrl),
      'upiId': serializer.toJson<String?>(upiId),
      'joinedAt': serializer.toJson<DateTime>(joinedAt),
      'leftAt': serializer.toJson<DateTime?>(leftAt),
    };
  }

  CachedFlatMember copyWith({
    String? id,
    String? flatId,
    String? userId,
    String? role,
    String? status,
    String? fullName,
    Value<String?> avatarUrl = const Value.absent(),
    Value<String?> upiId = const Value.absent(),
    DateTime? joinedAt,
    Value<DateTime?> leftAt = const Value.absent(),
  }) => CachedFlatMember(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    userId: userId ?? this.userId,
    role: role ?? this.role,
    status: status ?? this.status,
    fullName: fullName ?? this.fullName,
    avatarUrl: avatarUrl.present ? avatarUrl.value : this.avatarUrl,
    upiId: upiId.present ? upiId.value : this.upiId,
    joinedAt: joinedAt ?? this.joinedAt,
    leftAt: leftAt.present ? leftAt.value : this.leftAt,
  );
  CachedFlatMember copyWithCompanion(CachedFlatMembersCompanion data) {
    return CachedFlatMember(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      userId: data.userId.present ? data.userId.value : this.userId,
      role: data.role.present ? data.role.value : this.role,
      status: data.status.present ? data.status.value : this.status,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      avatarUrl: data.avatarUrl.present ? data.avatarUrl.value : this.avatarUrl,
      upiId: data.upiId.present ? data.upiId.value : this.upiId,
      joinedAt: data.joinedAt.present ? data.joinedAt.value : this.joinedAt,
      leftAt: data.leftAt.present ? data.leftAt.value : this.leftAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFlatMember(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('userId: $userId, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('fullName: $fullName, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('upiId: $upiId, ')
          ..write('joinedAt: $joinedAt, ')
          ..write('leftAt: $leftAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    userId,
    role,
    status,
    fullName,
    avatarUrl,
    upiId,
    joinedAt,
    leftAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFlatMember &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.userId == this.userId &&
          other.role == this.role &&
          other.status == this.status &&
          other.fullName == this.fullName &&
          other.avatarUrl == this.avatarUrl &&
          other.upiId == this.upiId &&
          other.joinedAt == this.joinedAt &&
          other.leftAt == this.leftAt);
}

class CachedFlatMembersCompanion extends UpdateCompanion<CachedFlatMember> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> userId;
  final Value<String> role;
  final Value<String> status;
  final Value<String> fullName;
  final Value<String?> avatarUrl;
  final Value<String?> upiId;
  final Value<DateTime> joinedAt;
  final Value<DateTime?> leftAt;
  final Value<int> rowid;
  const CachedFlatMembersCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.userId = const Value.absent(),
    this.role = const Value.absent(),
    this.status = const Value.absent(),
    this.fullName = const Value.absent(),
    this.avatarUrl = const Value.absent(),
    this.upiId = const Value.absent(),
    this.joinedAt = const Value.absent(),
    this.leftAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFlatMembersCompanion.insert({
    required String id,
    required String flatId,
    required String userId,
    required String role,
    required String status,
    required String fullName,
    this.avatarUrl = const Value.absent(),
    this.upiId = const Value.absent(),
    required DateTime joinedAt,
    this.leftAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       userId = Value(userId),
       role = Value(role),
       status = Value(status),
       fullName = Value(fullName),
       joinedAt = Value(joinedAt);
  static Insertable<CachedFlatMember> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? userId,
    Expression<String>? role,
    Expression<String>? status,
    Expression<String>? fullName,
    Expression<String>? avatarUrl,
    Expression<String>? upiId,
    Expression<DateTime>? joinedAt,
    Expression<DateTime>? leftAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (userId != null) 'user_id': userId,
      if (role != null) 'role': role,
      if (status != null) 'status': status,
      if (fullName != null) 'full_name': fullName,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (upiId != null) 'upi_id': upiId,
      if (joinedAt != null) 'joined_at': joinedAt,
      if (leftAt != null) 'left_at': leftAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFlatMembersCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? userId,
    Value<String>? role,
    Value<String>? status,
    Value<String>? fullName,
    Value<String?>? avatarUrl,
    Value<String?>? upiId,
    Value<DateTime>? joinedAt,
    Value<DateTime?>? leftAt,
    Value<int>? rowid,
  }) {
    return CachedFlatMembersCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      status: status ?? this.status,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      upiId: upiId ?? this.upiId,
      joinedAt: joinedAt ?? this.joinedAt,
      leftAt: leftAt ?? this.leftAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (avatarUrl.present) {
      map['avatar_url'] = Variable<String>(avatarUrl.value);
    }
    if (upiId.present) {
      map['upi_id'] = Variable<String>(upiId.value);
    }
    if (joinedAt.present) {
      map['joined_at'] = Variable<DateTime>(joinedAt.value);
    }
    if (leftAt.present) {
      map['left_at'] = Variable<DateTime>(leftAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFlatMembersCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('userId: $userId, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('fullName: $fullName, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('upiId: $upiId, ')
          ..write('joinedAt: $joinedAt, ')
          ..write('leftAt: $leftAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedRecurringBillsTable extends CachedRecurringBills
    with TableInfo<$CachedRecurringBillsTable, CachedRecurringBill> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedRecurringBillsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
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
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedAmountPaiseMeta =
      const VerificationMeta('expectedAmountPaise');
  @override
  late final GeneratedColumn<int> expectedAmountPaise = GeneratedColumn<int>(
    'expected_amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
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
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("active" IN (0, 1))',
    ),
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    name,
    category,
    expectedAmountPaise,
    frequency,
    dueDay,
    active,
    createdBy,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_recurring_bills';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedRecurringBill> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('expected_amount_paise')) {
      context.handle(
        _expectedAmountPaiseMeta,
        expectedAmountPaise.isAcceptableOrUnknown(
          data['expected_amount_paise']!,
          _expectedAmountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedAmountPaiseMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    } else if (isInserting) {
      context.missing(_dueDayMeta);
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedRecurringBill map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedRecurringBill(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      expectedAmountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_amount_paise'],
      )!,
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedRecurringBillsTable createAlias(String alias) {
    return $CachedRecurringBillsTable(attachedDatabase, alias);
  }
}

class CachedRecurringBill extends DataClass
    implements Insertable<CachedRecurringBill> {
  final String id;
  final String flatId;
  final String name;
  final String category;
  final int expectedAmountPaise;
  final String frequency;
  final int dueDay;
  final bool active;
  final String createdBy;
  final DateTime updatedAt;
  const CachedRecurringBill({
    required this.id,
    required this.flatId,
    required this.name,
    required this.category,
    required this.expectedAmountPaise,
    required this.frequency,
    required this.dueDay,
    required this.active,
    required this.createdBy,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['expected_amount_paise'] = Variable<int>(expectedAmountPaise);
    map['frequency'] = Variable<String>(frequency);
    map['due_day'] = Variable<int>(dueDay);
    map['active'] = Variable<bool>(active);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedRecurringBillsCompanion toCompanion(bool nullToAbsent) {
    return CachedRecurringBillsCompanion(
      id: Value(id),
      flatId: Value(flatId),
      name: Value(name),
      category: Value(category),
      expectedAmountPaise: Value(expectedAmountPaise),
      frequency: Value(frequency),
      dueDay: Value(dueDay),
      active: Value(active),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedRecurringBill.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedRecurringBill(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      expectedAmountPaise: serializer.fromJson<int>(
        json['expectedAmountPaise'],
      ),
      frequency: serializer.fromJson<String>(json['frequency']),
      dueDay: serializer.fromJson<int>(json['dueDay']),
      active: serializer.fromJson<bool>(json['active']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'expectedAmountPaise': serializer.toJson<int>(expectedAmountPaise),
      'frequency': serializer.toJson<String>(frequency),
      'dueDay': serializer.toJson<int>(dueDay),
      'active': serializer.toJson<bool>(active),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedRecurringBill copyWith({
    String? id,
    String? flatId,
    String? name,
    String? category,
    int? expectedAmountPaise,
    String? frequency,
    int? dueDay,
    bool? active,
    String? createdBy,
    DateTime? updatedAt,
  }) => CachedRecurringBill(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    name: name ?? this.name,
    category: category ?? this.category,
    expectedAmountPaise: expectedAmountPaise ?? this.expectedAmountPaise,
    frequency: frequency ?? this.frequency,
    dueDay: dueDay ?? this.dueDay,
    active: active ?? this.active,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedRecurringBill copyWithCompanion(CachedRecurringBillsCompanion data) {
    return CachedRecurringBill(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      expectedAmountPaise: data.expectedAmountPaise.present
          ? data.expectedAmountPaise.value
          : this.expectedAmountPaise,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      active: data.active.present ? data.active.value : this.active,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedRecurringBill(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('expectedAmountPaise: $expectedAmountPaise, ')
          ..write('frequency: $frequency, ')
          ..write('dueDay: $dueDay, ')
          ..write('active: $active, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    name,
    category,
    expectedAmountPaise,
    frequency,
    dueDay,
    active,
    createdBy,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedRecurringBill &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.name == this.name &&
          other.category == this.category &&
          other.expectedAmountPaise == this.expectedAmountPaise &&
          other.frequency == this.frequency &&
          other.dueDay == this.dueDay &&
          other.active == this.active &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt);
}

class CachedRecurringBillsCompanion
    extends UpdateCompanion<CachedRecurringBill> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> name;
  final Value<String> category;
  final Value<int> expectedAmountPaise;
  final Value<String> frequency;
  final Value<int> dueDay;
  final Value<bool> active;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedRecurringBillsCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.expectedAmountPaise = const Value.absent(),
    this.frequency = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.active = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedRecurringBillsCompanion.insert({
    required String id,
    required String flatId,
    required String name,
    required String category,
    required int expectedAmountPaise,
    required String frequency,
    required int dueDay,
    required bool active,
    required String createdBy,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       name = Value(name),
       category = Value(category),
       expectedAmountPaise = Value(expectedAmountPaise),
       frequency = Value(frequency),
       dueDay = Value(dueDay),
       active = Value(active),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt);
  static Insertable<CachedRecurringBill> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? name,
    Expression<String>? category,
    Expression<int>? expectedAmountPaise,
    Expression<String>? frequency,
    Expression<int>? dueDay,
    Expression<bool>? active,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (expectedAmountPaise != null)
        'expected_amount_paise': expectedAmountPaise,
      if (frequency != null) 'frequency': frequency,
      if (dueDay != null) 'due_day': dueDay,
      if (active != null) 'active': active,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedRecurringBillsCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? name,
    Value<String>? category,
    Value<int>? expectedAmountPaise,
    Value<String>? frequency,
    Value<int>? dueDay,
    Value<bool>? active,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedRecurringBillsCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      name: name ?? this.name,
      category: category ?? this.category,
      expectedAmountPaise: expectedAmountPaise ?? this.expectedAmountPaise,
      frequency: frequency ?? this.frequency,
      dueDay: dueDay ?? this.dueDay,
      active: active ?? this.active,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (expectedAmountPaise.present) {
      map['expected_amount_paise'] = Variable<int>(expectedAmountPaise.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedRecurringBillsCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('expectedAmountPaise: $expectedAmountPaise, ')
          ..write('frequency: $frequency, ')
          ..write('dueDay: $dueDay, ')
          ..write('active: $active, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedBillInstancesTable extends CachedBillInstances
    with TableInfo<$CachedBillInstancesTable, CachedBillInstance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedBillInstancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recurringBillIdMeta = const VerificationMeta(
    'recurringBillId',
  );
  @override
  late final GeneratedColumn<String> recurringBillId = GeneratedColumn<String>(
    'recurring_bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billingMonthMeta = const VerificationMeta(
    'billingMonth',
  );
  @override
  late final GeneratedColumn<DateTime> billingMonth = GeneratedColumn<DateTime>(
    'billing_month',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedAmountPaiseMeta =
      const VerificationMeta('expectedAmountPaise');
  @override
  late final GeneratedColumn<int> expectedAmountPaise = GeneratedColumn<int>(
    'expected_amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualAmountPaiseMeta = const VerificationMeta(
    'actualAmountPaise',
  );
  @override
  late final GeneratedColumn<int> actualAmountPaise = GeneratedColumn<int>(
    'actual_amount_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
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
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  @override
  late final GeneratedColumn<DateTime> paidAt = GeneratedColumn<DateTime>(
    'paid_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    recurringBillId,
    billingMonth,
    expectedAmountPaise,
    actualAmountPaise,
    dueDate,
    status,
    paidAt,
    createdBy,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_bill_instances';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedBillInstance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('recurring_bill_id')) {
      context.handle(
        _recurringBillIdMeta,
        recurringBillId.isAcceptableOrUnknown(
          data['recurring_bill_id']!,
          _recurringBillIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recurringBillIdMeta);
    }
    if (data.containsKey('billing_month')) {
      context.handle(
        _billingMonthMeta,
        billingMonth.isAcceptableOrUnknown(
          data['billing_month']!,
          _billingMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_billingMonthMeta);
    }
    if (data.containsKey('expected_amount_paise')) {
      context.handle(
        _expectedAmountPaiseMeta,
        expectedAmountPaise.isAcceptableOrUnknown(
          data['expected_amount_paise']!,
          _expectedAmountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedAmountPaiseMeta);
    }
    if (data.containsKey('actual_amount_paise')) {
      context.handle(
        _actualAmountPaiseMeta,
        actualAmountPaise.isAcceptableOrUnknown(
          data['actual_amount_paise']!,
          _actualAmountPaiseMeta,
        ),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('paid_at')) {
      context.handle(
        _paidAtMeta,
        paidAt.isAcceptableOrUnknown(data['paid_at']!, _paidAtMeta),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedBillInstance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedBillInstance(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      recurringBillId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurring_bill_id'],
      )!,
      billingMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}billing_month'],
      )!,
      expectedAmountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_amount_paise'],
      )!,
      actualAmountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_amount_paise'],
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      paidAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paid_at'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedBillInstancesTable createAlias(String alias) {
    return $CachedBillInstancesTable(attachedDatabase, alias);
  }
}

class CachedBillInstance extends DataClass
    implements Insertable<CachedBillInstance> {
  final String id;
  final String flatId;
  final String recurringBillId;
  final DateTime billingMonth;
  final int expectedAmountPaise;
  final int? actualAmountPaise;
  final DateTime dueDate;
  final String status;
  final DateTime? paidAt;
  final String createdBy;
  final DateTime updatedAt;
  const CachedBillInstance({
    required this.id,
    required this.flatId,
    required this.recurringBillId,
    required this.billingMonth,
    required this.expectedAmountPaise,
    this.actualAmountPaise,
    required this.dueDate,
    required this.status,
    this.paidAt,
    required this.createdBy,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['recurring_bill_id'] = Variable<String>(recurringBillId);
    map['billing_month'] = Variable<DateTime>(billingMonth);
    map['expected_amount_paise'] = Variable<int>(expectedAmountPaise);
    if (!nullToAbsent || actualAmountPaise != null) {
      map['actual_amount_paise'] = Variable<int>(actualAmountPaise);
    }
    map['due_date'] = Variable<DateTime>(dueDate);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || paidAt != null) {
      map['paid_at'] = Variable<DateTime>(paidAt);
    }
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedBillInstancesCompanion toCompanion(bool nullToAbsent) {
    return CachedBillInstancesCompanion(
      id: Value(id),
      flatId: Value(flatId),
      recurringBillId: Value(recurringBillId),
      billingMonth: Value(billingMonth),
      expectedAmountPaise: Value(expectedAmountPaise),
      actualAmountPaise: actualAmountPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(actualAmountPaise),
      dueDate: Value(dueDate),
      status: Value(status),
      paidAt: paidAt == null && nullToAbsent
          ? const Value.absent()
          : Value(paidAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedBillInstance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedBillInstance(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      recurringBillId: serializer.fromJson<String>(json['recurringBillId']),
      billingMonth: serializer.fromJson<DateTime>(json['billingMonth']),
      expectedAmountPaise: serializer.fromJson<int>(
        json['expectedAmountPaise'],
      ),
      actualAmountPaise: serializer.fromJson<int?>(json['actualAmountPaise']),
      dueDate: serializer.fromJson<DateTime>(json['dueDate']),
      status: serializer.fromJson<String>(json['status']),
      paidAt: serializer.fromJson<DateTime?>(json['paidAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'recurringBillId': serializer.toJson<String>(recurringBillId),
      'billingMonth': serializer.toJson<DateTime>(billingMonth),
      'expectedAmountPaise': serializer.toJson<int>(expectedAmountPaise),
      'actualAmountPaise': serializer.toJson<int?>(actualAmountPaise),
      'dueDate': serializer.toJson<DateTime>(dueDate),
      'status': serializer.toJson<String>(status),
      'paidAt': serializer.toJson<DateTime?>(paidAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedBillInstance copyWith({
    String? id,
    String? flatId,
    String? recurringBillId,
    DateTime? billingMonth,
    int? expectedAmountPaise,
    Value<int?> actualAmountPaise = const Value.absent(),
    DateTime? dueDate,
    String? status,
    Value<DateTime?> paidAt = const Value.absent(),
    String? createdBy,
    DateTime? updatedAt,
  }) => CachedBillInstance(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    recurringBillId: recurringBillId ?? this.recurringBillId,
    billingMonth: billingMonth ?? this.billingMonth,
    expectedAmountPaise: expectedAmountPaise ?? this.expectedAmountPaise,
    actualAmountPaise: actualAmountPaise.present
        ? actualAmountPaise.value
        : this.actualAmountPaise,
    dueDate: dueDate ?? this.dueDate,
    status: status ?? this.status,
    paidAt: paidAt.present ? paidAt.value : this.paidAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedBillInstance copyWithCompanion(CachedBillInstancesCompanion data) {
    return CachedBillInstance(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      recurringBillId: data.recurringBillId.present
          ? data.recurringBillId.value
          : this.recurringBillId,
      billingMonth: data.billingMonth.present
          ? data.billingMonth.value
          : this.billingMonth,
      expectedAmountPaise: data.expectedAmountPaise.present
          ? data.expectedAmountPaise.value
          : this.expectedAmountPaise,
      actualAmountPaise: data.actualAmountPaise.present
          ? data.actualAmountPaise.value
          : this.actualAmountPaise,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      status: data.status.present ? data.status.value : this.status,
      paidAt: data.paidAt.present ? data.paidAt.value : this.paidAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedBillInstance(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('recurringBillId: $recurringBillId, ')
          ..write('billingMonth: $billingMonth, ')
          ..write('expectedAmountPaise: $expectedAmountPaise, ')
          ..write('actualAmountPaise: $actualAmountPaise, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('paidAt: $paidAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    recurringBillId,
    billingMonth,
    expectedAmountPaise,
    actualAmountPaise,
    dueDate,
    status,
    paidAt,
    createdBy,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedBillInstance &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.recurringBillId == this.recurringBillId &&
          other.billingMonth == this.billingMonth &&
          other.expectedAmountPaise == this.expectedAmountPaise &&
          other.actualAmountPaise == this.actualAmountPaise &&
          other.dueDate == this.dueDate &&
          other.status == this.status &&
          other.paidAt == this.paidAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt);
}

class CachedBillInstancesCompanion extends UpdateCompanion<CachedBillInstance> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> recurringBillId;
  final Value<DateTime> billingMonth;
  final Value<int> expectedAmountPaise;
  final Value<int?> actualAmountPaise;
  final Value<DateTime> dueDate;
  final Value<String> status;
  final Value<DateTime?> paidAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedBillInstancesCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.recurringBillId = const Value.absent(),
    this.billingMonth = const Value.absent(),
    this.expectedAmountPaise = const Value.absent(),
    this.actualAmountPaise = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedBillInstancesCompanion.insert({
    required String id,
    required String flatId,
    required String recurringBillId,
    required DateTime billingMonth,
    required int expectedAmountPaise,
    this.actualAmountPaise = const Value.absent(),
    required DateTime dueDate,
    required String status,
    this.paidAt = const Value.absent(),
    required String createdBy,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       recurringBillId = Value(recurringBillId),
       billingMonth = Value(billingMonth),
       expectedAmountPaise = Value(expectedAmountPaise),
       dueDate = Value(dueDate),
       status = Value(status),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt);
  static Insertable<CachedBillInstance> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? recurringBillId,
    Expression<DateTime>? billingMonth,
    Expression<int>? expectedAmountPaise,
    Expression<int>? actualAmountPaise,
    Expression<DateTime>? dueDate,
    Expression<String>? status,
    Expression<DateTime>? paidAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (recurringBillId != null) 'recurring_bill_id': recurringBillId,
      if (billingMonth != null) 'billing_month': billingMonth,
      if (expectedAmountPaise != null)
        'expected_amount_paise': expectedAmountPaise,
      if (actualAmountPaise != null) 'actual_amount_paise': actualAmountPaise,
      if (dueDate != null) 'due_date': dueDate,
      if (status != null) 'status': status,
      if (paidAt != null) 'paid_at': paidAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedBillInstancesCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? recurringBillId,
    Value<DateTime>? billingMonth,
    Value<int>? expectedAmountPaise,
    Value<int?>? actualAmountPaise,
    Value<DateTime>? dueDate,
    Value<String>? status,
    Value<DateTime?>? paidAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedBillInstancesCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      recurringBillId: recurringBillId ?? this.recurringBillId,
      billingMonth: billingMonth ?? this.billingMonth,
      expectedAmountPaise: expectedAmountPaise ?? this.expectedAmountPaise,
      actualAmountPaise: actualAmountPaise ?? this.actualAmountPaise,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (recurringBillId.present) {
      map['recurring_bill_id'] = Variable<String>(recurringBillId.value);
    }
    if (billingMonth.present) {
      map['billing_month'] = Variable<DateTime>(billingMonth.value);
    }
    if (expectedAmountPaise.present) {
      map['expected_amount_paise'] = Variable<int>(expectedAmountPaise.value);
    }
    if (actualAmountPaise.present) {
      map['actual_amount_paise'] = Variable<int>(actualAmountPaise.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (paidAt.present) {
      map['paid_at'] = Variable<DateTime>(paidAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedBillInstancesCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('recurringBillId: $recurringBillId, ')
          ..write('billingMonth: $billingMonth, ')
          ..write('expectedAmountPaise: $expectedAmountPaise, ')
          ..write('actualAmountPaise: $actualAmountPaise, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('paidAt: $paidAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPaymentEventsTable extends CachedPaymentEvents
    with TableInfo<$CachedPaymentEventsTable, CachedPaymentEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPaymentEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billInstanceIdMeta = const VerificationMeta(
    'billInstanceId',
  );
  @override
  late final GeneratedColumn<String> billInstanceId = GeneratedColumn<String>(
    'bill_instance_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detectedAtMeta = const VerificationMeta(
    'detectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> detectedAt = GeneratedColumn<DateTime>(
    'detected_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceHashMeta = const VerificationMeta(
    'referenceHash',
  );
  @override
  late final GeneratedColumn<String> referenceHash = GeneratedColumn<String>(
    'reference_hash',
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
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    billInstanceId,
    amountPaise,
    occurredAt,
    detectedAt,
    paymentMethod,
    source,
    reference,
    referenceHash,
    status,
    createdBy,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_payment_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPaymentEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('bill_instance_id')) {
      context.handle(
        _billInstanceIdMeta,
        billInstanceId.isAcceptableOrUnknown(
          data['bill_instance_id']!,
          _billInstanceIdMeta,
        ),
      );
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('detected_at')) {
      context.handle(
        _detectedAtMeta,
        detectedAt.isAcceptableOrUnknown(data['detected_at']!, _detectedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_detectedAtMeta);
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paymentMethodMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    if (data.containsKey('reference_hash')) {
      context.handle(
        _referenceHashMeta,
        referenceHash.isAcceptableOrUnknown(
          data['reference_hash']!,
          _referenceHashMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedPaymentEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPaymentEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      billInstanceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_instance_id'],
      ),
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      detectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}detected_at'],
      )!,
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      ),
      referenceHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_hash'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedPaymentEventsTable createAlias(String alias) {
    return $CachedPaymentEventsTable(attachedDatabase, alias);
  }
}

class CachedPaymentEvent extends DataClass
    implements Insertable<CachedPaymentEvent> {
  final String id;
  final String flatId;
  final String? billInstanceId;
  final int amountPaise;
  final DateTime occurredAt;
  final DateTime detectedAt;
  final String paymentMethod;
  final String source;
  final String? reference;
  final String? referenceHash;
  final String status;
  final String createdBy;
  final DateTime updatedAt;
  const CachedPaymentEvent({
    required this.id,
    required this.flatId,
    this.billInstanceId,
    required this.amountPaise,
    required this.occurredAt,
    required this.detectedAt,
    required this.paymentMethod,
    required this.source,
    this.reference,
    this.referenceHash,
    required this.status,
    required this.createdBy,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    if (!nullToAbsent || billInstanceId != null) {
      map['bill_instance_id'] = Variable<String>(billInstanceId);
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['detected_at'] = Variable<DateTime>(detectedAt);
    map['payment_method'] = Variable<String>(paymentMethod);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || referenceHash != null) {
      map['reference_hash'] = Variable<String>(referenceHash);
    }
    map['status'] = Variable<String>(status);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedPaymentEventsCompanion toCompanion(bool nullToAbsent) {
    return CachedPaymentEventsCompanion(
      id: Value(id),
      flatId: Value(flatId),
      billInstanceId: billInstanceId == null && nullToAbsent
          ? const Value.absent()
          : Value(billInstanceId),
      amountPaise: Value(amountPaise),
      occurredAt: Value(occurredAt),
      detectedAt: Value(detectedAt),
      paymentMethod: Value(paymentMethod),
      source: Value(source),
      reference: reference == null && nullToAbsent
          ? const Value.absent()
          : Value(reference),
      referenceHash: referenceHash == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceHash),
      status: Value(status),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedPaymentEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPaymentEvent(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      billInstanceId: serializer.fromJson<String?>(json['billInstanceId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      detectedAt: serializer.fromJson<DateTime>(json['detectedAt']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      source: serializer.fromJson<String>(json['source']),
      reference: serializer.fromJson<String?>(json['reference']),
      referenceHash: serializer.fromJson<String?>(json['referenceHash']),
      status: serializer.fromJson<String>(json['status']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'billInstanceId': serializer.toJson<String?>(billInstanceId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'detectedAt': serializer.toJson<DateTime>(detectedAt),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'source': serializer.toJson<String>(source),
      'reference': serializer.toJson<String?>(reference),
      'referenceHash': serializer.toJson<String?>(referenceHash),
      'status': serializer.toJson<String>(status),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedPaymentEvent copyWith({
    String? id,
    String? flatId,
    Value<String?> billInstanceId = const Value.absent(),
    int? amountPaise,
    DateTime? occurredAt,
    DateTime? detectedAt,
    String? paymentMethod,
    String? source,
    Value<String?> reference = const Value.absent(),
    Value<String?> referenceHash = const Value.absent(),
    String? status,
    String? createdBy,
    DateTime? updatedAt,
  }) => CachedPaymentEvent(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    billInstanceId: billInstanceId.present
        ? billInstanceId.value
        : this.billInstanceId,
    amountPaise: amountPaise ?? this.amountPaise,
    occurredAt: occurredAt ?? this.occurredAt,
    detectedAt: detectedAt ?? this.detectedAt,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    source: source ?? this.source,
    reference: reference.present ? reference.value : this.reference,
    referenceHash: referenceHash.present
        ? referenceHash.value
        : this.referenceHash,
    status: status ?? this.status,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedPaymentEvent copyWithCompanion(CachedPaymentEventsCompanion data) {
    return CachedPaymentEvent(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      billInstanceId: data.billInstanceId.present
          ? data.billInstanceId.value
          : this.billInstanceId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      detectedAt: data.detectedAt.present
          ? data.detectedAt.value
          : this.detectedAt,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      source: data.source.present ? data.source.value : this.source,
      reference: data.reference.present ? data.reference.value : this.reference,
      referenceHash: data.referenceHash.present
          ? data.referenceHash.value
          : this.referenceHash,
      status: data.status.present ? data.status.value : this.status,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPaymentEvent(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('billInstanceId: $billInstanceId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('source: $source, ')
          ..write('reference: $reference, ')
          ..write('referenceHash: $referenceHash, ')
          ..write('status: $status, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    billInstanceId,
    amountPaise,
    occurredAt,
    detectedAt,
    paymentMethod,
    source,
    reference,
    referenceHash,
    status,
    createdBy,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPaymentEvent &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.billInstanceId == this.billInstanceId &&
          other.amountPaise == this.amountPaise &&
          other.occurredAt == this.occurredAt &&
          other.detectedAt == this.detectedAt &&
          other.paymentMethod == this.paymentMethod &&
          other.source == this.source &&
          other.reference == this.reference &&
          other.referenceHash == this.referenceHash &&
          other.status == this.status &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt);
}

class CachedPaymentEventsCompanion extends UpdateCompanion<CachedPaymentEvent> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String?> billInstanceId;
  final Value<int> amountPaise;
  final Value<DateTime> occurredAt;
  final Value<DateTime> detectedAt;
  final Value<String> paymentMethod;
  final Value<String> source;
  final Value<String?> reference;
  final Value<String?> referenceHash;
  final Value<String> status;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedPaymentEventsCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.billInstanceId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.detectedAt = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.source = const Value.absent(),
    this.reference = const Value.absent(),
    this.referenceHash = const Value.absent(),
    this.status = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPaymentEventsCompanion.insert({
    required String id,
    required String flatId,
    this.billInstanceId = const Value.absent(),
    required int amountPaise,
    required DateTime occurredAt,
    required DateTime detectedAt,
    required String paymentMethod,
    required String source,
    this.reference = const Value.absent(),
    this.referenceHash = const Value.absent(),
    required String status,
    required String createdBy,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       amountPaise = Value(amountPaise),
       occurredAt = Value(occurredAt),
       detectedAt = Value(detectedAt),
       paymentMethod = Value(paymentMethod),
       source = Value(source),
       status = Value(status),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt);
  static Insertable<CachedPaymentEvent> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? billInstanceId,
    Expression<int>? amountPaise,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? detectedAt,
    Expression<String>? paymentMethod,
    Expression<String>? source,
    Expression<String>? reference,
    Expression<String>? referenceHash,
    Expression<String>? status,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (billInstanceId != null) 'bill_instance_id': billInstanceId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (detectedAt != null) 'detected_at': detectedAt,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (source != null) 'source': source,
      if (reference != null) 'reference': reference,
      if (referenceHash != null) 'reference_hash': referenceHash,
      if (status != null) 'status': status,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPaymentEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String?>? billInstanceId,
    Value<int>? amountPaise,
    Value<DateTime>? occurredAt,
    Value<DateTime>? detectedAt,
    Value<String>? paymentMethod,
    Value<String>? source,
    Value<String?>? reference,
    Value<String?>? referenceHash,
    Value<String>? status,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedPaymentEventsCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      billInstanceId: billInstanceId ?? this.billInstanceId,
      amountPaise: amountPaise ?? this.amountPaise,
      occurredAt: occurredAt ?? this.occurredAt,
      detectedAt: detectedAt ?? this.detectedAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      source: source ?? this.source,
      reference: reference ?? this.reference,
      referenceHash: referenceHash ?? this.referenceHash,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (billInstanceId.present) {
      map['bill_instance_id'] = Variable<String>(billInstanceId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (detectedAt.present) {
      map['detected_at'] = Variable<DateTime>(detectedAt.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (referenceHash.present) {
      map['reference_hash'] = Variable<String>(referenceHash.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPaymentEventsCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('billInstanceId: $billInstanceId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('source: $source, ')
          ..write('reference: $reference, ')
          ..write('referenceHash: $referenceHash, ')
          ..write('status: $status, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedExpenseDraftsTable extends CachedExpenseDrafts
    with TableInfo<$CachedExpenseDraftsTable, CachedExpenseDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedExpenseDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentEventIdMeta = const VerificationMeta(
    'paymentEventId',
  );
  @override
  late final GeneratedColumn<String> paymentEventId = GeneratedColumn<String>(
    'payment_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _billInstanceIdMeta = const VerificationMeta(
    'billInstanceId',
  );
  @override
  late final GeneratedColumn<String> billInstanceId = GeneratedColumn<String>(
    'bill_instance_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payerMemberIdMeta = const VerificationMeta(
    'payerMemberId',
  );
  @override
  late final GeneratedColumn<String> payerMemberId = GeneratedColumn<String>(
    'payer_member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _draftSourceMeta = const VerificationMeta(
    'draftSource',
  );
  @override
  late final GeneratedColumn<String> draftSource = GeneratedColumn<String>(
    'draft_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    paymentEventId,
    billInstanceId,
    createdBy,
    payerMemberId,
    amountPaise,
    description,
    category,
    draftSource,
    status,
    occurredAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_expense_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedExpenseDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('payment_event_id')) {
      context.handle(
        _paymentEventIdMeta,
        paymentEventId.isAcceptableOrUnknown(
          data['payment_event_id']!,
          _paymentEventIdMeta,
        ),
      );
    }
    if (data.containsKey('bill_instance_id')) {
      context.handle(
        _billInstanceIdMeta,
        billInstanceId.isAcceptableOrUnknown(
          data['bill_instance_id']!,
          _billInstanceIdMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('payer_member_id')) {
      context.handle(
        _payerMemberIdMeta,
        payerMemberId.isAcceptableOrUnknown(
          data['payer_member_id']!,
          _payerMemberIdMeta,
        ),
      );
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('draft_source')) {
      context.handle(
        _draftSourceMeta,
        draftSource.isAcceptableOrUnknown(
          data['draft_source']!,
          _draftSourceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_draftSourceMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedExpenseDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedExpenseDraft(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      paymentEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_event_id'],
      ),
      billInstanceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_instance_id'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      payerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payer_member_id'],
      ),
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      draftSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_source'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedExpenseDraftsTable createAlias(String alias) {
    return $CachedExpenseDraftsTable(attachedDatabase, alias);
  }
}

class CachedExpenseDraft extends DataClass
    implements Insertable<CachedExpenseDraft> {
  final String id;
  final String flatId;
  final String? paymentEventId;
  final String? billInstanceId;
  final String createdBy;
  final String? payerMemberId;
  final int amountPaise;
  final String description;
  final String category;
  final String draftSource;
  final String status;
  final DateTime occurredAt;
  final DateTime updatedAt;
  const CachedExpenseDraft({
    required this.id,
    required this.flatId,
    this.paymentEventId,
    this.billInstanceId,
    required this.createdBy,
    this.payerMemberId,
    required this.amountPaise,
    required this.description,
    required this.category,
    required this.draftSource,
    required this.status,
    required this.occurredAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    if (!nullToAbsent || paymentEventId != null) {
      map['payment_event_id'] = Variable<String>(paymentEventId);
    }
    if (!nullToAbsent || billInstanceId != null) {
      map['bill_instance_id'] = Variable<String>(billInstanceId);
    }
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || payerMemberId != null) {
      map['payer_member_id'] = Variable<String>(payerMemberId);
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    map['description'] = Variable<String>(description);
    map['category'] = Variable<String>(category);
    map['draft_source'] = Variable<String>(draftSource);
    map['status'] = Variable<String>(status);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedExpenseDraftsCompanion toCompanion(bool nullToAbsent) {
    return CachedExpenseDraftsCompanion(
      id: Value(id),
      flatId: Value(flatId),
      paymentEventId: paymentEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentEventId),
      billInstanceId: billInstanceId == null && nullToAbsent
          ? const Value.absent()
          : Value(billInstanceId),
      createdBy: Value(createdBy),
      payerMemberId: payerMemberId == null && nullToAbsent
          ? const Value.absent()
          : Value(payerMemberId),
      amountPaise: Value(amountPaise),
      description: Value(description),
      category: Value(category),
      draftSource: Value(draftSource),
      status: Value(status),
      occurredAt: Value(occurredAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedExpenseDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedExpenseDraft(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      paymentEventId: serializer.fromJson<String?>(json['paymentEventId']),
      billInstanceId: serializer.fromJson<String?>(json['billInstanceId']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      payerMemberId: serializer.fromJson<String?>(json['payerMemberId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      description: serializer.fromJson<String>(json['description']),
      category: serializer.fromJson<String>(json['category']),
      draftSource: serializer.fromJson<String>(json['draftSource']),
      status: serializer.fromJson<String>(json['status']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'paymentEventId': serializer.toJson<String?>(paymentEventId),
      'billInstanceId': serializer.toJson<String?>(billInstanceId),
      'createdBy': serializer.toJson<String>(createdBy),
      'payerMemberId': serializer.toJson<String?>(payerMemberId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'description': serializer.toJson<String>(description),
      'category': serializer.toJson<String>(category),
      'draftSource': serializer.toJson<String>(draftSource),
      'status': serializer.toJson<String>(status),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedExpenseDraft copyWith({
    String? id,
    String? flatId,
    Value<String?> paymentEventId = const Value.absent(),
    Value<String?> billInstanceId = const Value.absent(),
    String? createdBy,
    Value<String?> payerMemberId = const Value.absent(),
    int? amountPaise,
    String? description,
    String? category,
    String? draftSource,
    String? status,
    DateTime? occurredAt,
    DateTime? updatedAt,
  }) => CachedExpenseDraft(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    paymentEventId: paymentEventId.present
        ? paymentEventId.value
        : this.paymentEventId,
    billInstanceId: billInstanceId.present
        ? billInstanceId.value
        : this.billInstanceId,
    createdBy: createdBy ?? this.createdBy,
    payerMemberId: payerMemberId.present
        ? payerMemberId.value
        : this.payerMemberId,
    amountPaise: amountPaise ?? this.amountPaise,
    description: description ?? this.description,
    category: category ?? this.category,
    draftSource: draftSource ?? this.draftSource,
    status: status ?? this.status,
    occurredAt: occurredAt ?? this.occurredAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedExpenseDraft copyWithCompanion(CachedExpenseDraftsCompanion data) {
    return CachedExpenseDraft(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      paymentEventId: data.paymentEventId.present
          ? data.paymentEventId.value
          : this.paymentEventId,
      billInstanceId: data.billInstanceId.present
          ? data.billInstanceId.value
          : this.billInstanceId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      payerMemberId: data.payerMemberId.present
          ? data.payerMemberId.value
          : this.payerMemberId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      description: data.description.present
          ? data.description.value
          : this.description,
      category: data.category.present ? data.category.value : this.category,
      draftSource: data.draftSource.present
          ? data.draftSource.value
          : this.draftSource,
      status: data.status.present ? data.status.value : this.status,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedExpenseDraft(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('paymentEventId: $paymentEventId, ')
          ..write('billInstanceId: $billInstanceId, ')
          ..write('createdBy: $createdBy, ')
          ..write('payerMemberId: $payerMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('draftSource: $draftSource, ')
          ..write('status: $status, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    paymentEventId,
    billInstanceId,
    createdBy,
    payerMemberId,
    amountPaise,
    description,
    category,
    draftSource,
    status,
    occurredAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedExpenseDraft &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.paymentEventId == this.paymentEventId &&
          other.billInstanceId == this.billInstanceId &&
          other.createdBy == this.createdBy &&
          other.payerMemberId == this.payerMemberId &&
          other.amountPaise == this.amountPaise &&
          other.description == this.description &&
          other.category == this.category &&
          other.draftSource == this.draftSource &&
          other.status == this.status &&
          other.occurredAt == this.occurredAt &&
          other.updatedAt == this.updatedAt);
}

class CachedExpenseDraftsCompanion extends UpdateCompanion<CachedExpenseDraft> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String?> paymentEventId;
  final Value<String?> billInstanceId;
  final Value<String> createdBy;
  final Value<String?> payerMemberId;
  final Value<int> amountPaise;
  final Value<String> description;
  final Value<String> category;
  final Value<String> draftSource;
  final Value<String> status;
  final Value<DateTime> occurredAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedExpenseDraftsCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.paymentEventId = const Value.absent(),
    this.billInstanceId = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.payerMemberId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.description = const Value.absent(),
    this.category = const Value.absent(),
    this.draftSource = const Value.absent(),
    this.status = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedExpenseDraftsCompanion.insert({
    required String id,
    required String flatId,
    this.paymentEventId = const Value.absent(),
    this.billInstanceId = const Value.absent(),
    required String createdBy,
    this.payerMemberId = const Value.absent(),
    required int amountPaise,
    required String description,
    required String category,
    required String draftSource,
    required String status,
    required DateTime occurredAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       createdBy = Value(createdBy),
       amountPaise = Value(amountPaise),
       description = Value(description),
       category = Value(category),
       draftSource = Value(draftSource),
       status = Value(status),
       occurredAt = Value(occurredAt),
       updatedAt = Value(updatedAt);
  static Insertable<CachedExpenseDraft> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? paymentEventId,
    Expression<String>? billInstanceId,
    Expression<String>? createdBy,
    Expression<String>? payerMemberId,
    Expression<int>? amountPaise,
    Expression<String>? description,
    Expression<String>? category,
    Expression<String>? draftSource,
    Expression<String>? status,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (paymentEventId != null) 'payment_event_id': paymentEventId,
      if (billInstanceId != null) 'bill_instance_id': billInstanceId,
      if (createdBy != null) 'created_by': createdBy,
      if (payerMemberId != null) 'payer_member_id': payerMemberId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      if (draftSource != null) 'draft_source': draftSource,
      if (status != null) 'status': status,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedExpenseDraftsCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String?>? paymentEventId,
    Value<String?>? billInstanceId,
    Value<String>? createdBy,
    Value<String?>? payerMemberId,
    Value<int>? amountPaise,
    Value<String>? description,
    Value<String>? category,
    Value<String>? draftSource,
    Value<String>? status,
    Value<DateTime>? occurredAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedExpenseDraftsCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      paymentEventId: paymentEventId ?? this.paymentEventId,
      billInstanceId: billInstanceId ?? this.billInstanceId,
      createdBy: createdBy ?? this.createdBy,
      payerMemberId: payerMemberId ?? this.payerMemberId,
      amountPaise: amountPaise ?? this.amountPaise,
      description: description ?? this.description,
      category: category ?? this.category,
      draftSource: draftSource ?? this.draftSource,
      status: status ?? this.status,
      occurredAt: occurredAt ?? this.occurredAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (paymentEventId.present) {
      map['payment_event_id'] = Variable<String>(paymentEventId.value);
    }
    if (billInstanceId.present) {
      map['bill_instance_id'] = Variable<String>(billInstanceId.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (payerMemberId.present) {
      map['payer_member_id'] = Variable<String>(payerMemberId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (draftSource.present) {
      map['draft_source'] = Variable<String>(draftSource.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedExpenseDraftsCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('paymentEventId: $paymentEventId, ')
          ..write('billInstanceId: $billInstanceId, ')
          ..write('createdBy: $createdBy, ')
          ..write('payerMemberId: $payerMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('draftSource: $draftSource, ')
          ..write('status: $status, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedExpensesTable extends CachedExpenses
    with TableInfo<$CachedExpensesTable, CachedExpense> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedExpensesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expenseDraftIdMeta = const VerificationMeta(
    'expenseDraftId',
  );
  @override
  late final GeneratedColumn<String> expenseDraftId = GeneratedColumn<String>(
    'expense_draft_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paymentEventIdMeta = const VerificationMeta(
    'paymentEventId',
  );
  @override
  late final GeneratedColumn<String> paymentEventId = GeneratedColumn<String>(
    'payment_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _billInstanceIdMeta = const VerificationMeta(
    'billInstanceId',
  );
  @override
  late final GeneratedColumn<String> billInstanceId = GeneratedColumn<String>(
    'bill_instance_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payerMemberIdMeta = const VerificationMeta(
    'payerMemberId',
  );
  @override
  late final GeneratedColumn<String> payerMemberId = GeneratedColumn<String>(
    'payer_member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    expenseDraftId,
    paymentEventId,
    billInstanceId,
    createdBy,
    payerMemberId,
    amountPaise,
    description,
    category,
    occurredAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_expenses';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedExpense> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('expense_draft_id')) {
      context.handle(
        _expenseDraftIdMeta,
        expenseDraftId.isAcceptableOrUnknown(
          data['expense_draft_id']!,
          _expenseDraftIdMeta,
        ),
      );
    }
    if (data.containsKey('payment_event_id')) {
      context.handle(
        _paymentEventIdMeta,
        paymentEventId.isAcceptableOrUnknown(
          data['payment_event_id']!,
          _paymentEventIdMeta,
        ),
      );
    }
    if (data.containsKey('bill_instance_id')) {
      context.handle(
        _billInstanceIdMeta,
        billInstanceId.isAcceptableOrUnknown(
          data['bill_instance_id']!,
          _billInstanceIdMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('payer_member_id')) {
      context.handle(
        _payerMemberIdMeta,
        payerMemberId.isAcceptableOrUnknown(
          data['payer_member_id']!,
          _payerMemberIdMeta,
        ),
      );
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedExpense map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedExpense(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      expenseDraftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expense_draft_id'],
      ),
      paymentEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_event_id'],
      ),
      billInstanceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_instance_id'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      payerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payer_member_id'],
      ),
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedExpensesTable createAlias(String alias) {
    return $CachedExpensesTable(attachedDatabase, alias);
  }
}

class CachedExpense extends DataClass implements Insertable<CachedExpense> {
  final String id;
  final String flatId;
  final String? expenseDraftId;
  final String? paymentEventId;
  final String? billInstanceId;
  final String createdBy;
  final String? payerMemberId;
  final int amountPaise;
  final String description;
  final String category;
  final DateTime occurredAt;
  final DateTime updatedAt;
  const CachedExpense({
    required this.id,
    required this.flatId,
    this.expenseDraftId,
    this.paymentEventId,
    this.billInstanceId,
    required this.createdBy,
    this.payerMemberId,
    required this.amountPaise,
    required this.description,
    required this.category,
    required this.occurredAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    if (!nullToAbsent || expenseDraftId != null) {
      map['expense_draft_id'] = Variable<String>(expenseDraftId);
    }
    if (!nullToAbsent || paymentEventId != null) {
      map['payment_event_id'] = Variable<String>(paymentEventId);
    }
    if (!nullToAbsent || billInstanceId != null) {
      map['bill_instance_id'] = Variable<String>(billInstanceId);
    }
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || payerMemberId != null) {
      map['payer_member_id'] = Variable<String>(payerMemberId);
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    map['description'] = Variable<String>(description);
    map['category'] = Variable<String>(category);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedExpensesCompanion toCompanion(bool nullToAbsent) {
    return CachedExpensesCompanion(
      id: Value(id),
      flatId: Value(flatId),
      expenseDraftId: expenseDraftId == null && nullToAbsent
          ? const Value.absent()
          : Value(expenseDraftId),
      paymentEventId: paymentEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentEventId),
      billInstanceId: billInstanceId == null && nullToAbsent
          ? const Value.absent()
          : Value(billInstanceId),
      createdBy: Value(createdBy),
      payerMemberId: payerMemberId == null && nullToAbsent
          ? const Value.absent()
          : Value(payerMemberId),
      amountPaise: Value(amountPaise),
      description: Value(description),
      category: Value(category),
      occurredAt: Value(occurredAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedExpense.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedExpense(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      expenseDraftId: serializer.fromJson<String?>(json['expenseDraftId']),
      paymentEventId: serializer.fromJson<String?>(json['paymentEventId']),
      billInstanceId: serializer.fromJson<String?>(json['billInstanceId']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      payerMemberId: serializer.fromJson<String?>(json['payerMemberId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      description: serializer.fromJson<String>(json['description']),
      category: serializer.fromJson<String>(json['category']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'expenseDraftId': serializer.toJson<String?>(expenseDraftId),
      'paymentEventId': serializer.toJson<String?>(paymentEventId),
      'billInstanceId': serializer.toJson<String?>(billInstanceId),
      'createdBy': serializer.toJson<String>(createdBy),
      'payerMemberId': serializer.toJson<String?>(payerMemberId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'description': serializer.toJson<String>(description),
      'category': serializer.toJson<String>(category),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedExpense copyWith({
    String? id,
    String? flatId,
    Value<String?> expenseDraftId = const Value.absent(),
    Value<String?> paymentEventId = const Value.absent(),
    Value<String?> billInstanceId = const Value.absent(),
    String? createdBy,
    Value<String?> payerMemberId = const Value.absent(),
    int? amountPaise,
    String? description,
    String? category,
    DateTime? occurredAt,
    DateTime? updatedAt,
  }) => CachedExpense(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    expenseDraftId: expenseDraftId.present
        ? expenseDraftId.value
        : this.expenseDraftId,
    paymentEventId: paymentEventId.present
        ? paymentEventId.value
        : this.paymentEventId,
    billInstanceId: billInstanceId.present
        ? billInstanceId.value
        : this.billInstanceId,
    createdBy: createdBy ?? this.createdBy,
    payerMemberId: payerMemberId.present
        ? payerMemberId.value
        : this.payerMemberId,
    amountPaise: amountPaise ?? this.amountPaise,
    description: description ?? this.description,
    category: category ?? this.category,
    occurredAt: occurredAt ?? this.occurredAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedExpense copyWithCompanion(CachedExpensesCompanion data) {
    return CachedExpense(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      expenseDraftId: data.expenseDraftId.present
          ? data.expenseDraftId.value
          : this.expenseDraftId,
      paymentEventId: data.paymentEventId.present
          ? data.paymentEventId.value
          : this.paymentEventId,
      billInstanceId: data.billInstanceId.present
          ? data.billInstanceId.value
          : this.billInstanceId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      payerMemberId: data.payerMemberId.present
          ? data.payerMemberId.value
          : this.payerMemberId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      description: data.description.present
          ? data.description.value
          : this.description,
      category: data.category.present ? data.category.value : this.category,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedExpense(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('expenseDraftId: $expenseDraftId, ')
          ..write('paymentEventId: $paymentEventId, ')
          ..write('billInstanceId: $billInstanceId, ')
          ..write('createdBy: $createdBy, ')
          ..write('payerMemberId: $payerMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    expenseDraftId,
    paymentEventId,
    billInstanceId,
    createdBy,
    payerMemberId,
    amountPaise,
    description,
    category,
    occurredAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedExpense &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.expenseDraftId == this.expenseDraftId &&
          other.paymentEventId == this.paymentEventId &&
          other.billInstanceId == this.billInstanceId &&
          other.createdBy == this.createdBy &&
          other.payerMemberId == this.payerMemberId &&
          other.amountPaise == this.amountPaise &&
          other.description == this.description &&
          other.category == this.category &&
          other.occurredAt == this.occurredAt &&
          other.updatedAt == this.updatedAt);
}

class CachedExpensesCompanion extends UpdateCompanion<CachedExpense> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String?> expenseDraftId;
  final Value<String?> paymentEventId;
  final Value<String?> billInstanceId;
  final Value<String> createdBy;
  final Value<String?> payerMemberId;
  final Value<int> amountPaise;
  final Value<String> description;
  final Value<String> category;
  final Value<DateTime> occurredAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedExpensesCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.expenseDraftId = const Value.absent(),
    this.paymentEventId = const Value.absent(),
    this.billInstanceId = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.payerMemberId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.description = const Value.absent(),
    this.category = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedExpensesCompanion.insert({
    required String id,
    required String flatId,
    this.expenseDraftId = const Value.absent(),
    this.paymentEventId = const Value.absent(),
    this.billInstanceId = const Value.absent(),
    required String createdBy,
    this.payerMemberId = const Value.absent(),
    required int amountPaise,
    required String description,
    required String category,
    required DateTime occurredAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       createdBy = Value(createdBy),
       amountPaise = Value(amountPaise),
       description = Value(description),
       category = Value(category),
       occurredAt = Value(occurredAt),
       updatedAt = Value(updatedAt);
  static Insertable<CachedExpense> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? expenseDraftId,
    Expression<String>? paymentEventId,
    Expression<String>? billInstanceId,
    Expression<String>? createdBy,
    Expression<String>? payerMemberId,
    Expression<int>? amountPaise,
    Expression<String>? description,
    Expression<String>? category,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (expenseDraftId != null) 'expense_draft_id': expenseDraftId,
      if (paymentEventId != null) 'payment_event_id': paymentEventId,
      if (billInstanceId != null) 'bill_instance_id': billInstanceId,
      if (createdBy != null) 'created_by': createdBy,
      if (payerMemberId != null) 'payer_member_id': payerMemberId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedExpensesCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String?>? expenseDraftId,
    Value<String?>? paymentEventId,
    Value<String?>? billInstanceId,
    Value<String>? createdBy,
    Value<String?>? payerMemberId,
    Value<int>? amountPaise,
    Value<String>? description,
    Value<String>? category,
    Value<DateTime>? occurredAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedExpensesCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      expenseDraftId: expenseDraftId ?? this.expenseDraftId,
      paymentEventId: paymentEventId ?? this.paymentEventId,
      billInstanceId: billInstanceId ?? this.billInstanceId,
      createdBy: createdBy ?? this.createdBy,
      payerMemberId: payerMemberId ?? this.payerMemberId,
      amountPaise: amountPaise ?? this.amountPaise,
      description: description ?? this.description,
      category: category ?? this.category,
      occurredAt: occurredAt ?? this.occurredAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (expenseDraftId.present) {
      map['expense_draft_id'] = Variable<String>(expenseDraftId.value);
    }
    if (paymentEventId.present) {
      map['payment_event_id'] = Variable<String>(paymentEventId.value);
    }
    if (billInstanceId.present) {
      map['bill_instance_id'] = Variable<String>(billInstanceId.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (payerMemberId.present) {
      map['payer_member_id'] = Variable<String>(payerMemberId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedExpensesCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('expenseDraftId: $expenseDraftId, ')
          ..write('paymentEventId: $paymentEventId, ')
          ..write('billInstanceId: $billInstanceId, ')
          ..write('createdBy: $createdBy, ')
          ..write('payerMemberId: $payerMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedExpenseSplitsTable extends CachedExpenseSplits
    with TableInfo<$CachedExpenseSplitsTable, CachedExpenseSplit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedExpenseSplitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expenseIdMeta = const VerificationMeta(
    'expenseId',
  );
  @override
  late final GeneratedColumn<String> expenseId = GeneratedColumn<String>(
    'expense_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    expenseId,
    flatId,
    memberId,
    amountPaise,
    createdBy,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_expense_splits';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedExpenseSplit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('expense_id')) {
      context.handle(
        _expenseIdMeta,
        expenseId.isAcceptableOrUnknown(data['expense_id']!, _expenseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_expenseIdMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedExpenseSplit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedExpenseSplit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      expenseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expense_id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedExpenseSplitsTable createAlias(String alias) {
    return $CachedExpenseSplitsTable(attachedDatabase, alias);
  }
}

class CachedExpenseSplit extends DataClass
    implements Insertable<CachedExpenseSplit> {
  final String id;
  final String expenseId;
  final String flatId;
  final String memberId;
  final int amountPaise;
  final String createdBy;
  final DateTime updatedAt;
  const CachedExpenseSplit({
    required this.id,
    required this.expenseId,
    required this.flatId,
    required this.memberId,
    required this.amountPaise,
    required this.createdBy,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['expense_id'] = Variable<String>(expenseId);
    map['flat_id'] = Variable<String>(flatId);
    map['member_id'] = Variable<String>(memberId);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedExpenseSplitsCompanion toCompanion(bool nullToAbsent) {
    return CachedExpenseSplitsCompanion(
      id: Value(id),
      expenseId: Value(expenseId),
      flatId: Value(flatId),
      memberId: Value(memberId),
      amountPaise: Value(amountPaise),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedExpenseSplit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedExpenseSplit(
      id: serializer.fromJson<String>(json['id']),
      expenseId: serializer.fromJson<String>(json['expenseId']),
      flatId: serializer.fromJson<String>(json['flatId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'expenseId': serializer.toJson<String>(expenseId),
      'flatId': serializer.toJson<String>(flatId),
      'memberId': serializer.toJson<String>(memberId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedExpenseSplit copyWith({
    String? id,
    String? expenseId,
    String? flatId,
    String? memberId,
    int? amountPaise,
    String? createdBy,
    DateTime? updatedAt,
  }) => CachedExpenseSplit(
    id: id ?? this.id,
    expenseId: expenseId ?? this.expenseId,
    flatId: flatId ?? this.flatId,
    memberId: memberId ?? this.memberId,
    amountPaise: amountPaise ?? this.amountPaise,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedExpenseSplit copyWithCompanion(CachedExpenseSplitsCompanion data) {
    return CachedExpenseSplit(
      id: data.id.present ? data.id.value : this.id,
      expenseId: data.expenseId.present ? data.expenseId.value : this.expenseId,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedExpenseSplit(')
          ..write('id: $id, ')
          ..write('expenseId: $expenseId, ')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    expenseId,
    flatId,
    memberId,
    amountPaise,
    createdBy,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedExpenseSplit &&
          other.id == this.id &&
          other.expenseId == this.expenseId &&
          other.flatId == this.flatId &&
          other.memberId == this.memberId &&
          other.amountPaise == this.amountPaise &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt);
}

class CachedExpenseSplitsCompanion extends UpdateCompanion<CachedExpenseSplit> {
  final Value<String> id;
  final Value<String> expenseId;
  final Value<String> flatId;
  final Value<String> memberId;
  final Value<int> amountPaise;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedExpenseSplitsCompanion({
    this.id = const Value.absent(),
    this.expenseId = const Value.absent(),
    this.flatId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedExpenseSplitsCompanion.insert({
    required String id,
    required String expenseId,
    required String flatId,
    required String memberId,
    required int amountPaise,
    required String createdBy,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       expenseId = Value(expenseId),
       flatId = Value(flatId),
       memberId = Value(memberId),
       amountPaise = Value(amountPaise),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt);
  static Insertable<CachedExpenseSplit> custom({
    Expression<String>? id,
    Expression<String>? expenseId,
    Expression<String>? flatId,
    Expression<String>? memberId,
    Expression<int>? amountPaise,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (expenseId != null) 'expense_id': expenseId,
      if (flatId != null) 'flat_id': flatId,
      if (memberId != null) 'member_id': memberId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedExpenseSplitsCompanion copyWith({
    Value<String>? id,
    Value<String>? expenseId,
    Value<String>? flatId,
    Value<String>? memberId,
    Value<int>? amountPaise,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedExpenseSplitsCompanion(
      id: id ?? this.id,
      expenseId: expenseId ?? this.expenseId,
      flatId: flatId ?? this.flatId,
      memberId: memberId ?? this.memberId,
      amountPaise: amountPaise ?? this.amountPaise,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (expenseId.present) {
      map['expense_id'] = Variable<String>(expenseId.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedExpenseSplitsCompanion(')
          ..write('id: $id, ')
          ..write('expenseId: $expenseId, ')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedLedgerEntriesTable extends CachedLedgerEntries
    with TableInfo<$CachedLedgerEntriesTable, CachedLedgerEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedLedgerEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expenseIdMeta = const VerificationMeta(
    'expenseId',
  );
  @override
  late final GeneratedColumn<String> expenseId = GeneratedColumn<String>(
    'expense_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryTypeMeta = const VerificationMeta(
    'entryType',
  );
  @override
  late final GeneratedColumn<String> entryType = GeneratedColumn<String>(
    'entry_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceSplitIdMeta = const VerificationMeta(
    'sourceSplitId',
  );
  @override
  late final GeneratedColumn<String> sourceSplitId = GeneratedColumn<String>(
    'source_split_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    expenseId,
    memberId,
    entryType,
    amountPaise,
    sourceSplitId,
    createdBy,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_ledger_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedLedgerEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('expense_id')) {
      context.handle(
        _expenseIdMeta,
        expenseId.isAcceptableOrUnknown(data['expense_id']!, _expenseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_expenseIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('entry_type')) {
      context.handle(
        _entryTypeMeta,
        entryType.isAcceptableOrUnknown(data['entry_type']!, _entryTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entryTypeMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('source_split_id')) {
      context.handle(
        _sourceSplitIdMeta,
        sourceSplitId.isAcceptableOrUnknown(
          data['source_split_id']!,
          _sourceSplitIdMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedLedgerEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedLedgerEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      expenseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expense_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      entryType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_type'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      sourceSplitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_split_id'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedLedgerEntriesTable createAlias(String alias) {
    return $CachedLedgerEntriesTable(attachedDatabase, alias);
  }
}

class CachedLedgerEntry extends DataClass
    implements Insertable<CachedLedgerEntry> {
  final String id;
  final String flatId;
  final String expenseId;
  final String memberId;
  final String entryType;
  final int amountPaise;
  final String? sourceSplitId;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CachedLedgerEntry({
    required this.id,
    required this.flatId,
    required this.expenseId,
    required this.memberId,
    required this.entryType,
    required this.amountPaise,
    this.sourceSplitId,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['expense_id'] = Variable<String>(expenseId);
    map['member_id'] = Variable<String>(memberId);
    map['entry_type'] = Variable<String>(entryType);
    map['amount_paise'] = Variable<int>(amountPaise);
    if (!nullToAbsent || sourceSplitId != null) {
      map['source_split_id'] = Variable<String>(sourceSplitId);
    }
    map['created_by'] = Variable<String>(createdBy);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedLedgerEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedLedgerEntriesCompanion(
      id: Value(id),
      flatId: Value(flatId),
      expenseId: Value(expenseId),
      memberId: Value(memberId),
      entryType: Value(entryType),
      amountPaise: Value(amountPaise),
      sourceSplitId: sourceSplitId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceSplitId),
      createdBy: Value(createdBy),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedLedgerEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedLedgerEntry(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      expenseId: serializer.fromJson<String>(json['expenseId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      entryType: serializer.fromJson<String>(json['entryType']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      sourceSplitId: serializer.fromJson<String?>(json['sourceSplitId']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'expenseId': serializer.toJson<String>(expenseId),
      'memberId': serializer.toJson<String>(memberId),
      'entryType': serializer.toJson<String>(entryType),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'sourceSplitId': serializer.toJson<String?>(sourceSplitId),
      'createdBy': serializer.toJson<String>(createdBy),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedLedgerEntry copyWith({
    String? id,
    String? flatId,
    String? expenseId,
    String? memberId,
    String? entryType,
    int? amountPaise,
    Value<String?> sourceSplitId = const Value.absent(),
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CachedLedgerEntry(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    expenseId: expenseId ?? this.expenseId,
    memberId: memberId ?? this.memberId,
    entryType: entryType ?? this.entryType,
    amountPaise: amountPaise ?? this.amountPaise,
    sourceSplitId: sourceSplitId.present
        ? sourceSplitId.value
        : this.sourceSplitId,
    createdBy: createdBy ?? this.createdBy,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedLedgerEntry copyWithCompanion(CachedLedgerEntriesCompanion data) {
    return CachedLedgerEntry(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      expenseId: data.expenseId.present ? data.expenseId.value : this.expenseId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      entryType: data.entryType.present ? data.entryType.value : this.entryType,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      sourceSplitId: data.sourceSplitId.present
          ? data.sourceSplitId.value
          : this.sourceSplitId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedLedgerEntry(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('expenseId: $expenseId, ')
          ..write('memberId: $memberId, ')
          ..write('entryType: $entryType, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('sourceSplitId: $sourceSplitId, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    expenseId,
    memberId,
    entryType,
    amountPaise,
    sourceSplitId,
    createdBy,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedLedgerEntry &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.expenseId == this.expenseId &&
          other.memberId == this.memberId &&
          other.entryType == this.entryType &&
          other.amountPaise == this.amountPaise &&
          other.sourceSplitId == this.sourceSplitId &&
          other.createdBy == this.createdBy &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CachedLedgerEntriesCompanion extends UpdateCompanion<CachedLedgerEntry> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> expenseId;
  final Value<String> memberId;
  final Value<String> entryType;
  final Value<int> amountPaise;
  final Value<String?> sourceSplitId;
  final Value<String> createdBy;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedLedgerEntriesCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.expenseId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.entryType = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.sourceSplitId = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedLedgerEntriesCompanion.insert({
    required String id,
    required String flatId,
    required String expenseId,
    required String memberId,
    required String entryType,
    required int amountPaise,
    this.sourceSplitId = const Value.absent(),
    required String createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       expenseId = Value(expenseId),
       memberId = Value(memberId),
       entryType = Value(entryType),
       amountPaise = Value(amountPaise),
       createdBy = Value(createdBy),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CachedLedgerEntry> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? expenseId,
    Expression<String>? memberId,
    Expression<String>? entryType,
    Expression<int>? amountPaise,
    Expression<String>? sourceSplitId,
    Expression<String>? createdBy,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (expenseId != null) 'expense_id': expenseId,
      if (memberId != null) 'member_id': memberId,
      if (entryType != null) 'entry_type': entryType,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (sourceSplitId != null) 'source_split_id': sourceSplitId,
      if (createdBy != null) 'created_by': createdBy,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedLedgerEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? expenseId,
    Value<String>? memberId,
    Value<String>? entryType,
    Value<int>? amountPaise,
    Value<String?>? sourceSplitId,
    Value<String>? createdBy,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedLedgerEntriesCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      expenseId: expenseId ?? this.expenseId,
      memberId: memberId ?? this.memberId,
      entryType: entryType ?? this.entryType,
      amountPaise: amountPaise ?? this.amountPaise,
      sourceSplitId: sourceSplitId ?? this.sourceSplitId,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (expenseId.present) {
      map['expense_id'] = Variable<String>(expenseId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (entryType.present) {
      map['entry_type'] = Variable<String>(entryType.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (sourceSplitId.present) {
      map['source_split_id'] = Variable<String>(sourceSplitId.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedLedgerEntriesCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('expenseId: $expenseId, ')
          ..write('memberId: $memberId, ')
          ..write('entryType: $entryType, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('sourceSplitId: $sourceSplitId, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedMemberBalancesTable extends CachedMemberBalances
    with TableInfo<$CachedMemberBalancesTable, CachedMemberBalance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedMemberBalancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creditPaiseMeta = const VerificationMeta(
    'creditPaise',
  );
  @override
  late final GeneratedColumn<int> creditPaise = GeneratedColumn<int>(
    'credit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _debitPaiseMeta = const VerificationMeta(
    'debitPaise',
  );
  @override
  late final GeneratedColumn<int> debitPaise = GeneratedColumn<int>(
    'debit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balancePaiseMeta = const VerificationMeta(
    'balancePaise',
  );
  @override
  late final GeneratedColumn<int> balancePaise = GeneratedColumn<int>(
    'balance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    flatId,
    memberId,
    creditPaise,
    debitPaise,
    balancePaise,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_member_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedMemberBalance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('credit_paise')) {
      context.handle(
        _creditPaiseMeta,
        creditPaise.isAcceptableOrUnknown(
          data['credit_paise']!,
          _creditPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_creditPaiseMeta);
    }
    if (data.containsKey('debit_paise')) {
      context.handle(
        _debitPaiseMeta,
        debitPaise.isAcceptableOrUnknown(data['debit_paise']!, _debitPaiseMeta),
      );
    } else if (isInserting) {
      context.missing(_debitPaiseMeta);
    }
    if (data.containsKey('balance_paise')) {
      context.handle(
        _balancePaiseMeta,
        balancePaise.isAcceptableOrUnknown(
          data['balance_paise']!,
          _balancePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_balancePaiseMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {flatId, memberId};
  @override
  CachedMemberBalance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedMemberBalance(
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      creditPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_paise'],
      )!,
      debitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}debit_paise'],
      )!,
      balancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_paise'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedMemberBalancesTable createAlias(String alias) {
    return $CachedMemberBalancesTable(attachedDatabase, alias);
  }
}

class CachedMemberBalance extends DataClass
    implements Insertable<CachedMemberBalance> {
  final String flatId;
  final String memberId;
  final int creditPaise;
  final int debitPaise;
  final int balancePaise;
  final DateTime cachedAt;
  const CachedMemberBalance({
    required this.flatId,
    required this.memberId,
    required this.creditPaise,
    required this.debitPaise,
    required this.balancePaise,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['flat_id'] = Variable<String>(flatId);
    map['member_id'] = Variable<String>(memberId);
    map['credit_paise'] = Variable<int>(creditPaise);
    map['debit_paise'] = Variable<int>(debitPaise);
    map['balance_paise'] = Variable<int>(balancePaise);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedMemberBalancesCompanion toCompanion(bool nullToAbsent) {
    return CachedMemberBalancesCompanion(
      flatId: Value(flatId),
      memberId: Value(memberId),
      creditPaise: Value(creditPaise),
      debitPaise: Value(debitPaise),
      balancePaise: Value(balancePaise),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedMemberBalance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedMemberBalance(
      flatId: serializer.fromJson<String>(json['flatId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      creditPaise: serializer.fromJson<int>(json['creditPaise']),
      debitPaise: serializer.fromJson<int>(json['debitPaise']),
      balancePaise: serializer.fromJson<int>(json['balancePaise']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'flatId': serializer.toJson<String>(flatId),
      'memberId': serializer.toJson<String>(memberId),
      'creditPaise': serializer.toJson<int>(creditPaise),
      'debitPaise': serializer.toJson<int>(debitPaise),
      'balancePaise': serializer.toJson<int>(balancePaise),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedMemberBalance copyWith({
    String? flatId,
    String? memberId,
    int? creditPaise,
    int? debitPaise,
    int? balancePaise,
    DateTime? cachedAt,
  }) => CachedMemberBalance(
    flatId: flatId ?? this.flatId,
    memberId: memberId ?? this.memberId,
    creditPaise: creditPaise ?? this.creditPaise,
    debitPaise: debitPaise ?? this.debitPaise,
    balancePaise: balancePaise ?? this.balancePaise,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedMemberBalance copyWithCompanion(CachedMemberBalancesCompanion data) {
    return CachedMemberBalance(
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      creditPaise: data.creditPaise.present
          ? data.creditPaise.value
          : this.creditPaise,
      debitPaise: data.debitPaise.present
          ? data.debitPaise.value
          : this.debitPaise,
      balancePaise: data.balancePaise.present
          ? data.balancePaise.value
          : this.balancePaise,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedMemberBalance(')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('creditPaise: $creditPaise, ')
          ..write('debitPaise: $debitPaise, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    flatId,
    memberId,
    creditPaise,
    debitPaise,
    balancePaise,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedMemberBalance &&
          other.flatId == this.flatId &&
          other.memberId == this.memberId &&
          other.creditPaise == this.creditPaise &&
          other.debitPaise == this.debitPaise &&
          other.balancePaise == this.balancePaise &&
          other.cachedAt == this.cachedAt);
}

class CachedMemberBalancesCompanion
    extends UpdateCompanion<CachedMemberBalance> {
  final Value<String> flatId;
  final Value<String> memberId;
  final Value<int> creditPaise;
  final Value<int> debitPaise;
  final Value<int> balancePaise;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedMemberBalancesCompanion({
    this.flatId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.creditPaise = const Value.absent(),
    this.debitPaise = const Value.absent(),
    this.balancePaise = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedMemberBalancesCompanion.insert({
    required String flatId,
    required String memberId,
    required int creditPaise,
    required int debitPaise,
    required int balancePaise,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : flatId = Value(flatId),
       memberId = Value(memberId),
       creditPaise = Value(creditPaise),
       debitPaise = Value(debitPaise),
       balancePaise = Value(balancePaise),
       cachedAt = Value(cachedAt);
  static Insertable<CachedMemberBalance> custom({
    Expression<String>? flatId,
    Expression<String>? memberId,
    Expression<int>? creditPaise,
    Expression<int>? debitPaise,
    Expression<int>? balancePaise,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (flatId != null) 'flat_id': flatId,
      if (memberId != null) 'member_id': memberId,
      if (creditPaise != null) 'credit_paise': creditPaise,
      if (debitPaise != null) 'debit_paise': debitPaise,
      if (balancePaise != null) 'balance_paise': balancePaise,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedMemberBalancesCompanion copyWith({
    Value<String>? flatId,
    Value<String>? memberId,
    Value<int>? creditPaise,
    Value<int>? debitPaise,
    Value<int>? balancePaise,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedMemberBalancesCompanion(
      flatId: flatId ?? this.flatId,
      memberId: memberId ?? this.memberId,
      creditPaise: creditPaise ?? this.creditPaise,
      debitPaise: debitPaise ?? this.debitPaise,
      balancePaise: balancePaise ?? this.balancePaise,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (creditPaise.present) {
      map['credit_paise'] = Variable<int>(creditPaise.value);
    }
    if (debitPaise.present) {
      map['debit_paise'] = Variable<int>(debitPaise.value);
    }
    if (balancePaise.present) {
      map['balance_paise'] = Variable<int>(balancePaise.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedMemberBalancesCompanion(')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('creditPaise: $creditPaise, ')
          ..write('debitPaise: $debitPaise, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedSettlementsTable extends CachedSettlements
    with TableInfo<$CachedSettlementsTable, CachedSettlement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedSettlementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromMemberIdMeta = const VerificationMeta(
    'fromMemberId',
  );
  @override
  late final GeneratedColumn<String> fromMemberId = GeneratedColumn<String>(
    'from_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toMemberIdMeta = const VerificationMeta(
    'toMemberId',
  );
  @override
  late final GeneratedColumn<String> toMemberId = GeneratedColumn<String>(
    'to_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _initiatedAtMeta = const VerificationMeta(
    'initiatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> initiatedAt = GeneratedColumn<DateTime>(
    'initiated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confirmedAtMeta = const VerificationMeta(
    'confirmedAt',
  );
  @override
  late final GeneratedColumn<DateTime> confirmedAt = GeneratedColumn<DateTime>(
    'confirmed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    fromMemberId,
    toMemberId,
    amountPaise,
    status,
    paymentMethod,
    reference,
    note,
    initiatedAt,
    confirmedAt,
    createdBy,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_settlements';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedSettlement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('from_member_id')) {
      context.handle(
        _fromMemberIdMeta,
        fromMemberId.isAcceptableOrUnknown(
          data['from_member_id']!,
          _fromMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fromMemberIdMeta);
    }
    if (data.containsKey('to_member_id')) {
      context.handle(
        _toMemberIdMeta,
        toMemberId.isAcceptableOrUnknown(
          data['to_member_id']!,
          _toMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_toMemberIdMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paymentMethodMeta);
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('initiated_at')) {
      context.handle(
        _initiatedAtMeta,
        initiatedAt.isAcceptableOrUnknown(
          data['initiated_at']!,
          _initiatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_initiatedAtMeta);
    }
    if (data.containsKey('confirmed_at')) {
      context.handle(
        _confirmedAtMeta,
        confirmedAt.isAcceptableOrUnknown(
          data['confirmed_at']!,
          _confirmedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedSettlement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedSettlement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      fromMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_member_id'],
      )!,
      toMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_member_id'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      initiatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}initiated_at'],
      )!,
      confirmedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}confirmed_at'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedSettlementsTable createAlias(String alias) {
    return $CachedSettlementsTable(attachedDatabase, alias);
  }
}

class CachedSettlement extends DataClass
    implements Insertable<CachedSettlement> {
  final String id;
  final String flatId;
  final String fromMemberId;
  final String toMemberId;
  final int amountPaise;
  final String status;
  final String paymentMethod;
  final String? reference;
  final String? note;
  final DateTime initiatedAt;
  final DateTime? confirmedAt;
  final String createdBy;
  final DateTime updatedAt;
  const CachedSettlement({
    required this.id,
    required this.flatId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountPaise,
    required this.status,
    required this.paymentMethod,
    this.reference,
    this.note,
    required this.initiatedAt,
    this.confirmedAt,
    required this.createdBy,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['from_member_id'] = Variable<String>(fromMemberId);
    map['to_member_id'] = Variable<String>(toMemberId);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['status'] = Variable<String>(status);
    map['payment_method'] = Variable<String>(paymentMethod);
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['initiated_at'] = Variable<DateTime>(initiatedAt);
    if (!nullToAbsent || confirmedAt != null) {
      map['confirmed_at'] = Variable<DateTime>(confirmedAt);
    }
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedSettlementsCompanion toCompanion(bool nullToAbsent) {
    return CachedSettlementsCompanion(
      id: Value(id),
      flatId: Value(flatId),
      fromMemberId: Value(fromMemberId),
      toMemberId: Value(toMemberId),
      amountPaise: Value(amountPaise),
      status: Value(status),
      paymentMethod: Value(paymentMethod),
      reference: reference == null && nullToAbsent
          ? const Value.absent()
          : Value(reference),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      initiatedAt: Value(initiatedAt),
      confirmedAt: confirmedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(confirmedAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedSettlement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedSettlement(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      fromMemberId: serializer.fromJson<String>(json['fromMemberId']),
      toMemberId: serializer.fromJson<String>(json['toMemberId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      status: serializer.fromJson<String>(json['status']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      reference: serializer.fromJson<String?>(json['reference']),
      note: serializer.fromJson<String?>(json['note']),
      initiatedAt: serializer.fromJson<DateTime>(json['initiatedAt']),
      confirmedAt: serializer.fromJson<DateTime?>(json['confirmedAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'fromMemberId': serializer.toJson<String>(fromMemberId),
      'toMemberId': serializer.toJson<String>(toMemberId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'status': serializer.toJson<String>(status),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'reference': serializer.toJson<String?>(reference),
      'note': serializer.toJson<String?>(note),
      'initiatedAt': serializer.toJson<DateTime>(initiatedAt),
      'confirmedAt': serializer.toJson<DateTime?>(confirmedAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedSettlement copyWith({
    String? id,
    String? flatId,
    String? fromMemberId,
    String? toMemberId,
    int? amountPaise,
    String? status,
    String? paymentMethod,
    Value<String?> reference = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? initiatedAt,
    Value<DateTime?> confirmedAt = const Value.absent(),
    String? createdBy,
    DateTime? updatedAt,
  }) => CachedSettlement(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    fromMemberId: fromMemberId ?? this.fromMemberId,
    toMemberId: toMemberId ?? this.toMemberId,
    amountPaise: amountPaise ?? this.amountPaise,
    status: status ?? this.status,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    reference: reference.present ? reference.value : this.reference,
    note: note.present ? note.value : this.note,
    initiatedAt: initiatedAt ?? this.initiatedAt,
    confirmedAt: confirmedAt.present ? confirmedAt.value : this.confirmedAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedSettlement copyWithCompanion(CachedSettlementsCompanion data) {
    return CachedSettlement(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      fromMemberId: data.fromMemberId.present
          ? data.fromMemberId.value
          : this.fromMemberId,
      toMemberId: data.toMemberId.present
          ? data.toMemberId.value
          : this.toMemberId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      status: data.status.present ? data.status.value : this.status,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      reference: data.reference.present ? data.reference.value : this.reference,
      note: data.note.present ? data.note.value : this.note,
      initiatedAt: data.initiatedAt.present
          ? data.initiatedAt.value
          : this.initiatedAt,
      confirmedAt: data.confirmedAt.present
          ? data.confirmedAt.value
          : this.confirmedAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedSettlement(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('fromMemberId: $fromMemberId, ')
          ..write('toMemberId: $toMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('status: $status, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('reference: $reference, ')
          ..write('note: $note, ')
          ..write('initiatedAt: $initiatedAt, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    fromMemberId,
    toMemberId,
    amountPaise,
    status,
    paymentMethod,
    reference,
    note,
    initiatedAt,
    confirmedAt,
    createdBy,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedSettlement &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.fromMemberId == this.fromMemberId &&
          other.toMemberId == this.toMemberId &&
          other.amountPaise == this.amountPaise &&
          other.status == this.status &&
          other.paymentMethod == this.paymentMethod &&
          other.reference == this.reference &&
          other.note == this.note &&
          other.initiatedAt == this.initiatedAt &&
          other.confirmedAt == this.confirmedAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt);
}

class CachedSettlementsCompanion extends UpdateCompanion<CachedSettlement> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> fromMemberId;
  final Value<String> toMemberId;
  final Value<int> amountPaise;
  final Value<String> status;
  final Value<String> paymentMethod;
  final Value<String?> reference;
  final Value<String?> note;
  final Value<DateTime> initiatedAt;
  final Value<DateTime?> confirmedAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedSettlementsCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.fromMemberId = const Value.absent(),
    this.toMemberId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.status = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.reference = const Value.absent(),
    this.note = const Value.absent(),
    this.initiatedAt = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedSettlementsCompanion.insert({
    required String id,
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    required String status,
    required String paymentMethod,
    this.reference = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime initiatedAt,
    this.confirmedAt = const Value.absent(),
    required String createdBy,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       fromMemberId = Value(fromMemberId),
       toMemberId = Value(toMemberId),
       amountPaise = Value(amountPaise),
       status = Value(status),
       paymentMethod = Value(paymentMethod),
       initiatedAt = Value(initiatedAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt);
  static Insertable<CachedSettlement> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? fromMemberId,
    Expression<String>? toMemberId,
    Expression<int>? amountPaise,
    Expression<String>? status,
    Expression<String>? paymentMethod,
    Expression<String>? reference,
    Expression<String>? note,
    Expression<DateTime>? initiatedAt,
    Expression<DateTime>? confirmedAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (fromMemberId != null) 'from_member_id': fromMemberId,
      if (toMemberId != null) 'to_member_id': toMemberId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (status != null) 'status': status,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (reference != null) 'reference': reference,
      if (note != null) 'note': note,
      if (initiatedAt != null) 'initiated_at': initiatedAt,
      if (confirmedAt != null) 'confirmed_at': confirmedAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedSettlementsCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? fromMemberId,
    Value<String>? toMemberId,
    Value<int>? amountPaise,
    Value<String>? status,
    Value<String>? paymentMethod,
    Value<String?>? reference,
    Value<String?>? note,
    Value<DateTime>? initiatedAt,
    Value<DateTime?>? confirmedAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedSettlementsCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      fromMemberId: fromMemberId ?? this.fromMemberId,
      toMemberId: toMemberId ?? this.toMemberId,
      amountPaise: amountPaise ?? this.amountPaise,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      reference: reference ?? this.reference,
      note: note ?? this.note,
      initiatedAt: initiatedAt ?? this.initiatedAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (fromMemberId.present) {
      map['from_member_id'] = Variable<String>(fromMemberId.value);
    }
    if (toMemberId.present) {
      map['to_member_id'] = Variable<String>(toMemberId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (initiatedAt.present) {
      map['initiated_at'] = Variable<DateTime>(initiatedAt.value);
    }
    if (confirmedAt.present) {
      map['confirmed_at'] = Variable<DateTime>(confirmedAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedSettlementsCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('fromMemberId: $fromMemberId, ')
          ..write('toMemberId: $toMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('status: $status, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('reference: $reference, ')
          ..write('note: $note, ')
          ..write('initiatedAt: $initiatedAt, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedMemberOutstandingBalancesTable
    extends CachedMemberOutstandingBalances
    with
        TableInfo<
          $CachedMemberOutstandingBalancesTable,
          CachedMemberOutstandingBalance
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedMemberOutstandingBalancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ledgerCreditPaiseMeta = const VerificationMeta(
    'ledgerCreditPaise',
  );
  @override
  late final GeneratedColumn<int> ledgerCreditPaise = GeneratedColumn<int>(
    'ledger_credit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ledgerDebitPaiseMeta = const VerificationMeta(
    'ledgerDebitPaise',
  );
  @override
  late final GeneratedColumn<int> ledgerDebitPaise = GeneratedColumn<int>(
    'ledger_debit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ledgerBalancePaiseMeta =
      const VerificationMeta('ledgerBalancePaise');
  @override
  late final GeneratedColumn<int> ledgerBalancePaise = GeneratedColumn<int>(
    'ledger_balance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settlementPaidPaiseMeta =
      const VerificationMeta('settlementPaidPaise');
  @override
  late final GeneratedColumn<int> settlementPaidPaise = GeneratedColumn<int>(
    'settlement_paid_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settlementReceivedPaiseMeta =
      const VerificationMeta('settlementReceivedPaise');
  @override
  late final GeneratedColumn<int> settlementReceivedPaise =
      GeneratedColumn<int>(
        'settlement_received_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _outstandingBalancePaiseMeta =
      const VerificationMeta('outstandingBalancePaise');
  @override
  late final GeneratedColumn<int> outstandingBalancePaise =
      GeneratedColumn<int>(
        'outstanding_balance_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    flatId,
    memberId,
    ledgerCreditPaise,
    ledgerDebitPaise,
    ledgerBalancePaise,
    settlementPaidPaise,
    settlementReceivedPaise,
    outstandingBalancePaise,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_member_outstanding_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedMemberOutstandingBalance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('ledger_credit_paise')) {
      context.handle(
        _ledgerCreditPaiseMeta,
        ledgerCreditPaise.isAcceptableOrUnknown(
          data['ledger_credit_paise']!,
          _ledgerCreditPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ledgerCreditPaiseMeta);
    }
    if (data.containsKey('ledger_debit_paise')) {
      context.handle(
        _ledgerDebitPaiseMeta,
        ledgerDebitPaise.isAcceptableOrUnknown(
          data['ledger_debit_paise']!,
          _ledgerDebitPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ledgerDebitPaiseMeta);
    }
    if (data.containsKey('ledger_balance_paise')) {
      context.handle(
        _ledgerBalancePaiseMeta,
        ledgerBalancePaise.isAcceptableOrUnknown(
          data['ledger_balance_paise']!,
          _ledgerBalancePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ledgerBalancePaiseMeta);
    }
    if (data.containsKey('settlement_paid_paise')) {
      context.handle(
        _settlementPaidPaiseMeta,
        settlementPaidPaise.isAcceptableOrUnknown(
          data['settlement_paid_paise']!,
          _settlementPaidPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_settlementPaidPaiseMeta);
    }
    if (data.containsKey('settlement_received_paise')) {
      context.handle(
        _settlementReceivedPaiseMeta,
        settlementReceivedPaise.isAcceptableOrUnknown(
          data['settlement_received_paise']!,
          _settlementReceivedPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_settlementReceivedPaiseMeta);
    }
    if (data.containsKey('outstanding_balance_paise')) {
      context.handle(
        _outstandingBalancePaiseMeta,
        outstandingBalancePaise.isAcceptableOrUnknown(
          data['outstanding_balance_paise']!,
          _outstandingBalancePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_outstandingBalancePaiseMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {flatId, memberId};
  @override
  CachedMemberOutstandingBalance map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedMemberOutstandingBalance(
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      ledgerCreditPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ledger_credit_paise'],
      )!,
      ledgerDebitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ledger_debit_paise'],
      )!,
      ledgerBalancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ledger_balance_paise'],
      )!,
      settlementPaidPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}settlement_paid_paise'],
      )!,
      settlementReceivedPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}settlement_received_paise'],
      )!,
      outstandingBalancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}outstanding_balance_paise'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedMemberOutstandingBalancesTable createAlias(String alias) {
    return $CachedMemberOutstandingBalancesTable(attachedDatabase, alias);
  }
}

class CachedMemberOutstandingBalance extends DataClass
    implements Insertable<CachedMemberOutstandingBalance> {
  final String flatId;
  final String memberId;
  final int ledgerCreditPaise;
  final int ledgerDebitPaise;
  final int ledgerBalancePaise;
  final int settlementPaidPaise;
  final int settlementReceivedPaise;
  final int outstandingBalancePaise;
  final DateTime cachedAt;
  const CachedMemberOutstandingBalance({
    required this.flatId,
    required this.memberId,
    required this.ledgerCreditPaise,
    required this.ledgerDebitPaise,
    required this.ledgerBalancePaise,
    required this.settlementPaidPaise,
    required this.settlementReceivedPaise,
    required this.outstandingBalancePaise,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['flat_id'] = Variable<String>(flatId);
    map['member_id'] = Variable<String>(memberId);
    map['ledger_credit_paise'] = Variable<int>(ledgerCreditPaise);
    map['ledger_debit_paise'] = Variable<int>(ledgerDebitPaise);
    map['ledger_balance_paise'] = Variable<int>(ledgerBalancePaise);
    map['settlement_paid_paise'] = Variable<int>(settlementPaidPaise);
    map['settlement_received_paise'] = Variable<int>(settlementReceivedPaise);
    map['outstanding_balance_paise'] = Variable<int>(outstandingBalancePaise);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedMemberOutstandingBalancesCompanion toCompanion(bool nullToAbsent) {
    return CachedMemberOutstandingBalancesCompanion(
      flatId: Value(flatId),
      memberId: Value(memberId),
      ledgerCreditPaise: Value(ledgerCreditPaise),
      ledgerDebitPaise: Value(ledgerDebitPaise),
      ledgerBalancePaise: Value(ledgerBalancePaise),
      settlementPaidPaise: Value(settlementPaidPaise),
      settlementReceivedPaise: Value(settlementReceivedPaise),
      outstandingBalancePaise: Value(outstandingBalancePaise),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedMemberOutstandingBalance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedMemberOutstandingBalance(
      flatId: serializer.fromJson<String>(json['flatId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      ledgerCreditPaise: serializer.fromJson<int>(json['ledgerCreditPaise']),
      ledgerDebitPaise: serializer.fromJson<int>(json['ledgerDebitPaise']),
      ledgerBalancePaise: serializer.fromJson<int>(json['ledgerBalancePaise']),
      settlementPaidPaise: serializer.fromJson<int>(
        json['settlementPaidPaise'],
      ),
      settlementReceivedPaise: serializer.fromJson<int>(
        json['settlementReceivedPaise'],
      ),
      outstandingBalancePaise: serializer.fromJson<int>(
        json['outstandingBalancePaise'],
      ),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'flatId': serializer.toJson<String>(flatId),
      'memberId': serializer.toJson<String>(memberId),
      'ledgerCreditPaise': serializer.toJson<int>(ledgerCreditPaise),
      'ledgerDebitPaise': serializer.toJson<int>(ledgerDebitPaise),
      'ledgerBalancePaise': serializer.toJson<int>(ledgerBalancePaise),
      'settlementPaidPaise': serializer.toJson<int>(settlementPaidPaise),
      'settlementReceivedPaise': serializer.toJson<int>(
        settlementReceivedPaise,
      ),
      'outstandingBalancePaise': serializer.toJson<int>(
        outstandingBalancePaise,
      ),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedMemberOutstandingBalance copyWith({
    String? flatId,
    String? memberId,
    int? ledgerCreditPaise,
    int? ledgerDebitPaise,
    int? ledgerBalancePaise,
    int? settlementPaidPaise,
    int? settlementReceivedPaise,
    int? outstandingBalancePaise,
    DateTime? cachedAt,
  }) => CachedMemberOutstandingBalance(
    flatId: flatId ?? this.flatId,
    memberId: memberId ?? this.memberId,
    ledgerCreditPaise: ledgerCreditPaise ?? this.ledgerCreditPaise,
    ledgerDebitPaise: ledgerDebitPaise ?? this.ledgerDebitPaise,
    ledgerBalancePaise: ledgerBalancePaise ?? this.ledgerBalancePaise,
    settlementPaidPaise: settlementPaidPaise ?? this.settlementPaidPaise,
    settlementReceivedPaise:
        settlementReceivedPaise ?? this.settlementReceivedPaise,
    outstandingBalancePaise:
        outstandingBalancePaise ?? this.outstandingBalancePaise,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedMemberOutstandingBalance copyWithCompanion(
    CachedMemberOutstandingBalancesCompanion data,
  ) {
    return CachedMemberOutstandingBalance(
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      ledgerCreditPaise: data.ledgerCreditPaise.present
          ? data.ledgerCreditPaise.value
          : this.ledgerCreditPaise,
      ledgerDebitPaise: data.ledgerDebitPaise.present
          ? data.ledgerDebitPaise.value
          : this.ledgerDebitPaise,
      ledgerBalancePaise: data.ledgerBalancePaise.present
          ? data.ledgerBalancePaise.value
          : this.ledgerBalancePaise,
      settlementPaidPaise: data.settlementPaidPaise.present
          ? data.settlementPaidPaise.value
          : this.settlementPaidPaise,
      settlementReceivedPaise: data.settlementReceivedPaise.present
          ? data.settlementReceivedPaise.value
          : this.settlementReceivedPaise,
      outstandingBalancePaise: data.outstandingBalancePaise.present
          ? data.outstandingBalancePaise.value
          : this.outstandingBalancePaise,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedMemberOutstandingBalance(')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('ledgerCreditPaise: $ledgerCreditPaise, ')
          ..write('ledgerDebitPaise: $ledgerDebitPaise, ')
          ..write('ledgerBalancePaise: $ledgerBalancePaise, ')
          ..write('settlementPaidPaise: $settlementPaidPaise, ')
          ..write('settlementReceivedPaise: $settlementReceivedPaise, ')
          ..write('outstandingBalancePaise: $outstandingBalancePaise, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    flatId,
    memberId,
    ledgerCreditPaise,
    ledgerDebitPaise,
    ledgerBalancePaise,
    settlementPaidPaise,
    settlementReceivedPaise,
    outstandingBalancePaise,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedMemberOutstandingBalance &&
          other.flatId == this.flatId &&
          other.memberId == this.memberId &&
          other.ledgerCreditPaise == this.ledgerCreditPaise &&
          other.ledgerDebitPaise == this.ledgerDebitPaise &&
          other.ledgerBalancePaise == this.ledgerBalancePaise &&
          other.settlementPaidPaise == this.settlementPaidPaise &&
          other.settlementReceivedPaise == this.settlementReceivedPaise &&
          other.outstandingBalancePaise == this.outstandingBalancePaise &&
          other.cachedAt == this.cachedAt);
}

class CachedMemberOutstandingBalancesCompanion
    extends UpdateCompanion<CachedMemberOutstandingBalance> {
  final Value<String> flatId;
  final Value<String> memberId;
  final Value<int> ledgerCreditPaise;
  final Value<int> ledgerDebitPaise;
  final Value<int> ledgerBalancePaise;
  final Value<int> settlementPaidPaise;
  final Value<int> settlementReceivedPaise;
  final Value<int> outstandingBalancePaise;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedMemberOutstandingBalancesCompanion({
    this.flatId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.ledgerCreditPaise = const Value.absent(),
    this.ledgerDebitPaise = const Value.absent(),
    this.ledgerBalancePaise = const Value.absent(),
    this.settlementPaidPaise = const Value.absent(),
    this.settlementReceivedPaise = const Value.absent(),
    this.outstandingBalancePaise = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedMemberOutstandingBalancesCompanion.insert({
    required String flatId,
    required String memberId,
    required int ledgerCreditPaise,
    required int ledgerDebitPaise,
    required int ledgerBalancePaise,
    required int settlementPaidPaise,
    required int settlementReceivedPaise,
    required int outstandingBalancePaise,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : flatId = Value(flatId),
       memberId = Value(memberId),
       ledgerCreditPaise = Value(ledgerCreditPaise),
       ledgerDebitPaise = Value(ledgerDebitPaise),
       ledgerBalancePaise = Value(ledgerBalancePaise),
       settlementPaidPaise = Value(settlementPaidPaise),
       settlementReceivedPaise = Value(settlementReceivedPaise),
       outstandingBalancePaise = Value(outstandingBalancePaise),
       cachedAt = Value(cachedAt);
  static Insertable<CachedMemberOutstandingBalance> custom({
    Expression<String>? flatId,
    Expression<String>? memberId,
    Expression<int>? ledgerCreditPaise,
    Expression<int>? ledgerDebitPaise,
    Expression<int>? ledgerBalancePaise,
    Expression<int>? settlementPaidPaise,
    Expression<int>? settlementReceivedPaise,
    Expression<int>? outstandingBalancePaise,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (flatId != null) 'flat_id': flatId,
      if (memberId != null) 'member_id': memberId,
      if (ledgerCreditPaise != null) 'ledger_credit_paise': ledgerCreditPaise,
      if (ledgerDebitPaise != null) 'ledger_debit_paise': ledgerDebitPaise,
      if (ledgerBalancePaise != null)
        'ledger_balance_paise': ledgerBalancePaise,
      if (settlementPaidPaise != null)
        'settlement_paid_paise': settlementPaidPaise,
      if (settlementReceivedPaise != null)
        'settlement_received_paise': settlementReceivedPaise,
      if (outstandingBalancePaise != null)
        'outstanding_balance_paise': outstandingBalancePaise,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedMemberOutstandingBalancesCompanion copyWith({
    Value<String>? flatId,
    Value<String>? memberId,
    Value<int>? ledgerCreditPaise,
    Value<int>? ledgerDebitPaise,
    Value<int>? ledgerBalancePaise,
    Value<int>? settlementPaidPaise,
    Value<int>? settlementReceivedPaise,
    Value<int>? outstandingBalancePaise,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedMemberOutstandingBalancesCompanion(
      flatId: flatId ?? this.flatId,
      memberId: memberId ?? this.memberId,
      ledgerCreditPaise: ledgerCreditPaise ?? this.ledgerCreditPaise,
      ledgerDebitPaise: ledgerDebitPaise ?? this.ledgerDebitPaise,
      ledgerBalancePaise: ledgerBalancePaise ?? this.ledgerBalancePaise,
      settlementPaidPaise: settlementPaidPaise ?? this.settlementPaidPaise,
      settlementReceivedPaise:
          settlementReceivedPaise ?? this.settlementReceivedPaise,
      outstandingBalancePaise:
          outstandingBalancePaise ?? this.outstandingBalancePaise,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (ledgerCreditPaise.present) {
      map['ledger_credit_paise'] = Variable<int>(ledgerCreditPaise.value);
    }
    if (ledgerDebitPaise.present) {
      map['ledger_debit_paise'] = Variable<int>(ledgerDebitPaise.value);
    }
    if (ledgerBalancePaise.present) {
      map['ledger_balance_paise'] = Variable<int>(ledgerBalancePaise.value);
    }
    if (settlementPaidPaise.present) {
      map['settlement_paid_paise'] = Variable<int>(settlementPaidPaise.value);
    }
    if (settlementReceivedPaise.present) {
      map['settlement_received_paise'] = Variable<int>(
        settlementReceivedPaise.value,
      );
    }
    if (outstandingBalancePaise.present) {
      map['outstanding_balance_paise'] = Variable<int>(
        outstandingBalancePaise.value,
      );
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedMemberOutstandingBalancesCompanion(')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('ledgerCreditPaise: $ledgerCreditPaise, ')
          ..write('ledgerDebitPaise: $ledgerDebitPaise, ')
          ..write('ledgerBalancePaise: $ledgerBalancePaise, ')
          ..write('settlementPaidPaise: $settlementPaidPaise, ')
          ..write('settlementReceivedPaise: $settlementReceivedPaise, ')
          ..write('outstandingBalancePaise: $outstandingBalancePaise, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedMonthlyStatementsTable extends CachedMonthlyStatements
    with TableInfo<$CachedMonthlyStatementsTable, CachedMonthlyStatement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedMonthlyStatementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billingMonthMeta = const VerificationMeta(
    'billingMonth',
  );
  @override
  late final GeneratedColumn<String> billingMonth = GeneratedColumn<String>(
    'billing_month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodStartAtMeta = const VerificationMeta(
    'periodStartAt',
  );
  @override
  late final GeneratedColumn<DateTime> periodStartAt =
      GeneratedColumn<DateTime>(
        'period_start_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _periodEndAtMeta = const VerificationMeta(
    'periodEndAt',
  );
  @override
  late final GeneratedColumn<DateTime> periodEndAt = GeneratedColumn<DateTime>(
    'period_end_at',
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
  static const VerificationMeta _generatedAtMeta = const VerificationMeta(
    'generatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> generatedAt = GeneratedColumn<DateTime>(
    'generated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generatedByMeta = const VerificationMeta(
    'generatedBy',
  );
  @override
  late final GeneratedColumn<String> generatedBy = GeneratedColumn<String>(
    'generated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finalizedAtMeta = const VerificationMeta(
    'finalizedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finalizedAt = GeneratedColumn<DateTime>(
    'finalized_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finalizedByMeta = const VerificationMeta(
    'finalizedBy',
  );
  @override
  late final GeneratedColumn<String> finalizedBy = GeneratedColumn<String>(
    'finalized_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalExpensePaiseMeta = const VerificationMeta(
    'totalExpensePaise',
  );
  @override
  late final GeneratedColumn<int> totalExpensePaise = GeneratedColumn<int>(
    'total_expense_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalCreditsPaiseMeta = const VerificationMeta(
    'totalCreditsPaise',
  );
  @override
  late final GeneratedColumn<int> totalCreditsPaise = GeneratedColumn<int>(
    'total_credits_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalDebitsPaiseMeta = const VerificationMeta(
    'totalDebitsPaise',
  );
  @override
  late final GeneratedColumn<int> totalDebitsPaise = GeneratedColumn<int>(
    'total_debits_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalCompletedSettlementPaiseMeta =
      const VerificationMeta('totalCompletedSettlementPaise');
  @override
  late final GeneratedColumn<int> totalCompletedSettlementPaise =
      GeneratedColumn<int>(
        'total_completed_settlement_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _totalPendingSettlementPaiseMeta =
      const VerificationMeta('totalPendingSettlementPaise');
  @override
  late final GeneratedColumn<int> totalPendingSettlementPaise =
      GeneratedColumn<int>(
        'total_pending_settlement_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _totalCancelledSettlementPaiseMeta =
      const VerificationMeta('totalCancelledSettlementPaise');
  @override
  late final GeneratedColumn<int> totalCancelledSettlementPaise =
      GeneratedColumn<int>(
        'total_cancelled_settlement_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _closingNetBalancePaiseMeta =
      const VerificationMeta('closingNetBalancePaise');
  @override
  late final GeneratedColumn<int> closingNetBalancePaise = GeneratedColumn<int>(
    'closing_net_balance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    billingMonth,
    periodStartAt,
    periodEndAt,
    status,
    generatedAt,
    generatedBy,
    finalizedAt,
    finalizedBy,
    totalExpensePaise,
    totalCreditsPaise,
    totalDebitsPaise,
    totalCompletedSettlementPaise,
    totalPendingSettlementPaise,
    totalCancelledSettlementPaise,
    closingNetBalancePaise,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_monthly_statements';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedMonthlyStatement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('billing_month')) {
      context.handle(
        _billingMonthMeta,
        billingMonth.isAcceptableOrUnknown(
          data['billing_month']!,
          _billingMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_billingMonthMeta);
    }
    if (data.containsKey('period_start_at')) {
      context.handle(
        _periodStartAtMeta,
        periodStartAt.isAcceptableOrUnknown(
          data['period_start_at']!,
          _periodStartAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodStartAtMeta);
    }
    if (data.containsKey('period_end_at')) {
      context.handle(
        _periodEndAtMeta,
        periodEndAt.isAcceptableOrUnknown(
          data['period_end_at']!,
          _periodEndAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodEndAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('generated_at')) {
      context.handle(
        _generatedAtMeta,
        generatedAt.isAcceptableOrUnknown(
          data['generated_at']!,
          _generatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_generatedAtMeta);
    }
    if (data.containsKey('generated_by')) {
      context.handle(
        _generatedByMeta,
        generatedBy.isAcceptableOrUnknown(
          data['generated_by']!,
          _generatedByMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_generatedByMeta);
    }
    if (data.containsKey('finalized_at')) {
      context.handle(
        _finalizedAtMeta,
        finalizedAt.isAcceptableOrUnknown(
          data['finalized_at']!,
          _finalizedAtMeta,
        ),
      );
    }
    if (data.containsKey('finalized_by')) {
      context.handle(
        _finalizedByMeta,
        finalizedBy.isAcceptableOrUnknown(
          data['finalized_by']!,
          _finalizedByMeta,
        ),
      );
    }
    if (data.containsKey('total_expense_paise')) {
      context.handle(
        _totalExpensePaiseMeta,
        totalExpensePaise.isAcceptableOrUnknown(
          data['total_expense_paise']!,
          _totalExpensePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalExpensePaiseMeta);
    }
    if (data.containsKey('total_credits_paise')) {
      context.handle(
        _totalCreditsPaiseMeta,
        totalCreditsPaise.isAcceptableOrUnknown(
          data['total_credits_paise']!,
          _totalCreditsPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalCreditsPaiseMeta);
    }
    if (data.containsKey('total_debits_paise')) {
      context.handle(
        _totalDebitsPaiseMeta,
        totalDebitsPaise.isAcceptableOrUnknown(
          data['total_debits_paise']!,
          _totalDebitsPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalDebitsPaiseMeta);
    }
    if (data.containsKey('total_completed_settlement_paise')) {
      context.handle(
        _totalCompletedSettlementPaiseMeta,
        totalCompletedSettlementPaise.isAcceptableOrUnknown(
          data['total_completed_settlement_paise']!,
          _totalCompletedSettlementPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalCompletedSettlementPaiseMeta);
    }
    if (data.containsKey('total_pending_settlement_paise')) {
      context.handle(
        _totalPendingSettlementPaiseMeta,
        totalPendingSettlementPaise.isAcceptableOrUnknown(
          data['total_pending_settlement_paise']!,
          _totalPendingSettlementPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalPendingSettlementPaiseMeta);
    }
    if (data.containsKey('total_cancelled_settlement_paise')) {
      context.handle(
        _totalCancelledSettlementPaiseMeta,
        totalCancelledSettlementPaise.isAcceptableOrUnknown(
          data['total_cancelled_settlement_paise']!,
          _totalCancelledSettlementPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalCancelledSettlementPaiseMeta);
    }
    if (data.containsKey('closing_net_balance_paise')) {
      context.handle(
        _closingNetBalancePaiseMeta,
        closingNetBalancePaise.isAcceptableOrUnknown(
          data['closing_net_balance_paise']!,
          _closingNetBalancePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_closingNetBalancePaiseMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedMonthlyStatement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedMonthlyStatement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      billingMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}billing_month'],
      )!,
      periodStartAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}period_start_at'],
      )!,
      periodEndAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}period_end_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      generatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}generated_at'],
      )!,
      generatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}generated_by'],
      )!,
      finalizedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finalized_at'],
      ),
      finalizedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}finalized_by'],
      ),
      totalExpensePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_expense_paise'],
      )!,
      totalCreditsPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_credits_paise'],
      )!,
      totalDebitsPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_debits_paise'],
      )!,
      totalCompletedSettlementPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_completed_settlement_paise'],
      )!,
      totalPendingSettlementPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_pending_settlement_paise'],
      )!,
      totalCancelledSettlementPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_cancelled_settlement_paise'],
      )!,
      closingNetBalancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closing_net_balance_paise'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedMonthlyStatementsTable createAlias(String alias) {
    return $CachedMonthlyStatementsTable(attachedDatabase, alias);
  }
}

class CachedMonthlyStatement extends DataClass
    implements Insertable<CachedMonthlyStatement> {
  final String id;
  final String flatId;
  final String billingMonth;
  final DateTime periodStartAt;
  final DateTime periodEndAt;
  final String status;
  final DateTime generatedAt;
  final String generatedBy;
  final DateTime? finalizedAt;
  final String? finalizedBy;
  final int totalExpensePaise;
  final int totalCreditsPaise;
  final int totalDebitsPaise;
  final int totalCompletedSettlementPaise;
  final int totalPendingSettlementPaise;
  final int totalCancelledSettlementPaise;
  final int closingNetBalancePaise;
  final DateTime cachedAt;
  const CachedMonthlyStatement({
    required this.id,
    required this.flatId,
    required this.billingMonth,
    required this.periodStartAt,
    required this.periodEndAt,
    required this.status,
    required this.generatedAt,
    required this.generatedBy,
    this.finalizedAt,
    this.finalizedBy,
    required this.totalExpensePaise,
    required this.totalCreditsPaise,
    required this.totalDebitsPaise,
    required this.totalCompletedSettlementPaise,
    required this.totalPendingSettlementPaise,
    required this.totalCancelledSettlementPaise,
    required this.closingNetBalancePaise,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['billing_month'] = Variable<String>(billingMonth);
    map['period_start_at'] = Variable<DateTime>(periodStartAt);
    map['period_end_at'] = Variable<DateTime>(periodEndAt);
    map['status'] = Variable<String>(status);
    map['generated_at'] = Variable<DateTime>(generatedAt);
    map['generated_by'] = Variable<String>(generatedBy);
    if (!nullToAbsent || finalizedAt != null) {
      map['finalized_at'] = Variable<DateTime>(finalizedAt);
    }
    if (!nullToAbsent || finalizedBy != null) {
      map['finalized_by'] = Variable<String>(finalizedBy);
    }
    map['total_expense_paise'] = Variable<int>(totalExpensePaise);
    map['total_credits_paise'] = Variable<int>(totalCreditsPaise);
    map['total_debits_paise'] = Variable<int>(totalDebitsPaise);
    map['total_completed_settlement_paise'] = Variable<int>(
      totalCompletedSettlementPaise,
    );
    map['total_pending_settlement_paise'] = Variable<int>(
      totalPendingSettlementPaise,
    );
    map['total_cancelled_settlement_paise'] = Variable<int>(
      totalCancelledSettlementPaise,
    );
    map['closing_net_balance_paise'] = Variable<int>(closingNetBalancePaise);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedMonthlyStatementsCompanion toCompanion(bool nullToAbsent) {
    return CachedMonthlyStatementsCompanion(
      id: Value(id),
      flatId: Value(flatId),
      billingMonth: Value(billingMonth),
      periodStartAt: Value(periodStartAt),
      periodEndAt: Value(periodEndAt),
      status: Value(status),
      generatedAt: Value(generatedAt),
      generatedBy: Value(generatedBy),
      finalizedAt: finalizedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finalizedAt),
      finalizedBy: finalizedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(finalizedBy),
      totalExpensePaise: Value(totalExpensePaise),
      totalCreditsPaise: Value(totalCreditsPaise),
      totalDebitsPaise: Value(totalDebitsPaise),
      totalCompletedSettlementPaise: Value(totalCompletedSettlementPaise),
      totalPendingSettlementPaise: Value(totalPendingSettlementPaise),
      totalCancelledSettlementPaise: Value(totalCancelledSettlementPaise),
      closingNetBalancePaise: Value(closingNetBalancePaise),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedMonthlyStatement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedMonthlyStatement(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      billingMonth: serializer.fromJson<String>(json['billingMonth']),
      periodStartAt: serializer.fromJson<DateTime>(json['periodStartAt']),
      periodEndAt: serializer.fromJson<DateTime>(json['periodEndAt']),
      status: serializer.fromJson<String>(json['status']),
      generatedAt: serializer.fromJson<DateTime>(json['generatedAt']),
      generatedBy: serializer.fromJson<String>(json['generatedBy']),
      finalizedAt: serializer.fromJson<DateTime?>(json['finalizedAt']),
      finalizedBy: serializer.fromJson<String?>(json['finalizedBy']),
      totalExpensePaise: serializer.fromJson<int>(json['totalExpensePaise']),
      totalCreditsPaise: serializer.fromJson<int>(json['totalCreditsPaise']),
      totalDebitsPaise: serializer.fromJson<int>(json['totalDebitsPaise']),
      totalCompletedSettlementPaise: serializer.fromJson<int>(
        json['totalCompletedSettlementPaise'],
      ),
      totalPendingSettlementPaise: serializer.fromJson<int>(
        json['totalPendingSettlementPaise'],
      ),
      totalCancelledSettlementPaise: serializer.fromJson<int>(
        json['totalCancelledSettlementPaise'],
      ),
      closingNetBalancePaise: serializer.fromJson<int>(
        json['closingNetBalancePaise'],
      ),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'billingMonth': serializer.toJson<String>(billingMonth),
      'periodStartAt': serializer.toJson<DateTime>(periodStartAt),
      'periodEndAt': serializer.toJson<DateTime>(periodEndAt),
      'status': serializer.toJson<String>(status),
      'generatedAt': serializer.toJson<DateTime>(generatedAt),
      'generatedBy': serializer.toJson<String>(generatedBy),
      'finalizedAt': serializer.toJson<DateTime?>(finalizedAt),
      'finalizedBy': serializer.toJson<String?>(finalizedBy),
      'totalExpensePaise': serializer.toJson<int>(totalExpensePaise),
      'totalCreditsPaise': serializer.toJson<int>(totalCreditsPaise),
      'totalDebitsPaise': serializer.toJson<int>(totalDebitsPaise),
      'totalCompletedSettlementPaise': serializer.toJson<int>(
        totalCompletedSettlementPaise,
      ),
      'totalPendingSettlementPaise': serializer.toJson<int>(
        totalPendingSettlementPaise,
      ),
      'totalCancelledSettlementPaise': serializer.toJson<int>(
        totalCancelledSettlementPaise,
      ),
      'closingNetBalancePaise': serializer.toJson<int>(closingNetBalancePaise),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedMonthlyStatement copyWith({
    String? id,
    String? flatId,
    String? billingMonth,
    DateTime? periodStartAt,
    DateTime? periodEndAt,
    String? status,
    DateTime? generatedAt,
    String? generatedBy,
    Value<DateTime?> finalizedAt = const Value.absent(),
    Value<String?> finalizedBy = const Value.absent(),
    int? totalExpensePaise,
    int? totalCreditsPaise,
    int? totalDebitsPaise,
    int? totalCompletedSettlementPaise,
    int? totalPendingSettlementPaise,
    int? totalCancelledSettlementPaise,
    int? closingNetBalancePaise,
    DateTime? cachedAt,
  }) => CachedMonthlyStatement(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    billingMonth: billingMonth ?? this.billingMonth,
    periodStartAt: periodStartAt ?? this.periodStartAt,
    periodEndAt: periodEndAt ?? this.periodEndAt,
    status: status ?? this.status,
    generatedAt: generatedAt ?? this.generatedAt,
    generatedBy: generatedBy ?? this.generatedBy,
    finalizedAt: finalizedAt.present ? finalizedAt.value : this.finalizedAt,
    finalizedBy: finalizedBy.present ? finalizedBy.value : this.finalizedBy,
    totalExpensePaise: totalExpensePaise ?? this.totalExpensePaise,
    totalCreditsPaise: totalCreditsPaise ?? this.totalCreditsPaise,
    totalDebitsPaise: totalDebitsPaise ?? this.totalDebitsPaise,
    totalCompletedSettlementPaise:
        totalCompletedSettlementPaise ?? this.totalCompletedSettlementPaise,
    totalPendingSettlementPaise:
        totalPendingSettlementPaise ?? this.totalPendingSettlementPaise,
    totalCancelledSettlementPaise:
        totalCancelledSettlementPaise ?? this.totalCancelledSettlementPaise,
    closingNetBalancePaise:
        closingNetBalancePaise ?? this.closingNetBalancePaise,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedMonthlyStatement copyWithCompanion(
    CachedMonthlyStatementsCompanion data,
  ) {
    return CachedMonthlyStatement(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      billingMonth: data.billingMonth.present
          ? data.billingMonth.value
          : this.billingMonth,
      periodStartAt: data.periodStartAt.present
          ? data.periodStartAt.value
          : this.periodStartAt,
      periodEndAt: data.periodEndAt.present
          ? data.periodEndAt.value
          : this.periodEndAt,
      status: data.status.present ? data.status.value : this.status,
      generatedAt: data.generatedAt.present
          ? data.generatedAt.value
          : this.generatedAt,
      generatedBy: data.generatedBy.present
          ? data.generatedBy.value
          : this.generatedBy,
      finalizedAt: data.finalizedAt.present
          ? data.finalizedAt.value
          : this.finalizedAt,
      finalizedBy: data.finalizedBy.present
          ? data.finalizedBy.value
          : this.finalizedBy,
      totalExpensePaise: data.totalExpensePaise.present
          ? data.totalExpensePaise.value
          : this.totalExpensePaise,
      totalCreditsPaise: data.totalCreditsPaise.present
          ? data.totalCreditsPaise.value
          : this.totalCreditsPaise,
      totalDebitsPaise: data.totalDebitsPaise.present
          ? data.totalDebitsPaise.value
          : this.totalDebitsPaise,
      totalCompletedSettlementPaise: data.totalCompletedSettlementPaise.present
          ? data.totalCompletedSettlementPaise.value
          : this.totalCompletedSettlementPaise,
      totalPendingSettlementPaise: data.totalPendingSettlementPaise.present
          ? data.totalPendingSettlementPaise.value
          : this.totalPendingSettlementPaise,
      totalCancelledSettlementPaise: data.totalCancelledSettlementPaise.present
          ? data.totalCancelledSettlementPaise.value
          : this.totalCancelledSettlementPaise,
      closingNetBalancePaise: data.closingNetBalancePaise.present
          ? data.closingNetBalancePaise.value
          : this.closingNetBalancePaise,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedMonthlyStatement(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('billingMonth: $billingMonth, ')
          ..write('periodStartAt: $periodStartAt, ')
          ..write('periodEndAt: $periodEndAt, ')
          ..write('status: $status, ')
          ..write('generatedAt: $generatedAt, ')
          ..write('generatedBy: $generatedBy, ')
          ..write('finalizedAt: $finalizedAt, ')
          ..write('finalizedBy: $finalizedBy, ')
          ..write('totalExpensePaise: $totalExpensePaise, ')
          ..write('totalCreditsPaise: $totalCreditsPaise, ')
          ..write('totalDebitsPaise: $totalDebitsPaise, ')
          ..write(
            'totalCompletedSettlementPaise: $totalCompletedSettlementPaise, ',
          )
          ..write('totalPendingSettlementPaise: $totalPendingSettlementPaise, ')
          ..write(
            'totalCancelledSettlementPaise: $totalCancelledSettlementPaise, ',
          )
          ..write('closingNetBalancePaise: $closingNetBalancePaise, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    billingMonth,
    periodStartAt,
    periodEndAt,
    status,
    generatedAt,
    generatedBy,
    finalizedAt,
    finalizedBy,
    totalExpensePaise,
    totalCreditsPaise,
    totalDebitsPaise,
    totalCompletedSettlementPaise,
    totalPendingSettlementPaise,
    totalCancelledSettlementPaise,
    closingNetBalancePaise,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedMonthlyStatement &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.billingMonth == this.billingMonth &&
          other.periodStartAt == this.periodStartAt &&
          other.periodEndAt == this.periodEndAt &&
          other.status == this.status &&
          other.generatedAt == this.generatedAt &&
          other.generatedBy == this.generatedBy &&
          other.finalizedAt == this.finalizedAt &&
          other.finalizedBy == this.finalizedBy &&
          other.totalExpensePaise == this.totalExpensePaise &&
          other.totalCreditsPaise == this.totalCreditsPaise &&
          other.totalDebitsPaise == this.totalDebitsPaise &&
          other.totalCompletedSettlementPaise ==
              this.totalCompletedSettlementPaise &&
          other.totalPendingSettlementPaise ==
              this.totalPendingSettlementPaise &&
          other.totalCancelledSettlementPaise ==
              this.totalCancelledSettlementPaise &&
          other.closingNetBalancePaise == this.closingNetBalancePaise &&
          other.cachedAt == this.cachedAt);
}

class CachedMonthlyStatementsCompanion
    extends UpdateCompanion<CachedMonthlyStatement> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> billingMonth;
  final Value<DateTime> periodStartAt;
  final Value<DateTime> periodEndAt;
  final Value<String> status;
  final Value<DateTime> generatedAt;
  final Value<String> generatedBy;
  final Value<DateTime?> finalizedAt;
  final Value<String?> finalizedBy;
  final Value<int> totalExpensePaise;
  final Value<int> totalCreditsPaise;
  final Value<int> totalDebitsPaise;
  final Value<int> totalCompletedSettlementPaise;
  final Value<int> totalPendingSettlementPaise;
  final Value<int> totalCancelledSettlementPaise;
  final Value<int> closingNetBalancePaise;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedMonthlyStatementsCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.billingMonth = const Value.absent(),
    this.periodStartAt = const Value.absent(),
    this.periodEndAt = const Value.absent(),
    this.status = const Value.absent(),
    this.generatedAt = const Value.absent(),
    this.generatedBy = const Value.absent(),
    this.finalizedAt = const Value.absent(),
    this.finalizedBy = const Value.absent(),
    this.totalExpensePaise = const Value.absent(),
    this.totalCreditsPaise = const Value.absent(),
    this.totalDebitsPaise = const Value.absent(),
    this.totalCompletedSettlementPaise = const Value.absent(),
    this.totalPendingSettlementPaise = const Value.absent(),
    this.totalCancelledSettlementPaise = const Value.absent(),
    this.closingNetBalancePaise = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedMonthlyStatementsCompanion.insert({
    required String id,
    required String flatId,
    required String billingMonth,
    required DateTime periodStartAt,
    required DateTime periodEndAt,
    required String status,
    required DateTime generatedAt,
    required String generatedBy,
    this.finalizedAt = const Value.absent(),
    this.finalizedBy = const Value.absent(),
    required int totalExpensePaise,
    required int totalCreditsPaise,
    required int totalDebitsPaise,
    required int totalCompletedSettlementPaise,
    required int totalPendingSettlementPaise,
    required int totalCancelledSettlementPaise,
    required int closingNetBalancePaise,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       billingMonth = Value(billingMonth),
       periodStartAt = Value(periodStartAt),
       periodEndAt = Value(periodEndAt),
       status = Value(status),
       generatedAt = Value(generatedAt),
       generatedBy = Value(generatedBy),
       totalExpensePaise = Value(totalExpensePaise),
       totalCreditsPaise = Value(totalCreditsPaise),
       totalDebitsPaise = Value(totalDebitsPaise),
       totalCompletedSettlementPaise = Value(totalCompletedSettlementPaise),
       totalPendingSettlementPaise = Value(totalPendingSettlementPaise),
       totalCancelledSettlementPaise = Value(totalCancelledSettlementPaise),
       closingNetBalancePaise = Value(closingNetBalancePaise),
       cachedAt = Value(cachedAt);
  static Insertable<CachedMonthlyStatement> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? billingMonth,
    Expression<DateTime>? periodStartAt,
    Expression<DateTime>? periodEndAt,
    Expression<String>? status,
    Expression<DateTime>? generatedAt,
    Expression<String>? generatedBy,
    Expression<DateTime>? finalizedAt,
    Expression<String>? finalizedBy,
    Expression<int>? totalExpensePaise,
    Expression<int>? totalCreditsPaise,
    Expression<int>? totalDebitsPaise,
    Expression<int>? totalCompletedSettlementPaise,
    Expression<int>? totalPendingSettlementPaise,
    Expression<int>? totalCancelledSettlementPaise,
    Expression<int>? closingNetBalancePaise,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (billingMonth != null) 'billing_month': billingMonth,
      if (periodStartAt != null) 'period_start_at': periodStartAt,
      if (periodEndAt != null) 'period_end_at': periodEndAt,
      if (status != null) 'status': status,
      if (generatedAt != null) 'generated_at': generatedAt,
      if (generatedBy != null) 'generated_by': generatedBy,
      if (finalizedAt != null) 'finalized_at': finalizedAt,
      if (finalizedBy != null) 'finalized_by': finalizedBy,
      if (totalExpensePaise != null) 'total_expense_paise': totalExpensePaise,
      if (totalCreditsPaise != null) 'total_credits_paise': totalCreditsPaise,
      if (totalDebitsPaise != null) 'total_debits_paise': totalDebitsPaise,
      if (totalCompletedSettlementPaise != null)
        'total_completed_settlement_paise': totalCompletedSettlementPaise,
      if (totalPendingSettlementPaise != null)
        'total_pending_settlement_paise': totalPendingSettlementPaise,
      if (totalCancelledSettlementPaise != null)
        'total_cancelled_settlement_paise': totalCancelledSettlementPaise,
      if (closingNetBalancePaise != null)
        'closing_net_balance_paise': closingNetBalancePaise,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedMonthlyStatementsCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? billingMonth,
    Value<DateTime>? periodStartAt,
    Value<DateTime>? periodEndAt,
    Value<String>? status,
    Value<DateTime>? generatedAt,
    Value<String>? generatedBy,
    Value<DateTime?>? finalizedAt,
    Value<String?>? finalizedBy,
    Value<int>? totalExpensePaise,
    Value<int>? totalCreditsPaise,
    Value<int>? totalDebitsPaise,
    Value<int>? totalCompletedSettlementPaise,
    Value<int>? totalPendingSettlementPaise,
    Value<int>? totalCancelledSettlementPaise,
    Value<int>? closingNetBalancePaise,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedMonthlyStatementsCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      billingMonth: billingMonth ?? this.billingMonth,
      periodStartAt: periodStartAt ?? this.periodStartAt,
      periodEndAt: periodEndAt ?? this.periodEndAt,
      status: status ?? this.status,
      generatedAt: generatedAt ?? this.generatedAt,
      generatedBy: generatedBy ?? this.generatedBy,
      finalizedAt: finalizedAt ?? this.finalizedAt,
      finalizedBy: finalizedBy ?? this.finalizedBy,
      totalExpensePaise: totalExpensePaise ?? this.totalExpensePaise,
      totalCreditsPaise: totalCreditsPaise ?? this.totalCreditsPaise,
      totalDebitsPaise: totalDebitsPaise ?? this.totalDebitsPaise,
      totalCompletedSettlementPaise:
          totalCompletedSettlementPaise ?? this.totalCompletedSettlementPaise,
      totalPendingSettlementPaise:
          totalPendingSettlementPaise ?? this.totalPendingSettlementPaise,
      totalCancelledSettlementPaise:
          totalCancelledSettlementPaise ?? this.totalCancelledSettlementPaise,
      closingNetBalancePaise:
          closingNetBalancePaise ?? this.closingNetBalancePaise,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (billingMonth.present) {
      map['billing_month'] = Variable<String>(billingMonth.value);
    }
    if (periodStartAt.present) {
      map['period_start_at'] = Variable<DateTime>(periodStartAt.value);
    }
    if (periodEndAt.present) {
      map['period_end_at'] = Variable<DateTime>(periodEndAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (generatedAt.present) {
      map['generated_at'] = Variable<DateTime>(generatedAt.value);
    }
    if (generatedBy.present) {
      map['generated_by'] = Variable<String>(generatedBy.value);
    }
    if (finalizedAt.present) {
      map['finalized_at'] = Variable<DateTime>(finalizedAt.value);
    }
    if (finalizedBy.present) {
      map['finalized_by'] = Variable<String>(finalizedBy.value);
    }
    if (totalExpensePaise.present) {
      map['total_expense_paise'] = Variable<int>(totalExpensePaise.value);
    }
    if (totalCreditsPaise.present) {
      map['total_credits_paise'] = Variable<int>(totalCreditsPaise.value);
    }
    if (totalDebitsPaise.present) {
      map['total_debits_paise'] = Variable<int>(totalDebitsPaise.value);
    }
    if (totalCompletedSettlementPaise.present) {
      map['total_completed_settlement_paise'] = Variable<int>(
        totalCompletedSettlementPaise.value,
      );
    }
    if (totalPendingSettlementPaise.present) {
      map['total_pending_settlement_paise'] = Variable<int>(
        totalPendingSettlementPaise.value,
      );
    }
    if (totalCancelledSettlementPaise.present) {
      map['total_cancelled_settlement_paise'] = Variable<int>(
        totalCancelledSettlementPaise.value,
      );
    }
    if (closingNetBalancePaise.present) {
      map['closing_net_balance_paise'] = Variable<int>(
        closingNetBalancePaise.value,
      );
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedMonthlyStatementsCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('billingMonth: $billingMonth, ')
          ..write('periodStartAt: $periodStartAt, ')
          ..write('periodEndAt: $periodEndAt, ')
          ..write('status: $status, ')
          ..write('generatedAt: $generatedAt, ')
          ..write('generatedBy: $generatedBy, ')
          ..write('finalizedAt: $finalizedAt, ')
          ..write('finalizedBy: $finalizedBy, ')
          ..write('totalExpensePaise: $totalExpensePaise, ')
          ..write('totalCreditsPaise: $totalCreditsPaise, ')
          ..write('totalDebitsPaise: $totalDebitsPaise, ')
          ..write(
            'totalCompletedSettlementPaise: $totalCompletedSettlementPaise, ',
          )
          ..write('totalPendingSettlementPaise: $totalPendingSettlementPaise, ')
          ..write(
            'totalCancelledSettlementPaise: $totalCancelledSettlementPaise, ',
          )
          ..write('closingNetBalancePaise: $closingNetBalancePaise, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedStatementDeliveriesTable extends CachedStatementDeliveries
    with TableInfo<$CachedStatementDeliveriesTable, CachedStatementDelivery> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedStatementDeliveriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statementIdMeta = const VerificationMeta(
    'statementId',
  );
  @override
  late final GeneratedColumn<String> statementId = GeneratedColumn<String>(
    'statement_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _recipientMeta = const VerificationMeta(
    'recipient',
  );
  @override
  late final GeneratedColumn<String> recipient = GeneratedColumn<String>(
    'recipient',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _externalReferenceMeta = const VerificationMeta(
    'externalReference',
  );
  @override
  late final GeneratedColumn<String> externalReference =
      GeneratedColumn<String>(
        'external_reference',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _failureCodeMeta = const VerificationMeta(
    'failureCode',
  );
  @override
  late final GeneratedColumn<String> failureCode = GeneratedColumn<String>(
    'failure_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _failureMessageMeta = const VerificationMeta(
    'failureMessage',
  );
  @override
  late final GeneratedColumn<String> failureMessage = GeneratedColumn<String>(
    'failure_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attemptedAtMeta = const VerificationMeta(
    'attemptedAt',
  );
  @override
  late final GeneratedColumn<DateTime> attemptedAt = GeneratedColumn<DateTime>(
    'attempted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deliveredAtMeta = const VerificationMeta(
    'deliveredAt',
  );
  @override
  late final GeneratedColumn<DateTime> deliveredAt = GeneratedColumn<DateTime>(
    'delivered_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    statementId,
    flatId,
    memberId,
    channel,
    status,
    recipient,
    subject,
    externalReference,
    failureCode,
    failureMessage,
    attemptedAt,
    deliveredAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_statement_deliveries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedStatementDelivery> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('statement_id')) {
      context.handle(
        _statementIdMeta,
        statementId.isAcceptableOrUnknown(
          data['statement_id']!,
          _statementIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_statementIdMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    } else if (isInserting) {
      context.missing(_channelMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('recipient')) {
      context.handle(
        _recipientMeta,
        recipient.isAcceptableOrUnknown(data['recipient']!, _recipientMeta),
      );
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    }
    if (data.containsKey('external_reference')) {
      context.handle(
        _externalReferenceMeta,
        externalReference.isAcceptableOrUnknown(
          data['external_reference']!,
          _externalReferenceMeta,
        ),
      );
    }
    if (data.containsKey('failure_code')) {
      context.handle(
        _failureCodeMeta,
        failureCode.isAcceptableOrUnknown(
          data['failure_code']!,
          _failureCodeMeta,
        ),
      );
    }
    if (data.containsKey('failure_message')) {
      context.handle(
        _failureMessageMeta,
        failureMessage.isAcceptableOrUnknown(
          data['failure_message']!,
          _failureMessageMeta,
        ),
      );
    }
    if (data.containsKey('attempted_at')) {
      context.handle(
        _attemptedAtMeta,
        attemptedAt.isAcceptableOrUnknown(
          data['attempted_at']!,
          _attemptedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attemptedAtMeta);
    }
    if (data.containsKey('delivered_at')) {
      context.handle(
        _deliveredAtMeta,
        deliveredAt.isAcceptableOrUnknown(
          data['delivered_at']!,
          _deliveredAtMeta,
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedStatementDelivery map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedStatementDelivery(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      statementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}statement_id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      recipient: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipient'],
      ),
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      ),
      externalReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_reference'],
      ),
      failureCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure_code'],
      ),
      failureMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure_message'],
      ),
      attemptedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}attempted_at'],
      )!,
      deliveredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}delivered_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedStatementDeliveriesTable createAlias(String alias) {
    return $CachedStatementDeliveriesTable(attachedDatabase, alias);
  }
}

class CachedStatementDelivery extends DataClass
    implements Insertable<CachedStatementDelivery> {
  final String id;
  final String statementId;
  final String flatId;
  final String memberId;
  final String channel;
  final String status;
  final String? recipient;
  final String? subject;
  final String? externalReference;
  final String? failureCode;
  final String? failureMessage;
  final DateTime attemptedAt;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CachedStatementDelivery({
    required this.id,
    required this.statementId,
    required this.flatId,
    required this.memberId,
    required this.channel,
    required this.status,
    this.recipient,
    this.subject,
    this.externalReference,
    this.failureCode,
    this.failureMessage,
    required this.attemptedAt,
    this.deliveredAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['statement_id'] = Variable<String>(statementId);
    map['flat_id'] = Variable<String>(flatId);
    map['member_id'] = Variable<String>(memberId);
    map['channel'] = Variable<String>(channel);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || recipient != null) {
      map['recipient'] = Variable<String>(recipient);
    }
    if (!nullToAbsent || subject != null) {
      map['subject'] = Variable<String>(subject);
    }
    if (!nullToAbsent || externalReference != null) {
      map['external_reference'] = Variable<String>(externalReference);
    }
    if (!nullToAbsent || failureCode != null) {
      map['failure_code'] = Variable<String>(failureCode);
    }
    if (!nullToAbsent || failureMessage != null) {
      map['failure_message'] = Variable<String>(failureMessage);
    }
    map['attempted_at'] = Variable<DateTime>(attemptedAt);
    if (!nullToAbsent || deliveredAt != null) {
      map['delivered_at'] = Variable<DateTime>(deliveredAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedStatementDeliveriesCompanion toCompanion(bool nullToAbsent) {
    return CachedStatementDeliveriesCompanion(
      id: Value(id),
      statementId: Value(statementId),
      flatId: Value(flatId),
      memberId: Value(memberId),
      channel: Value(channel),
      status: Value(status),
      recipient: recipient == null && nullToAbsent
          ? const Value.absent()
          : Value(recipient),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      externalReference: externalReference == null && nullToAbsent
          ? const Value.absent()
          : Value(externalReference),
      failureCode: failureCode == null && nullToAbsent
          ? const Value.absent()
          : Value(failureCode),
      failureMessage: failureMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(failureMessage),
      attemptedAt: Value(attemptedAt),
      deliveredAt: deliveredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveredAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedStatementDelivery.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedStatementDelivery(
      id: serializer.fromJson<String>(json['id']),
      statementId: serializer.fromJson<String>(json['statementId']),
      flatId: serializer.fromJson<String>(json['flatId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      channel: serializer.fromJson<String>(json['channel']),
      status: serializer.fromJson<String>(json['status']),
      recipient: serializer.fromJson<String?>(json['recipient']),
      subject: serializer.fromJson<String?>(json['subject']),
      externalReference: serializer.fromJson<String?>(
        json['externalReference'],
      ),
      failureCode: serializer.fromJson<String?>(json['failureCode']),
      failureMessage: serializer.fromJson<String?>(json['failureMessage']),
      attemptedAt: serializer.fromJson<DateTime>(json['attemptedAt']),
      deliveredAt: serializer.fromJson<DateTime?>(json['deliveredAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'statementId': serializer.toJson<String>(statementId),
      'flatId': serializer.toJson<String>(flatId),
      'memberId': serializer.toJson<String>(memberId),
      'channel': serializer.toJson<String>(channel),
      'status': serializer.toJson<String>(status),
      'recipient': serializer.toJson<String?>(recipient),
      'subject': serializer.toJson<String?>(subject),
      'externalReference': serializer.toJson<String?>(externalReference),
      'failureCode': serializer.toJson<String?>(failureCode),
      'failureMessage': serializer.toJson<String?>(failureMessage),
      'attemptedAt': serializer.toJson<DateTime>(attemptedAt),
      'deliveredAt': serializer.toJson<DateTime?>(deliveredAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedStatementDelivery copyWith({
    String? id,
    String? statementId,
    String? flatId,
    String? memberId,
    String? channel,
    String? status,
    Value<String?> recipient = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    Value<String?> externalReference = const Value.absent(),
    Value<String?> failureCode = const Value.absent(),
    Value<String?> failureMessage = const Value.absent(),
    DateTime? attemptedAt,
    Value<DateTime?> deliveredAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CachedStatementDelivery(
    id: id ?? this.id,
    statementId: statementId ?? this.statementId,
    flatId: flatId ?? this.flatId,
    memberId: memberId ?? this.memberId,
    channel: channel ?? this.channel,
    status: status ?? this.status,
    recipient: recipient.present ? recipient.value : this.recipient,
    subject: subject.present ? subject.value : this.subject,
    externalReference: externalReference.present
        ? externalReference.value
        : this.externalReference,
    failureCode: failureCode.present ? failureCode.value : this.failureCode,
    failureMessage: failureMessage.present
        ? failureMessage.value
        : this.failureMessage,
    attemptedAt: attemptedAt ?? this.attemptedAt,
    deliveredAt: deliveredAt.present ? deliveredAt.value : this.deliveredAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedStatementDelivery copyWithCompanion(
    CachedStatementDeliveriesCompanion data,
  ) {
    return CachedStatementDelivery(
      id: data.id.present ? data.id.value : this.id,
      statementId: data.statementId.present
          ? data.statementId.value
          : this.statementId,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      channel: data.channel.present ? data.channel.value : this.channel,
      status: data.status.present ? data.status.value : this.status,
      recipient: data.recipient.present ? data.recipient.value : this.recipient,
      subject: data.subject.present ? data.subject.value : this.subject,
      externalReference: data.externalReference.present
          ? data.externalReference.value
          : this.externalReference,
      failureCode: data.failureCode.present
          ? data.failureCode.value
          : this.failureCode,
      failureMessage: data.failureMessage.present
          ? data.failureMessage.value
          : this.failureMessage,
      attemptedAt: data.attemptedAt.present
          ? data.attemptedAt.value
          : this.attemptedAt,
      deliveredAt: data.deliveredAt.present
          ? data.deliveredAt.value
          : this.deliveredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedStatementDelivery(')
          ..write('id: $id, ')
          ..write('statementId: $statementId, ')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('channel: $channel, ')
          ..write('status: $status, ')
          ..write('recipient: $recipient, ')
          ..write('subject: $subject, ')
          ..write('externalReference: $externalReference, ')
          ..write('failureCode: $failureCode, ')
          ..write('failureMessage: $failureMessage, ')
          ..write('attemptedAt: $attemptedAt, ')
          ..write('deliveredAt: $deliveredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    statementId,
    flatId,
    memberId,
    channel,
    status,
    recipient,
    subject,
    externalReference,
    failureCode,
    failureMessage,
    attemptedAt,
    deliveredAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedStatementDelivery &&
          other.id == this.id &&
          other.statementId == this.statementId &&
          other.flatId == this.flatId &&
          other.memberId == this.memberId &&
          other.channel == this.channel &&
          other.status == this.status &&
          other.recipient == this.recipient &&
          other.subject == this.subject &&
          other.externalReference == this.externalReference &&
          other.failureCode == this.failureCode &&
          other.failureMessage == this.failureMessage &&
          other.attemptedAt == this.attemptedAt &&
          other.deliveredAt == this.deliveredAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CachedStatementDeliveriesCompanion
    extends UpdateCompanion<CachedStatementDelivery> {
  final Value<String> id;
  final Value<String> statementId;
  final Value<String> flatId;
  final Value<String> memberId;
  final Value<String> channel;
  final Value<String> status;
  final Value<String?> recipient;
  final Value<String?> subject;
  final Value<String?> externalReference;
  final Value<String?> failureCode;
  final Value<String?> failureMessage;
  final Value<DateTime> attemptedAt;
  final Value<DateTime?> deliveredAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedStatementDeliveriesCompanion({
    this.id = const Value.absent(),
    this.statementId = const Value.absent(),
    this.flatId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.channel = const Value.absent(),
    this.status = const Value.absent(),
    this.recipient = const Value.absent(),
    this.subject = const Value.absent(),
    this.externalReference = const Value.absent(),
    this.failureCode = const Value.absent(),
    this.failureMessage = const Value.absent(),
    this.attemptedAt = const Value.absent(),
    this.deliveredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedStatementDeliveriesCompanion.insert({
    required String id,
    required String statementId,
    required String flatId,
    required String memberId,
    required String channel,
    required String status,
    this.recipient = const Value.absent(),
    this.subject = const Value.absent(),
    this.externalReference = const Value.absent(),
    this.failureCode = const Value.absent(),
    this.failureMessage = const Value.absent(),
    required DateTime attemptedAt,
    this.deliveredAt = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       statementId = Value(statementId),
       flatId = Value(flatId),
       memberId = Value(memberId),
       channel = Value(channel),
       status = Value(status),
       attemptedAt = Value(attemptedAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CachedStatementDelivery> custom({
    Expression<String>? id,
    Expression<String>? statementId,
    Expression<String>? flatId,
    Expression<String>? memberId,
    Expression<String>? channel,
    Expression<String>? status,
    Expression<String>? recipient,
    Expression<String>? subject,
    Expression<String>? externalReference,
    Expression<String>? failureCode,
    Expression<String>? failureMessage,
    Expression<DateTime>? attemptedAt,
    Expression<DateTime>? deliveredAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (statementId != null) 'statement_id': statementId,
      if (flatId != null) 'flat_id': flatId,
      if (memberId != null) 'member_id': memberId,
      if (channel != null) 'channel': channel,
      if (status != null) 'status': status,
      if (recipient != null) 'recipient': recipient,
      if (subject != null) 'subject': subject,
      if (externalReference != null) 'external_reference': externalReference,
      if (failureCode != null) 'failure_code': failureCode,
      if (failureMessage != null) 'failure_message': failureMessage,
      if (attemptedAt != null) 'attempted_at': attemptedAt,
      if (deliveredAt != null) 'delivered_at': deliveredAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedStatementDeliveriesCompanion copyWith({
    Value<String>? id,
    Value<String>? statementId,
    Value<String>? flatId,
    Value<String>? memberId,
    Value<String>? channel,
    Value<String>? status,
    Value<String?>? recipient,
    Value<String?>? subject,
    Value<String?>? externalReference,
    Value<String?>? failureCode,
    Value<String?>? failureMessage,
    Value<DateTime>? attemptedAt,
    Value<DateTime?>? deliveredAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedStatementDeliveriesCompanion(
      id: id ?? this.id,
      statementId: statementId ?? this.statementId,
      flatId: flatId ?? this.flatId,
      memberId: memberId ?? this.memberId,
      channel: channel ?? this.channel,
      status: status ?? this.status,
      recipient: recipient ?? this.recipient,
      subject: subject ?? this.subject,
      externalReference: externalReference ?? this.externalReference,
      failureCode: failureCode ?? this.failureCode,
      failureMessage: failureMessage ?? this.failureMessage,
      attemptedAt: attemptedAt ?? this.attemptedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (statementId.present) {
      map['statement_id'] = Variable<String>(statementId.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (recipient.present) {
      map['recipient'] = Variable<String>(recipient.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (externalReference.present) {
      map['external_reference'] = Variable<String>(externalReference.value);
    }
    if (failureCode.present) {
      map['failure_code'] = Variable<String>(failureCode.value);
    }
    if (failureMessage.present) {
      map['failure_message'] = Variable<String>(failureMessage.value);
    }
    if (attemptedAt.present) {
      map['attempted_at'] = Variable<DateTime>(attemptedAt.value);
    }
    if (deliveredAt.present) {
      map['delivered_at'] = Variable<DateTime>(deliveredAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedStatementDeliveriesCompanion(')
          ..write('id: $id, ')
          ..write('statementId: $statementId, ')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('channel: $channel, ')
          ..write('status: $status, ')
          ..write('recipient: $recipient, ')
          ..write('subject: $subject, ')
          ..write('externalReference: $externalReference, ')
          ..write('failureCode: $failureCode, ')
          ..write('failureMessage: $failureMessage, ')
          ..write('attemptedAt: $attemptedAt, ')
          ..write('deliveredAt: $deliveredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPersonalTransactionsTable extends CachedPersonalTransactions
    with
        TableInfo<$CachedPersonalTransactionsTable, CachedPersonalTransaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPersonalTransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromMemberIdMeta = const VerificationMeta(
    'fromMemberId',
  );
  @override
  late final GeneratedColumn<String> fromMemberId = GeneratedColumn<String>(
    'from_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toMemberIdMeta = const VerificationMeta(
    'toMemberId',
  );
  @override
  late final GeneratedColumn<String> toMemberId = GeneratedColumn<String>(
    'to_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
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
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    fromMemberId,
    toMemberId,
    amountPaise,
    description,
    status,
    occurredAt,
    createdBy,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_personal_transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPersonalTransaction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('from_member_id')) {
      context.handle(
        _fromMemberIdMeta,
        fromMemberId.isAcceptableOrUnknown(
          data['from_member_id']!,
          _fromMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fromMemberIdMeta);
    }
    if (data.containsKey('to_member_id')) {
      context.handle(
        _toMemberIdMeta,
        toMemberId.isAcceptableOrUnknown(
          data['to_member_id']!,
          _toMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_toMemberIdMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedPersonalTransaction map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPersonalTransaction(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      fromMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_member_id'],
      )!,
      toMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_member_id'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedPersonalTransactionsTable createAlias(String alias) {
    return $CachedPersonalTransactionsTable(attachedDatabase, alias);
  }
}

class CachedPersonalTransaction extends DataClass
    implements Insertable<CachedPersonalTransaction> {
  final String id;
  final String flatId;
  final String fromMemberId;
  final String toMemberId;
  final int amountPaise;
  final String? description;
  final String status;
  final DateTime occurredAt;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CachedPersonalTransaction({
    required this.id,
    required this.flatId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountPaise,
    this.description,
    required this.status,
    required this.occurredAt,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['from_member_id'] = Variable<String>(fromMemberId);
    map['to_member_id'] = Variable<String>(toMemberId);
    map['amount_paise'] = Variable<int>(amountPaise);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['status'] = Variable<String>(status);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['created_by'] = Variable<String>(createdBy);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedPersonalTransactionsCompanion toCompanion(bool nullToAbsent) {
    return CachedPersonalTransactionsCompanion(
      id: Value(id),
      flatId: Value(flatId),
      fromMemberId: Value(fromMemberId),
      toMemberId: Value(toMemberId),
      amountPaise: Value(amountPaise),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      status: Value(status),
      occurredAt: Value(occurredAt),
      createdBy: Value(createdBy),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedPersonalTransaction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPersonalTransaction(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      fromMemberId: serializer.fromJson<String>(json['fromMemberId']),
      toMemberId: serializer.fromJson<String>(json['toMemberId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      description: serializer.fromJson<String?>(json['description']),
      status: serializer.fromJson<String>(json['status']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'fromMemberId': serializer.toJson<String>(fromMemberId),
      'toMemberId': serializer.toJson<String>(toMemberId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'description': serializer.toJson<String?>(description),
      'status': serializer.toJson<String>(status),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedPersonalTransaction copyWith({
    String? id,
    String? flatId,
    String? fromMemberId,
    String? toMemberId,
    int? amountPaise,
    Value<String?> description = const Value.absent(),
    String? status,
    DateTime? occurredAt,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CachedPersonalTransaction(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    fromMemberId: fromMemberId ?? this.fromMemberId,
    toMemberId: toMemberId ?? this.toMemberId,
    amountPaise: amountPaise ?? this.amountPaise,
    description: description.present ? description.value : this.description,
    status: status ?? this.status,
    occurredAt: occurredAt ?? this.occurredAt,
    createdBy: createdBy ?? this.createdBy,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedPersonalTransaction copyWithCompanion(
    CachedPersonalTransactionsCompanion data,
  ) {
    return CachedPersonalTransaction(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      fromMemberId: data.fromMemberId.present
          ? data.fromMemberId.value
          : this.fromMemberId,
      toMemberId: data.toMemberId.present
          ? data.toMemberId.value
          : this.toMemberId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      description: data.description.present
          ? data.description.value
          : this.description,
      status: data.status.present ? data.status.value : this.status,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalTransaction(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('fromMemberId: $fromMemberId, ')
          ..write('toMemberId: $toMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    fromMemberId,
    toMemberId,
    amountPaise,
    description,
    status,
    occurredAt,
    createdBy,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPersonalTransaction &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.fromMemberId == this.fromMemberId &&
          other.toMemberId == this.toMemberId &&
          other.amountPaise == this.amountPaise &&
          other.description == this.description &&
          other.status == this.status &&
          other.occurredAt == this.occurredAt &&
          other.createdBy == this.createdBy &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CachedPersonalTransactionsCompanion
    extends UpdateCompanion<CachedPersonalTransaction> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> fromMemberId;
  final Value<String> toMemberId;
  final Value<int> amountPaise;
  final Value<String?> description;
  final Value<String> status;
  final Value<DateTime> occurredAt;
  final Value<String> createdBy;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedPersonalTransactionsCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.fromMemberId = const Value.absent(),
    this.toMemberId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPersonalTransactionsCompanion.insert({
    required String id,
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    this.description = const Value.absent(),
    required String status,
    required DateTime occurredAt,
    required String createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       fromMemberId = Value(fromMemberId),
       toMemberId = Value(toMemberId),
       amountPaise = Value(amountPaise),
       status = Value(status),
       occurredAt = Value(occurredAt),
       createdBy = Value(createdBy),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CachedPersonalTransaction> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? fromMemberId,
    Expression<String>? toMemberId,
    Expression<int>? amountPaise,
    Expression<String>? description,
    Expression<String>? status,
    Expression<DateTime>? occurredAt,
    Expression<String>? createdBy,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (fromMemberId != null) 'from_member_id': fromMemberId,
      if (toMemberId != null) 'to_member_id': toMemberId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (createdBy != null) 'created_by': createdBy,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPersonalTransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? fromMemberId,
    Value<String>? toMemberId,
    Value<int>? amountPaise,
    Value<String?>? description,
    Value<String>? status,
    Value<DateTime>? occurredAt,
    Value<String>? createdBy,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedPersonalTransactionsCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      fromMemberId: fromMemberId ?? this.fromMemberId,
      toMemberId: toMemberId ?? this.toMemberId,
      amountPaise: amountPaise ?? this.amountPaise,
      description: description ?? this.description,
      status: status ?? this.status,
      occurredAt: occurredAt ?? this.occurredAt,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (fromMemberId.present) {
      map['from_member_id'] = Variable<String>(fromMemberId.value);
    }
    if (toMemberId.present) {
      map['to_member_id'] = Variable<String>(toMemberId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalTransactionsCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('fromMemberId: $fromMemberId, ')
          ..write('toMemberId: $toMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPersonalBalancesTable extends CachedPersonalBalances
    with TableInfo<$CachedPersonalBalancesTable, CachedPersonalBalance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPersonalBalancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moneyGivenPaiseMeta = const VerificationMeta(
    'moneyGivenPaise',
  );
  @override
  late final GeneratedColumn<int> moneyGivenPaise = GeneratedColumn<int>(
    'money_given_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moneyReceivedPaiseMeta =
      const VerificationMeta('moneyReceivedPaise');
  @override
  late final GeneratedColumn<int> moneyReceivedPaise = GeneratedColumn<int>(
    'money_received_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balancePaiseMeta = const VerificationMeta(
    'balancePaise',
  );
  @override
  late final GeneratedColumn<int> balancePaise = GeneratedColumn<int>(
    'balance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    flatId,
    memberId,
    moneyGivenPaise,
    moneyReceivedPaise,
    balancePaise,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_personal_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPersonalBalance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('money_given_paise')) {
      context.handle(
        _moneyGivenPaiseMeta,
        moneyGivenPaise.isAcceptableOrUnknown(
          data['money_given_paise']!,
          _moneyGivenPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moneyGivenPaiseMeta);
    }
    if (data.containsKey('money_received_paise')) {
      context.handle(
        _moneyReceivedPaiseMeta,
        moneyReceivedPaise.isAcceptableOrUnknown(
          data['money_received_paise']!,
          _moneyReceivedPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moneyReceivedPaiseMeta);
    }
    if (data.containsKey('balance_paise')) {
      context.handle(
        _balancePaiseMeta,
        balancePaise.isAcceptableOrUnknown(
          data['balance_paise']!,
          _balancePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_balancePaiseMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {flatId, memberId};
  @override
  CachedPersonalBalance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPersonalBalance(
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      moneyGivenPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}money_given_paise'],
      )!,
      moneyReceivedPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}money_received_paise'],
      )!,
      balancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_paise'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedPersonalBalancesTable createAlias(String alias) {
    return $CachedPersonalBalancesTable(attachedDatabase, alias);
  }
}

class CachedPersonalBalance extends DataClass
    implements Insertable<CachedPersonalBalance> {
  final String flatId;
  final String memberId;
  final int moneyGivenPaise;
  final int moneyReceivedPaise;
  final int balancePaise;
  final DateTime cachedAt;
  const CachedPersonalBalance({
    required this.flatId,
    required this.memberId,
    required this.moneyGivenPaise,
    required this.moneyReceivedPaise,
    required this.balancePaise,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['flat_id'] = Variable<String>(flatId);
    map['member_id'] = Variable<String>(memberId);
    map['money_given_paise'] = Variable<int>(moneyGivenPaise);
    map['money_received_paise'] = Variable<int>(moneyReceivedPaise);
    map['balance_paise'] = Variable<int>(balancePaise);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedPersonalBalancesCompanion toCompanion(bool nullToAbsent) {
    return CachedPersonalBalancesCompanion(
      flatId: Value(flatId),
      memberId: Value(memberId),
      moneyGivenPaise: Value(moneyGivenPaise),
      moneyReceivedPaise: Value(moneyReceivedPaise),
      balancePaise: Value(balancePaise),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedPersonalBalance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPersonalBalance(
      flatId: serializer.fromJson<String>(json['flatId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      moneyGivenPaise: serializer.fromJson<int>(json['moneyGivenPaise']),
      moneyReceivedPaise: serializer.fromJson<int>(json['moneyReceivedPaise']),
      balancePaise: serializer.fromJson<int>(json['balancePaise']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'flatId': serializer.toJson<String>(flatId),
      'memberId': serializer.toJson<String>(memberId),
      'moneyGivenPaise': serializer.toJson<int>(moneyGivenPaise),
      'moneyReceivedPaise': serializer.toJson<int>(moneyReceivedPaise),
      'balancePaise': serializer.toJson<int>(balancePaise),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedPersonalBalance copyWith({
    String? flatId,
    String? memberId,
    int? moneyGivenPaise,
    int? moneyReceivedPaise,
    int? balancePaise,
    DateTime? cachedAt,
  }) => CachedPersonalBalance(
    flatId: flatId ?? this.flatId,
    memberId: memberId ?? this.memberId,
    moneyGivenPaise: moneyGivenPaise ?? this.moneyGivenPaise,
    moneyReceivedPaise: moneyReceivedPaise ?? this.moneyReceivedPaise,
    balancePaise: balancePaise ?? this.balancePaise,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedPersonalBalance copyWithCompanion(
    CachedPersonalBalancesCompanion data,
  ) {
    return CachedPersonalBalance(
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      moneyGivenPaise: data.moneyGivenPaise.present
          ? data.moneyGivenPaise.value
          : this.moneyGivenPaise,
      moneyReceivedPaise: data.moneyReceivedPaise.present
          ? data.moneyReceivedPaise.value
          : this.moneyReceivedPaise,
      balancePaise: data.balancePaise.present
          ? data.balancePaise.value
          : this.balancePaise,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalBalance(')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('moneyGivenPaise: $moneyGivenPaise, ')
          ..write('moneyReceivedPaise: $moneyReceivedPaise, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    flatId,
    memberId,
    moneyGivenPaise,
    moneyReceivedPaise,
    balancePaise,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPersonalBalance &&
          other.flatId == this.flatId &&
          other.memberId == this.memberId &&
          other.moneyGivenPaise == this.moneyGivenPaise &&
          other.moneyReceivedPaise == this.moneyReceivedPaise &&
          other.balancePaise == this.balancePaise &&
          other.cachedAt == this.cachedAt);
}

class CachedPersonalBalancesCompanion
    extends UpdateCompanion<CachedPersonalBalance> {
  final Value<String> flatId;
  final Value<String> memberId;
  final Value<int> moneyGivenPaise;
  final Value<int> moneyReceivedPaise;
  final Value<int> balancePaise;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedPersonalBalancesCompanion({
    this.flatId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.moneyGivenPaise = const Value.absent(),
    this.moneyReceivedPaise = const Value.absent(),
    this.balancePaise = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPersonalBalancesCompanion.insert({
    required String flatId,
    required String memberId,
    required int moneyGivenPaise,
    required int moneyReceivedPaise,
    required int balancePaise,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : flatId = Value(flatId),
       memberId = Value(memberId),
       moneyGivenPaise = Value(moneyGivenPaise),
       moneyReceivedPaise = Value(moneyReceivedPaise),
       balancePaise = Value(balancePaise),
       cachedAt = Value(cachedAt);
  static Insertable<CachedPersonalBalance> custom({
    Expression<String>? flatId,
    Expression<String>? memberId,
    Expression<int>? moneyGivenPaise,
    Expression<int>? moneyReceivedPaise,
    Expression<int>? balancePaise,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (flatId != null) 'flat_id': flatId,
      if (memberId != null) 'member_id': memberId,
      if (moneyGivenPaise != null) 'money_given_paise': moneyGivenPaise,
      if (moneyReceivedPaise != null)
        'money_received_paise': moneyReceivedPaise,
      if (balancePaise != null) 'balance_paise': balancePaise,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPersonalBalancesCompanion copyWith({
    Value<String>? flatId,
    Value<String>? memberId,
    Value<int>? moneyGivenPaise,
    Value<int>? moneyReceivedPaise,
    Value<int>? balancePaise,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedPersonalBalancesCompanion(
      flatId: flatId ?? this.flatId,
      memberId: memberId ?? this.memberId,
      moneyGivenPaise: moneyGivenPaise ?? this.moneyGivenPaise,
      moneyReceivedPaise: moneyReceivedPaise ?? this.moneyReceivedPaise,
      balancePaise: balancePaise ?? this.balancePaise,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (moneyGivenPaise.present) {
      map['money_given_paise'] = Variable<int>(moneyGivenPaise.value);
    }
    if (moneyReceivedPaise.present) {
      map['money_received_paise'] = Variable<int>(moneyReceivedPaise.value);
    }
    if (balancePaise.present) {
      map['balance_paise'] = Variable<int>(balancePaise.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalBalancesCompanion(')
          ..write('flatId: $flatId, ')
          ..write('memberId: $memberId, ')
          ..write('moneyGivenPaise: $moneyGivenPaise, ')
          ..write('moneyReceivedPaise: $moneyReceivedPaise, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPersonalRepaymentsTable extends CachedPersonalRepayments
    with TableInfo<$CachedPersonalRepaymentsTable, CachedPersonalRepayment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPersonalRepaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromMemberIdMeta = const VerificationMeta(
    'fromMemberId',
  );
  @override
  late final GeneratedColumn<String> fromMemberId = GeneratedColumn<String>(
    'from_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toMemberIdMeta = const VerificationMeta(
    'toMemberId',
  );
  @override
  late final GeneratedColumn<String> toMemberId = GeneratedColumn<String>(
    'to_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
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
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flatId,
    fromMemberId,
    toMemberId,
    amountPaise,
    description,
    status,
    occurredAt,
    createdBy,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_personal_repayments';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPersonalRepayment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('from_member_id')) {
      context.handle(
        _fromMemberIdMeta,
        fromMemberId.isAcceptableOrUnknown(
          data['from_member_id']!,
          _fromMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fromMemberIdMeta);
    }
    if (data.containsKey('to_member_id')) {
      context.handle(
        _toMemberIdMeta,
        toMemberId.isAcceptableOrUnknown(
          data['to_member_id']!,
          _toMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_toMemberIdMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedPersonalRepayment map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPersonalRepayment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      fromMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_member_id'],
      )!,
      toMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_member_id'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedPersonalRepaymentsTable createAlias(String alias) {
    return $CachedPersonalRepaymentsTable(attachedDatabase, alias);
  }
}

class CachedPersonalRepayment extends DataClass
    implements Insertable<CachedPersonalRepayment> {
  final String id;
  final String flatId;
  final String fromMemberId;
  final String toMemberId;
  final int amountPaise;
  final String? description;
  final String status;
  final DateTime occurredAt;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CachedPersonalRepayment({
    required this.id,
    required this.flatId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountPaise,
    this.description,
    required this.status,
    required this.occurredAt,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flat_id'] = Variable<String>(flatId);
    map['from_member_id'] = Variable<String>(fromMemberId);
    map['to_member_id'] = Variable<String>(toMemberId);
    map['amount_paise'] = Variable<int>(amountPaise);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['status'] = Variable<String>(status);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['created_by'] = Variable<String>(createdBy);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedPersonalRepaymentsCompanion toCompanion(bool nullToAbsent) {
    return CachedPersonalRepaymentsCompanion(
      id: Value(id),
      flatId: Value(flatId),
      fromMemberId: Value(fromMemberId),
      toMemberId: Value(toMemberId),
      amountPaise: Value(amountPaise),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      status: Value(status),
      occurredAt: Value(occurredAt),
      createdBy: Value(createdBy),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedPersonalRepayment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPersonalRepayment(
      id: serializer.fromJson<String>(json['id']),
      flatId: serializer.fromJson<String>(json['flatId']),
      fromMemberId: serializer.fromJson<String>(json['fromMemberId']),
      toMemberId: serializer.fromJson<String>(json['toMemberId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      description: serializer.fromJson<String?>(json['description']),
      status: serializer.fromJson<String>(json['status']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flatId': serializer.toJson<String>(flatId),
      'fromMemberId': serializer.toJson<String>(fromMemberId),
      'toMemberId': serializer.toJson<String>(toMemberId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'description': serializer.toJson<String?>(description),
      'status': serializer.toJson<String>(status),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedPersonalRepayment copyWith({
    String? id,
    String? flatId,
    String? fromMemberId,
    String? toMemberId,
    int? amountPaise,
    Value<String?> description = const Value.absent(),
    String? status,
    DateTime? occurredAt,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CachedPersonalRepayment(
    id: id ?? this.id,
    flatId: flatId ?? this.flatId,
    fromMemberId: fromMemberId ?? this.fromMemberId,
    toMemberId: toMemberId ?? this.toMemberId,
    amountPaise: amountPaise ?? this.amountPaise,
    description: description.present ? description.value : this.description,
    status: status ?? this.status,
    occurredAt: occurredAt ?? this.occurredAt,
    createdBy: createdBy ?? this.createdBy,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedPersonalRepayment copyWithCompanion(
    CachedPersonalRepaymentsCompanion data,
  ) {
    return CachedPersonalRepayment(
      id: data.id.present ? data.id.value : this.id,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      fromMemberId: data.fromMemberId.present
          ? data.fromMemberId.value
          : this.fromMemberId,
      toMemberId: data.toMemberId.present
          ? data.toMemberId.value
          : this.toMemberId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      description: data.description.present
          ? data.description.value
          : this.description,
      status: data.status.present ? data.status.value : this.status,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalRepayment(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('fromMemberId: $fromMemberId, ')
          ..write('toMemberId: $toMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flatId,
    fromMemberId,
    toMemberId,
    amountPaise,
    description,
    status,
    occurredAt,
    createdBy,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPersonalRepayment &&
          other.id == this.id &&
          other.flatId == this.flatId &&
          other.fromMemberId == this.fromMemberId &&
          other.toMemberId == this.toMemberId &&
          other.amountPaise == this.amountPaise &&
          other.description == this.description &&
          other.status == this.status &&
          other.occurredAt == this.occurredAt &&
          other.createdBy == this.createdBy &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CachedPersonalRepaymentsCompanion
    extends UpdateCompanion<CachedPersonalRepayment> {
  final Value<String> id;
  final Value<String> flatId;
  final Value<String> fromMemberId;
  final Value<String> toMemberId;
  final Value<int> amountPaise;
  final Value<String?> description;
  final Value<String> status;
  final Value<DateTime> occurredAt;
  final Value<String> createdBy;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedPersonalRepaymentsCompanion({
    this.id = const Value.absent(),
    this.flatId = const Value.absent(),
    this.fromMemberId = const Value.absent(),
    this.toMemberId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPersonalRepaymentsCompanion.insert({
    required String id,
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    this.description = const Value.absent(),
    required String status,
    required DateTime occurredAt,
    required String createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flatId = Value(flatId),
       fromMemberId = Value(fromMemberId),
       toMemberId = Value(toMemberId),
       amountPaise = Value(amountPaise),
       status = Value(status),
       occurredAt = Value(occurredAt),
       createdBy = Value(createdBy),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CachedPersonalRepayment> custom({
    Expression<String>? id,
    Expression<String>? flatId,
    Expression<String>? fromMemberId,
    Expression<String>? toMemberId,
    Expression<int>? amountPaise,
    Expression<String>? description,
    Expression<String>? status,
    Expression<DateTime>? occurredAt,
    Expression<String>? createdBy,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flatId != null) 'flat_id': flatId,
      if (fromMemberId != null) 'from_member_id': fromMemberId,
      if (toMemberId != null) 'to_member_id': toMemberId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (createdBy != null) 'created_by': createdBy,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPersonalRepaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? flatId,
    Value<String>? fromMemberId,
    Value<String>? toMemberId,
    Value<int>? amountPaise,
    Value<String?>? description,
    Value<String>? status,
    Value<DateTime>? occurredAt,
    Value<String>? createdBy,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedPersonalRepaymentsCompanion(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      fromMemberId: fromMemberId ?? this.fromMemberId,
      toMemberId: toMemberId ?? this.toMemberId,
      amountPaise: amountPaise ?? this.amountPaise,
      description: description ?? this.description,
      status: status ?? this.status,
      occurredAt: occurredAt ?? this.occurredAt,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (fromMemberId.present) {
      map['from_member_id'] = Variable<String>(fromMemberId.value);
    }
    if (toMemberId.present) {
      map['to_member_id'] = Variable<String>(toMemberId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalRepaymentsCompanion(')
          ..write('id: $id, ')
          ..write('flatId: $flatId, ')
          ..write('fromMemberId: $fromMemberId, ')
          ..write('toMemberId: $toMemberId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPersonalOutstandingBalancesTable
    extends CachedPersonalOutstandingBalances
    with
        TableInfo<
          $CachedPersonalOutstandingBalancesTable,
          CachedPersonalOutstandingBalance
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPersonalOutstandingBalancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _debtorMemberIdMeta = const VerificationMeta(
    'debtorMemberId',
  );
  @override
  late final GeneratedColumn<String> debtorMemberId = GeneratedColumn<String>(
    'debtor_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creditorMemberIdMeta = const VerificationMeta(
    'creditorMemberId',
  );
  @override
  late final GeneratedColumn<String> creditorMemberId = GeneratedColumn<String>(
    'creditor_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outstandingPaiseMeta = const VerificationMeta(
    'outstandingPaise',
  );
  @override
  late final GeneratedColumn<int> outstandingPaise = GeneratedColumn<int>(
    'outstanding_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    flatId,
    debtorMemberId,
    creditorMemberId,
    outstandingPaise,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_personal_outstanding_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPersonalOutstandingBalance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flatIdMeta);
    }
    if (data.containsKey('debtor_member_id')) {
      context.handle(
        _debtorMemberIdMeta,
        debtorMemberId.isAcceptableOrUnknown(
          data['debtor_member_id']!,
          _debtorMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_debtorMemberIdMeta);
    }
    if (data.containsKey('creditor_member_id')) {
      context.handle(
        _creditorMemberIdMeta,
        creditorMemberId.isAcceptableOrUnknown(
          data['creditor_member_id']!,
          _creditorMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_creditorMemberIdMeta);
    }
    if (data.containsKey('outstanding_paise')) {
      context.handle(
        _outstandingPaiseMeta,
        outstandingPaise.isAcceptableOrUnknown(
          data['outstanding_paise']!,
          _outstandingPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_outstandingPaiseMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    flatId,
    debtorMemberId,
    creditorMemberId,
  };
  @override
  CachedPersonalOutstandingBalance map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPersonalOutstandingBalance(
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      )!,
      debtorMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}debtor_member_id'],
      )!,
      creditorMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creditor_member_id'],
      )!,
      outstandingPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}outstanding_paise'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedPersonalOutstandingBalancesTable createAlias(String alias) {
    return $CachedPersonalOutstandingBalancesTable(attachedDatabase, alias);
  }
}

class CachedPersonalOutstandingBalance extends DataClass
    implements Insertable<CachedPersonalOutstandingBalance> {
  final String flatId;
  final String debtorMemberId;
  final String creditorMemberId;
  final int outstandingPaise;
  final DateTime cachedAt;
  const CachedPersonalOutstandingBalance({
    required this.flatId,
    required this.debtorMemberId,
    required this.creditorMemberId,
    required this.outstandingPaise,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['flat_id'] = Variable<String>(flatId);
    map['debtor_member_id'] = Variable<String>(debtorMemberId);
    map['creditor_member_id'] = Variable<String>(creditorMemberId);
    map['outstanding_paise'] = Variable<int>(outstandingPaise);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedPersonalOutstandingBalancesCompanion toCompanion(bool nullToAbsent) {
    return CachedPersonalOutstandingBalancesCompanion(
      flatId: Value(flatId),
      debtorMemberId: Value(debtorMemberId),
      creditorMemberId: Value(creditorMemberId),
      outstandingPaise: Value(outstandingPaise),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedPersonalOutstandingBalance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPersonalOutstandingBalance(
      flatId: serializer.fromJson<String>(json['flatId']),
      debtorMemberId: serializer.fromJson<String>(json['debtorMemberId']),
      creditorMemberId: serializer.fromJson<String>(json['creditorMemberId']),
      outstandingPaise: serializer.fromJson<int>(json['outstandingPaise']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'flatId': serializer.toJson<String>(flatId),
      'debtorMemberId': serializer.toJson<String>(debtorMemberId),
      'creditorMemberId': serializer.toJson<String>(creditorMemberId),
      'outstandingPaise': serializer.toJson<int>(outstandingPaise),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedPersonalOutstandingBalance copyWith({
    String? flatId,
    String? debtorMemberId,
    String? creditorMemberId,
    int? outstandingPaise,
    DateTime? cachedAt,
  }) => CachedPersonalOutstandingBalance(
    flatId: flatId ?? this.flatId,
    debtorMemberId: debtorMemberId ?? this.debtorMemberId,
    creditorMemberId: creditorMemberId ?? this.creditorMemberId,
    outstandingPaise: outstandingPaise ?? this.outstandingPaise,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedPersonalOutstandingBalance copyWithCompanion(
    CachedPersonalOutstandingBalancesCompanion data,
  ) {
    return CachedPersonalOutstandingBalance(
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      debtorMemberId: data.debtorMemberId.present
          ? data.debtorMemberId.value
          : this.debtorMemberId,
      creditorMemberId: data.creditorMemberId.present
          ? data.creditorMemberId.value
          : this.creditorMemberId,
      outstandingPaise: data.outstandingPaise.present
          ? data.outstandingPaise.value
          : this.outstandingPaise,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalOutstandingBalance(')
          ..write('flatId: $flatId, ')
          ..write('debtorMemberId: $debtorMemberId, ')
          ..write('creditorMemberId: $creditorMemberId, ')
          ..write('outstandingPaise: $outstandingPaise, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    flatId,
    debtorMemberId,
    creditorMemberId,
    outstandingPaise,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPersonalOutstandingBalance &&
          other.flatId == this.flatId &&
          other.debtorMemberId == this.debtorMemberId &&
          other.creditorMemberId == this.creditorMemberId &&
          other.outstandingPaise == this.outstandingPaise &&
          other.cachedAt == this.cachedAt);
}

class CachedPersonalOutstandingBalancesCompanion
    extends UpdateCompanion<CachedPersonalOutstandingBalance> {
  final Value<String> flatId;
  final Value<String> debtorMemberId;
  final Value<String> creditorMemberId;
  final Value<int> outstandingPaise;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedPersonalOutstandingBalancesCompanion({
    this.flatId = const Value.absent(),
    this.debtorMemberId = const Value.absent(),
    this.creditorMemberId = const Value.absent(),
    this.outstandingPaise = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPersonalOutstandingBalancesCompanion.insert({
    required String flatId,
    required String debtorMemberId,
    required String creditorMemberId,
    required int outstandingPaise,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : flatId = Value(flatId),
       debtorMemberId = Value(debtorMemberId),
       creditorMemberId = Value(creditorMemberId),
       outstandingPaise = Value(outstandingPaise),
       cachedAt = Value(cachedAt);
  static Insertable<CachedPersonalOutstandingBalance> custom({
    Expression<String>? flatId,
    Expression<String>? debtorMemberId,
    Expression<String>? creditorMemberId,
    Expression<int>? outstandingPaise,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (flatId != null) 'flat_id': flatId,
      if (debtorMemberId != null) 'debtor_member_id': debtorMemberId,
      if (creditorMemberId != null) 'creditor_member_id': creditorMemberId,
      if (outstandingPaise != null) 'outstanding_paise': outstandingPaise,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPersonalOutstandingBalancesCompanion copyWith({
    Value<String>? flatId,
    Value<String>? debtorMemberId,
    Value<String>? creditorMemberId,
    Value<int>? outstandingPaise,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedPersonalOutstandingBalancesCompanion(
      flatId: flatId ?? this.flatId,
      debtorMemberId: debtorMemberId ?? this.debtorMemberId,
      creditorMemberId: creditorMemberId ?? this.creditorMemberId,
      outstandingPaise: outstandingPaise ?? this.outstandingPaise,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (debtorMemberId.present) {
      map['debtor_member_id'] = Variable<String>(debtorMemberId.value);
    }
    if (creditorMemberId.present) {
      map['creditor_member_id'] = Variable<String>(creditorMemberId.value);
    }
    if (outstandingPaise.present) {
      map['outstanding_paise'] = Variable<int>(outstandingPaise.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPersonalOutstandingBalancesCompanion(')
          ..write('flatId: $flatId, ')
          ..write('debtorMemberId: $debtorMemberId, ')
          ..write('creditorMemberId: $creditorMemberId, ')
          ..write('outstandingPaise: $outstandingPaise, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedNotificationsTable extends CachedNotifications
    with TableInfo<$CachedNotificationsTable, CachedNotification> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedNotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _flatIdMeta = const VerificationMeta('flatId');
  @override
  late final GeneratedColumn<String> flatId = GeneratedColumn<String>(
    'flat_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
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
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<DateTime> readAt = GeneratedColumn<DateTime>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dedupKeyMeta = const VerificationMeta(
    'dedupKey',
  );
  @override
  late final GeneratedColumn<String> dedupKey = GeneratedColumn<String>(
    'dedup_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    flatId,
    eventType,
    title,
    body,
    entityType,
    entityId,
    status,
    readAt,
    dedupKey,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedNotification> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('flat_id')) {
      context.handle(
        _flatIdMeta,
        flatId.isAcceptableOrUnknown(data['flat_id']!, _flatIdMeta),
      );
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('dedup_key')) {
      context.handle(
        _dedupKeyMeta,
        dedupKey.isAcceptableOrUnknown(data['dedup_key']!, _dedupKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupKeyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedNotification map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedNotification(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      flatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flat_id'],
      ),
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_at'],
      ),
      dedupKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedup_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CachedNotificationsTable createAlias(String alias) {
    return $CachedNotificationsTable(attachedDatabase, alias);
  }
}

class CachedNotification extends DataClass
    implements Insertable<CachedNotification> {
  final String id;
  final String userId;
  final String? flatId;
  final String eventType;
  final String title;
  final String body;
  final String entityType;
  final String entityId;
  final String status;
  final DateTime? readAt;
  final String dedupKey;
  final DateTime createdAt;
  const CachedNotification({
    required this.id,
    required this.userId,
    this.flatId,
    required this.eventType,
    required this.title,
    required this.body,
    required this.entityType,
    required this.entityId,
    required this.status,
    this.readAt,
    required this.dedupKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || flatId != null) {
      map['flat_id'] = Variable<String>(flatId);
    }
    map['event_type'] = Variable<String>(eventType);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<DateTime>(readAt);
    }
    map['dedup_key'] = Variable<String>(dedupKey);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CachedNotificationsCompanion toCompanion(bool nullToAbsent) {
    return CachedNotificationsCompanion(
      id: Value(id),
      userId: Value(userId),
      flatId: flatId == null && nullToAbsent
          ? const Value.absent()
          : Value(flatId),
      eventType: Value(eventType),
      title: Value(title),
      body: Value(body),
      entityType: Value(entityType),
      entityId: Value(entityId),
      status: Value(status),
      readAt: readAt == null && nullToAbsent
          ? const Value.absent()
          : Value(readAt),
      dedupKey: Value(dedupKey),
      createdAt: Value(createdAt),
    );
  }

  factory CachedNotification.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedNotification(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      flatId: serializer.fromJson<String?>(json['flatId']),
      eventType: serializer.fromJson<String>(json['eventType']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      status: serializer.fromJson<String>(json['status']),
      readAt: serializer.fromJson<DateTime?>(json['readAt']),
      dedupKey: serializer.fromJson<String>(json['dedupKey']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'flatId': serializer.toJson<String?>(flatId),
      'eventType': serializer.toJson<String>(eventType),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'status': serializer.toJson<String>(status),
      'readAt': serializer.toJson<DateTime?>(readAt),
      'dedupKey': serializer.toJson<String>(dedupKey),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CachedNotification copyWith({
    String? id,
    String? userId,
    Value<String?> flatId = const Value.absent(),
    String? eventType,
    String? title,
    String? body,
    String? entityType,
    String? entityId,
    String? status,
    Value<DateTime?> readAt = const Value.absent(),
    String? dedupKey,
    DateTime? createdAt,
  }) => CachedNotification(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    flatId: flatId.present ? flatId.value : this.flatId,
    eventType: eventType ?? this.eventType,
    title: title ?? this.title,
    body: body ?? this.body,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    status: status ?? this.status,
    readAt: readAt.present ? readAt.value : this.readAt,
    dedupKey: dedupKey ?? this.dedupKey,
    createdAt: createdAt ?? this.createdAt,
  );
  CachedNotification copyWithCompanion(CachedNotificationsCompanion data) {
    return CachedNotification(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      flatId: data.flatId.present ? data.flatId.value : this.flatId,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      status: data.status.present ? data.status.value : this.status,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      dedupKey: data.dedupKey.present ? data.dedupKey.value : this.dedupKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedNotification(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('flatId: $flatId, ')
          ..write('eventType: $eventType, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('status: $status, ')
          ..write('readAt: $readAt, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    flatId,
    eventType,
    title,
    body,
    entityType,
    entityId,
    status,
    readAt,
    dedupKey,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedNotification &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.flatId == this.flatId &&
          other.eventType == this.eventType &&
          other.title == this.title &&
          other.body == this.body &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.status == this.status &&
          other.readAt == this.readAt &&
          other.dedupKey == this.dedupKey &&
          other.createdAt == this.createdAt);
}

class CachedNotificationsCompanion extends UpdateCompanion<CachedNotification> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String?> flatId;
  final Value<String> eventType;
  final Value<String> title;
  final Value<String> body;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> status;
  final Value<DateTime?> readAt;
  final Value<String> dedupKey;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CachedNotificationsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.flatId = const Value.absent(),
    this.eventType = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.status = const Value.absent(),
    this.readAt = const Value.absent(),
    this.dedupKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedNotificationsCompanion.insert({
    required String id,
    required String userId,
    this.flatId = const Value.absent(),
    required String eventType,
    required String title,
    required String body,
    required String entityType,
    required String entityId,
    required String status,
    this.readAt = const Value.absent(),
    required String dedupKey,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       eventType = Value(eventType),
       title = Value(title),
       body = Value(body),
       entityType = Value(entityType),
       entityId = Value(entityId),
       status = Value(status),
       dedupKey = Value(dedupKey),
       createdAt = Value(createdAt);
  static Insertable<CachedNotification> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? flatId,
    Expression<String>? eventType,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? status,
    Expression<DateTime>? readAt,
    Expression<String>? dedupKey,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (flatId != null) 'flat_id': flatId,
      if (eventType != null) 'event_type': eventType,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (status != null) 'status': status,
      if (readAt != null) 'read_at': readAt,
      if (dedupKey != null) 'dedup_key': dedupKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedNotificationsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String?>? flatId,
    Value<String>? eventType,
    Value<String>? title,
    Value<String>? body,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? status,
    Value<DateTime?>? readAt,
    Value<String>? dedupKey,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CachedNotificationsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      flatId: flatId ?? this.flatId,
      eventType: eventType ?? this.eventType,
      title: title ?? this.title,
      body: body ?? this.body,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      status: status ?? this.status,
      readAt: readAt ?? this.readAt,
      dedupKey: dedupKey ?? this.dedupKey,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (flatId.present) {
      map['flat_id'] = Variable<String>(flatId.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<DateTime>(readAt.value);
    }
    if (dedupKey.present) {
      map['dedup_key'] = Variable<String>(dedupKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedNotificationsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('flatId: $flatId, ')
          ..write('eventType: $eventType, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('status: $status, ')
          ..write('readAt: $readAt, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DetectedNotificationCandidatesTable
    extends DetectedNotificationCandidates
    with
        TableInfo<
          $DetectedNotificationCandidatesTable,
          DetectedNotificationCandidate
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DetectedNotificationCandidatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta(
    'packageName',
  );
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notificationKeyMeta = const VerificationMeta(
    'notificationKey',
  );
  @override
  late final GeneratedColumn<String> notificationKey = GeneratedColumn<String>(
    'notification_key',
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
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dedupHashMeta = const VerificationMeta(
    'dedupHash',
  );
  @override
  late final GeneratedColumn<String> dedupHash = GeneratedColumn<String>(
    'dedup_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _postedAtMeta = const VerificationMeta(
    'postedAt',
  );
  @override
  late final GeneratedColumn<DateTime> postedAt = GeneratedColumn<DateTime>(
    'posted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    packageName,
    notificationKey,
    title,
    body,
    dedupHash,
    postedAt,
    receivedAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'detected_notification_candidates';
  @override
  VerificationContext validateIntegrity(
    Insertable<DetectedNotificationCandidate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(
          data['package_name']!,
          _packageNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('notification_key')) {
      context.handle(
        _notificationKeyMeta,
        notificationKey.isAcceptableOrUnknown(
          data['notification_key']!,
          _notificationKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notificationKeyMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('dedup_hash')) {
      context.handle(
        _dedupHashMeta,
        dedupHash.isAcceptableOrUnknown(data['dedup_hash']!, _dedupHashMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupHashMeta);
    }
    if (data.containsKey('posted_at')) {
      context.handle(
        _postedAtMeta,
        postedAt.isAcceptableOrUnknown(data['posted_at']!, _postedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_postedAtMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {dedupHash},
  ];
  @override
  DetectedNotificationCandidate map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DetectedNotificationCandidate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      notificationKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notification_key'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      dedupHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedup_hash'],
      )!,
      postedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}posted_at'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $DetectedNotificationCandidatesTable createAlias(String alias) {
    return $DetectedNotificationCandidatesTable(attachedDatabase, alias);
  }
}

class DetectedNotificationCandidate extends DataClass
    implements Insertable<DetectedNotificationCandidate> {
  final String id;
  final String packageName;
  final String notificationKey;
  final String title;
  final String body;
  final String dedupHash;
  final DateTime postedAt;
  final DateTime receivedAt;
  final String status;
  const DetectedNotificationCandidate({
    required this.id,
    required this.packageName,
    required this.notificationKey,
    required this.title,
    required this.body,
    required this.dedupHash,
    required this.postedAt,
    required this.receivedAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['package_name'] = Variable<String>(packageName);
    map['notification_key'] = Variable<String>(notificationKey);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['dedup_hash'] = Variable<String>(dedupHash);
    map['posted_at'] = Variable<DateTime>(postedAt);
    map['received_at'] = Variable<DateTime>(receivedAt);
    map['status'] = Variable<String>(status);
    return map;
  }

  DetectedNotificationCandidatesCompanion toCompanion(bool nullToAbsent) {
    return DetectedNotificationCandidatesCompanion(
      id: Value(id),
      packageName: Value(packageName),
      notificationKey: Value(notificationKey),
      title: Value(title),
      body: Value(body),
      dedupHash: Value(dedupHash),
      postedAt: Value(postedAt),
      receivedAt: Value(receivedAt),
      status: Value(status),
    );
  }

  factory DetectedNotificationCandidate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DetectedNotificationCandidate(
      id: serializer.fromJson<String>(json['id']),
      packageName: serializer.fromJson<String>(json['packageName']),
      notificationKey: serializer.fromJson<String>(json['notificationKey']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      dedupHash: serializer.fromJson<String>(json['dedupHash']),
      postedAt: serializer.fromJson<DateTime>(json['postedAt']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'packageName': serializer.toJson<String>(packageName),
      'notificationKey': serializer.toJson<String>(notificationKey),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'dedupHash': serializer.toJson<String>(dedupHash),
      'postedAt': serializer.toJson<DateTime>(postedAt),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'status': serializer.toJson<String>(status),
    };
  }

  DetectedNotificationCandidate copyWith({
    String? id,
    String? packageName,
    String? notificationKey,
    String? title,
    String? body,
    String? dedupHash,
    DateTime? postedAt,
    DateTime? receivedAt,
    String? status,
  }) => DetectedNotificationCandidate(
    id: id ?? this.id,
    packageName: packageName ?? this.packageName,
    notificationKey: notificationKey ?? this.notificationKey,
    title: title ?? this.title,
    body: body ?? this.body,
    dedupHash: dedupHash ?? this.dedupHash,
    postedAt: postedAt ?? this.postedAt,
    receivedAt: receivedAt ?? this.receivedAt,
    status: status ?? this.status,
  );
  DetectedNotificationCandidate copyWithCompanion(
    DetectedNotificationCandidatesCompanion data,
  ) {
    return DetectedNotificationCandidate(
      id: data.id.present ? data.id.value : this.id,
      packageName: data.packageName.present
          ? data.packageName.value
          : this.packageName,
      notificationKey: data.notificationKey.present
          ? data.notificationKey.value
          : this.notificationKey,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      dedupHash: data.dedupHash.present ? data.dedupHash.value : this.dedupHash,
      postedAt: data.postedAt.present ? data.postedAt.value : this.postedAt,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DetectedNotificationCandidate(')
          ..write('id: $id, ')
          ..write('packageName: $packageName, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('dedupHash: $dedupHash, ')
          ..write('postedAt: $postedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    packageName,
    notificationKey,
    title,
    body,
    dedupHash,
    postedAt,
    receivedAt,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DetectedNotificationCandidate &&
          other.id == this.id &&
          other.packageName == this.packageName &&
          other.notificationKey == this.notificationKey &&
          other.title == this.title &&
          other.body == this.body &&
          other.dedupHash == this.dedupHash &&
          other.postedAt == this.postedAt &&
          other.receivedAt == this.receivedAt &&
          other.status == this.status);
}

class DetectedNotificationCandidatesCompanion
    extends UpdateCompanion<DetectedNotificationCandidate> {
  final Value<String> id;
  final Value<String> packageName;
  final Value<String> notificationKey;
  final Value<String> title;
  final Value<String> body;
  final Value<String> dedupHash;
  final Value<DateTime> postedAt;
  final Value<DateTime> receivedAt;
  final Value<String> status;
  final Value<int> rowid;
  const DetectedNotificationCandidatesCompanion({
    this.id = const Value.absent(),
    this.packageName = const Value.absent(),
    this.notificationKey = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.dedupHash = const Value.absent(),
    this.postedAt = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DetectedNotificationCandidatesCompanion.insert({
    required String id,
    required String packageName,
    required String notificationKey,
    required String title,
    required String body,
    required String dedupHash,
    required DateTime postedAt,
    required DateTime receivedAt,
    required String status,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       packageName = Value(packageName),
       notificationKey = Value(notificationKey),
       title = Value(title),
       body = Value(body),
       dedupHash = Value(dedupHash),
       postedAt = Value(postedAt),
       receivedAt = Value(receivedAt),
       status = Value(status);
  static Insertable<DetectedNotificationCandidate> custom({
    Expression<String>? id,
    Expression<String>? packageName,
    Expression<String>? notificationKey,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? dedupHash,
    Expression<DateTime>? postedAt,
    Expression<DateTime>? receivedAt,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (packageName != null) 'package_name': packageName,
      if (notificationKey != null) 'notification_key': notificationKey,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (dedupHash != null) 'dedup_hash': dedupHash,
      if (postedAt != null) 'posted_at': postedAt,
      if (receivedAt != null) 'received_at': receivedAt,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DetectedNotificationCandidatesCompanion copyWith({
    Value<String>? id,
    Value<String>? packageName,
    Value<String>? notificationKey,
    Value<String>? title,
    Value<String>? body,
    Value<String>? dedupHash,
    Value<DateTime>? postedAt,
    Value<DateTime>? receivedAt,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return DetectedNotificationCandidatesCompanion(
      id: id ?? this.id,
      packageName: packageName ?? this.packageName,
      notificationKey: notificationKey ?? this.notificationKey,
      title: title ?? this.title,
      body: body ?? this.body,
      dedupHash: dedupHash ?? this.dedupHash,
      postedAt: postedAt ?? this.postedAt,
      receivedAt: receivedAt ?? this.receivedAt,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (notificationKey.present) {
      map['notification_key'] = Variable<String>(notificationKey.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (dedupHash.present) {
      map['dedup_hash'] = Variable<String>(dedupHash.value);
    }
    if (postedAt.present) {
      map['posted_at'] = Variable<DateTime>(postedAt.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DetectedNotificationCandidatesCompanion(')
          ..write('id: $id, ')
          ..write('packageName: $packageName, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('dedupHash: $dedupHash, ')
          ..write('postedAt: $postedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $CachedFlatsTable cachedFlats = $CachedFlatsTable(this);
  late final $CachedFlatMembersTable cachedFlatMembers =
      $CachedFlatMembersTable(this);
  late final $CachedRecurringBillsTable cachedRecurringBills =
      $CachedRecurringBillsTable(this);
  late final $CachedBillInstancesTable cachedBillInstances =
      $CachedBillInstancesTable(this);
  late final $CachedPaymentEventsTable cachedPaymentEvents =
      $CachedPaymentEventsTable(this);
  late final $CachedExpenseDraftsTable cachedExpenseDrafts =
      $CachedExpenseDraftsTable(this);
  late final $CachedExpensesTable cachedExpenses = $CachedExpensesTable(this);
  late final $CachedExpenseSplitsTable cachedExpenseSplits =
      $CachedExpenseSplitsTable(this);
  late final $CachedLedgerEntriesTable cachedLedgerEntries =
      $CachedLedgerEntriesTable(this);
  late final $CachedMemberBalancesTable cachedMemberBalances =
      $CachedMemberBalancesTable(this);
  late final $CachedSettlementsTable cachedSettlements =
      $CachedSettlementsTable(this);
  late final $CachedMemberOutstandingBalancesTable
  cachedMemberOutstandingBalances = $CachedMemberOutstandingBalancesTable(this);
  late final $CachedMonthlyStatementsTable cachedMonthlyStatements =
      $CachedMonthlyStatementsTable(this);
  late final $CachedStatementDeliveriesTable cachedStatementDeliveries =
      $CachedStatementDeliveriesTable(this);
  late final $CachedPersonalTransactionsTable cachedPersonalTransactions =
      $CachedPersonalTransactionsTable(this);
  late final $CachedPersonalBalancesTable cachedPersonalBalances =
      $CachedPersonalBalancesTable(this);
  late final $CachedPersonalRepaymentsTable cachedPersonalRepayments =
      $CachedPersonalRepaymentsTable(this);
  late final $CachedPersonalOutstandingBalancesTable
  cachedPersonalOutstandingBalances = $CachedPersonalOutstandingBalancesTable(
    this,
  );
  late final $CachedNotificationsTable cachedNotifications =
      $CachedNotificationsTable(this);
  late final $DetectedNotificationCandidatesTable
  detectedNotificationCandidates = $DetectedNotificationCandidatesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    syncOutbox,
    cachedFlats,
    cachedFlatMembers,
    cachedRecurringBills,
    cachedBillInstances,
    cachedPaymentEvents,
    cachedExpenseDrafts,
    cachedExpenses,
    cachedExpenseSplits,
    cachedLedgerEntries,
    cachedMemberBalances,
    cachedSettlements,
    cachedMemberOutstandingBalances,
    cachedMonthlyStatements,
    cachedStatementDeliveries,
    cachedPersonalTransactions,
    cachedPersonalBalances,
    cachedPersonalRepayments,
    cachedPersonalOutstandingBalances,
    cachedNotifications,
    detectedNotificationCandidates,
  ];
}

typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  required String id,
  required String operation,
  required String entity,
  required String entityId,
  required String payload,
  Value<String> status,
  Value<int> retryCount,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<String> id,
  Value<String> operation,
  Value<String> entity,
  Value<String> entityId,
  Value<String> payload,
  Value<String> status,
  Value<int> retryCount,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxTable,
          SyncOutboxData,
          $$SyncOutboxTableFilterComposer,
          $$SyncOutboxTableOrderingComposer,
          $$SyncOutboxTableAnnotationComposer,
          $$SyncOutboxTableCreateCompanionBuilder,
          $$SyncOutboxTableUpdateCompanionBuilder,
          (
            SyncOutboxData,
            BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxData>,
          ),
          SyncOutboxData,
          PrefetchHooks Function()
        > {
  $$SyncOutboxTableTableManager(_$AppDatabase db, $SyncOutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion(
                id: id,
                operation: operation,
                entity: entity,
                entityId: entityId,
                payload: payload,
                status: status,
                retryCount: retryCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String operation,
                required String entity,
                required String entityId,
                required String payload,
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                id: id,
                operation: operation,
                entity: entity,
                entityId: entityId,
                payload: payload,
                status: status,
                retryCount: retryCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxTable, SyncOutboxData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncOutboxTable,
                    SyncOutboxData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxTable,
      SyncOutboxData,
      $$SyncOutboxTableFilterComposer,
      $$SyncOutboxTableOrderingComposer,
      $$SyncOutboxTableAnnotationComposer,
      $$SyncOutboxTableCreateCompanionBuilder,
      $$SyncOutboxTableUpdateCompanionBuilder,
      (
        SyncOutboxData,
        BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxData>,
      ),
      SyncOutboxData,
      PrefetchHooks Function()
    >;
typedef $$CachedFlatsTableCreateCompanionBuilder =
    CachedFlatsCompanion Function({
      required String id,
      required String name,
      Value<String?> flatDescription,
      required String createdBy,
      required String status,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedFlatsTableUpdateCompanionBuilder =
    CachedFlatsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> flatDescription,
      Value<String> createdBy,
      Value<String> status,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedFlatsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFlatsTable> {
  $$CachedFlatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatDescription => $composableBuilder(
    column: $table.flatDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFlatsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFlatsTable> {
  $$CachedFlatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatDescription => $composableBuilder(
    column: $table.flatDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFlatsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFlatsTable> {
  $$CachedFlatsTableAnnotationComposer({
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

  GeneratedColumn<String> get flatDescription => $composableBuilder(
    column: $table.flatDescription,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedFlatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFlatsTable,
          CachedFlat,
          $$CachedFlatsTableFilterComposer,
          $$CachedFlatsTableOrderingComposer,
          $$CachedFlatsTableAnnotationComposer,
          $$CachedFlatsTableCreateCompanionBuilder,
          $$CachedFlatsTableUpdateCompanionBuilder,
          (
            CachedFlat,
            BaseReferences<_$AppDatabase, $CachedFlatsTable, CachedFlat>,
          ),
          CachedFlat,
          PrefetchHooks Function()
        > {
  $$CachedFlatsTableTableManager(_$AppDatabase db, $CachedFlatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFlatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFlatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFlatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> flatDescription = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFlatsCompanion(
                id: id,
                name: name,
                flatDescription: flatDescription,
                createdBy: createdBy,
                status: status,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> flatDescription = const Value.absent(),
                required String createdBy,
                required String status,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedFlatsCompanion.insert(
                id: id,
                name: name,
                flatDescription: flatDescription,
                createdBy: createdBy,
                status: status,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFlatsTable, CachedFlat>(table),
                  BaseReferences<_$AppDatabase, $CachedFlatsTable, CachedFlat>(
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

typedef $$CachedFlatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFlatsTable,
      CachedFlat,
      $$CachedFlatsTableFilterComposer,
      $$CachedFlatsTableOrderingComposer,
      $$CachedFlatsTableAnnotationComposer,
      $$CachedFlatsTableCreateCompanionBuilder,
      $$CachedFlatsTableUpdateCompanionBuilder,
      (
        CachedFlat,
        BaseReferences<_$AppDatabase, $CachedFlatsTable, CachedFlat>,
      ),
      CachedFlat,
      PrefetchHooks Function()
    >;
typedef $$CachedFlatMembersTableCreateCompanionBuilder =
    CachedFlatMembersCompanion Function({
      required String id,
      required String flatId,
      required String userId,
      required String role,
      required String status,
      required String fullName,
      Value<String?> avatarUrl,
      Value<String?> upiId,
      required DateTime joinedAt,
      Value<DateTime?> leftAt,
      Value<int> rowid,
    });
typedef $$CachedFlatMembersTableUpdateCompanionBuilder =
    CachedFlatMembersCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> userId,
      Value<String> role,
      Value<String> status,
      Value<String> fullName,
      Value<String?> avatarUrl,
      Value<String?> upiId,
      Value<DateTime> joinedAt,
      Value<DateTime?> leftAt,
      Value<int> rowid,
    });

class $$CachedFlatMembersTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFlatMembersTable> {
  $$CachedFlatMembersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get avatarUrl => $composableBuilder(
    column: $table.avatarUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get upiId => $composableBuilder(
    column: $table.upiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get joinedAt => $composableBuilder(
    column: $table.joinedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get leftAt => $composableBuilder(
    column: $table.leftAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFlatMembersTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFlatMembersTable> {
  $$CachedFlatMembersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get avatarUrl => $composableBuilder(
    column: $table.avatarUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get upiId => $composableBuilder(
    column: $table.upiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get joinedAt => $composableBuilder(
    column: $table.joinedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get leftAt => $composableBuilder(
    column: $table.leftAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFlatMembersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFlatMembersTable> {
  $$CachedFlatMembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get avatarUrl =>
      $composableBuilder(column: $table.avatarUrl, builder: (column) => column);

  GeneratedColumn<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => column);

  GeneratedColumn<DateTime> get joinedAt =>
      $composableBuilder(column: $table.joinedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get leftAt =>
      $composableBuilder(column: $table.leftAt, builder: (column) => column);
}

class $$CachedFlatMembersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFlatMembersTable,
          CachedFlatMember,
          $$CachedFlatMembersTableFilterComposer,
          $$CachedFlatMembersTableOrderingComposer,
          $$CachedFlatMembersTableAnnotationComposer,
          $$CachedFlatMembersTableCreateCompanionBuilder,
          $$CachedFlatMembersTableUpdateCompanionBuilder,
          (
            CachedFlatMember,
            BaseReferences<
              _$AppDatabase,
              $CachedFlatMembersTable,
              CachedFlatMember
            >,
          ),
          CachedFlatMember,
          PrefetchHooks Function()
        > {
  $$CachedFlatMembersTableTableManager(
    _$AppDatabase db,
    $CachedFlatMembersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFlatMembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFlatMembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFlatMembersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String?> avatarUrl = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                Value<DateTime> joinedAt = const Value.absent(),
                Value<DateTime?> leftAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFlatMembersCompanion(
                id: id,
                flatId: flatId,
                userId: userId,
                role: role,
                status: status,
                fullName: fullName,
                avatarUrl: avatarUrl,
                upiId: upiId,
                joinedAt: joinedAt,
                leftAt: leftAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String userId,
                required String role,
                required String status,
                required String fullName,
                Value<String?> avatarUrl = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                required DateTime joinedAt,
                Value<DateTime?> leftAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFlatMembersCompanion.insert(
                id: id,
                flatId: flatId,
                userId: userId,
                role: role,
                status: status,
                fullName: fullName,
                avatarUrl: avatarUrl,
                upiId: upiId,
                joinedAt: joinedAt,
                leftAt: leftAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFlatMembersTable, CachedFlatMember>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedFlatMembersTable,
                    CachedFlatMember
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFlatMembersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFlatMembersTable,
      CachedFlatMember,
      $$CachedFlatMembersTableFilterComposer,
      $$CachedFlatMembersTableOrderingComposer,
      $$CachedFlatMembersTableAnnotationComposer,
      $$CachedFlatMembersTableCreateCompanionBuilder,
      $$CachedFlatMembersTableUpdateCompanionBuilder,
      (
        CachedFlatMember,
        BaseReferences<
          _$AppDatabase,
          $CachedFlatMembersTable,
          CachedFlatMember
        >,
      ),
      CachedFlatMember,
      PrefetchHooks Function()
    >;
typedef $$CachedRecurringBillsTableCreateCompanionBuilder =
    CachedRecurringBillsCompanion Function({
      required String id,
      required String flatId,
      required String name,
      required String category,
      required int expectedAmountPaise,
      required String frequency,
      required int dueDay,
      required bool active,
      required String createdBy,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedRecurringBillsTableUpdateCompanionBuilder =
    CachedRecurringBillsCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> name,
      Value<String> category,
      Value<int> expectedAmountPaise,
      Value<String> frequency,
      Value<int> dueDay,
      Value<bool> active,
      Value<String> createdBy,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedRecurringBillsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedRecurringBillsTable> {
  $$CachedRecurringBillsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedAmountPaise => $composableBuilder(
    column: $table.expectedAmountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedRecurringBillsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedRecurringBillsTable> {
  $$CachedRecurringBillsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedAmountPaise => $composableBuilder(
    column: $table.expectedAmountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedRecurringBillsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedRecurringBillsTable> {
  $$CachedRecurringBillsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get expectedAmountPaise => $composableBuilder(
    column: $table.expectedAmountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedRecurringBillsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedRecurringBillsTable,
          CachedRecurringBill,
          $$CachedRecurringBillsTableFilterComposer,
          $$CachedRecurringBillsTableOrderingComposer,
          $$CachedRecurringBillsTableAnnotationComposer,
          $$CachedRecurringBillsTableCreateCompanionBuilder,
          $$CachedRecurringBillsTableUpdateCompanionBuilder,
          (
            CachedRecurringBill,
            BaseReferences<
              _$AppDatabase,
              $CachedRecurringBillsTable,
              CachedRecurringBill
            >,
          ),
          CachedRecurringBill,
          PrefetchHooks Function()
        > {
  $$CachedRecurringBillsTableTableManager(
    _$AppDatabase db,
    $CachedRecurringBillsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedRecurringBillsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedRecurringBillsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedRecurringBillsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> expectedAmountPaise = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<int> dueDay = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedRecurringBillsCompanion(
                id: id,
                flatId: flatId,
                name: name,
                category: category,
                expectedAmountPaise: expectedAmountPaise,
                frequency: frequency,
                dueDay: dueDay,
                active: active,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String name,
                required String category,
                required int expectedAmountPaise,
                required String frequency,
                required int dueDay,
                required bool active,
                required String createdBy,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedRecurringBillsCompanion.insert(
                id: id,
                flatId: flatId,
                name: name,
                category: category,
                expectedAmountPaise: expectedAmountPaise,
                frequency: frequency,
                dueDay: dueDay,
                active: active,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedRecurringBillsTable, CachedRecurringBill>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedRecurringBillsTable,
                    CachedRecurringBill
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedRecurringBillsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedRecurringBillsTable,
      CachedRecurringBill,
      $$CachedRecurringBillsTableFilterComposer,
      $$CachedRecurringBillsTableOrderingComposer,
      $$CachedRecurringBillsTableAnnotationComposer,
      $$CachedRecurringBillsTableCreateCompanionBuilder,
      $$CachedRecurringBillsTableUpdateCompanionBuilder,
      (
        CachedRecurringBill,
        BaseReferences<
          _$AppDatabase,
          $CachedRecurringBillsTable,
          CachedRecurringBill
        >,
      ),
      CachedRecurringBill,
      PrefetchHooks Function()
    >;
typedef $$CachedBillInstancesTableCreateCompanionBuilder =
    CachedBillInstancesCompanion Function({
      required String id,
      required String flatId,
      required String recurringBillId,
      required DateTime billingMonth,
      required int expectedAmountPaise,
      Value<int?> actualAmountPaise,
      required DateTime dueDate,
      required String status,
      Value<DateTime?> paidAt,
      required String createdBy,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedBillInstancesTableUpdateCompanionBuilder =
    CachedBillInstancesCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> recurringBillId,
      Value<DateTime> billingMonth,
      Value<int> expectedAmountPaise,
      Value<int?> actualAmountPaise,
      Value<DateTime> dueDate,
      Value<String> status,
      Value<DateTime?> paidAt,
      Value<String> createdBy,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedBillInstancesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedBillInstancesTable> {
  $$CachedBillInstancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurringBillId => $composableBuilder(
    column: $table.recurringBillId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedAmountPaise => $composableBuilder(
    column: $table.expectedAmountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actualAmountPaise => $composableBuilder(
    column: $table.actualAmountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedBillInstancesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedBillInstancesTable> {
  $$CachedBillInstancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurringBillId => $composableBuilder(
    column: $table.recurringBillId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedAmountPaise => $composableBuilder(
    column: $table.expectedAmountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualAmountPaise => $composableBuilder(
    column: $table.actualAmountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedBillInstancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedBillInstancesTable> {
  $$CachedBillInstancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get recurringBillId => $composableBuilder(
    column: $table.recurringBillId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedAmountPaise => $composableBuilder(
    column: $table.expectedAmountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actualAmountPaise => $composableBuilder(
    column: $table.actualAmountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get paidAt =>
      $composableBuilder(column: $table.paidAt, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedBillInstancesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedBillInstancesTable,
          CachedBillInstance,
          $$CachedBillInstancesTableFilterComposer,
          $$CachedBillInstancesTableOrderingComposer,
          $$CachedBillInstancesTableAnnotationComposer,
          $$CachedBillInstancesTableCreateCompanionBuilder,
          $$CachedBillInstancesTableUpdateCompanionBuilder,
          (
            CachedBillInstance,
            BaseReferences<
              _$AppDatabase,
              $CachedBillInstancesTable,
              CachedBillInstance
            >,
          ),
          CachedBillInstance,
          PrefetchHooks Function()
        > {
  $$CachedBillInstancesTableTableManager(
    _$AppDatabase db,
    $CachedBillInstancesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedBillInstancesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedBillInstancesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedBillInstancesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> recurringBillId = const Value.absent(),
                Value<DateTime> billingMonth = const Value.absent(),
                Value<int> expectedAmountPaise = const Value.absent(),
                Value<int?> actualAmountPaise = const Value.absent(),
                Value<DateTime> dueDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> paidAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedBillInstancesCompanion(
                id: id,
                flatId: flatId,
                recurringBillId: recurringBillId,
                billingMonth: billingMonth,
                expectedAmountPaise: expectedAmountPaise,
                actualAmountPaise: actualAmountPaise,
                dueDate: dueDate,
                status: status,
                paidAt: paidAt,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String recurringBillId,
                required DateTime billingMonth,
                required int expectedAmountPaise,
                Value<int?> actualAmountPaise = const Value.absent(),
                required DateTime dueDate,
                required String status,
                Value<DateTime?> paidAt = const Value.absent(),
                required String createdBy,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedBillInstancesCompanion.insert(
                id: id,
                flatId: flatId,
                recurringBillId: recurringBillId,
                billingMonth: billingMonth,
                expectedAmountPaise: expectedAmountPaise,
                actualAmountPaise: actualAmountPaise,
                dueDate: dueDate,
                status: status,
                paidAt: paidAt,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedBillInstancesTable, CachedBillInstance>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedBillInstancesTable,
                    CachedBillInstance
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedBillInstancesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedBillInstancesTable,
      CachedBillInstance,
      $$CachedBillInstancesTableFilterComposer,
      $$CachedBillInstancesTableOrderingComposer,
      $$CachedBillInstancesTableAnnotationComposer,
      $$CachedBillInstancesTableCreateCompanionBuilder,
      $$CachedBillInstancesTableUpdateCompanionBuilder,
      (
        CachedBillInstance,
        BaseReferences<
          _$AppDatabase,
          $CachedBillInstancesTable,
          CachedBillInstance
        >,
      ),
      CachedBillInstance,
      PrefetchHooks Function()
    >;
typedef $$CachedPaymentEventsTableCreateCompanionBuilder =
    CachedPaymentEventsCompanion Function({
      required String id,
      required String flatId,
      Value<String?> billInstanceId,
      required int amountPaise,
      required DateTime occurredAt,
      required DateTime detectedAt,
      required String paymentMethod,
      required String source,
      Value<String?> reference,
      Value<String?> referenceHash,
      required String status,
      required String createdBy,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedPaymentEventsTableUpdateCompanionBuilder =
    CachedPaymentEventsCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String?> billInstanceId,
      Value<int> amountPaise,
      Value<DateTime> occurredAt,
      Value<DateTime> detectedAt,
      Value<String> paymentMethod,
      Value<String> source,
      Value<String?> reference,
      Value<String?> referenceHash,
      Value<String> status,
      Value<String> createdBy,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedPaymentEventsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPaymentEventsTable> {
  $$CachedPaymentEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referenceHash => $composableBuilder(
    column: $table.referenceHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPaymentEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPaymentEventsTable> {
  $$CachedPaymentEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referenceHash => $composableBuilder(
    column: $table.referenceHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPaymentEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPaymentEventsTable> {
  $$CachedPaymentEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get referenceHash => $composableBuilder(
    column: $table.referenceHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedPaymentEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPaymentEventsTable,
          CachedPaymentEvent,
          $$CachedPaymentEventsTableFilterComposer,
          $$CachedPaymentEventsTableOrderingComposer,
          $$CachedPaymentEventsTableAnnotationComposer,
          $$CachedPaymentEventsTableCreateCompanionBuilder,
          $$CachedPaymentEventsTableUpdateCompanionBuilder,
          (
            CachedPaymentEvent,
            BaseReferences<
              _$AppDatabase,
              $CachedPaymentEventsTable,
              CachedPaymentEvent
            >,
          ),
          CachedPaymentEvent,
          PrefetchHooks Function()
        > {
  $$CachedPaymentEventsTableTableManager(
    _$AppDatabase db,
    $CachedPaymentEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPaymentEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedPaymentEventsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedPaymentEventsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String?> billInstanceId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> detectedAt = const Value.absent(),
                Value<String> paymentMethod = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> referenceHash = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPaymentEventsCompanion(
                id: id,
                flatId: flatId,
                billInstanceId: billInstanceId,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                detectedAt: detectedAt,
                paymentMethod: paymentMethod,
                source: source,
                reference: reference,
                referenceHash: referenceHash,
                status: status,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                Value<String?> billInstanceId = const Value.absent(),
                required int amountPaise,
                required DateTime occurredAt,
                required DateTime detectedAt,
                required String paymentMethod,
                required String source,
                Value<String?> reference = const Value.absent(),
                Value<String?> referenceHash = const Value.absent(),
                required String status,
                required String createdBy,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedPaymentEventsCompanion.insert(
                id: id,
                flatId: flatId,
                billInstanceId: billInstanceId,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                detectedAt: detectedAt,
                paymentMethod: paymentMethod,
                source: source,
                reference: reference,
                referenceHash: referenceHash,
                status: status,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedPaymentEventsTable, CachedPaymentEvent>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPaymentEventsTable,
                    CachedPaymentEvent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPaymentEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPaymentEventsTable,
      CachedPaymentEvent,
      $$CachedPaymentEventsTableFilterComposer,
      $$CachedPaymentEventsTableOrderingComposer,
      $$CachedPaymentEventsTableAnnotationComposer,
      $$CachedPaymentEventsTableCreateCompanionBuilder,
      $$CachedPaymentEventsTableUpdateCompanionBuilder,
      (
        CachedPaymentEvent,
        BaseReferences<
          _$AppDatabase,
          $CachedPaymentEventsTable,
          CachedPaymentEvent
        >,
      ),
      CachedPaymentEvent,
      PrefetchHooks Function()
    >;
typedef $$CachedExpenseDraftsTableCreateCompanionBuilder =
    CachedExpenseDraftsCompanion Function({
      required String id,
      required String flatId,
      Value<String?> paymentEventId,
      Value<String?> billInstanceId,
      required String createdBy,
      Value<String?> payerMemberId,
      required int amountPaise,
      required String description,
      required String category,
      required String draftSource,
      required String status,
      required DateTime occurredAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedExpenseDraftsTableUpdateCompanionBuilder =
    CachedExpenseDraftsCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String?> paymentEventId,
      Value<String?> billInstanceId,
      Value<String> createdBy,
      Value<String?> payerMemberId,
      Value<int> amountPaise,
      Value<String> description,
      Value<String> category,
      Value<String> draftSource,
      Value<String> status,
      Value<DateTime> occurredAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedExpenseDraftsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedExpenseDraftsTable> {
  $$CachedExpenseDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentEventId => $composableBuilder(
    column: $table.paymentEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payerMemberId => $composableBuilder(
    column: $table.payerMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftSource => $composableBuilder(
    column: $table.draftSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedExpenseDraftsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedExpenseDraftsTable> {
  $$CachedExpenseDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentEventId => $composableBuilder(
    column: $table.paymentEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payerMemberId => $composableBuilder(
    column: $table.payerMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftSource => $composableBuilder(
    column: $table.draftSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedExpenseDraftsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedExpenseDraftsTable> {
  $$CachedExpenseDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get paymentEventId => $composableBuilder(
    column: $table.paymentEventId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get payerMemberId => $composableBuilder(
    column: $table.payerMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get draftSource => $composableBuilder(
    column: $table.draftSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedExpenseDraftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedExpenseDraftsTable,
          CachedExpenseDraft,
          $$CachedExpenseDraftsTableFilterComposer,
          $$CachedExpenseDraftsTableOrderingComposer,
          $$CachedExpenseDraftsTableAnnotationComposer,
          $$CachedExpenseDraftsTableCreateCompanionBuilder,
          $$CachedExpenseDraftsTableUpdateCompanionBuilder,
          (
            CachedExpenseDraft,
            BaseReferences<
              _$AppDatabase,
              $CachedExpenseDraftsTable,
              CachedExpenseDraft
            >,
          ),
          CachedExpenseDraft,
          PrefetchHooks Function()
        > {
  $$CachedExpenseDraftsTableTableManager(
    _$AppDatabase db,
    $CachedExpenseDraftsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedExpenseDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedExpenseDraftsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedExpenseDraftsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String?> paymentEventId = const Value.absent(),
                Value<String?> billInstanceId = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> payerMemberId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> draftSource = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedExpenseDraftsCompanion(
                id: id,
                flatId: flatId,
                paymentEventId: paymentEventId,
                billInstanceId: billInstanceId,
                createdBy: createdBy,
                payerMemberId: payerMemberId,
                amountPaise: amountPaise,
                description: description,
                category: category,
                draftSource: draftSource,
                status: status,
                occurredAt: occurredAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                Value<String?> paymentEventId = const Value.absent(),
                Value<String?> billInstanceId = const Value.absent(),
                required String createdBy,
                Value<String?> payerMemberId = const Value.absent(),
                required int amountPaise,
                required String description,
                required String category,
                required String draftSource,
                required String status,
                required DateTime occurredAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedExpenseDraftsCompanion.insert(
                id: id,
                flatId: flatId,
                paymentEventId: paymentEventId,
                billInstanceId: billInstanceId,
                createdBy: createdBy,
                payerMemberId: payerMemberId,
                amountPaise: amountPaise,
                description: description,
                category: category,
                draftSource: draftSource,
                status: status,
                occurredAt: occurredAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedExpenseDraftsTable, CachedExpenseDraft>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedExpenseDraftsTable,
                    CachedExpenseDraft
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedExpenseDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedExpenseDraftsTable,
      CachedExpenseDraft,
      $$CachedExpenseDraftsTableFilterComposer,
      $$CachedExpenseDraftsTableOrderingComposer,
      $$CachedExpenseDraftsTableAnnotationComposer,
      $$CachedExpenseDraftsTableCreateCompanionBuilder,
      $$CachedExpenseDraftsTableUpdateCompanionBuilder,
      (
        CachedExpenseDraft,
        BaseReferences<
          _$AppDatabase,
          $CachedExpenseDraftsTable,
          CachedExpenseDraft
        >,
      ),
      CachedExpenseDraft,
      PrefetchHooks Function()
    >;
typedef $$CachedExpensesTableCreateCompanionBuilder =
    CachedExpensesCompanion Function({
      required String id,
      required String flatId,
      Value<String?> expenseDraftId,
      Value<String?> paymentEventId,
      Value<String?> billInstanceId,
      required String createdBy,
      Value<String?> payerMemberId,
      required int amountPaise,
      required String description,
      required String category,
      required DateTime occurredAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedExpensesTableUpdateCompanionBuilder =
    CachedExpensesCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String?> expenseDraftId,
      Value<String?> paymentEventId,
      Value<String?> billInstanceId,
      Value<String> createdBy,
      Value<String?> payerMemberId,
      Value<int> amountPaise,
      Value<String> description,
      Value<String> category,
      Value<DateTime> occurredAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedExpensesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedExpensesTable> {
  $$CachedExpensesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expenseDraftId => $composableBuilder(
    column: $table.expenseDraftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentEventId => $composableBuilder(
    column: $table.paymentEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payerMemberId => $composableBuilder(
    column: $table.payerMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedExpensesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedExpensesTable> {
  $$CachedExpensesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expenseDraftId => $composableBuilder(
    column: $table.expenseDraftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentEventId => $composableBuilder(
    column: $table.paymentEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payerMemberId => $composableBuilder(
    column: $table.payerMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedExpensesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedExpensesTable> {
  $$CachedExpensesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get expenseDraftId => $composableBuilder(
    column: $table.expenseDraftId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paymentEventId => $composableBuilder(
    column: $table.paymentEventId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get billInstanceId => $composableBuilder(
    column: $table.billInstanceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get payerMemberId => $composableBuilder(
    column: $table.payerMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedExpensesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedExpensesTable,
          CachedExpense,
          $$CachedExpensesTableFilterComposer,
          $$CachedExpensesTableOrderingComposer,
          $$CachedExpensesTableAnnotationComposer,
          $$CachedExpensesTableCreateCompanionBuilder,
          $$CachedExpensesTableUpdateCompanionBuilder,
          (
            CachedExpense,
            BaseReferences<_$AppDatabase, $CachedExpensesTable, CachedExpense>,
          ),
          CachedExpense,
          PrefetchHooks Function()
        > {
  $$CachedExpensesTableTableManager(
    _$AppDatabase db,
    $CachedExpensesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedExpensesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedExpensesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedExpensesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String?> expenseDraftId = const Value.absent(),
                Value<String?> paymentEventId = const Value.absent(),
                Value<String?> billInstanceId = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> payerMemberId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedExpensesCompanion(
                id: id,
                flatId: flatId,
                expenseDraftId: expenseDraftId,
                paymentEventId: paymentEventId,
                billInstanceId: billInstanceId,
                createdBy: createdBy,
                payerMemberId: payerMemberId,
                amountPaise: amountPaise,
                description: description,
                category: category,
                occurredAt: occurredAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                Value<String?> expenseDraftId = const Value.absent(),
                Value<String?> paymentEventId = const Value.absent(),
                Value<String?> billInstanceId = const Value.absent(),
                required String createdBy,
                Value<String?> payerMemberId = const Value.absent(),
                required int amountPaise,
                required String description,
                required String category,
                required DateTime occurredAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedExpensesCompanion.insert(
                id: id,
                flatId: flatId,
                expenseDraftId: expenseDraftId,
                paymentEventId: paymentEventId,
                billInstanceId: billInstanceId,
                createdBy: createdBy,
                payerMemberId: payerMemberId,
                amountPaise: amountPaise,
                description: description,
                category: category,
                occurredAt: occurredAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedExpensesTable, CachedExpense>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedExpensesTable,
                    CachedExpense
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedExpensesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedExpensesTable,
      CachedExpense,
      $$CachedExpensesTableFilterComposer,
      $$CachedExpensesTableOrderingComposer,
      $$CachedExpensesTableAnnotationComposer,
      $$CachedExpensesTableCreateCompanionBuilder,
      $$CachedExpensesTableUpdateCompanionBuilder,
      (
        CachedExpense,
        BaseReferences<_$AppDatabase, $CachedExpensesTable, CachedExpense>,
      ),
      CachedExpense,
      PrefetchHooks Function()
    >;
typedef $$CachedExpenseSplitsTableCreateCompanionBuilder =
    CachedExpenseSplitsCompanion Function({
      required String id,
      required String expenseId,
      required String flatId,
      required String memberId,
      required int amountPaise,
      required String createdBy,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedExpenseSplitsTableUpdateCompanionBuilder =
    CachedExpenseSplitsCompanion Function({
      Value<String> id,
      Value<String> expenseId,
      Value<String> flatId,
      Value<String> memberId,
      Value<int> amountPaise,
      Value<String> createdBy,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedExpenseSplitsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedExpenseSplitsTable> {
  $$CachedExpenseSplitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expenseId => $composableBuilder(
    column: $table.expenseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedExpenseSplitsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedExpenseSplitsTable> {
  $$CachedExpenseSplitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expenseId => $composableBuilder(
    column: $table.expenseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedExpenseSplitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedExpenseSplitsTable> {
  $$CachedExpenseSplitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get expenseId =>
      $composableBuilder(column: $table.expenseId, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedExpenseSplitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedExpenseSplitsTable,
          CachedExpenseSplit,
          $$CachedExpenseSplitsTableFilterComposer,
          $$CachedExpenseSplitsTableOrderingComposer,
          $$CachedExpenseSplitsTableAnnotationComposer,
          $$CachedExpenseSplitsTableCreateCompanionBuilder,
          $$CachedExpenseSplitsTableUpdateCompanionBuilder,
          (
            CachedExpenseSplit,
            BaseReferences<
              _$AppDatabase,
              $CachedExpenseSplitsTable,
              CachedExpenseSplit
            >,
          ),
          CachedExpenseSplit,
          PrefetchHooks Function()
        > {
  $$CachedExpenseSplitsTableTableManager(
    _$AppDatabase db,
    $CachedExpenseSplitsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedExpenseSplitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedExpenseSplitsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedExpenseSplitsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> expenseId = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedExpenseSplitsCompanion(
                id: id,
                expenseId: expenseId,
                flatId: flatId,
                memberId: memberId,
                amountPaise: amountPaise,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String expenseId,
                required String flatId,
                required String memberId,
                required int amountPaise,
                required String createdBy,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedExpenseSplitsCompanion.insert(
                id: id,
                expenseId: expenseId,
                flatId: flatId,
                memberId: memberId,
                amountPaise: amountPaise,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedExpenseSplitsTable, CachedExpenseSplit>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedExpenseSplitsTable,
                    CachedExpenseSplit
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedExpenseSplitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedExpenseSplitsTable,
      CachedExpenseSplit,
      $$CachedExpenseSplitsTableFilterComposer,
      $$CachedExpenseSplitsTableOrderingComposer,
      $$CachedExpenseSplitsTableAnnotationComposer,
      $$CachedExpenseSplitsTableCreateCompanionBuilder,
      $$CachedExpenseSplitsTableUpdateCompanionBuilder,
      (
        CachedExpenseSplit,
        BaseReferences<
          _$AppDatabase,
          $CachedExpenseSplitsTable,
          CachedExpenseSplit
        >,
      ),
      CachedExpenseSplit,
      PrefetchHooks Function()
    >;
typedef $$CachedLedgerEntriesTableCreateCompanionBuilder =
    CachedLedgerEntriesCompanion Function({
      required String id,
      required String flatId,
      required String expenseId,
      required String memberId,
      required String entryType,
      required int amountPaise,
      Value<String?> sourceSplitId,
      required String createdBy,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedLedgerEntriesTableUpdateCompanionBuilder =
    CachedLedgerEntriesCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> expenseId,
      Value<String> memberId,
      Value<String> entryType,
      Value<int> amountPaise,
      Value<String?> sourceSplitId,
      Value<String> createdBy,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedLedgerEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedLedgerEntriesTable> {
  $$CachedLedgerEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expenseId => $composableBuilder(
    column: $table.expenseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryType => $composableBuilder(
    column: $table.entryType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceSplitId => $composableBuilder(
    column: $table.sourceSplitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedLedgerEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedLedgerEntriesTable> {
  $$CachedLedgerEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expenseId => $composableBuilder(
    column: $table.expenseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryType => $composableBuilder(
    column: $table.entryType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceSplitId => $composableBuilder(
    column: $table.sourceSplitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedLedgerEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedLedgerEntriesTable> {
  $$CachedLedgerEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get expenseId =>
      $composableBuilder(column: $table.expenseId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<String> get entryType =>
      $composableBuilder(column: $table.entryType, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceSplitId => $composableBuilder(
    column: $table.sourceSplitId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedLedgerEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedLedgerEntriesTable,
          CachedLedgerEntry,
          $$CachedLedgerEntriesTableFilterComposer,
          $$CachedLedgerEntriesTableOrderingComposer,
          $$CachedLedgerEntriesTableAnnotationComposer,
          $$CachedLedgerEntriesTableCreateCompanionBuilder,
          $$CachedLedgerEntriesTableUpdateCompanionBuilder,
          (
            CachedLedgerEntry,
            BaseReferences<
              _$AppDatabase,
              $CachedLedgerEntriesTable,
              CachedLedgerEntry
            >,
          ),
          CachedLedgerEntry,
          PrefetchHooks Function()
        > {
  $$CachedLedgerEntriesTableTableManager(
    _$AppDatabase db,
    $CachedLedgerEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedLedgerEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedLedgerEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedLedgerEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> expenseId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<String> entryType = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String?> sourceSplitId = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedLedgerEntriesCompanion(
                id: id,
                flatId: flatId,
                expenseId: expenseId,
                memberId: memberId,
                entryType: entryType,
                amountPaise: amountPaise,
                sourceSplitId: sourceSplitId,
                createdBy: createdBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String expenseId,
                required String memberId,
                required String entryType,
                required int amountPaise,
                Value<String?> sourceSplitId = const Value.absent(),
                required String createdBy,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedLedgerEntriesCompanion.insert(
                id: id,
                flatId: flatId,
                expenseId: expenseId,
                memberId: memberId,
                entryType: entryType,
                amountPaise: amountPaise,
                sourceSplitId: sourceSplitId,
                createdBy: createdBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedLedgerEntriesTable, CachedLedgerEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedLedgerEntriesTable,
                    CachedLedgerEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedLedgerEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedLedgerEntriesTable,
      CachedLedgerEntry,
      $$CachedLedgerEntriesTableFilterComposer,
      $$CachedLedgerEntriesTableOrderingComposer,
      $$CachedLedgerEntriesTableAnnotationComposer,
      $$CachedLedgerEntriesTableCreateCompanionBuilder,
      $$CachedLedgerEntriesTableUpdateCompanionBuilder,
      (
        CachedLedgerEntry,
        BaseReferences<
          _$AppDatabase,
          $CachedLedgerEntriesTable,
          CachedLedgerEntry
        >,
      ),
      CachedLedgerEntry,
      PrefetchHooks Function()
    >;
typedef $$CachedMemberBalancesTableCreateCompanionBuilder =
    CachedMemberBalancesCompanion Function({
      required String flatId,
      required String memberId,
      required int creditPaise,
      required int debitPaise,
      required int balancePaise,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedMemberBalancesTableUpdateCompanionBuilder =
    CachedMemberBalancesCompanion Function({
      Value<String> flatId,
      Value<String> memberId,
      Value<int> creditPaise,
      Value<int> debitPaise,
      Value<int> balancePaise,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedMemberBalancesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedMemberBalancesTable> {
  $$CachedMemberBalancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditPaise => $composableBuilder(
    column: $table.creditPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get debitPaise => $composableBuilder(
    column: $table.debitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedMemberBalancesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedMemberBalancesTable> {
  $$CachedMemberBalancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditPaise => $composableBuilder(
    column: $table.creditPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get debitPaise => $composableBuilder(
    column: $table.debitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedMemberBalancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedMemberBalancesTable> {
  $$CachedMemberBalancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<int> get creditPaise => $composableBuilder(
    column: $table.creditPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get debitPaise => $composableBuilder(
    column: $table.debitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedMemberBalancesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedMemberBalancesTable,
          CachedMemberBalance,
          $$CachedMemberBalancesTableFilterComposer,
          $$CachedMemberBalancesTableOrderingComposer,
          $$CachedMemberBalancesTableAnnotationComposer,
          $$CachedMemberBalancesTableCreateCompanionBuilder,
          $$CachedMemberBalancesTableUpdateCompanionBuilder,
          (
            CachedMemberBalance,
            BaseReferences<
              _$AppDatabase,
              $CachedMemberBalancesTable,
              CachedMemberBalance
            >,
          ),
          CachedMemberBalance,
          PrefetchHooks Function()
        > {
  $$CachedMemberBalancesTableTableManager(
    _$AppDatabase db,
    $CachedMemberBalancesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedMemberBalancesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedMemberBalancesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedMemberBalancesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> flatId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<int> creditPaise = const Value.absent(),
                Value<int> debitPaise = const Value.absent(),
                Value<int> balancePaise = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedMemberBalancesCompanion(
                flatId: flatId,
                memberId: memberId,
                creditPaise: creditPaise,
                debitPaise: debitPaise,
                balancePaise: balancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String flatId,
                required String memberId,
                required int creditPaise,
                required int debitPaise,
                required int balancePaise,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedMemberBalancesCompanion.insert(
                flatId: flatId,
                memberId: memberId,
                creditPaise: creditPaise,
                debitPaise: debitPaise,
                balancePaise: balancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedMemberBalancesTable, CachedMemberBalance>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedMemberBalancesTable,
                    CachedMemberBalance
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedMemberBalancesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedMemberBalancesTable,
      CachedMemberBalance,
      $$CachedMemberBalancesTableFilterComposer,
      $$CachedMemberBalancesTableOrderingComposer,
      $$CachedMemberBalancesTableAnnotationComposer,
      $$CachedMemberBalancesTableCreateCompanionBuilder,
      $$CachedMemberBalancesTableUpdateCompanionBuilder,
      (
        CachedMemberBalance,
        BaseReferences<
          _$AppDatabase,
          $CachedMemberBalancesTable,
          CachedMemberBalance
        >,
      ),
      CachedMemberBalance,
      PrefetchHooks Function()
    >;
typedef $$CachedSettlementsTableCreateCompanionBuilder =
    CachedSettlementsCompanion Function({
      required String id,
      required String flatId,
      required String fromMemberId,
      required String toMemberId,
      required int amountPaise,
      required String status,
      required String paymentMethod,
      Value<String?> reference,
      Value<String?> note,
      required DateTime initiatedAt,
      Value<DateTime?> confirmedAt,
      required String createdBy,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedSettlementsTableUpdateCompanionBuilder =
    CachedSettlementsCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> fromMemberId,
      Value<String> toMemberId,
      Value<int> amountPaise,
      Value<String> status,
      Value<String> paymentMethod,
      Value<String?> reference,
      Value<String?> note,
      Value<DateTime> initiatedAt,
      Value<DateTime?> confirmedAt,
      Value<String> createdBy,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedSettlementsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedSettlementsTable> {
  $$CachedSettlementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get initiatedAt => $composableBuilder(
    column: $table.initiatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedSettlementsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedSettlementsTable> {
  $$CachedSettlementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get initiatedAt => $composableBuilder(
    column: $table.initiatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedSettlementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedSettlementsTable> {
  $$CachedSettlementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get initiatedAt => $composableBuilder(
    column: $table.initiatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedSettlementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedSettlementsTable,
          CachedSettlement,
          $$CachedSettlementsTableFilterComposer,
          $$CachedSettlementsTableOrderingComposer,
          $$CachedSettlementsTableAnnotationComposer,
          $$CachedSettlementsTableCreateCompanionBuilder,
          $$CachedSettlementsTableUpdateCompanionBuilder,
          (
            CachedSettlement,
            BaseReferences<
              _$AppDatabase,
              $CachedSettlementsTable,
              CachedSettlement
            >,
          ),
          CachedSettlement,
          PrefetchHooks Function()
        > {
  $$CachedSettlementsTableTableManager(
    _$AppDatabase db,
    $CachedSettlementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedSettlementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedSettlementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedSettlementsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> fromMemberId = const Value.absent(),
                Value<String> toMemberId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> paymentMethod = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> initiatedAt = const Value.absent(),
                Value<DateTime?> confirmedAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedSettlementsCompanion(
                id: id,
                flatId: flatId,
                fromMemberId: fromMemberId,
                toMemberId: toMemberId,
                amountPaise: amountPaise,
                status: status,
                paymentMethod: paymentMethod,
                reference: reference,
                note: note,
                initiatedAt: initiatedAt,
                confirmedAt: confirmedAt,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String fromMemberId,
                required String toMemberId,
                required int amountPaise,
                required String status,
                required String paymentMethod,
                Value<String?> reference = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime initiatedAt,
                Value<DateTime?> confirmedAt = const Value.absent(),
                required String createdBy,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedSettlementsCompanion.insert(
                id: id,
                flatId: flatId,
                fromMemberId: fromMemberId,
                toMemberId: toMemberId,
                amountPaise: amountPaise,
                status: status,
                paymentMethod: paymentMethod,
                reference: reference,
                note: note,
                initiatedAt: initiatedAt,
                confirmedAt: confirmedAt,
                createdBy: createdBy,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedSettlementsTable, CachedSettlement>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedSettlementsTable,
                    CachedSettlement
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedSettlementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedSettlementsTable,
      CachedSettlement,
      $$CachedSettlementsTableFilterComposer,
      $$CachedSettlementsTableOrderingComposer,
      $$CachedSettlementsTableAnnotationComposer,
      $$CachedSettlementsTableCreateCompanionBuilder,
      $$CachedSettlementsTableUpdateCompanionBuilder,
      (
        CachedSettlement,
        BaseReferences<
          _$AppDatabase,
          $CachedSettlementsTable,
          CachedSettlement
        >,
      ),
      CachedSettlement,
      PrefetchHooks Function()
    >;
typedef $$CachedMemberOutstandingBalancesTableCreateCompanionBuilder =
    CachedMemberOutstandingBalancesCompanion Function({
      required String flatId,
      required String memberId,
      required int ledgerCreditPaise,
      required int ledgerDebitPaise,
      required int ledgerBalancePaise,
      required int settlementPaidPaise,
      required int settlementReceivedPaise,
      required int outstandingBalancePaise,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedMemberOutstandingBalancesTableUpdateCompanionBuilder =
    CachedMemberOutstandingBalancesCompanion Function({
      Value<String> flatId,
      Value<String> memberId,
      Value<int> ledgerCreditPaise,
      Value<int> ledgerDebitPaise,
      Value<int> ledgerBalancePaise,
      Value<int> settlementPaidPaise,
      Value<int> settlementReceivedPaise,
      Value<int> outstandingBalancePaise,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedMemberOutstandingBalancesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedMemberOutstandingBalancesTable> {
  $$CachedMemberOutstandingBalancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ledgerCreditPaise => $composableBuilder(
    column: $table.ledgerCreditPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ledgerDebitPaise => $composableBuilder(
    column: $table.ledgerDebitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ledgerBalancePaise => $composableBuilder(
    column: $table.ledgerBalancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get settlementPaidPaise => $composableBuilder(
    column: $table.settlementPaidPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get settlementReceivedPaise => $composableBuilder(
    column: $table.settlementReceivedPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get outstandingBalancePaise => $composableBuilder(
    column: $table.outstandingBalancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedMemberOutstandingBalancesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedMemberOutstandingBalancesTable> {
  $$CachedMemberOutstandingBalancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ledgerCreditPaise => $composableBuilder(
    column: $table.ledgerCreditPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ledgerDebitPaise => $composableBuilder(
    column: $table.ledgerDebitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ledgerBalancePaise => $composableBuilder(
    column: $table.ledgerBalancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get settlementPaidPaise => $composableBuilder(
    column: $table.settlementPaidPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get settlementReceivedPaise => $composableBuilder(
    column: $table.settlementReceivedPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get outstandingBalancePaise => $composableBuilder(
    column: $table.outstandingBalancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedMemberOutstandingBalancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedMemberOutstandingBalancesTable> {
  $$CachedMemberOutstandingBalancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<int> get ledgerCreditPaise => $composableBuilder(
    column: $table.ledgerCreditPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ledgerDebitPaise => $composableBuilder(
    column: $table.ledgerDebitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ledgerBalancePaise => $composableBuilder(
    column: $table.ledgerBalancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get settlementPaidPaise => $composableBuilder(
    column: $table.settlementPaidPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get settlementReceivedPaise => $composableBuilder(
    column: $table.settlementReceivedPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get outstandingBalancePaise => $composableBuilder(
    column: $table.outstandingBalancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedMemberOutstandingBalancesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedMemberOutstandingBalancesTable,
          CachedMemberOutstandingBalance,
          $$CachedMemberOutstandingBalancesTableFilterComposer,
          $$CachedMemberOutstandingBalancesTableOrderingComposer,
          $$CachedMemberOutstandingBalancesTableAnnotationComposer,
          $$CachedMemberOutstandingBalancesTableCreateCompanionBuilder,
          $$CachedMemberOutstandingBalancesTableUpdateCompanionBuilder,
          (
            CachedMemberOutstandingBalance,
            BaseReferences<
              _$AppDatabase,
              $CachedMemberOutstandingBalancesTable,
              CachedMemberOutstandingBalance
            >,
          ),
          CachedMemberOutstandingBalance,
          PrefetchHooks Function()
        > {
  $$CachedMemberOutstandingBalancesTableTableManager(
    _$AppDatabase db,
    $CachedMemberOutstandingBalancesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedMemberOutstandingBalancesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedMemberOutstandingBalancesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedMemberOutstandingBalancesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> flatId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<int> ledgerCreditPaise = const Value.absent(),
                Value<int> ledgerDebitPaise = const Value.absent(),
                Value<int> ledgerBalancePaise = const Value.absent(),
                Value<int> settlementPaidPaise = const Value.absent(),
                Value<int> settlementReceivedPaise = const Value.absent(),
                Value<int> outstandingBalancePaise = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedMemberOutstandingBalancesCompanion(
                flatId: flatId,
                memberId: memberId,
                ledgerCreditPaise: ledgerCreditPaise,
                ledgerDebitPaise: ledgerDebitPaise,
                ledgerBalancePaise: ledgerBalancePaise,
                settlementPaidPaise: settlementPaidPaise,
                settlementReceivedPaise: settlementReceivedPaise,
                outstandingBalancePaise: outstandingBalancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String flatId,
                required String memberId,
                required int ledgerCreditPaise,
                required int ledgerDebitPaise,
                required int ledgerBalancePaise,
                required int settlementPaidPaise,
                required int settlementReceivedPaise,
                required int outstandingBalancePaise,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedMemberOutstandingBalancesCompanion.insert(
                flatId: flatId,
                memberId: memberId,
                ledgerCreditPaise: ledgerCreditPaise,
                ledgerDebitPaise: ledgerDebitPaise,
                ledgerBalancePaise: ledgerBalancePaise,
                settlementPaidPaise: settlementPaidPaise,
                settlementReceivedPaise: settlementReceivedPaise,
                outstandingBalancePaise: outstandingBalancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedMemberOutstandingBalancesTable,
                    CachedMemberOutstandingBalance
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedMemberOutstandingBalancesTable,
                    CachedMemberOutstandingBalance
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedMemberOutstandingBalancesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedMemberOutstandingBalancesTable,
      CachedMemberOutstandingBalance,
      $$CachedMemberOutstandingBalancesTableFilterComposer,
      $$CachedMemberOutstandingBalancesTableOrderingComposer,
      $$CachedMemberOutstandingBalancesTableAnnotationComposer,
      $$CachedMemberOutstandingBalancesTableCreateCompanionBuilder,
      $$CachedMemberOutstandingBalancesTableUpdateCompanionBuilder,
      (
        CachedMemberOutstandingBalance,
        BaseReferences<
          _$AppDatabase,
          $CachedMemberOutstandingBalancesTable,
          CachedMemberOutstandingBalance
        >,
      ),
      CachedMemberOutstandingBalance,
      PrefetchHooks Function()
    >;
typedef $$CachedMonthlyStatementsTableCreateCompanionBuilder =
    CachedMonthlyStatementsCompanion Function({
      required String id,
      required String flatId,
      required String billingMonth,
      required DateTime periodStartAt,
      required DateTime periodEndAt,
      required String status,
      required DateTime generatedAt,
      required String generatedBy,
      Value<DateTime?> finalizedAt,
      Value<String?> finalizedBy,
      required int totalExpensePaise,
      required int totalCreditsPaise,
      required int totalDebitsPaise,
      required int totalCompletedSettlementPaise,
      required int totalPendingSettlementPaise,
      required int totalCancelledSettlementPaise,
      required int closingNetBalancePaise,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedMonthlyStatementsTableUpdateCompanionBuilder =
    CachedMonthlyStatementsCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> billingMonth,
      Value<DateTime> periodStartAt,
      Value<DateTime> periodEndAt,
      Value<String> status,
      Value<DateTime> generatedAt,
      Value<String> generatedBy,
      Value<DateTime?> finalizedAt,
      Value<String?> finalizedBy,
      Value<int> totalExpensePaise,
      Value<int> totalCreditsPaise,
      Value<int> totalDebitsPaise,
      Value<int> totalCompletedSettlementPaise,
      Value<int> totalPendingSettlementPaise,
      Value<int> totalCancelledSettlementPaise,
      Value<int> closingNetBalancePaise,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedMonthlyStatementsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedMonthlyStatementsTable> {
  $$CachedMonthlyStatementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get periodStartAt => $composableBuilder(
    column: $table.periodStartAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get periodEndAt => $composableBuilder(
    column: $table.periodEndAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get generatedBy => $composableBuilder(
    column: $table.generatedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get finalizedBy => $composableBuilder(
    column: $table.finalizedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalExpensePaise => $composableBuilder(
    column: $table.totalExpensePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCreditsPaise => $composableBuilder(
    column: $table.totalCreditsPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalDebitsPaise => $composableBuilder(
    column: $table.totalDebitsPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCompletedSettlementPaise => $composableBuilder(
    column: $table.totalCompletedSettlementPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalPendingSettlementPaise => $composableBuilder(
    column: $table.totalPendingSettlementPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCancelledSettlementPaise => $composableBuilder(
    column: $table.totalCancelledSettlementPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get closingNetBalancePaise => $composableBuilder(
    column: $table.closingNetBalancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedMonthlyStatementsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedMonthlyStatementsTable> {
  $$CachedMonthlyStatementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get periodStartAt => $composableBuilder(
    column: $table.periodStartAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get periodEndAt => $composableBuilder(
    column: $table.periodEndAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get generatedBy => $composableBuilder(
    column: $table.generatedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get finalizedBy => $composableBuilder(
    column: $table.finalizedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalExpensePaise => $composableBuilder(
    column: $table.totalExpensePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCreditsPaise => $composableBuilder(
    column: $table.totalCreditsPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalDebitsPaise => $composableBuilder(
    column: $table.totalDebitsPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCompletedSettlementPaise => $composableBuilder(
    column: $table.totalCompletedSettlementPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalPendingSettlementPaise => $composableBuilder(
    column: $table.totalPendingSettlementPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCancelledSettlementPaise => $composableBuilder(
    column: $table.totalCancelledSettlementPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closingNetBalancePaise => $composableBuilder(
    column: $table.closingNetBalancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedMonthlyStatementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedMonthlyStatementsTable> {
  $$CachedMonthlyStatementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get periodStartAt => $composableBuilder(
    column: $table.periodStartAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get periodEndAt => $composableBuilder(
    column: $table.periodEndAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get generatedBy => $composableBuilder(
    column: $table.generatedBy,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get finalizedBy => $composableBuilder(
    column: $table.finalizedBy,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalExpensePaise => $composableBuilder(
    column: $table.totalExpensePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalCreditsPaise => $composableBuilder(
    column: $table.totalCreditsPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalDebitsPaise => $composableBuilder(
    column: $table.totalDebitsPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalCompletedSettlementPaise => $composableBuilder(
    column: $table.totalCompletedSettlementPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalPendingSettlementPaise => $composableBuilder(
    column: $table.totalPendingSettlementPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalCancelledSettlementPaise => $composableBuilder(
    column: $table.totalCancelledSettlementPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get closingNetBalancePaise => $composableBuilder(
    column: $table.closingNetBalancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedMonthlyStatementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedMonthlyStatementsTable,
          CachedMonthlyStatement,
          $$CachedMonthlyStatementsTableFilterComposer,
          $$CachedMonthlyStatementsTableOrderingComposer,
          $$CachedMonthlyStatementsTableAnnotationComposer,
          $$CachedMonthlyStatementsTableCreateCompanionBuilder,
          $$CachedMonthlyStatementsTableUpdateCompanionBuilder,
          (
            CachedMonthlyStatement,
            BaseReferences<
              _$AppDatabase,
              $CachedMonthlyStatementsTable,
              CachedMonthlyStatement
            >,
          ),
          CachedMonthlyStatement,
          PrefetchHooks Function()
        > {
  $$CachedMonthlyStatementsTableTableManager(
    _$AppDatabase db,
    $CachedMonthlyStatementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedMonthlyStatementsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedMonthlyStatementsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedMonthlyStatementsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> billingMonth = const Value.absent(),
                Value<DateTime> periodStartAt = const Value.absent(),
                Value<DateTime> periodEndAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> generatedAt = const Value.absent(),
                Value<String> generatedBy = const Value.absent(),
                Value<DateTime?> finalizedAt = const Value.absent(),
                Value<String?> finalizedBy = const Value.absent(),
                Value<int> totalExpensePaise = const Value.absent(),
                Value<int> totalCreditsPaise = const Value.absent(),
                Value<int> totalDebitsPaise = const Value.absent(),
                Value<int> totalCompletedSettlementPaise = const Value.absent(),
                Value<int> totalPendingSettlementPaise = const Value.absent(),
                Value<int> totalCancelledSettlementPaise = const Value.absent(),
                Value<int> closingNetBalancePaise = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedMonthlyStatementsCompanion(
                id: id,
                flatId: flatId,
                billingMonth: billingMonth,
                periodStartAt: periodStartAt,
                periodEndAt: periodEndAt,
                status: status,
                generatedAt: generatedAt,
                generatedBy: generatedBy,
                finalizedAt: finalizedAt,
                finalizedBy: finalizedBy,
                totalExpensePaise: totalExpensePaise,
                totalCreditsPaise: totalCreditsPaise,
                totalDebitsPaise: totalDebitsPaise,
                totalCompletedSettlementPaise: totalCompletedSettlementPaise,
                totalPendingSettlementPaise: totalPendingSettlementPaise,
                totalCancelledSettlementPaise: totalCancelledSettlementPaise,
                closingNetBalancePaise: closingNetBalancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String billingMonth,
                required DateTime periodStartAt,
                required DateTime periodEndAt,
                required String status,
                required DateTime generatedAt,
                required String generatedBy,
                Value<DateTime?> finalizedAt = const Value.absent(),
                Value<String?> finalizedBy = const Value.absent(),
                required int totalExpensePaise,
                required int totalCreditsPaise,
                required int totalDebitsPaise,
                required int totalCompletedSettlementPaise,
                required int totalPendingSettlementPaise,
                required int totalCancelledSettlementPaise,
                required int closingNetBalancePaise,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedMonthlyStatementsCompanion.insert(
                id: id,
                flatId: flatId,
                billingMonth: billingMonth,
                periodStartAt: periodStartAt,
                periodEndAt: periodEndAt,
                status: status,
                generatedAt: generatedAt,
                generatedBy: generatedBy,
                finalizedAt: finalizedAt,
                finalizedBy: finalizedBy,
                totalExpensePaise: totalExpensePaise,
                totalCreditsPaise: totalCreditsPaise,
                totalDebitsPaise: totalDebitsPaise,
                totalCompletedSettlementPaise: totalCompletedSettlementPaise,
                totalPendingSettlementPaise: totalPendingSettlementPaise,
                totalCancelledSettlementPaise: totalCancelledSettlementPaise,
                closingNetBalancePaise: closingNetBalancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedMonthlyStatementsTable,
                    CachedMonthlyStatement
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedMonthlyStatementsTable,
                    CachedMonthlyStatement
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedMonthlyStatementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedMonthlyStatementsTable,
      CachedMonthlyStatement,
      $$CachedMonthlyStatementsTableFilterComposer,
      $$CachedMonthlyStatementsTableOrderingComposer,
      $$CachedMonthlyStatementsTableAnnotationComposer,
      $$CachedMonthlyStatementsTableCreateCompanionBuilder,
      $$CachedMonthlyStatementsTableUpdateCompanionBuilder,
      (
        CachedMonthlyStatement,
        BaseReferences<
          _$AppDatabase,
          $CachedMonthlyStatementsTable,
          CachedMonthlyStatement
        >,
      ),
      CachedMonthlyStatement,
      PrefetchHooks Function()
    >;
typedef $$CachedStatementDeliveriesTableCreateCompanionBuilder =
    CachedStatementDeliveriesCompanion Function({
      required String id,
      required String statementId,
      required String flatId,
      required String memberId,
      required String channel,
      required String status,
      Value<String?> recipient,
      Value<String?> subject,
      Value<String?> externalReference,
      Value<String?> failureCode,
      Value<String?> failureMessage,
      required DateTime attemptedAt,
      Value<DateTime?> deliveredAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedStatementDeliveriesTableUpdateCompanionBuilder =
    CachedStatementDeliveriesCompanion Function({
      Value<String> id,
      Value<String> statementId,
      Value<String> flatId,
      Value<String> memberId,
      Value<String> channel,
      Value<String> status,
      Value<String?> recipient,
      Value<String?> subject,
      Value<String?> externalReference,
      Value<String?> failureCode,
      Value<String?> failureMessage,
      Value<DateTime> attemptedAt,
      Value<DateTime?> deliveredAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedStatementDeliveriesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedStatementDeliveriesTable> {
  $$CachedStatementDeliveriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statementId => $composableBuilder(
    column: $table.statementId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipient => $composableBuilder(
    column: $table.recipient,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalReference => $composableBuilder(
    column: $table.externalReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get failureCode => $composableBuilder(
    column: $table.failureCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get failureMessage => $composableBuilder(
    column: $table.failureMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deliveredAt => $composableBuilder(
    column: $table.deliveredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedStatementDeliveriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedStatementDeliveriesTable> {
  $$CachedStatementDeliveriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statementId => $composableBuilder(
    column: $table.statementId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipient => $composableBuilder(
    column: $table.recipient,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalReference => $composableBuilder(
    column: $table.externalReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failureCode => $composableBuilder(
    column: $table.failureCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failureMessage => $composableBuilder(
    column: $table.failureMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deliveredAt => $composableBuilder(
    column: $table.deliveredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedStatementDeliveriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedStatementDeliveriesTable> {
  $$CachedStatementDeliveriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get statementId => $composableBuilder(
    column: $table.statementId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get recipient =>
      $composableBuilder(column: $table.recipient, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get externalReference => $composableBuilder(
    column: $table.externalReference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get failureCode => $composableBuilder(
    column: $table.failureCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get failureMessage => $composableBuilder(
    column: $table.failureMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deliveredAt => $composableBuilder(
    column: $table.deliveredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedStatementDeliveriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedStatementDeliveriesTable,
          CachedStatementDelivery,
          $$CachedStatementDeliveriesTableFilterComposer,
          $$CachedStatementDeliveriesTableOrderingComposer,
          $$CachedStatementDeliveriesTableAnnotationComposer,
          $$CachedStatementDeliveriesTableCreateCompanionBuilder,
          $$CachedStatementDeliveriesTableUpdateCompanionBuilder,
          (
            CachedStatementDelivery,
            BaseReferences<
              _$AppDatabase,
              $CachedStatementDeliveriesTable,
              CachedStatementDelivery
            >,
          ),
          CachedStatementDelivery,
          PrefetchHooks Function()
        > {
  $$CachedStatementDeliveriesTableTableManager(
    _$AppDatabase db,
    $CachedStatementDeliveriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedStatementDeliveriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedStatementDeliveriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedStatementDeliveriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> statementId = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> recipient = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<String?> externalReference = const Value.absent(),
                Value<String?> failureCode = const Value.absent(),
                Value<String?> failureMessage = const Value.absent(),
                Value<DateTime> attemptedAt = const Value.absent(),
                Value<DateTime?> deliveredAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedStatementDeliveriesCompanion(
                id: id,
                statementId: statementId,
                flatId: flatId,
                memberId: memberId,
                channel: channel,
                status: status,
                recipient: recipient,
                subject: subject,
                externalReference: externalReference,
                failureCode: failureCode,
                failureMessage: failureMessage,
                attemptedAt: attemptedAt,
                deliveredAt: deliveredAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String statementId,
                required String flatId,
                required String memberId,
                required String channel,
                required String status,
                Value<String?> recipient = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<String?> externalReference = const Value.absent(),
                Value<String?> failureCode = const Value.absent(),
                Value<String?> failureMessage = const Value.absent(),
                required DateTime attemptedAt,
                Value<DateTime?> deliveredAt = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedStatementDeliveriesCompanion.insert(
                id: id,
                statementId: statementId,
                flatId: flatId,
                memberId: memberId,
                channel: channel,
                status: status,
                recipient: recipient,
                subject: subject,
                externalReference: externalReference,
                failureCode: failureCode,
                failureMessage: failureMessage,
                attemptedAt: attemptedAt,
                deliveredAt: deliveredAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedStatementDeliveriesTable,
                    CachedStatementDelivery
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedStatementDeliveriesTable,
                    CachedStatementDelivery
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedStatementDeliveriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedStatementDeliveriesTable,
      CachedStatementDelivery,
      $$CachedStatementDeliveriesTableFilterComposer,
      $$CachedStatementDeliveriesTableOrderingComposer,
      $$CachedStatementDeliveriesTableAnnotationComposer,
      $$CachedStatementDeliveriesTableCreateCompanionBuilder,
      $$CachedStatementDeliveriesTableUpdateCompanionBuilder,
      (
        CachedStatementDelivery,
        BaseReferences<
          _$AppDatabase,
          $CachedStatementDeliveriesTable,
          CachedStatementDelivery
        >,
      ),
      CachedStatementDelivery,
      PrefetchHooks Function()
    >;
typedef $$CachedPersonalTransactionsTableCreateCompanionBuilder =
    CachedPersonalTransactionsCompanion Function({
      required String id,
      required String flatId,
      required String fromMemberId,
      required String toMemberId,
      required int amountPaise,
      Value<String?> description,
      required String status,
      required DateTime occurredAt,
      required String createdBy,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedPersonalTransactionsTableUpdateCompanionBuilder =
    CachedPersonalTransactionsCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> fromMemberId,
      Value<String> toMemberId,
      Value<int> amountPaise,
      Value<String?> description,
      Value<String> status,
      Value<DateTime> occurredAt,
      Value<String> createdBy,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedPersonalTransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPersonalTransactionsTable> {
  $$CachedPersonalTransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPersonalTransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPersonalTransactionsTable> {
  $$CachedPersonalTransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPersonalTransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPersonalTransactionsTable> {
  $$CachedPersonalTransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedPersonalTransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPersonalTransactionsTable,
          CachedPersonalTransaction,
          $$CachedPersonalTransactionsTableFilterComposer,
          $$CachedPersonalTransactionsTableOrderingComposer,
          $$CachedPersonalTransactionsTableAnnotationComposer,
          $$CachedPersonalTransactionsTableCreateCompanionBuilder,
          $$CachedPersonalTransactionsTableUpdateCompanionBuilder,
          (
            CachedPersonalTransaction,
            BaseReferences<
              _$AppDatabase,
              $CachedPersonalTransactionsTable,
              CachedPersonalTransaction
            >,
          ),
          CachedPersonalTransaction,
          PrefetchHooks Function()
        > {
  $$CachedPersonalTransactionsTableTableManager(
    _$AppDatabase db,
    $CachedPersonalTransactionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPersonalTransactionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedPersonalTransactionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedPersonalTransactionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> fromMemberId = const Value.absent(),
                Value<String> toMemberId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalTransactionsCompanion(
                id: id,
                flatId: flatId,
                fromMemberId: fromMemberId,
                toMemberId: toMemberId,
                amountPaise: amountPaise,
                description: description,
                status: status,
                occurredAt: occurredAt,
                createdBy: createdBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String fromMemberId,
                required String toMemberId,
                required int amountPaise,
                Value<String?> description = const Value.absent(),
                required String status,
                required DateTime occurredAt,
                required String createdBy,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalTransactionsCompanion.insert(
                id: id,
                flatId: flatId,
                fromMemberId: fromMemberId,
                toMemberId: toMemberId,
                amountPaise: amountPaise,
                description: description,
                status: status,
                occurredAt: occurredAt,
                createdBy: createdBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedPersonalTransactionsTable,
                    CachedPersonalTransaction
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPersonalTransactionsTable,
                    CachedPersonalTransaction
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPersonalTransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPersonalTransactionsTable,
      CachedPersonalTransaction,
      $$CachedPersonalTransactionsTableFilterComposer,
      $$CachedPersonalTransactionsTableOrderingComposer,
      $$CachedPersonalTransactionsTableAnnotationComposer,
      $$CachedPersonalTransactionsTableCreateCompanionBuilder,
      $$CachedPersonalTransactionsTableUpdateCompanionBuilder,
      (
        CachedPersonalTransaction,
        BaseReferences<
          _$AppDatabase,
          $CachedPersonalTransactionsTable,
          CachedPersonalTransaction
        >,
      ),
      CachedPersonalTransaction,
      PrefetchHooks Function()
    >;
typedef $$CachedPersonalBalancesTableCreateCompanionBuilder =
    CachedPersonalBalancesCompanion Function({
      required String flatId,
      required String memberId,
      required int moneyGivenPaise,
      required int moneyReceivedPaise,
      required int balancePaise,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedPersonalBalancesTableUpdateCompanionBuilder =
    CachedPersonalBalancesCompanion Function({
      Value<String> flatId,
      Value<String> memberId,
      Value<int> moneyGivenPaise,
      Value<int> moneyReceivedPaise,
      Value<int> balancePaise,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedPersonalBalancesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPersonalBalancesTable> {
  $$CachedPersonalBalancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get moneyGivenPaise => $composableBuilder(
    column: $table.moneyGivenPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get moneyReceivedPaise => $composableBuilder(
    column: $table.moneyReceivedPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPersonalBalancesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPersonalBalancesTable> {
  $$CachedPersonalBalancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get moneyGivenPaise => $composableBuilder(
    column: $table.moneyGivenPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get moneyReceivedPaise => $composableBuilder(
    column: $table.moneyReceivedPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPersonalBalancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPersonalBalancesTable> {
  $$CachedPersonalBalancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<int> get moneyGivenPaise => $composableBuilder(
    column: $table.moneyGivenPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get moneyReceivedPaise => $composableBuilder(
    column: $table.moneyReceivedPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedPersonalBalancesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPersonalBalancesTable,
          CachedPersonalBalance,
          $$CachedPersonalBalancesTableFilterComposer,
          $$CachedPersonalBalancesTableOrderingComposer,
          $$CachedPersonalBalancesTableAnnotationComposer,
          $$CachedPersonalBalancesTableCreateCompanionBuilder,
          $$CachedPersonalBalancesTableUpdateCompanionBuilder,
          (
            CachedPersonalBalance,
            BaseReferences<
              _$AppDatabase,
              $CachedPersonalBalancesTable,
              CachedPersonalBalance
            >,
          ),
          CachedPersonalBalance,
          PrefetchHooks Function()
        > {
  $$CachedPersonalBalancesTableTableManager(
    _$AppDatabase db,
    $CachedPersonalBalancesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPersonalBalancesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedPersonalBalancesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedPersonalBalancesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> flatId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<int> moneyGivenPaise = const Value.absent(),
                Value<int> moneyReceivedPaise = const Value.absent(),
                Value<int> balancePaise = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalBalancesCompanion(
                flatId: flatId,
                memberId: memberId,
                moneyGivenPaise: moneyGivenPaise,
                moneyReceivedPaise: moneyReceivedPaise,
                balancePaise: balancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String flatId,
                required String memberId,
                required int moneyGivenPaise,
                required int moneyReceivedPaise,
                required int balancePaise,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalBalancesCompanion.insert(
                flatId: flatId,
                memberId: memberId,
                moneyGivenPaise: moneyGivenPaise,
                moneyReceivedPaise: moneyReceivedPaise,
                balancePaise: balancePaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedPersonalBalancesTable,
                    CachedPersonalBalance
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPersonalBalancesTable,
                    CachedPersonalBalance
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPersonalBalancesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPersonalBalancesTable,
      CachedPersonalBalance,
      $$CachedPersonalBalancesTableFilterComposer,
      $$CachedPersonalBalancesTableOrderingComposer,
      $$CachedPersonalBalancesTableAnnotationComposer,
      $$CachedPersonalBalancesTableCreateCompanionBuilder,
      $$CachedPersonalBalancesTableUpdateCompanionBuilder,
      (
        CachedPersonalBalance,
        BaseReferences<
          _$AppDatabase,
          $CachedPersonalBalancesTable,
          CachedPersonalBalance
        >,
      ),
      CachedPersonalBalance,
      PrefetchHooks Function()
    >;
typedef $$CachedPersonalRepaymentsTableCreateCompanionBuilder =
    CachedPersonalRepaymentsCompanion Function({
      required String id,
      required String flatId,
      required String fromMemberId,
      required String toMemberId,
      required int amountPaise,
      Value<String?> description,
      required String status,
      required DateTime occurredAt,
      required String createdBy,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedPersonalRepaymentsTableUpdateCompanionBuilder =
    CachedPersonalRepaymentsCompanion Function({
      Value<String> id,
      Value<String> flatId,
      Value<String> fromMemberId,
      Value<String> toMemberId,
      Value<int> amountPaise,
      Value<String?> description,
      Value<String> status,
      Value<DateTime> occurredAt,
      Value<String> createdBy,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedPersonalRepaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPersonalRepaymentsTable> {
  $$CachedPersonalRepaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPersonalRepaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPersonalRepaymentsTable> {
  $$CachedPersonalRepaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPersonalRepaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPersonalRepaymentsTable> {
  $$CachedPersonalRepaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get fromMemberId => $composableBuilder(
    column: $table.fromMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toMemberId => $composableBuilder(
    column: $table.toMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedPersonalRepaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPersonalRepaymentsTable,
          CachedPersonalRepayment,
          $$CachedPersonalRepaymentsTableFilterComposer,
          $$CachedPersonalRepaymentsTableOrderingComposer,
          $$CachedPersonalRepaymentsTableAnnotationComposer,
          $$CachedPersonalRepaymentsTableCreateCompanionBuilder,
          $$CachedPersonalRepaymentsTableUpdateCompanionBuilder,
          (
            CachedPersonalRepayment,
            BaseReferences<
              _$AppDatabase,
              $CachedPersonalRepaymentsTable,
              CachedPersonalRepayment
            >,
          ),
          CachedPersonalRepayment,
          PrefetchHooks Function()
        > {
  $$CachedPersonalRepaymentsTableTableManager(
    _$AppDatabase db,
    $CachedPersonalRepaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPersonalRepaymentsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedPersonalRepaymentsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedPersonalRepaymentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flatId = const Value.absent(),
                Value<String> fromMemberId = const Value.absent(),
                Value<String> toMemberId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalRepaymentsCompanion(
                id: id,
                flatId: flatId,
                fromMemberId: fromMemberId,
                toMemberId: toMemberId,
                amountPaise: amountPaise,
                description: description,
                status: status,
                occurredAt: occurredAt,
                createdBy: createdBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flatId,
                required String fromMemberId,
                required String toMemberId,
                required int amountPaise,
                Value<String?> description = const Value.absent(),
                required String status,
                required DateTime occurredAt,
                required String createdBy,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalRepaymentsCompanion.insert(
                id: id,
                flatId: flatId,
                fromMemberId: fromMemberId,
                toMemberId: toMemberId,
                amountPaise: amountPaise,
                description: description,
                status: status,
                occurredAt: occurredAt,
                createdBy: createdBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedPersonalRepaymentsTable,
                    CachedPersonalRepayment
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPersonalRepaymentsTable,
                    CachedPersonalRepayment
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPersonalRepaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPersonalRepaymentsTable,
      CachedPersonalRepayment,
      $$CachedPersonalRepaymentsTableFilterComposer,
      $$CachedPersonalRepaymentsTableOrderingComposer,
      $$CachedPersonalRepaymentsTableAnnotationComposer,
      $$CachedPersonalRepaymentsTableCreateCompanionBuilder,
      $$CachedPersonalRepaymentsTableUpdateCompanionBuilder,
      (
        CachedPersonalRepayment,
        BaseReferences<
          _$AppDatabase,
          $CachedPersonalRepaymentsTable,
          CachedPersonalRepayment
        >,
      ),
      CachedPersonalRepayment,
      PrefetchHooks Function()
    >;
typedef $$CachedPersonalOutstandingBalancesTableCreateCompanionBuilder =
    CachedPersonalOutstandingBalancesCompanion Function({
      required String flatId,
      required String debtorMemberId,
      required String creditorMemberId,
      required int outstandingPaise,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedPersonalOutstandingBalancesTableUpdateCompanionBuilder =
    CachedPersonalOutstandingBalancesCompanion Function({
      Value<String> flatId,
      Value<String> debtorMemberId,
      Value<String> creditorMemberId,
      Value<int> outstandingPaise,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedPersonalOutstandingBalancesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPersonalOutstandingBalancesTable> {
  $$CachedPersonalOutstandingBalancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get debtorMemberId => $composableBuilder(
    column: $table.debtorMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creditorMemberId => $composableBuilder(
    column: $table.creditorMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get outstandingPaise => $composableBuilder(
    column: $table.outstandingPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPersonalOutstandingBalancesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPersonalOutstandingBalancesTable> {
  $$CachedPersonalOutstandingBalancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get debtorMemberId => $composableBuilder(
    column: $table.debtorMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creditorMemberId => $composableBuilder(
    column: $table.creditorMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get outstandingPaise => $composableBuilder(
    column: $table.outstandingPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPersonalOutstandingBalancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPersonalOutstandingBalancesTable> {
  $$CachedPersonalOutstandingBalancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get debtorMemberId => $composableBuilder(
    column: $table.debtorMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get creditorMemberId => $composableBuilder(
    column: $table.creditorMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get outstandingPaise => $composableBuilder(
    column: $table.outstandingPaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedPersonalOutstandingBalancesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPersonalOutstandingBalancesTable,
          CachedPersonalOutstandingBalance,
          $$CachedPersonalOutstandingBalancesTableFilterComposer,
          $$CachedPersonalOutstandingBalancesTableOrderingComposer,
          $$CachedPersonalOutstandingBalancesTableAnnotationComposer,
          $$CachedPersonalOutstandingBalancesTableCreateCompanionBuilder,
          $$CachedPersonalOutstandingBalancesTableUpdateCompanionBuilder,
          (
            CachedPersonalOutstandingBalance,
            BaseReferences<
              _$AppDatabase,
              $CachedPersonalOutstandingBalancesTable,
              CachedPersonalOutstandingBalance
            >,
          ),
          CachedPersonalOutstandingBalance,
          PrefetchHooks Function()
        > {
  $$CachedPersonalOutstandingBalancesTableTableManager(
    _$AppDatabase db,
    $CachedPersonalOutstandingBalancesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPersonalOutstandingBalancesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedPersonalOutstandingBalancesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedPersonalOutstandingBalancesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> flatId = const Value.absent(),
                Value<String> debtorMemberId = const Value.absent(),
                Value<String> creditorMemberId = const Value.absent(),
                Value<int> outstandingPaise = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalOutstandingBalancesCompanion(
                flatId: flatId,
                debtorMemberId: debtorMemberId,
                creditorMemberId: creditorMemberId,
                outstandingPaise: outstandingPaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String flatId,
                required String debtorMemberId,
                required String creditorMemberId,
                required int outstandingPaise,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedPersonalOutstandingBalancesCompanion.insert(
                flatId: flatId,
                debtorMemberId: debtorMemberId,
                creditorMemberId: creditorMemberId,
                outstandingPaise: outstandingPaise,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedPersonalOutstandingBalancesTable,
                    CachedPersonalOutstandingBalance
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPersonalOutstandingBalancesTable,
                    CachedPersonalOutstandingBalance
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPersonalOutstandingBalancesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPersonalOutstandingBalancesTable,
      CachedPersonalOutstandingBalance,
      $$CachedPersonalOutstandingBalancesTableFilterComposer,
      $$CachedPersonalOutstandingBalancesTableOrderingComposer,
      $$CachedPersonalOutstandingBalancesTableAnnotationComposer,
      $$CachedPersonalOutstandingBalancesTableCreateCompanionBuilder,
      $$CachedPersonalOutstandingBalancesTableUpdateCompanionBuilder,
      (
        CachedPersonalOutstandingBalance,
        BaseReferences<
          _$AppDatabase,
          $CachedPersonalOutstandingBalancesTable,
          CachedPersonalOutstandingBalance
        >,
      ),
      CachedPersonalOutstandingBalance,
      PrefetchHooks Function()
    >;
typedef $$CachedNotificationsTableCreateCompanionBuilder =
    CachedNotificationsCompanion Function({
      required String id,
      required String userId,
      Value<String?> flatId,
      required String eventType,
      required String title,
      required String body,
      required String entityType,
      required String entityId,
      required String status,
      Value<DateTime?> readAt,
      required String dedupKey,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$CachedNotificationsTableUpdateCompanionBuilder =
    CachedNotificationsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String?> flatId,
      Value<String> eventType,
      Value<String> title,
      Value<String> body,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> status,
      Value<DateTime?> readAt,
      Value<String> dedupKey,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$CachedNotificationsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedNotificationsTable> {
  $$CachedNotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedNotificationsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedNotificationsTable> {
  $$CachedNotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flatId => $composableBuilder(
    column: $table.flatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedNotificationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedNotificationsTable> {
  $$CachedNotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get flatId =>
      $composableBuilder(column: $table.flatId, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<String> get dedupKey =>
      $composableBuilder(column: $table.dedupKey, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CachedNotificationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedNotificationsTable,
          CachedNotification,
          $$CachedNotificationsTableFilterComposer,
          $$CachedNotificationsTableOrderingComposer,
          $$CachedNotificationsTableAnnotationComposer,
          $$CachedNotificationsTableCreateCompanionBuilder,
          $$CachedNotificationsTableUpdateCompanionBuilder,
          (
            CachedNotification,
            BaseReferences<
              _$AppDatabase,
              $CachedNotificationsTable,
              CachedNotification
            >,
          ),
          CachedNotification,
          PrefetchHooks Function()
        > {
  $$CachedNotificationsTableTableManager(
    _$AppDatabase db,
    $CachedNotificationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedNotificationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedNotificationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedNotificationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> flatId = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> readAt = const Value.absent(),
                Value<String> dedupKey = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedNotificationsCompanion(
                id: id,
                userId: userId,
                flatId: flatId,
                eventType: eventType,
                title: title,
                body: body,
                entityType: entityType,
                entityId: entityId,
                status: status,
                readAt: readAt,
                dedupKey: dedupKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                Value<String?> flatId = const Value.absent(),
                required String eventType,
                required String title,
                required String body,
                required String entityType,
                required String entityId,
                required String status,
                Value<DateTime?> readAt = const Value.absent(),
                required String dedupKey,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedNotificationsCompanion.insert(
                id: id,
                userId: userId,
                flatId: flatId,
                eventType: eventType,
                title: title,
                body: body,
                entityType: entityType,
                entityId: entityId,
                status: status,
                readAt: readAt,
                dedupKey: dedupKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedNotificationsTable, CachedNotification>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedNotificationsTable,
                    CachedNotification
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedNotificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedNotificationsTable,
      CachedNotification,
      $$CachedNotificationsTableFilterComposer,
      $$CachedNotificationsTableOrderingComposer,
      $$CachedNotificationsTableAnnotationComposer,
      $$CachedNotificationsTableCreateCompanionBuilder,
      $$CachedNotificationsTableUpdateCompanionBuilder,
      (
        CachedNotification,
        BaseReferences<
          _$AppDatabase,
          $CachedNotificationsTable,
          CachedNotification
        >,
      ),
      CachedNotification,
      PrefetchHooks Function()
    >;
typedef $$DetectedNotificationCandidatesTableCreateCompanionBuilder =
    DetectedNotificationCandidatesCompanion Function({
      required String id,
      required String packageName,
      required String notificationKey,
      required String title,
      required String body,
      required String dedupHash,
      required DateTime postedAt,
      required DateTime receivedAt,
      required String status,
      Value<int> rowid,
    });
typedef $$DetectedNotificationCandidatesTableUpdateCompanionBuilder =
    DetectedNotificationCandidatesCompanion Function({
      Value<String> id,
      Value<String> packageName,
      Value<String> notificationKey,
      Value<String> title,
      Value<String> body,
      Value<String> dedupHash,
      Value<DateTime> postedAt,
      Value<DateTime> receivedAt,
      Value<String> status,
      Value<int> rowid,
    });

class $$DetectedNotificationCandidatesTableFilterComposer
    extends Composer<_$AppDatabase, $DetectedNotificationCandidatesTable> {
  $$DetectedNotificationCandidatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupHash => $composableBuilder(
    column: $table.dedupHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get postedAt => $composableBuilder(
    column: $table.postedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DetectedNotificationCandidatesTableOrderingComposer
    extends Composer<_$AppDatabase, $DetectedNotificationCandidatesTable> {
  $$DetectedNotificationCandidatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupHash => $composableBuilder(
    column: $table.dedupHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get postedAt => $composableBuilder(
    column: $table.postedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DetectedNotificationCandidatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DetectedNotificationCandidatesTable> {
  $$DetectedNotificationCandidatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get dedupHash =>
      $composableBuilder(column: $table.dedupHash, builder: (column) => column);

  GeneratedColumn<DateTime> get postedAt =>
      $composableBuilder(column: $table.postedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$DetectedNotificationCandidatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DetectedNotificationCandidatesTable,
          DetectedNotificationCandidate,
          $$DetectedNotificationCandidatesTableFilterComposer,
          $$DetectedNotificationCandidatesTableOrderingComposer,
          $$DetectedNotificationCandidatesTableAnnotationComposer,
          $$DetectedNotificationCandidatesTableCreateCompanionBuilder,
          $$DetectedNotificationCandidatesTableUpdateCompanionBuilder,
          (
            DetectedNotificationCandidate,
            BaseReferences<
              _$AppDatabase,
              $DetectedNotificationCandidatesTable,
              DetectedNotificationCandidate
            >,
          ),
          DetectedNotificationCandidate,
          PrefetchHooks Function()
        > {
  $$DetectedNotificationCandidatesTableTableManager(
    _$AppDatabase db,
    $DetectedNotificationCandidatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DetectedNotificationCandidatesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$DetectedNotificationCandidatesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DetectedNotificationCandidatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> packageName = const Value.absent(),
                Value<String> notificationKey = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> dedupHash = const Value.absent(),
                Value<DateTime> postedAt = const Value.absent(),
                Value<DateTime> receivedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DetectedNotificationCandidatesCompanion(
                id: id,
                packageName: packageName,
                notificationKey: notificationKey,
                title: title,
                body: body,
                dedupHash: dedupHash,
                postedAt: postedAt,
                receivedAt: receivedAt,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String packageName,
                required String notificationKey,
                required String title,
                required String body,
                required String dedupHash,
                required DateTime postedAt,
                required DateTime receivedAt,
                required String status,
                Value<int> rowid = const Value.absent(),
              }) => DetectedNotificationCandidatesCompanion.insert(
                id: id,
                packageName: packageName,
                notificationKey: notificationKey,
                title: title,
                body: body,
                dedupHash: dedupHash,
                postedAt: postedAt,
                receivedAt: receivedAt,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $DetectedNotificationCandidatesTable,
                    DetectedNotificationCandidate
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DetectedNotificationCandidatesTable,
                    DetectedNotificationCandidate
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DetectedNotificationCandidatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DetectedNotificationCandidatesTable,
      DetectedNotificationCandidate,
      $$DetectedNotificationCandidatesTableFilterComposer,
      $$DetectedNotificationCandidatesTableOrderingComposer,
      $$DetectedNotificationCandidatesTableAnnotationComposer,
      $$DetectedNotificationCandidatesTableCreateCompanionBuilder,
      $$DetectedNotificationCandidatesTableUpdateCompanionBuilder,
      (
        DetectedNotificationCandidate,
        BaseReferences<
          _$AppDatabase,
          $DetectedNotificationCandidatesTable,
          DetectedNotificationCandidate
        >,
      ),
      DetectedNotificationCandidate,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$CachedFlatsTableTableManager get cachedFlats =>
      $$CachedFlatsTableTableManager(_db, _db.cachedFlats);
  $$CachedFlatMembersTableTableManager get cachedFlatMembers =>
      $$CachedFlatMembersTableTableManager(_db, _db.cachedFlatMembers);
  $$CachedRecurringBillsTableTableManager get cachedRecurringBills =>
      $$CachedRecurringBillsTableTableManager(_db, _db.cachedRecurringBills);
  $$CachedBillInstancesTableTableManager get cachedBillInstances =>
      $$CachedBillInstancesTableTableManager(_db, _db.cachedBillInstances);
  $$CachedPaymentEventsTableTableManager get cachedPaymentEvents =>
      $$CachedPaymentEventsTableTableManager(_db, _db.cachedPaymentEvents);
  $$CachedExpenseDraftsTableTableManager get cachedExpenseDrafts =>
      $$CachedExpenseDraftsTableTableManager(_db, _db.cachedExpenseDrafts);
  $$CachedExpensesTableTableManager get cachedExpenses =>
      $$CachedExpensesTableTableManager(_db, _db.cachedExpenses);
  $$CachedExpenseSplitsTableTableManager get cachedExpenseSplits =>
      $$CachedExpenseSplitsTableTableManager(_db, _db.cachedExpenseSplits);
  $$CachedLedgerEntriesTableTableManager get cachedLedgerEntries =>
      $$CachedLedgerEntriesTableTableManager(_db, _db.cachedLedgerEntries);
  $$CachedMemberBalancesTableTableManager get cachedMemberBalances =>
      $$CachedMemberBalancesTableTableManager(_db, _db.cachedMemberBalances);
  $$CachedSettlementsTableTableManager get cachedSettlements =>
      $$CachedSettlementsTableTableManager(_db, _db.cachedSettlements);
  $$CachedMemberOutstandingBalancesTableTableManager
  get cachedMemberOutstandingBalances =>
      $$CachedMemberOutstandingBalancesTableTableManager(
        _db,
        _db.cachedMemberOutstandingBalances,
      );
  $$CachedMonthlyStatementsTableTableManager get cachedMonthlyStatements =>
      $$CachedMonthlyStatementsTableTableManager(
        _db,
        _db.cachedMonthlyStatements,
      );
  $$CachedStatementDeliveriesTableTableManager get cachedStatementDeliveries =>
      $$CachedStatementDeliveriesTableTableManager(
        _db,
        _db.cachedStatementDeliveries,
      );
  $$CachedPersonalTransactionsTableTableManager
  get cachedPersonalTransactions =>
      $$CachedPersonalTransactionsTableTableManager(
        _db,
        _db.cachedPersonalTransactions,
      );
  $$CachedPersonalBalancesTableTableManager get cachedPersonalBalances =>
      $$CachedPersonalBalancesTableTableManager(
        _db,
        _db.cachedPersonalBalances,
      );
  $$CachedPersonalRepaymentsTableTableManager get cachedPersonalRepayments =>
      $$CachedPersonalRepaymentsTableTableManager(
        _db,
        _db.cachedPersonalRepayments,
      );
  $$CachedPersonalOutstandingBalancesTableTableManager
  get cachedPersonalOutstandingBalances =>
      $$CachedPersonalOutstandingBalancesTableTableManager(
        _db,
        _db.cachedPersonalOutstandingBalances,
      );
  $$CachedNotificationsTableTableManager get cachedNotifications =>
      $$CachedNotificationsTableTableManager(_db, _db.cachedNotifications);
  $$DetectedNotificationCandidatesTableTableManager
  get detectedNotificationCandidates =>
      $$DetectedNotificationCandidatesTableTableManager(
        _db,
        _db.detectedNotificationCandidates,
      );
}
