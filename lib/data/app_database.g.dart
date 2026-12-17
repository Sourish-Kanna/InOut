// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SessionsTable extends Sessions with TableInfo<$SessionsTable, Session> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _clockInMeta = const VerificationMeta(
    'clockIn',
  );
  @override
  late final GeneratedColumn<DateTime> clockIn = GeneratedColumn<DateTime>(
    'clock_in',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clockOutMeta = const VerificationMeta(
    'clockOut',
  );
  @override
  late final GeneratedColumn<DateTime> clockOut = GeneratedColumn<DateTime>(
    'clock_out',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, clockIn, clockOut];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Session> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('clock_in')) {
      context.handle(
        _clockInMeta,
        clockIn.isAcceptableOrUnknown(data['clock_in']!, _clockInMeta),
      );
    } else if (isInserting) {
      context.missing(_clockInMeta);
    }
    if (data.containsKey('clock_out')) {
      context.handle(
        _clockOutMeta,
        clockOut.isAcceptableOrUnknown(data['clock_out']!, _clockOutMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Session map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Session(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      clockIn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}clock_in'],
      )!,
      clockOut: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}clock_out'],
      ),
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class Session extends DataClass implements Insertable<Session> {
  final int id;
  final DateTime clockIn;
  final DateTime? clockOut;
  const Session({required this.id, required this.clockIn, this.clockOut});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['clock_in'] = Variable<DateTime>(clockIn);
    if (!nullToAbsent || clockOut != null) {
      map['clock_out'] = Variable<DateTime>(clockOut);
    }
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      clockIn: Value(clockIn),
      clockOut: clockOut == null && nullToAbsent
          ? const Value.absent()
          : Value(clockOut),
    );
  }

  factory Session.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<int>(json['id']),
      clockIn: serializer.fromJson<DateTime>(json['clockIn']),
      clockOut: serializer.fromJson<DateTime?>(json['clockOut']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'clockIn': serializer.toJson<DateTime>(clockIn),
      'clockOut': serializer.toJson<DateTime?>(clockOut),
    };
  }

  Session copyWith({
    int? id,
    DateTime? clockIn,
    Value<DateTime?> clockOut = const Value.absent(),
  }) => Session(
    id: id ?? this.id,
    clockIn: clockIn ?? this.clockIn,
    clockOut: clockOut.present ? clockOut.value : this.clockOut,
  );
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      clockIn: data.clockIn.present ? data.clockIn.value : this.clockIn,
      clockOut: data.clockOut.present ? data.clockOut.value : this.clockOut,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('clockIn: $clockIn, ')
          ..write('clockOut: $clockOut')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, clockIn, clockOut);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session &&
          other.id == this.id &&
          other.clockIn == this.clockIn &&
          other.clockOut == this.clockOut);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<int> id;
  final Value<DateTime> clockIn;
  final Value<DateTime?> clockOut;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.clockIn = const Value.absent(),
    this.clockOut = const Value.absent(),
  });
  SessionsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime clockIn,
    this.clockOut = const Value.absent(),
  }) : clockIn = Value(clockIn);
  static Insertable<Session> custom({
    Expression<int>? id,
    Expression<DateTime>? clockIn,
    Expression<DateTime>? clockOut,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clockIn != null) 'clock_in': clockIn,
      if (clockOut != null) 'clock_out': clockOut,
    });
  }

  SessionsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? clockIn,
    Value<DateTime?>? clockOut,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      clockIn: clockIn ?? this.clockIn,
      clockOut: clockOut ?? this.clockOut,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (clockIn.present) {
      map['clock_in'] = Variable<DateTime>(clockIn.value);
    }
    if (clockOut.present) {
      map['clock_out'] = Variable<DateTime>(clockOut.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('clockIn: $clockIn, ')
          ..write('clockOut: $clockOut')
          ..write(')'))
        .toString();
  }
}

