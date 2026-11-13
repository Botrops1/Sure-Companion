// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SettingsTableTable extends SettingsTable
    with TableInfo<$SettingsTableTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTableTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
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
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTableTable createAlias(String alias) {
    return $SettingsTableTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsTableCompanion toCompanion(bool nullToAbsent) {
    return SettingsTableCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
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

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsTableCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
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
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsTableCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsTableCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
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

  SettingsTableCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsTableCompanion(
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
    return (StringBuffer('SettingsTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FamilySettingsTableTable extends FamilySettingsTable
    with TableInfo<$FamilySettingsTableTable, FamilySettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FamilySettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _familyIdMeta = const VerificationMeta(
    'familyId',
  );
  @override
  late final GeneratedColumn<String> familyId = GeneratedColumn<String>(
    'family_id',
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
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateFormatMeta = const VerificationMeta(
    'dateFormat',
  );
  @override
  late final GeneratedColumn<String> dateFormat = GeneratedColumn<String>(
    'date_format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timezoneMeta = const VerificationMeta(
    'timezone',
  );
  @override
  late final GeneratedColumn<String> timezone = GeneratedColumn<String>(
    'timezone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthStartDayMeta = const VerificationMeta(
    'monthStartDay',
  );
  @override
  late final GeneratedColumn<int> monthStartDay = GeneratedColumn<int>(
    'month_start_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    familyId,
    name,
    currency,
    locale,
    dateFormat,
    timezone,
    monthStartDay,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'family_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<FamilySettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('family_id')) {
      context.handle(
        _familyIdMeta,
        familyId.isAcceptableOrUnknown(data['family_id']!, _familyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_familyIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeMeta);
    }
    if (data.containsKey('date_format')) {
      context.handle(
        _dateFormatMeta,
        dateFormat.isAcceptableOrUnknown(data['date_format']!, _dateFormatMeta),
      );
    } else if (isInserting) {
      context.missing(_dateFormatMeta);
    }
    if (data.containsKey('timezone')) {
      context.handle(
        _timezoneMeta,
        timezone.isAcceptableOrUnknown(data['timezone']!, _timezoneMeta),
      );
    } else if (isInserting) {
      context.missing(_timezoneMeta);
    }
    if (data.containsKey('month_start_day')) {
      context.handle(
        _monthStartDayMeta,
        monthStartDay.isAcceptableOrUnknown(
          data['month_start_day']!,
          _monthStartDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_monthStartDayMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {familyId};
  @override
  FamilySettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FamilySettingsRow(
      familyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}family_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      dateFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_format'],
      )!,
      timezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone'],
      )!,
      monthStartDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_start_day'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $FamilySettingsTableTable createAlias(String alias) {
    return $FamilySettingsTableTable(attachedDatabase, alias);
  }
}

class FamilySettingsRow extends DataClass
    implements Insertable<FamilySettingsRow> {
  final String familyId;
  final String name;
  final String currency;
  final String locale;
  final String dateFormat;
  final String timezone;
  final int monthStartDay;
  final DateTime fetchedAt;
  const FamilySettingsRow({
    required this.familyId,
    required this.name,
    required this.currency,
    required this.locale,
    required this.dateFormat,
    required this.timezone,
    required this.monthStartDay,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['family_id'] = Variable<String>(familyId);
    map['name'] = Variable<String>(name);
    map['currency'] = Variable<String>(currency);
    map['locale'] = Variable<String>(locale);
    map['date_format'] = Variable<String>(dateFormat);
    map['timezone'] = Variable<String>(timezone);
    map['month_start_day'] = Variable<int>(monthStartDay);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  FamilySettingsTableCompanion toCompanion(bool nullToAbsent) {
    return FamilySettingsTableCompanion(
      familyId: Value(familyId),
      name: Value(name),
      currency: Value(currency),
      locale: Value(locale),
      dateFormat: Value(dateFormat),
      timezone: Value(timezone),
      monthStartDay: Value(monthStartDay),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory FamilySettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FamilySettingsRow(
      familyId: serializer.fromJson<String>(json['familyId']),
      name: serializer.fromJson<String>(json['name']),
      currency: serializer.fromJson<String>(json['currency']),
      locale: serializer.fromJson<String>(json['locale']),
      dateFormat: serializer.fromJson<String>(json['dateFormat']),
      timezone: serializer.fromJson<String>(json['timezone']),
      monthStartDay: serializer.fromJson<int>(json['monthStartDay']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'familyId': serializer.toJson<String>(familyId),
      'name': serializer.toJson<String>(name),
      'currency': serializer.toJson<String>(currency),
      'locale': serializer.toJson<String>(locale),
      'dateFormat': serializer.toJson<String>(dateFormat),
      'timezone': serializer.toJson<String>(timezone),
      'monthStartDay': serializer.toJson<int>(monthStartDay),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  FamilySettingsRow copyWith({
    String? familyId,
    String? name,
    String? currency,
    String? locale,
    String? dateFormat,
    String? timezone,
    int? monthStartDay,
    DateTime? fetchedAt,
  }) => FamilySettingsRow(
    familyId: familyId ?? this.familyId,
    name: name ?? this.name,
    currency: currency ?? this.currency,
    locale: locale ?? this.locale,
    dateFormat: dateFormat ?? this.dateFormat,
    timezone: timezone ?? this.timezone,
    monthStartDay: monthStartDay ?? this.monthStartDay,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  FamilySettingsRow copyWithCompanion(FamilySettingsTableCompanion data) {
    return FamilySettingsRow(
      familyId: data.familyId.present ? data.familyId.value : this.familyId,
      name: data.name.present ? data.name.value : this.name,
      currency: data.currency.present ? data.currency.value : this.currency,
      locale: data.locale.present ? data.locale.value : this.locale,
      dateFormat: data.dateFormat.present
          ? data.dateFormat.value
          : this.dateFormat,
      timezone: data.timezone.present ? data.timezone.value : this.timezone,
      monthStartDay: data.monthStartDay.present
          ? data.monthStartDay.value
          : this.monthStartDay,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FamilySettingsRow(')
          ..write('familyId: $familyId, ')
          ..write('name: $name, ')
          ..write('currency: $currency, ')
          ..write('locale: $locale, ')
          ..write('dateFormat: $dateFormat, ')
          ..write('timezone: $timezone, ')
          ..write('monthStartDay: $monthStartDay, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    familyId,
    name,
    currency,
    locale,
    dateFormat,
    timezone,
    monthStartDay,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FamilySettingsRow &&
          other.familyId == this.familyId &&
          other.name == this.name &&
          other.currency == this.currency &&
          other.locale == this.locale &&
          other.dateFormat == this.dateFormat &&
          other.timezone == this.timezone &&
          other.monthStartDay == this.monthStartDay &&
          other.fetchedAt == this.fetchedAt);
}

class FamilySettingsTableCompanion extends UpdateCompanion<FamilySettingsRow> {
  final Value<String> familyId;
  final Value<String> name;
  final Value<String> currency;
  final Value<String> locale;
  final Value<String> dateFormat;
  final Value<String> timezone;
  final Value<int> monthStartDay;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const FamilySettingsTableCompanion({
    this.familyId = const Value.absent(),
    this.name = const Value.absent(),
    this.currency = const Value.absent(),
    this.locale = const Value.absent(),
    this.dateFormat = const Value.absent(),
    this.timezone = const Value.absent(),
    this.monthStartDay = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FamilySettingsTableCompanion.insert({
    required String familyId,
    required String name,
    required String currency,
    required String locale,
    required String dateFormat,
    required String timezone,
    required int monthStartDay,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : familyId = Value(familyId),
       name = Value(name),
       currency = Value(currency),
       locale = Value(locale),
       dateFormat = Value(dateFormat),
       timezone = Value(timezone),
       monthStartDay = Value(monthStartDay),
       fetchedAt = Value(fetchedAt);
  static Insertable<FamilySettingsRow> custom({
    Expression<String>? familyId,
    Expression<String>? name,
    Expression<String>? currency,
    Expression<String>? locale,
    Expression<String>? dateFormat,
    Expression<String>? timezone,
    Expression<int>? monthStartDay,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (familyId != null) 'family_id': familyId,
      if (name != null) 'name': name,
      if (currency != null) 'currency': currency,
      if (locale != null) 'locale': locale,
      if (dateFormat != null) 'date_format': dateFormat,
      if (timezone != null) 'timezone': timezone,
      if (monthStartDay != null) 'month_start_day': monthStartDay,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FamilySettingsTableCompanion copyWith({
    Value<String>? familyId,
    Value<String>? name,
    Value<String>? currency,
    Value<String>? locale,
    Value<String>? dateFormat,
    Value<String>? timezone,
    Value<int>? monthStartDay,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return FamilySettingsTableCompanion(
      familyId: familyId ?? this.familyId,
      name: name ?? this.name,
      currency: currency ?? this.currency,
      locale: locale ?? this.locale,
      dateFormat: dateFormat ?? this.dateFormat,
      timezone: timezone ?? this.timezone,
      monthStartDay: monthStartDay ?? this.monthStartDay,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (familyId.present) {
      map['family_id'] = Variable<String>(familyId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (dateFormat.present) {
      map['date_format'] = Variable<String>(dateFormat.value);
    }
    if (timezone.present) {
      map['timezone'] = Variable<String>(timezone.value);
    }
    if (monthStartDay.present) {
      map['month_start_day'] = Variable<int>(monthStartDay.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FamilySettingsTableCompanion(')
          ..write('familyId: $familyId, ')
          ..write('name: $name, ')
          ..write('currency: $currency, ')
          ..write('locale: $locale, ')
          ..write('dateFormat: $dateFormat, ')
          ..write('timezone: $timezone, ')
          ..write('monthStartDay: $monthStartDay, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountsTableTable extends AccountsTable
    with TableInfo<$AccountsTableTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTableTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _accountTypeMeta = const VerificationMeta(
    'accountType',
  );
  @override
  late final GeneratedColumn<String> accountType = GeneratedColumn<String>(
    'account_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtypeMeta = const VerificationMeta(
    'subtype',
  );
  @override
  late final GeneratedColumn<String> subtype = GeneratedColumn<String>(
    'subtype',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _classificationMeta = const VerificationMeta(
    'classification',
  );
  @override
  late final GeneratedColumn<String> classification = GeneratedColumn<String>(
    'classification',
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
  static const VerificationMeta _balanceCentsMeta = const VerificationMeta(
    'balanceCents',
  );
  @override
  late final GeneratedColumn<int> balanceCents = GeneratedColumn<int>(
    'balance_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cashBalanceCentsMeta = const VerificationMeta(
    'cashBalanceCents',
  );
  @override
  late final GeneratedColumn<int> cashBalanceCents = GeneratedColumn<int>(
    'cash_balance_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selectedMeta = const VerificationMeta(
    'selected',
  );
  @override
  late final GeneratedColumn<bool> selected = GeneratedColumn<bool>(
    'selected',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("selected" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _goneOnServerAtMeta = const VerificationMeta(
    'goneOnServerAt',
  );
  @override
  late final GeneratedColumn<DateTime> goneOnServerAt =
      GeneratedColumn<DateTime>(
        'gone_on_server_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    accountType,
    subtype,
    currency,
    classification,
    status,
    balanceCents,
    cashBalanceCents,
    fetchedAt,
    selected,
    sortOrder,
    goneOnServerAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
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
    if (data.containsKey('account_type')) {
      context.handle(
        _accountTypeMeta,
        accountType.isAcceptableOrUnknown(
          data['account_type']!,
          _accountTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountTypeMeta);
    }
    if (data.containsKey('subtype')) {
      context.handle(
        _subtypeMeta,
        subtype.isAcceptableOrUnknown(data['subtype']!, _subtypeMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('classification')) {
      context.handle(
        _classificationMeta,
        classification.isAcceptableOrUnknown(
          data['classification']!,
          _classificationMeta,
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
    if (data.containsKey('balance_cents')) {
      context.handle(
        _balanceCentsMeta,
        balanceCents.isAcceptableOrUnknown(
          data['balance_cents']!,
          _balanceCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_balanceCentsMeta);
    }
    if (data.containsKey('cash_balance_cents')) {
      context.handle(
        _cashBalanceCentsMeta,
        cashBalanceCents.isAcceptableOrUnknown(
          data['cash_balance_cents']!,
          _cashBalanceCentsMeta,
        ),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    if (data.containsKey('selected')) {
      context.handle(
        _selectedMeta,
        selected.isAcceptableOrUnknown(data['selected']!, _selectedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('gone_on_server_at')) {
      context.handle(
        _goneOnServerAtMeta,
        goneOnServerAt.isAcceptableOrUnknown(
          data['gone_on_server_at']!,
          _goneOnServerAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      accountType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_type'],
      )!,
      subtype: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtype'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      classification: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}classification'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      balanceCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_cents'],
      )!,
      cashBalanceCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cash_balance_cents'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      selected: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}selected'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      goneOnServerAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}gone_on_server_at'],
      ),
    );
  }

  @override
  $AccountsTableTable createAlias(String alias) {
    return $AccountsTableTable(attachedDatabase, alias);
  }
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String name;
  final String accountType;
  final String? subtype;
  final String currency;
  final String? classification;
  final String status;

  /// Minor units of [currency] (cents for EUR). Never a double.
  final int balanceCents;
  final int? cashBalanceCents;
  final DateTime fetchedAt;

  /// Shown on the home screen. Local to this phone.
  final bool selected;

  /// Position among the selected accounts. Local to this phone.
  final int sortOrder;

  /// Set when the server stopped listing the account (deleted or disabled).
  /// The row stays, so later entries that point at it keep making sense.
  final DateTime? goneOnServerAt;
  const AccountRow({
    required this.id,
    required this.name,
    required this.accountType,
    this.subtype,
    required this.currency,
    this.classification,
    required this.status,
    required this.balanceCents,
    this.cashBalanceCents,
    required this.fetchedAt,
    required this.selected,
    required this.sortOrder,
    this.goneOnServerAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['account_type'] = Variable<String>(accountType);
    if (!nullToAbsent || subtype != null) {
      map['subtype'] = Variable<String>(subtype);
    }
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || classification != null) {
      map['classification'] = Variable<String>(classification);
    }
    map['status'] = Variable<String>(status);
    map['balance_cents'] = Variable<int>(balanceCents);
    if (!nullToAbsent || cashBalanceCents != null) {
      map['cash_balance_cents'] = Variable<int>(cashBalanceCents);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    map['selected'] = Variable<bool>(selected);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || goneOnServerAt != null) {
      map['gone_on_server_at'] = Variable<DateTime>(goneOnServerAt);
    }
    return map;
  }

  AccountsTableCompanion toCompanion(bool nullToAbsent) {
    return AccountsTableCompanion(
      id: Value(id),
      name: Value(name),
      accountType: Value(accountType),
      subtype: subtype == null && nullToAbsent
          ? const Value.absent()
          : Value(subtype),
      currency: Value(currency),
      classification: classification == null && nullToAbsent
          ? const Value.absent()
          : Value(classification),
      status: Value(status),
      balanceCents: Value(balanceCents),
      cashBalanceCents: cashBalanceCents == null && nullToAbsent
          ? const Value.absent()
          : Value(cashBalanceCents),
      fetchedAt: Value(fetchedAt),
      selected: Value(selected),
      sortOrder: Value(sortOrder),
      goneOnServerAt: goneOnServerAt == null && nullToAbsent
          ? const Value.absent()
          : Value(goneOnServerAt),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      accountType: serializer.fromJson<String>(json['accountType']),
      subtype: serializer.fromJson<String?>(json['subtype']),
      currency: serializer.fromJson<String>(json['currency']),
      classification: serializer.fromJson<String?>(json['classification']),
      status: serializer.fromJson<String>(json['status']),
      balanceCents: serializer.fromJson<int>(json['balanceCents']),
      cashBalanceCents: serializer.fromJson<int?>(json['cashBalanceCents']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      selected: serializer.fromJson<bool>(json['selected']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      goneOnServerAt: serializer.fromJson<DateTime?>(json['goneOnServerAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'accountType': serializer.toJson<String>(accountType),
      'subtype': serializer.toJson<String?>(subtype),
      'currency': serializer.toJson<String>(currency),
      'classification': serializer.toJson<String?>(classification),
      'status': serializer.toJson<String>(status),
      'balanceCents': serializer.toJson<int>(balanceCents),
      'cashBalanceCents': serializer.toJson<int?>(cashBalanceCents),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'selected': serializer.toJson<bool>(selected),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'goneOnServerAt': serializer.toJson<DateTime?>(goneOnServerAt),
    };
  }

  AccountRow copyWith({
    String? id,
    String? name,
    String? accountType,
    Value<String?> subtype = const Value.absent(),
    String? currency,
    Value<String?> classification = const Value.absent(),
    String? status,
    int? balanceCents,
    Value<int?> cashBalanceCents = const Value.absent(),
    DateTime? fetchedAt,
    bool? selected,
    int? sortOrder,
    Value<DateTime?> goneOnServerAt = const Value.absent(),
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    accountType: accountType ?? this.accountType,
    subtype: subtype.present ? subtype.value : this.subtype,
    currency: currency ?? this.currency,
    classification: classification.present
        ? classification.value
        : this.classification,
    status: status ?? this.status,
    balanceCents: balanceCents ?? this.balanceCents,
    cashBalanceCents: cashBalanceCents.present
        ? cashBalanceCents.value
        : this.cashBalanceCents,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    selected: selected ?? this.selected,
    sortOrder: sortOrder ?? this.sortOrder,
    goneOnServerAt: goneOnServerAt.present
        ? goneOnServerAt.value
        : this.goneOnServerAt,
  );
  AccountRow copyWithCompanion(AccountsTableCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      accountType: data.accountType.present
          ? data.accountType.value
          : this.accountType,
      subtype: data.subtype.present ? data.subtype.value : this.subtype,
      currency: data.currency.present ? data.currency.value : this.currency,
      classification: data.classification.present
          ? data.classification.value
          : this.classification,
      status: data.status.present ? data.status.value : this.status,
      balanceCents: data.balanceCents.present
          ? data.balanceCents.value
          : this.balanceCents,
      cashBalanceCents: data.cashBalanceCents.present
          ? data.cashBalanceCents.value
          : this.cashBalanceCents,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      selected: data.selected.present ? data.selected.value : this.selected,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      goneOnServerAt: data.goneOnServerAt.present
          ? data.goneOnServerAt.value
          : this.goneOnServerAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('accountType: $accountType, ')
          ..write('subtype: $subtype, ')
          ..write('currency: $currency, ')
          ..write('classification: $classification, ')
          ..write('status: $status, ')
          ..write('balanceCents: $balanceCents, ')
          ..write('cashBalanceCents: $cashBalanceCents, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('selected: $selected, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('goneOnServerAt: $goneOnServerAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    accountType,
    subtype,
    currency,
    classification,
    status,
    balanceCents,
    cashBalanceCents,
    fetchedAt,
    selected,
    sortOrder,
    goneOnServerAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.accountType == this.accountType &&
          other.subtype == this.subtype &&
          other.currency == this.currency &&
          other.classification == this.classification &&
          other.status == this.status &&
          other.balanceCents == this.balanceCents &&
          other.cashBalanceCents == this.cashBalanceCents &&
          other.fetchedAt == this.fetchedAt &&
          other.selected == this.selected &&
          other.sortOrder == this.sortOrder &&
          other.goneOnServerAt == this.goneOnServerAt);
}

class AccountsTableCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> accountType;
  final Value<String?> subtype;
  final Value<String> currency;
  final Value<String?> classification;
  final Value<String> status;
  final Value<int> balanceCents;
  final Value<int?> cashBalanceCents;
  final Value<DateTime> fetchedAt;
  final Value<bool> selected;
  final Value<int> sortOrder;
  final Value<DateTime?> goneOnServerAt;
  final Value<int> rowid;
  const AccountsTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.accountType = const Value.absent(),
    this.subtype = const Value.absent(),
    this.currency = const Value.absent(),
    this.classification = const Value.absent(),
    this.status = const Value.absent(),
    this.balanceCents = const Value.absent(),
    this.cashBalanceCents = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.selected = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsTableCompanion.insert({
    required String id,
    required String name,
    required String accountType,
    this.subtype = const Value.absent(),
    required String currency,
    this.classification = const Value.absent(),
    required String status,
    required int balanceCents,
    this.cashBalanceCents = const Value.absent(),
    required DateTime fetchedAt,
    this.selected = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       accountType = Value(accountType),
       currency = Value(currency),
       status = Value(status),
       balanceCents = Value(balanceCents),
       fetchedAt = Value(fetchedAt);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? accountType,
    Expression<String>? subtype,
    Expression<String>? currency,
    Expression<String>? classification,
    Expression<String>? status,
    Expression<int>? balanceCents,
    Expression<int>? cashBalanceCents,
    Expression<DateTime>? fetchedAt,
    Expression<bool>? selected,
    Expression<int>? sortOrder,
    Expression<DateTime>? goneOnServerAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (accountType != null) 'account_type': accountType,
      if (subtype != null) 'subtype': subtype,
      if (currency != null) 'currency': currency,
      if (classification != null) 'classification': classification,
      if (status != null) 'status': status,
      if (balanceCents != null) 'balance_cents': balanceCents,
      if (cashBalanceCents != null) 'cash_balance_cents': cashBalanceCents,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (selected != null) 'selected': selected,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (goneOnServerAt != null) 'gone_on_server_at': goneOnServerAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? accountType,
    Value<String?>? subtype,
    Value<String>? currency,
    Value<String?>? classification,
    Value<String>? status,
    Value<int>? balanceCents,
    Value<int?>? cashBalanceCents,
    Value<DateTime>? fetchedAt,
    Value<bool>? selected,
    Value<int>? sortOrder,
    Value<DateTime?>? goneOnServerAt,
    Value<int>? rowid,
  }) {
    return AccountsTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      accountType: accountType ?? this.accountType,
      subtype: subtype ?? this.subtype,
      currency: currency ?? this.currency,
      classification: classification ?? this.classification,
      status: status ?? this.status,
      balanceCents: balanceCents ?? this.balanceCents,
      cashBalanceCents: cashBalanceCents ?? this.cashBalanceCents,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      selected: selected ?? this.selected,
      sortOrder: sortOrder ?? this.sortOrder,
      goneOnServerAt: goneOnServerAt ?? this.goneOnServerAt,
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
    if (accountType.present) {
      map['account_type'] = Variable<String>(accountType.value);
    }
    if (subtype.present) {
      map['subtype'] = Variable<String>(subtype.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (classification.present) {
      map['classification'] = Variable<String>(classification.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (balanceCents.present) {
      map['balance_cents'] = Variable<int>(balanceCents.value);
    }
    if (cashBalanceCents.present) {
      map['cash_balance_cents'] = Variable<int>(cashBalanceCents.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (selected.present) {
      map['selected'] = Variable<bool>(selected.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (goneOnServerAt.present) {
      map['gone_on_server_at'] = Variable<DateTime>(goneOnServerAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('accountType: $accountType, ')
          ..write('subtype: $subtype, ')
          ..write('currency: $currency, ')
          ..write('classification: $classification, ')
          ..write('status: $status, ')
          ..write('balanceCents: $balanceCents, ')
          ..write('cashBalanceCents: $cashBalanceCents, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('selected: $selected, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('goneOnServerAt: $goneOnServerAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SettingsTableTable settingsTable = $SettingsTableTable(this);
  late final $FamilySettingsTableTable familySettingsTable =
      $FamilySettingsTableTable(this);
  late final $AccountsTableTable accountsTable = $AccountsTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    settingsTable,
    familySettingsTable,
    accountsTable,
  ];
}

typedef $$SettingsTableTableCreateCompanionBuilder =
    SettingsTableCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsTableTableUpdateCompanionBuilder =
    SettingsTableCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableAnnotationComposer({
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

class $$SettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTableTable,
          SettingRow,
          $$SettingsTableTableFilterComposer,
          $$SettingsTableTableOrderingComposer,
          $$SettingsTableTableAnnotationComposer,
          $$SettingsTableTableCreateCompanionBuilder,
          $$SettingsTableTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTableTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableTableManager(_$AppDatabase db, $SettingsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsTableCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsTableCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTableTable, SettingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SettingsTableTable,
                    SettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTableTable,
      SettingRow,
      $$SettingsTableTableFilterComposer,
      $$SettingsTableTableOrderingComposer,
      $$SettingsTableTableAnnotationComposer,
      $$SettingsTableTableCreateCompanionBuilder,
      $$SettingsTableTableUpdateCompanionBuilder,
      (
        SettingRow,
        BaseReferences<_$AppDatabase, $SettingsTableTable, SettingRow>,
      ),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$FamilySettingsTableTableCreateCompanionBuilder =
    FamilySettingsTableCompanion Function({
      required String familyId,
      required String name,
      required String currency,
      required String locale,
      required String dateFormat,
      required String timezone,
      required int monthStartDay,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$FamilySettingsTableTableUpdateCompanionBuilder =
    FamilySettingsTableCompanion Function({
      Value<String> familyId,
      Value<String> name,
      Value<String> currency,
      Value<String> locale,
      Value<String> dateFormat,
      Value<String> timezone,
      Value<int> monthStartDay,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$FamilySettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $FamilySettingsTableTable> {
  $$FamilySettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get familyId => $composableBuilder(
    column: $table.familyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateFormat => $composableBuilder(
    column: $table.dateFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthStartDay => $composableBuilder(
    column: $table.monthStartDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FamilySettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FamilySettingsTableTable> {
  $$FamilySettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get familyId => $composableBuilder(
    column: $table.familyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateFormat => $composableBuilder(
    column: $table.dateFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthStartDay => $composableBuilder(
    column: $table.monthStartDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FamilySettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FamilySettingsTableTable> {
  $$FamilySettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get familyId =>
      $composableBuilder(column: $table.familyId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<String> get dateFormat => $composableBuilder(
    column: $table.dateFormat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezone =>
      $composableBuilder(column: $table.timezone, builder: (column) => column);

  GeneratedColumn<int> get monthStartDay => $composableBuilder(
    column: $table.monthStartDay,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$FamilySettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FamilySettingsTableTable,
          FamilySettingsRow,
          $$FamilySettingsTableTableFilterComposer,
          $$FamilySettingsTableTableOrderingComposer,
          $$FamilySettingsTableTableAnnotationComposer,
          $$FamilySettingsTableTableCreateCompanionBuilder,
          $$FamilySettingsTableTableUpdateCompanionBuilder,
          (
            FamilySettingsRow,
            BaseReferences<
              _$AppDatabase,
              $FamilySettingsTableTable,
              FamilySettingsRow
            >,
          ),
          FamilySettingsRow,
          PrefetchHooks Function()
        > {
  $$FamilySettingsTableTableTableManager(
    _$AppDatabase db,
    $FamilySettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FamilySettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FamilySettingsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$FamilySettingsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> familyId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<String> dateFormat = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<int> monthStartDay = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FamilySettingsTableCompanion(
                familyId: familyId,
                name: name,
                currency: currency,
                locale: locale,
                dateFormat: dateFormat,
                timezone: timezone,
                monthStartDay: monthStartDay,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String familyId,
                required String name,
                required String currency,
                required String locale,
                required String dateFormat,
                required String timezone,
                required int monthStartDay,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => FamilySettingsTableCompanion.insert(
                familyId: familyId,
                name: name,
                currency: currency,
                locale: locale,
                dateFormat: dateFormat,
                timezone: timezone,
                monthStartDay: monthStartDay,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FamilySettingsTableTable, FamilySettingsRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $FamilySettingsTableTable,
                    FamilySettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FamilySettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FamilySettingsTableTable,
      FamilySettingsRow,
      $$FamilySettingsTableTableFilterComposer,
      $$FamilySettingsTableTableOrderingComposer,
      $$FamilySettingsTableTableAnnotationComposer,
      $$FamilySettingsTableTableCreateCompanionBuilder,
      $$FamilySettingsTableTableUpdateCompanionBuilder,
      (
        FamilySettingsRow,
        BaseReferences<
          _$AppDatabase,
          $FamilySettingsTableTable,
          FamilySettingsRow
        >,
      ),
      FamilySettingsRow,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableTableCreateCompanionBuilder =
    AccountsTableCompanion Function({
      required String id,
      required String name,
      required String accountType,
      Value<String?> subtype,
      required String currency,
      Value<String?> classification,
      required String status,
      required int balanceCents,
      Value<int?> cashBalanceCents,
      required DateTime fetchedAt,
      Value<bool> selected,
      Value<int> sortOrder,
      Value<DateTime?> goneOnServerAt,
      Value<int> rowid,
    });
typedef $$AccountsTableTableUpdateCompanionBuilder =
    AccountsTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> accountType,
      Value<String?> subtype,
      Value<String> currency,
      Value<String?> classification,
      Value<String> status,
      Value<int> balanceCents,
      Value<int?> cashBalanceCents,
      Value<DateTime> fetchedAt,
      Value<bool> selected,
      Value<int> sortOrder,
      Value<DateTime?> goneOnServerAt,
      Value<int> rowid,
    });

class $$AccountsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTableTable> {
  $$AccountsTableTableFilterComposer({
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

  ColumnFilters<String> get accountType => $composableBuilder(
    column: $table.accountType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtype => $composableBuilder(
    column: $table.subtype,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get classification => $composableBuilder(
    column: $table.classification,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balanceCents => $composableBuilder(
    column: $table.balanceCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cashBalanceCents => $composableBuilder(
    column: $table.cashBalanceCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get selected => $composableBuilder(
    column: $table.selected,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTableTable> {
  $$AccountsTableTableOrderingComposer({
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

  ColumnOrderings<String> get accountType => $composableBuilder(
    column: $table.accountType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtype => $composableBuilder(
    column: $table.subtype,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get classification => $composableBuilder(
    column: $table.classification,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balanceCents => $composableBuilder(
    column: $table.balanceCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cashBalanceCents => $composableBuilder(
    column: $table.cashBalanceCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get selected => $composableBuilder(
    column: $table.selected,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTableTable> {
  $$AccountsTableTableAnnotationComposer({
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

  GeneratedColumn<String> get accountType => $composableBuilder(
    column: $table.accountType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subtype =>
      $composableBuilder(column: $table.subtype, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get classification => $composableBuilder(
    column: $table.classification,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get balanceCents => $composableBuilder(
    column: $table.balanceCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cashBalanceCents => $composableBuilder(
    column: $table.cashBalanceCents,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<bool> get selected =>
      $composableBuilder(column: $table.selected, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => column,
  );
}

class $$AccountsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTableTable,
          AccountRow,
          $$AccountsTableTableFilterComposer,
          $$AccountsTableTableOrderingComposer,
          $$AccountsTableTableAnnotationComposer,
          $$AccountsTableTableCreateCompanionBuilder,
          $$AccountsTableTableUpdateCompanionBuilder,
          (
            AccountRow,
            BaseReferences<_$AppDatabase, $AccountsTableTable, AccountRow>,
          ),
          AccountRow,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableTableManager(_$AppDatabase db, $AccountsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> accountType = const Value.absent(),
                Value<String?> subtype = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String?> classification = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> balanceCents = const Value.absent(),
                Value<int?> cashBalanceCents = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<bool> selected = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsTableCompanion(
                id: id,
                name: name,
                accountType: accountType,
                subtype: subtype,
                currency: currency,
                classification: classification,
                status: status,
                balanceCents: balanceCents,
                cashBalanceCents: cashBalanceCents,
                fetchedAt: fetchedAt,
                selected: selected,
                sortOrder: sortOrder,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String accountType,
                Value<String?> subtype = const Value.absent(),
                required String currency,
                Value<String?> classification = const Value.absent(),
                required String status,
                required int balanceCents,
                Value<int?> cashBalanceCents = const Value.absent(),
                required DateTime fetchedAt,
                Value<bool> selected = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsTableCompanion.insert(
                id: id,
                name: name,
                accountType: accountType,
                subtype: subtype,
                currency: currency,
                classification: classification,
                status: status,
                balanceCents: balanceCents,
                cashBalanceCents: cashBalanceCents,
                fetchedAt: fetchedAt,
                selected: selected,
                sortOrder: sortOrder,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTableTable, AccountRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AccountsTableTable,
                    AccountRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTableTable,
      AccountRow,
      $$AccountsTableTableFilterComposer,
      $$AccountsTableTableOrderingComposer,
      $$AccountsTableTableAnnotationComposer,
      $$AccountsTableTableCreateCompanionBuilder,
      $$AccountsTableTableUpdateCompanionBuilder,
      (
        AccountRow,
        BaseReferences<_$AppDatabase, $AccountsTableTable, AccountRow>,
      ),
      AccountRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SettingsTableTableTableManager get settingsTable =>
      $$SettingsTableTableTableManager(_db, _db.settingsTable);
  $$FamilySettingsTableTableTableManager get familySettingsTable =>
      $$FamilySettingsTableTableTableManager(_db, _db.familySettingsTable);
  $$AccountsTableTableTableManager get accountsTable =>
      $$AccountsTableTableTableManager(_db, _db.accountsTable);
}
