// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $ServerRowsTable extends ServerRows
    with TableInfo<$ServerRowsTable, ServerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServerRowsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<RowType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowType>($ServerRowsTable.$convertertype);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  @override
  List<GeneratedColumn> get $columns => [type, id, data];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'server_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<ServerRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {type, id};
  @override
  ServerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServerRow(
      type: $ServerRowsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      )!,
    );
  }

  @override
  $ServerRowsTable createAlias(String alias) {
    return $ServerRowsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowType, String, String> $convertertype =
      const EnumNameConverter<RowType>(RowType.values);
}

class ServerRow extends DataClass implements Insertable<ServerRow> {
  final RowType type;
  final String id;
  final String data;
  const ServerRow({required this.type, required this.id, required this.data});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['type'] = Variable<String>(
        $ServerRowsTable.$convertertype.toSql(type),
      );
    }
    map['id'] = Variable<String>(id);
    map['data'] = Variable<String>(data);
    return map;
  }

  ServerRowsCompanion toCompanion(bool nullToAbsent) {
    return ServerRowsCompanion(
      type: Value(type),
      id: Value(id),
      data: Value(data),
    );
  }

  factory ServerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServerRow(
      type: $ServerRowsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      id: serializer.fromJson<String>(json['id']),
      data: serializer.fromJson<String>(json['data']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'type': serializer.toJson<String>(
        $ServerRowsTable.$convertertype.toJson(type),
      ),
      'id': serializer.toJson<String>(id),
      'data': serializer.toJson<String>(data),
    };
  }

  ServerRow copyWith({RowType? type, String? id, String? data}) => ServerRow(
    type: type ?? this.type,
    id: id ?? this.id,
    data: data ?? this.data,
  );
  ServerRow copyWithCompanion(ServerRowsCompanion data) {
    return ServerRow(
      type: data.type.present ? data.type.value : this.type,
      id: data.id.present ? data.id.value : this.id,
      data: data.data.present ? data.data.value : this.data,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServerRow(')
          ..write('type: $type, ')
          ..write('id: $id, ')
          ..write('data: $data')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(type, id, data);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServerRow &&
          other.type == this.type &&
          other.id == this.id &&
          other.data == this.data);
}

class ServerRowsCompanion extends UpdateCompanion<ServerRow> {
  final Value<RowType> type;
  final Value<String> id;
  final Value<String> data;
  final Value<int> rowid;
  const ServerRowsCompanion({
    this.type = const Value.absent(),
    this.id = const Value.absent(),
    this.data = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ServerRowsCompanion.insert({
    required RowType type,
    required String id,
    required String data,
    this.rowid = const Value.absent(),
  }) : type = Value(type),
       id = Value(id),
       data = Value(data);
  static Insertable<ServerRow> custom({
    Expression<String>? type,
    Expression<String>? id,
    Expression<String>? data,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (type != null) 'type': type,
      if (id != null) 'id': id,
      if (data != null) 'data': data,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ServerRowsCompanion copyWith({
    Value<RowType>? type,
    Value<String>? id,
    Value<String>? data,
    Value<int>? rowid,
  }) {
    return ServerRowsCompanion(
      type: type ?? this.type,
      id: id ?? this.id,
      data: data ?? this.data,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (type.present) {
      map['type'] = Variable<String>(
        $ServerRowsTable.$convertertype.toSql(type.value),
      );
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServerRowsCompanion(')
          ..write('type: $type, ')
          ..write('id: $id, ')
          ..write('data: $data, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RowType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RowType>($OutboxTable.$convertertype);
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
    'row_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseVersionMeta = const VerificationMeta(
    'baseVersion',
  );
  @override
  late final GeneratedColumn<int> baseVersion = GeneratedColumn<int>(
    'base_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createsMeta = const VerificationMeta(
    'creates',
  );
  @override
  late final GeneratedColumn<bool> creates = GeneratedColumn<bool>(
    'creates',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("creates" IN (0, 1))',
    ),
  );
  static const VerificationMeta _fieldsMeta = const VerificationMeta('fields');
  @override
  late final GeneratedColumn<String> fields = GeneratedColumn<String>(
    'fields',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Problem?, String> problem =
      GeneratedColumn<String>(
        'problem',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Problem?>($OutboxTable.$converterproblemn);
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    type,
    rowId,
    baseVersion,
    creates,
    fields,
    problem,
    message,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('row_id')) {
      context.handle(
        _rowIdMeta,
        rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('base_version')) {
      context.handle(
        _baseVersionMeta,
        baseVersion.isAcceptableOrUnknown(
          data['base_version']!,
          _baseVersionMeta,
        ),
      );
    }
    if (data.containsKey('creates')) {
      context.handle(
        _createsMeta,
        creates.isAcceptableOrUnknown(data['creates']!, _createsMeta),
      );
    } else if (isInserting) {
      context.missing(_createsMeta);
    }
    if (data.containsKey('fields')) {
      context.handle(
        _fieldsMeta,
        fields.isAcceptableOrUnknown(data['fields']!, _fieldsMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldsMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  OutboxEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxEntry(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      type: $OutboxTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      rowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row_id'],
      )!,
      baseVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_version'],
      ),
      creates: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}creates'],
      )!,
      fields: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fields'],
      )!,
      problem: $OutboxTable.$converterproblemn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}problem'],
        ),
      ),
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RowType, String, String> $convertertype =
      const EnumNameConverter<RowType>(RowType.values);
  static JsonTypeConverter2<Problem, String, String> $converterproblem =
      const EnumNameConverter<Problem>(Problem.values);
  static JsonTypeConverter2<Problem?, String?, String?> $converterproblemn =
      JsonTypeConverter2.asNullable($converterproblem);
}

class OutboxEntry extends DataClass implements Insertable<OutboxEntry> {
  final int seq;
  final RowType type;
  final String rowId;

  /// The version the user was looking at. Null while the row itself is new.
  final int? baseVersion;
  final bool creates;

  /// The changed fields as JSON.
  final String fields;
  final Problem? problem;
  final String? message;
  const OutboxEntry({
    required this.seq,
    required this.type,
    required this.rowId,
    this.baseVersion,
    required this.creates,
    required this.fields,
    this.problem,
    this.message,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    {
      map['type'] = Variable<String>($OutboxTable.$convertertype.toSql(type));
    }
    map['row_id'] = Variable<String>(rowId);
    if (!nullToAbsent || baseVersion != null) {
      map['base_version'] = Variable<int>(baseVersion);
    }
    map['creates'] = Variable<bool>(creates);
    map['fields'] = Variable<String>(fields);
    if (!nullToAbsent || problem != null) {
      map['problem'] = Variable<String>(
        $OutboxTable.$converterproblemn.toSql(problem),
      );
    }
    if (!nullToAbsent || message != null) {
      map['message'] = Variable<String>(message);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      seq: Value(seq),
      type: Value(type),
      rowId: Value(rowId),
      baseVersion: baseVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(baseVersion),
      creates: Value(creates),
      fields: Value(fields),
      problem: problem == null && nullToAbsent
          ? const Value.absent()
          : Value(problem),
      message: message == null && nullToAbsent
          ? const Value.absent()
          : Value(message),
    );
  }

  factory OutboxEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxEntry(
      seq: serializer.fromJson<int>(json['seq']),
      type: $OutboxTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      rowId: serializer.fromJson<String>(json['rowId']),
      baseVersion: serializer.fromJson<int?>(json['baseVersion']),
      creates: serializer.fromJson<bool>(json['creates']),
      fields: serializer.fromJson<String>(json['fields']),
      problem: $OutboxTable.$converterproblemn.fromJson(
        serializer.fromJson<String?>(json['problem']),
      ),
      message: serializer.fromJson<String?>(json['message']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'type': serializer.toJson<String>(
        $OutboxTable.$convertertype.toJson(type),
      ),
      'rowId': serializer.toJson<String>(rowId),
      'baseVersion': serializer.toJson<int?>(baseVersion),
      'creates': serializer.toJson<bool>(creates),
      'fields': serializer.toJson<String>(fields),
      'problem': serializer.toJson<String?>(
        $OutboxTable.$converterproblemn.toJson(problem),
      ),
      'message': serializer.toJson<String?>(message),
    };
  }

  OutboxEntry copyWith({
    int? seq,
    RowType? type,
    String? rowId,
    Value<int?> baseVersion = const Value.absent(),
    bool? creates,
    String? fields,
    Value<Problem?> problem = const Value.absent(),
    Value<String?> message = const Value.absent(),
  }) => OutboxEntry(
    seq: seq ?? this.seq,
    type: type ?? this.type,
    rowId: rowId ?? this.rowId,
    baseVersion: baseVersion.present ? baseVersion.value : this.baseVersion,
    creates: creates ?? this.creates,
    fields: fields ?? this.fields,
    problem: problem.present ? problem.value : this.problem,
    message: message.present ? message.value : this.message,
  );
  OutboxEntry copyWithCompanion(OutboxCompanion data) {
    return OutboxEntry(
      seq: data.seq.present ? data.seq.value : this.seq,
      type: data.type.present ? data.type.value : this.type,
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      baseVersion: data.baseVersion.present
          ? data.baseVersion.value
          : this.baseVersion,
      creates: data.creates.present ? data.creates.value : this.creates,
      fields: data.fields.present ? data.fields.value : this.fields,
      problem: data.problem.present ? data.problem.value : this.problem,
      message: data.message.present ? data.message.value : this.message,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxEntry(')
          ..write('seq: $seq, ')
          ..write('type: $type, ')
          ..write('rowId: $rowId, ')
          ..write('baseVersion: $baseVersion, ')
          ..write('creates: $creates, ')
          ..write('fields: $fields, ')
          ..write('problem: $problem, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    type,
    rowId,
    baseVersion,
    creates,
    fields,
    problem,
    message,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxEntry &&
          other.seq == this.seq &&
          other.type == this.type &&
          other.rowId == this.rowId &&
          other.baseVersion == this.baseVersion &&
          other.creates == this.creates &&
          other.fields == this.fields &&
          other.problem == this.problem &&
          other.message == this.message);
}

class OutboxCompanion extends UpdateCompanion<OutboxEntry> {
  final Value<int> seq;
  final Value<RowType> type;
  final Value<String> rowId;
  final Value<int?> baseVersion;
  final Value<bool> creates;
  final Value<String> fields;
  final Value<Problem?> problem;
  final Value<String?> message;
  const OutboxCompanion({
    this.seq = const Value.absent(),
    this.type = const Value.absent(),
    this.rowId = const Value.absent(),
    this.baseVersion = const Value.absent(),
    this.creates = const Value.absent(),
    this.fields = const Value.absent(),
    this.problem = const Value.absent(),
    this.message = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.seq = const Value.absent(),
    required RowType type,
    required String rowId,
    this.baseVersion = const Value.absent(),
    required bool creates,
    required String fields,
    this.problem = const Value.absent(),
    this.message = const Value.absent(),
  }) : type = Value(type),
       rowId = Value(rowId),
       creates = Value(creates),
       fields = Value(fields);
  static Insertable<OutboxEntry> custom({
    Expression<int>? seq,
    Expression<String>? type,
    Expression<String>? rowId,
    Expression<int>? baseVersion,
    Expression<bool>? creates,
    Expression<String>? fields,
    Expression<String>? problem,
    Expression<String>? message,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (type != null) 'type': type,
      if (rowId != null) 'row_id': rowId,
      if (baseVersion != null) 'base_version': baseVersion,
      if (creates != null) 'creates': creates,
      if (fields != null) 'fields': fields,
      if (problem != null) 'problem': problem,
      if (message != null) 'message': message,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? seq,
    Value<RowType>? type,
    Value<String>? rowId,
    Value<int?>? baseVersion,
    Value<bool>? creates,
    Value<String>? fields,
    Value<Problem?>? problem,
    Value<String?>? message,
  }) {
    return OutboxCompanion(
      seq: seq ?? this.seq,
      type: type ?? this.type,
      rowId: rowId ?? this.rowId,
      baseVersion: baseVersion ?? this.baseVersion,
      creates: creates ?? this.creates,
      fields: fields ?? this.fields,
      problem: problem ?? this.problem,
      message: message ?? this.message,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $OutboxTable.$convertertype.toSql(type.value),
      );
    }
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (baseVersion.present) {
      map['base_version'] = Variable<int>(baseVersion.value);
    }
    if (creates.present) {
      map['creates'] = Variable<bool>(creates.value);
    }
    if (fields.present) {
      map['fields'] = Variable<String>(fields.value);
    }
    if (problem.present) {
      map['problem'] = Variable<String>(
        $OutboxTable.$converterproblemn.toSql(problem.value),
      );
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('seq: $seq, ')
          ..write('type: $type, ')
          ..write('rowId: $rowId, ')
          ..write('baseVersion: $baseVersion, ')
          ..write('creates: $creates, ')
          ..write('fields: $fields, ')
          ..write('problem: $problem, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }
}

class $FactsTable extends Facts with TableInfo<$FactsTable, Fact> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FactsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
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
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'facts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Fact> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  Fact map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Fact(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $FactsTable createAlias(String alias) {
    return $FactsTable(attachedDatabase, alias);
  }
}

class Fact extends DataClass implements Insertable<Fact> {
  final String name;
  final String value;
  const Fact({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    return map;
  }

  FactsCompanion toCompanion(bool nullToAbsent) {
    return FactsCompanion(name: Value(name), value: Value(value));
  }

  factory Fact.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Fact(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
    };
  }

  Fact copyWith({String? name, String? value}) =>
      Fact(name: name ?? this.name, value: value ?? this.value);
  Fact copyWithCompanion(FactsCompanion data) {
    return Fact(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Fact(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Fact && other.name == this.name && other.value == this.value);
}

class FactsCompanion extends UpdateCompanion<Fact> {
  final Value<String> name;
  final Value<String> value;
  final Value<int> rowid;
  const FactsCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FactsCompanion.insert({
    required String name,
    required String value,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       value = Value(value);
  static Insertable<Fact> custom({
    Expression<String>? name,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FactsCompanion copyWith({
    Value<String>? name,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return FactsCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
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
    return (StringBuffer('FactsCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $ServerRowsTable serverRows = $ServerRowsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $FactsTable facts = $FactsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    serverRows,
    outbox,
    facts,
  ];
}

typedef $$ServerRowsTableCreateCompanionBuilder = ServerRowsCompanion Function({
  required RowType type,
  required String id,
  required String data,
  Value<int> rowid,
});
typedef $$ServerRowsTableUpdateCompanionBuilder = ServerRowsCompanion Function({
  Value<RowType> type,
  Value<String> id,
  Value<String> data,
  Value<int> rowid,
});

class $$ServerRowsTableFilterComposer
    extends Composer<_$LocalDatabase, $ServerRowsTable> {
  $$ServerRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<RowType, RowType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ServerRowsTableOrderingComposer
    extends Composer<_$LocalDatabase, $ServerRowsTable> {
  $$ServerRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ServerRowsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $ServerRowsTable> {
  $$ServerRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<RowType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);
}

class $$ServerRowsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $ServerRowsTable,
          ServerRow,
          $$ServerRowsTableFilterComposer,
          $$ServerRowsTableOrderingComposer,
          $$ServerRowsTableAnnotationComposer,
          $$ServerRowsTableCreateCompanionBuilder,
          $$ServerRowsTableUpdateCompanionBuilder,
          (
            ServerRow,
            BaseReferences<_$LocalDatabase, $ServerRowsTable, ServerRow>,
          ),
          ServerRow,
          PrefetchHooks Function()
        > {
  $$ServerRowsTableTableManager(_$LocalDatabase db, $ServerRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServerRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServerRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServerRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<RowType> type = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServerRowsCompanion(
                type: type,
                id: id,
                data: data,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required RowType type,
                required String id,
                required String data,
                Value<int> rowid = const Value.absent(),
              }) => ServerRowsCompanion.insert(
                type: type,
                id: id,
                data: data,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ServerRowsTable, ServerRow>(table),
                  BaseReferences<_$LocalDatabase, $ServerRowsTable, ServerRow>(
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

typedef $$ServerRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $ServerRowsTable,
      ServerRow,
      $$ServerRowsTableFilterComposer,
      $$ServerRowsTableOrderingComposer,
      $$ServerRowsTableAnnotationComposer,
      $$ServerRowsTableCreateCompanionBuilder,
      $$ServerRowsTableUpdateCompanionBuilder,
      (ServerRow, BaseReferences<_$LocalDatabase, $ServerRowsTable, ServerRow>),
      ServerRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  required RowType type,
  required String rowId,
  Value<int?> baseVersion,
  required bool creates,
  required String fields,
  Value<Problem?> problem,
  Value<String?> message,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  Value<RowType> type,
  Value<String> rowId,
  Value<int?> baseVersion,
  Value<bool> creates,
  Value<String> fields,
  Value<Problem?> problem,
  Value<String?> message,
});

class $$OutboxTableFilterComposer
    extends Composer<_$LocalDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RowType, RowType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseVersion => $composableBuilder(
    column: $table.baseVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get creates => $composableBuilder(
    column: $table.creates,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fields => $composableBuilder(
    column: $table.fields,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Problem?, Problem, String> get problem =>
      $composableBuilder(
        column: $table.problem,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$LocalDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseVersion => $composableBuilder(
    column: $table.baseVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get creates => $composableBuilder(
    column: $table.creates,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fields => $composableBuilder(
    column: $table.fields,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get problem => $composableBuilder(
    column: $table.problem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$LocalDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RowType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => column);

  GeneratedColumn<int> get baseVersion => $composableBuilder(
    column: $table.baseVersion,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get creates =>
      $composableBuilder(column: $table.creates, builder: (column) => column);

  GeneratedColumn<String> get fields =>
      $composableBuilder(column: $table.fields, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Problem?, String> get problem =>
      $composableBuilder(column: $table.problem, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $OutboxTable,
          OutboxEntry,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (
            OutboxEntry,
            BaseReferences<_$LocalDatabase, $OutboxTable, OutboxEntry>,
          ),
          OutboxEntry,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$LocalDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<RowType> type = const Value.absent(),
                Value<String> rowId = const Value.absent(),
                Value<int?> baseVersion = const Value.absent(),
                Value<bool> creates = const Value.absent(),
                Value<String> fields = const Value.absent(),
                Value<Problem?> problem = const Value.absent(),
                Value<String?> message = const Value.absent(),
              }) => OutboxCompanion(
                seq: seq,
                type: type,
                rowId: rowId,
                baseVersion: baseVersion,
                creates: creates,
                fields: fields,
                problem: problem,
                message: message,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required RowType type,
                required String rowId,
                Value<int?> baseVersion = const Value.absent(),
                required bool creates,
                required String fields,
                Value<Problem?> problem = const Value.absent(),
                Value<String?> message = const Value.absent(),
              }) => OutboxCompanion.insert(
                seq: seq,
                type: type,
                rowId: rowId,
                baseVersion: baseVersion,
                creates: creates,
                fields: fields,
                problem: problem,
                message: message,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxEntry>(table),
                  BaseReferences<_$LocalDatabase, $OutboxTable, OutboxEntry>(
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

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $OutboxTable,
      OutboxEntry,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxEntry, BaseReferences<_$LocalDatabase, $OutboxTable, OutboxEntry>),
      OutboxEntry,
      PrefetchHooks Function()
    >;
typedef $$FactsTableCreateCompanionBuilder = FactsCompanion Function({
  required String name,
  required String value,
  Value<int> rowid,
});
typedef $$FactsTableUpdateCompanionBuilder = FactsCompanion Function({
  Value<String> name,
  Value<String> value,
  Value<int> rowid,
});

class $$FactsTableFilterComposer
    extends Composer<_$LocalDatabase, $FactsTable> {
  $$FactsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FactsTableOrderingComposer
    extends Composer<_$LocalDatabase, $FactsTable> {
  $$FactsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FactsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $FactsTable> {
  $$FactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$FactsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $FactsTable,
          Fact,
          $$FactsTableFilterComposer,
          $$FactsTableOrderingComposer,
          $$FactsTableAnnotationComposer,
          $$FactsTableCreateCompanionBuilder,
          $$FactsTableUpdateCompanionBuilder,
          (Fact, BaseReferences<_$LocalDatabase, $FactsTable, Fact>),
          Fact,
          PrefetchHooks Function()
        > {
  $$FactsTableTableManager(_$LocalDatabase db, $FactsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> name = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => FactsCompanion(name: name, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String name,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => FactsCompanion.insert(name: name, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FactsTable, Fact>(table),
                  BaseReferences<_$LocalDatabase, $FactsTable, Fact>(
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

typedef $$FactsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $FactsTable,
      Fact,
      $$FactsTableFilterComposer,
      $$FactsTableOrderingComposer,
      $$FactsTableAnnotationComposer,
      $$FactsTableCreateCompanionBuilder,
      $$FactsTableUpdateCompanionBuilder,
      (Fact, BaseReferences<_$LocalDatabase, $FactsTable, Fact>),
      Fact,
      PrefetchHooks Function()
    >;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$ServerRowsTableTableManager get serverRows =>
      $$ServerRowsTableTableManager(_db, _db.serverRows);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$FactsTableTableManager get facts =>
      $$FactsTableTableManager(_db, _db.facts);
}