class $MonthSettingsTable extends MonthSettings
    with TableInfo<$MonthSettingsTable, MonthSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<int> month = GeneratedColumn<int>(
    'month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workingDaysMeta = const VerificationMeta(
    'workingDays',
  );
  @override
  late final GeneratedColumn<int> workingDays = GeneratedColumn<int>(
    'working_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [year, month, workingDays];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'month_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
    }
    if (data.containsKey('working_days')) {
      context.handle(
        _workingDaysMeta,
        workingDays.isAcceptableOrUnknown(
          data['working_days']!,
          _workingDaysMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workingDaysMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {year, month};
  @override
  MonthSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthSetting(
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month'],
      )!,
      workingDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}working_days'],
      )!,
    );
  }

  @override
  $MonthSettingsTable createAlias(String alias) {
    return $MonthSettingsTable(attachedDatabase, alias);
  }
}

class MonthSetting extends DataClass implements Insertable<MonthSetting> {
  final int year;
  final int month;
  final int workingDays;
  const MonthSetting({
    required this.year,
    required this.month,
    required this.workingDays,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['year'] = Variable<int>(year);
    map['month'] = Variable<int>(month);
    map['working_days'] = Variable<int>(workingDays);
    return map;
  }

  MonthSettingsCompanion toCompanion(bool nullToAbsent) {
    return MonthSettingsCompanion(
      year: Value(year),
      month: Value(month),
      workingDays: Value(workingDays),
    );
  }

  factory MonthSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthSetting(
      year: serializer.fromJson<int>(json['year']),
      month: serializer.fromJson<int>(json['month']),
      workingDays: serializer.fromJson<int>(json['workingDays']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'year': serializer.toJson<int>(year),
      'month': serializer.toJson<int>(month),
      'workingDays': serializer.toJson<int>(workingDays),
    };
  }

  MonthSetting copyWith({int? year, int? month, int? workingDays}) =>
      MonthSetting(
        year: year ?? this.year,
        month: month ?? this.month,
        workingDays: workingDays ?? this.workingDays,
      );
  MonthSetting copyWithCompanion(MonthSettingsCompanion data) {
    return MonthSetting(
      year: data.year.present ? data.year.value : this.year,
      month: data.month.present ? data.month.value : this.month,
      workingDays: data.workingDays.present
          ? data.workingDays.value
          : this.workingDays,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthSetting(')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('workingDays: $workingDays')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(year, month, workingDays);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthSetting &&
          other.year == this.year &&
          other.month == this.month &&
          other.workingDays == this.workingDays);
}

class MonthSettingsCompanion extends UpdateCompanion<MonthSetting> {
  final Value<int> year;
  final Value<int> month;
  final Value<int> workingDays;
  final Value<int> rowid;
  const MonthSettingsCompanion({
    this.year = const Value.absent(),
    this.month = const Value.absent(),
    this.workingDays = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MonthSettingsCompanion.insert({
    required int year,
    required int month,
    required int workingDays,
    this.rowid = const Value.absent(),
  }) : year = Value(year),
       month = Value(month),
       workingDays = Value(workingDays);
  static Insertable<MonthSetting> custom({
    Expression<int>? year,
    Expression<int>? month,
    Expression<int>? workingDays,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (year != null) 'year': year,
      if (month != null) 'month': month,
      if (workingDays != null) 'working_days': workingDays,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MonthSettingsCompanion copyWith({
    Value<int>? year,
    Value<int>? month,
    Value<int>? workingDays,
    Value<int>? rowid,
  }) {
    return MonthSettingsCompanion(
      year: year ?? this.year,
      month: month ?? this.month,
      workingDays: workingDays ?? this.workingDays,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (month.present) {
      map['month'] = Variable<int>(month.value);
    }
    if (workingDays.present) {
      map['working_days'] = Variable<int>(workingDays.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthSettingsCompanion(')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('workingDays: $workingDays, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyTargetMinutesMeta =
      const VerificationMeta('dailyTargetMinutes');
  @override
  late final GeneratedColumn<int> dailyTargetMinutes = GeneratedColumn<int>(
    'daily_target_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _partialThresholdMinutesMeta =
      const VerificationMeta('partialThresholdMinutes');
  @override
  late final GeneratedColumn<int> partialThresholdMinutes =
      GeneratedColumn<int>(
        'partial_threshold_minutes',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    dailyTargetMinutes,
    partialThresholdMinutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('daily_target_minutes')) {
      context.handle(
        _dailyTargetMinutesMeta,
        dailyTargetMinutes.isAcceptableOrUnknown(
          data['daily_target_minutes']!,
          _dailyTargetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dailyTargetMinutesMeta);
    }
    if (data.containsKey('partial_threshold_minutes')) {
      context.handle(
        _partialThresholdMinutesMeta,
        partialThresholdMinutes.isAcceptableOrUnknown(
          data['partial_threshold_minutes']!,
          _partialThresholdMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_partialThresholdMinutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      dailyTargetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_target_minutes'],
      )!,
      partialThresholdMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}partial_threshold_minutes'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final int id;
  final int dailyTargetMinutes;
  final int partialThresholdMinutes;
  const AppSetting({
    required this.id,
    required this.dailyTargetMinutes,
    required this.partialThresholdMinutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['daily_target_minutes'] = Variable<int>(dailyTargetMinutes);
    map['partial_threshold_minutes'] = Variable<int>(partialThresholdMinutes);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      dailyTargetMinutes: Value(dailyTargetMinutes),
      partialThresholdMinutes: Value(partialThresholdMinutes),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      id: serializer.fromJson<int>(json['id']),
      dailyTargetMinutes: serializer.fromJson<int>(json['dailyTargetMinutes']),
      partialThresholdMinutes: serializer.fromJson<int>(
        json['partialThresholdMinutes'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dailyTargetMinutes': serializer.toJson<int>(dailyTargetMinutes),
      'partialThresholdMinutes': serializer.toJson<int>(
        partialThresholdMinutes,
      ),
    };
  }

  AppSetting copyWith({
    int? id,
    int? dailyTargetMinutes,
    int? partialThresholdMinutes,
  }) => AppSetting(
    id: id ?? this.id,
    dailyTargetMinutes: dailyTargetMinutes ?? this.dailyTargetMinutes,
    partialThresholdMinutes:
        partialThresholdMinutes ?? this.partialThresholdMinutes,
  );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      id: data.id.present ? data.id.value : this.id,
      dailyTargetMinutes: data.dailyTargetMinutes.present
          ? data.dailyTargetMinutes.value
          : this.dailyTargetMinutes,
      partialThresholdMinutes: data.partialThresholdMinutes.present
          ? data.partialThresholdMinutes.value
          : this.partialThresholdMinutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('id: $id, ')
          ..write('dailyTargetMinutes: $dailyTargetMinutes, ')
          ..write('partialThresholdMinutes: $partialThresholdMinutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, dailyTargetMinutes, partialThresholdMinutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.id == this.id &&
          other.dailyTargetMinutes == this.dailyTargetMinutes &&
          other.partialThresholdMinutes == this.partialThresholdMinutes);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<int> id;
  final Value<int> dailyTargetMinutes;
  final Value<int> partialThresholdMinutes;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.dailyTargetMinutes = const Value.absent(),
    this.partialThresholdMinutes = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    required int dailyTargetMinutes,
    required int partialThresholdMinutes,
  }) : dailyTargetMinutes = Value(dailyTargetMinutes),
       partialThresholdMinutes = Value(partialThresholdMinutes);
  static Insertable<AppSetting> custom({
    Expression<int>? id,
    Expression<int>? dailyTargetMinutes,
    Expression<int>? partialThresholdMinutes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dailyTargetMinutes != null)
        'daily_target_minutes': dailyTargetMinutes,
      if (partialThresholdMinutes != null)
        'partial_threshold_minutes': partialThresholdMinutes,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<int>? dailyTargetMinutes,
    Value<int>? partialThresholdMinutes,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      dailyTargetMinutes: dailyTargetMinutes ?? this.dailyTargetMinutes,
      partialThresholdMinutes:
          partialThresholdMinutes ?? this.partialThresholdMinutes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dailyTargetMinutes.present) {
      map['daily_target_minutes'] = Variable<int>(dailyTargetMinutes.value);
    }
    if (partialThresholdMinutes.present) {
      map['partial_threshold_minutes'] = Variable<int>(
        partialThresholdMinutes.value,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('dailyTargetMinutes: $dailyTargetMinutes, ')
          ..write('partialThresholdMinutes: $partialThresholdMinutes')
          ..write(')'))
        .toString();
  }
}

class $DayMarksTable extends DayMarks with TableInfo<$DayMarksTable, DayMark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DayMarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DayMarkType, int> type =
      GeneratedColumn<int>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DayMarkType>($DayMarksTable.$convertertype);
  @override
  List<GeneratedColumn> get $columns => [date, type];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'day_marks';
  @override
  VerificationContext validateIntegrity(
    Insertable<DayMark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {date};
  @override
  DayMark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DayMark(
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      type: $DayMarksTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}type'],
        )!,
      ),
    );
  }

  @override
  $DayMarksTable createAlias(String alias) {
    return $DayMarksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DayMarkType, int, int> $convertertype =
      const EnumIndexConverter<DayMarkType>(DayMarkType.values);
}

class DayMark extends DataClass implements Insertable<DayMark> {
  final DateTime date;
  final DayMarkType type;
  const DayMark({required this.date, required this.type});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date'] = Variable<DateTime>(date);
    {
      map['type'] = Variable<int>($DayMarksTable.$convertertype.toSql(type));
    }
    return map;
  }

  DayMarksCompanion toCompanion(bool nullToAbsent) {
    return DayMarksCompanion(date: Value(date), type: Value(type));
  }

  factory DayMark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DayMark(
      date: serializer.fromJson<DateTime>(json['date']),
      type: $DayMarksTable.$convertertype.fromJson(
        serializer.fromJson<int>(json['type']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'date': serializer.toJson<DateTime>(date),
      'type': serializer.toJson<int>(
        $DayMarksTable.$convertertype.toJson(type),
      ),
    };
  }

  DayMark copyWith({DateTime? date, DayMarkType? type}) =>
      DayMark(date: date ?? this.date, type: type ?? this.type);
  DayMark copyWithCompanion(DayMarksCompanion data) {
    return DayMark(
      date: data.date.present ? data.date.value : this.date,
      type: data.type.present ? data.type.value : this.type,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DayMark(')
          ..write('date: $date, ')
          ..write('type: $type')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(date, type);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DayMark && other.date == this.date && other.type == this.type);
}

class DayMarksCompanion extends UpdateCompanion<DayMark> {
  final Value<DateTime> date;
  final Value<DayMarkType> type;
  final Value<int> rowid;
  const DayMarksCompanion({
    this.date = const Value.absent(),
    this.type = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DayMarksCompanion.insert({
    required DateTime date,
    required DayMarkType type,
    this.rowid = const Value.absent(),
  }) : date = Value(date),
       type = Value(type);
  static Insertable<DayMark> custom({
    Expression<DateTime>? date,
    Expression<int>? type,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (date != null) 'date': date,
      if (type != null) 'type': type,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DayMarksCompanion copyWith({
    Value<DateTime>? date,
    Value<DayMarkType>? type,
    Value<int>? rowid,
  }) {
    return DayMarksCompanion(
      date: date ?? this.date,
      type: type ?? this.type,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (type.present) {
      map['type'] = Variable<int>(
        $DayMarksTable.$convertertype.toSql(type.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DayMarksCompanion(')
          ..write('date: $date, ')
          ..write('type: $type, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $MonthSettingsTable monthSettings = $MonthSettingsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $DayMarksTable dayMarks = $DayMarksTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sessions,
    monthSettings,
    appSettings,
    dayMarks,
  ];
}

typedef $$SessionsTableCreateCompanionBuilder = SessionsCompanion Function({
  Value<int> id,
  required DateTime clockIn,
  Value<DateTime?> clockOut,
});
typedef $$SessionsTableUpdateCompanionBuilder = SessionsCompanion Function({
  Value<int> id,
  Value<DateTime> clockIn,
  Value<DateTime?> clockOut,
});

class $$SessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get clockIn => $composableBuilder(
    column: $table.clockIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get clockOut => $composableBuilder(
    column: $table.clockOut,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get clockIn => $composableBuilder(
    column: $table.clockIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get clockOut => $composableBuilder(
    column: $table.clockOut,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get clockIn =>
      $composableBuilder(column: $table.clockIn, builder: (column) => column);

  GeneratedColumn<DateTime> get clockOut =>
      $composableBuilder(column: $table.clockOut, builder: (column) => column);
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          Session,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (Session, BaseReferences<_$AppDatabase, $SessionsTable, Session>),
          Session,
          PrefetchHooks Function()
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<DateTime> clockIn = const Value.absent(),
            Value<DateTime?> clockOut = const Value.absent(),
          }) => SessionsCompanion(id: id, clockIn: clockIn, clockOut: clockOut),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime clockIn,
                Value<DateTime?> clockOut = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                clockIn: clockIn,
                clockOut: clockOut,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, Session>(table),
                  BaseReferences<_$AppDatabase, $SessionsTable, Session>(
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

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      Session,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (Session, BaseReferences<_$AppDatabase, $SessionsTable, Session>),
      Session,
      PrefetchHooks Function()
    >;
typedef $$MonthSettingsTableCreateCompanionBuilder =
    MonthSettingsCompanion Function({
      required int year,
      required int month,
      required int workingDays,
      Value<int> rowid,
    });
typedef $$MonthSettingsTableUpdateCompanionBuilder =
    MonthSettingsCompanion Function({
      Value<int> year,
      Value<int> month,
      Value<int> workingDays,
      Value<int> rowid,
    });

class $$MonthSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $MonthSettingsTable> {
  $$MonthSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get workingDays => $composableBuilder(
    column: $table.workingDays,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MonthSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthSettingsTable> {
  $$MonthSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get workingDays => $composableBuilder(
    column: $table.workingDays,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MonthSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthSettingsTable> {
  $$MonthSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<int> get workingDays => $composableBuilder(
    column: $table.workingDays,
    builder: (column) => column,
  );
}

class $$MonthSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthSettingsTable,
          MonthSetting,
          $$MonthSettingsTableFilterComposer,
          $$MonthSettingsTableOrderingComposer,
          $$MonthSettingsTableAnnotationComposer,
          $$MonthSettingsTableCreateCompanionBuilder,
          $$MonthSettingsTableUpdateCompanionBuilder,
          (
            MonthSetting,
            BaseReferences<_$AppDatabase, $MonthSettingsTable, MonthSetting>,
          ),
          MonthSetting,
          PrefetchHooks Function()
        > {
  $$MonthSettingsTableTableManager(_$AppDatabase db, $MonthSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> year = const Value.absent(),
                Value<int> month = const Value.absent(),
                Value<int> workingDays = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonthSettingsCompanion(
                year: year,
                month: month,
                workingDays: workingDays,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int year,
                required int month,
                required int workingDays,
                Value<int> rowid = const Value.absent(),
              }) => MonthSettingsCompanion.insert(
                year: year,
                month: month,
                workingDays: workingDays,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MonthSettingsTable, MonthSetting>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MonthSettingsTable,
                    MonthSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MonthSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthSettingsTable,
      MonthSetting,
      $$MonthSettingsTableFilterComposer,
      $$MonthSettingsTableOrderingComposer,
      $$MonthSettingsTableAnnotationComposer,
      $$MonthSettingsTableCreateCompanionBuilder,
      $$MonthSettingsTableUpdateCompanionBuilder,
      (
        MonthSetting,
        BaseReferences<_$AppDatabase, $MonthSettingsTable, MonthSetting>,
      ),
      MonthSetting,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      required int dailyTargetMinutes,
      required int partialThresholdMinutes,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<int> dailyTargetMinutes,
      Value<int> partialThresholdMinutes,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyTargetMinutes => $composableBuilder(
    column: $table.dailyTargetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get partialThresholdMinutes => $composableBuilder(
    column: $table.partialThresholdMinutes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyTargetMinutes => $composableBuilder(
    column: $table.dailyTargetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get partialThresholdMinutes => $composableBuilder(
    column: $table.partialThresholdMinutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get dailyTargetMinutes => $composableBuilder(
    column: $table.dailyTargetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get partialThresholdMinutes => $composableBuilder(
    column: $table.partialThresholdMinutes,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> dailyTargetMinutes = const Value.absent(),
                Value<int> partialThresholdMinutes = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                dailyTargetMinutes: dailyTargetMinutes,
                partialThresholdMinutes: partialThresholdMinutes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int dailyTargetMinutes,
                required int partialThresholdMinutes,
              }) => AppSettingsCompanion.insert(
                id: id,
                dailyTargetMinutes: dailyTargetMinutes,
                partialThresholdMinutes: partialThresholdMinutes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(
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

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$DayMarksTableCreateCompanionBuilder = DayMarksCompanion Function({
  required DateTime date,
  required DayMarkType type,
  Value<int> rowid,
});
typedef $$DayMarksTableUpdateCompanionBuilder = DayMarksCompanion Function({
  Value<DateTime> date,
  Value<DayMarkType> type,
  Value<int> rowid,
});

class $$DayMarksTableFilterComposer
    extends Composer<_$AppDatabase, $DayMarksTable> {
  $$DayMarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DayMarkType, DayMarkType, int> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$DayMarksTableOrderingComposer
    extends Composer<_$AppDatabase, $DayMarksTable> {
  $$DayMarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DayMarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $DayMarksTable> {
  $$DayMarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DayMarkType, int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);
}

class $$DayMarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DayMarksTable,
          DayMark,
          $$DayMarksTableFilterComposer,
          $$DayMarksTableOrderingComposer,
          $$DayMarksTableAnnotationComposer,
          $$DayMarksTableCreateCompanionBuilder,
          $$DayMarksTableUpdateCompanionBuilder,
          (DayMark, BaseReferences<_$AppDatabase, $DayMarksTable, DayMark>),
          DayMark,
          PrefetchHooks Function()
        > {
  $$DayMarksTableTableManager(_$AppDatabase db, $DayMarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DayMarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DayMarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DayMarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<DateTime> date = const Value.absent(),
            Value<DayMarkType> type = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => DayMarksCompanion(date: date, type: type, rowid: rowid),
          createCompanionCallback: ({
            required DateTime date,
            required DayMarkType type,
            Value<int> rowid = const Value.absent(),
          }) => DayMarksCompanion.insert(date: date, type: type, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DayMarksTable, DayMark>(table),
                  BaseReferences<_$AppDatabase, $DayMarksTable, DayMark>(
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

typedef $$DayMarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DayMarksTable,
      DayMark,
      $$DayMarksTableFilterComposer,
      $$DayMarksTableOrderingComposer,
      $$DayMarksTableAnnotationComposer,
      $$DayMarksTableCreateCompanionBuilder,
      $$DayMarksTableUpdateCompanionBuilder,
      (DayMark, BaseReferences<_$AppDatabase, $DayMarksTable, DayMark>),
      DayMark,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$MonthSettingsTableTableManager get monthSettings =>
      $$MonthSettingsTableTableManager(_db, _db.monthSettings);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$DayMarksTableTableManager get dayMarks =>
      $$DayMarksTableTableManager(_db, _db.dayMarks);
}
