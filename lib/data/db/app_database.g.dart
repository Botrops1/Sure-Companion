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
  static const VerificationMeta _showOnHomeMeta = const VerificationMeta(
    'showOnHome',
  );
  @override
  late final GeneratedColumn<bool> showOnHome = GeneratedColumn<bool>(
    'show_on_home',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_on_home" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
    showOnHome,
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
    if (data.containsKey('show_on_home')) {
      context.handle(
        _showOnHomeMeta,
        showOnHome.isAcceptableOrUnknown(
          data['show_on_home']!,
          _showOnHomeMeta,
        ),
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
      showOnHome: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_on_home'],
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

  /// Added to the app: the entry form, transfers, shortcuts and the history
  /// filter offer it, and its entries are downloaded. Local to this phone.
  final bool selected;

  /// Also listed on the home screen (issue #42). Only meaningful while
  /// [selected] is true. Local to this phone.
  final bool showOnHome;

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
    required this.showOnHome,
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
    map['show_on_home'] = Variable<bool>(showOnHome);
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
      showOnHome: Value(showOnHome),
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
      showOnHome: serializer.fromJson<bool>(json['showOnHome']),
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
      'showOnHome': serializer.toJson<bool>(showOnHome),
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
    bool? showOnHome,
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
    showOnHome: showOnHome ?? this.showOnHome,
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
      showOnHome: data.showOnHome.present
          ? data.showOnHome.value
          : this.showOnHome,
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
          ..write('showOnHome: $showOnHome, ')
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
    showOnHome,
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
          other.showOnHome == this.showOnHome &&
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
  final Value<bool> showOnHome;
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
    this.showOnHome = const Value.absent(),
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
    this.showOnHome = const Value.absent(),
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
    Expression<bool>? showOnHome,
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
      if (showOnHome != null) 'show_on_home': showOnHome,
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
    Value<bool>? showOnHome,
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
      showOnHome: showOnHome ?? this.showOnHome,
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
    if (showOnHome.present) {
      map['show_on_home'] = Variable<bool>(showOnHome.value);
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
          ..write('showOnHome: $showOnHome, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('goneOnServerAt: $goneOnServerAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTableTable extends CategoriesTable
    with TableInfo<$CategoriesTableTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTableTable(this.attachedDatabase, [this._alias]);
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
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentNameMeta = const VerificationMeta(
    'parentName',
  );
  @override
  late final GeneratedColumn<String> parentName = GeneratedColumn<String>(
    'parent_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
    color,
    icon,
    parentId,
    parentName,
    fetchedAt,
    goneOnServerAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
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
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('parent_name')) {
      context.handle(
        _parentNameMeta,
        parentName.isAcceptableOrUnknown(data['parent_name']!, _parentNameMeta),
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
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      parentName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_name'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      goneOnServerAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}gone_on_server_at'],
      ),
    );
  }

  @override
  $CategoriesTableTable createAlias(String alias) {
    return $CategoriesTableTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String name;

  /// Hex such as `#e99537`. Shown from M6 on.
  final String? color;

  /// A Lucide icon name such as `shopping-cart`. Shown from M6 on.
  final String? icon;
  final String? parentId;
  final String? parentName;
  final DateTime fetchedAt;

  /// Set when the server stopped listing the category.
  final DateTime? goneOnServerAt;
  const CategoryRow({
    required this.id,
    required this.name,
    this.color,
    this.icon,
    this.parentId,
    this.parentName,
    required this.fetchedAt,
    this.goneOnServerAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    if (!nullToAbsent || parentName != null) {
      map['parent_name'] = Variable<String>(parentName);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || goneOnServerAt != null) {
      map['gone_on_server_at'] = Variable<DateTime>(goneOnServerAt);
    }
    return map;
  }

  CategoriesTableCompanion toCompanion(bool nullToAbsent) {
    return CategoriesTableCompanion(
      id: Value(id),
      name: Value(name),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      parentName: parentName == null && nullToAbsent
          ? const Value.absent()
          : Value(parentName),
      fetchedAt: Value(fetchedAt),
      goneOnServerAt: goneOnServerAt == null && nullToAbsent
          ? const Value.absent()
          : Value(goneOnServerAt),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String?>(json['color']),
      icon: serializer.fromJson<String?>(json['icon']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      parentName: serializer.fromJson<String?>(json['parentName']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      goneOnServerAt: serializer.fromJson<DateTime?>(json['goneOnServerAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String?>(color),
      'icon': serializer.toJson<String?>(icon),
      'parentId': serializer.toJson<String?>(parentId),
      'parentName': serializer.toJson<String?>(parentName),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'goneOnServerAt': serializer.toJson<DateTime?>(goneOnServerAt),
    };
  }

  CategoryRow copyWith({
    String? id,
    String? name,
    Value<String?> color = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> parentId = const Value.absent(),
    Value<String?> parentName = const Value.absent(),
    DateTime? fetchedAt,
    Value<DateTime?> goneOnServerAt = const Value.absent(),
  }) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color.present ? color.value : this.color,
    icon: icon.present ? icon.value : this.icon,
    parentId: parentId.present ? parentId.value : this.parentId,
    parentName: parentName.present ? parentName.value : this.parentName,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    goneOnServerAt: goneOnServerAt.present
        ? goneOnServerAt.value
        : this.goneOnServerAt,
  );
  CategoryRow copyWithCompanion(CategoriesTableCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      icon: data.icon.present ? data.icon.value : this.icon,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      parentName: data.parentName.present
          ? data.parentName.value
          : this.parentName,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      goneOnServerAt: data.goneOnServerAt.present
          ? data.goneOnServerAt.value
          : this.goneOnServerAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('icon: $icon, ')
          ..write('parentId: $parentId, ')
          ..write('parentName: $parentName, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('goneOnServerAt: $goneOnServerAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    color,
    icon,
    parentId,
    parentName,
    fetchedAt,
    goneOnServerAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.icon == this.icon &&
          other.parentId == this.parentId &&
          other.parentName == this.parentName &&
          other.fetchedAt == this.fetchedAt &&
          other.goneOnServerAt == this.goneOnServerAt);
}

class CategoriesTableCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> color;
  final Value<String?> icon;
  final Value<String?> parentId;
  final Value<String?> parentName;
  final Value<DateTime> fetchedAt;
  final Value<DateTime?> goneOnServerAt;
  final Value<int> rowid;
  const CategoriesTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.icon = const Value.absent(),
    this.parentId = const Value.absent(),
    this.parentName = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesTableCompanion.insert({
    required String id,
    required String name,
    this.color = const Value.absent(),
    this.icon = const Value.absent(),
    this.parentId = const Value.absent(),
    this.parentName = const Value.absent(),
    required DateTime fetchedAt,
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       fetchedAt = Value(fetchedAt);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<String>? icon,
    Expression<String>? parentId,
    Expression<String>? parentName,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? goneOnServerAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (icon != null) 'icon': icon,
      if (parentId != null) 'parent_id': parentId,
      if (parentName != null) 'parent_name': parentName,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (goneOnServerAt != null) 'gone_on_server_at': goneOnServerAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? color,
    Value<String?>? icon,
    Value<String?>? parentId,
    Value<String?>? parentName,
    Value<DateTime>? fetchedAt,
    Value<DateTime?>? goneOnServerAt,
    Value<int>? rowid,
  }) {
    return CategoriesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      parentId: parentId ?? this.parentId,
      parentName: parentName ?? this.parentName,
      fetchedAt: fetchedAt ?? this.fetchedAt,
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
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (parentName.present) {
      map['parent_name'] = Variable<String>(parentName.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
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
    return (StringBuffer('CategoriesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('icon: $icon, ')
          ..write('parentId: $parentId, ')
          ..write('parentName: $parentName, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('goneOnServerAt: $goneOnServerAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntriesTableTable extends EntriesTable
    with TableInfo<$EntriesTableTable, EntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntriesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transferGroupIdMeta = const VerificationMeta(
    'transferGroupId',
  );
  @override
  late final GeneratedColumn<String> transferGroupId = GeneratedColumn<String>(
    'transfer_group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _merchantIdMeta = const VerificationMeta(
    'merchantId',
  );
  @override
  late final GeneratedColumn<String> merchantId = GeneratedColumn<String>(
    'merchant_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newMerchantNameMeta = const VerificationMeta(
    'newMerchantName',
  );
  @override
  late final GeneratedColumn<String> newMerchantName = GeneratedColumn<String>(
    'new_merchant_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagIdsMeta = const VerificationMeta('tagIds');
  @override
  late final GeneratedColumn<String> tagIds = GeneratedColumn<String>(
    'tag_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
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
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptMeta = const VerificationMeta(
    'attempt',
  );
  @override
  late final GeneratedColumn<String> attempt = GeneratedColumn<String>(
    'attempt',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _attemptedAccountIdMeta =
      const VerificationMeta('attemptedAccountId');
  @override
  late final GeneratedColumn<String> attemptedAccountId =
      GeneratedColumn<String>(
        'attempted_account_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _baseSnapshotMeta = const VerificationMeta(
    'baseSnapshot',
  );
  @override
  late final GeneratedColumn<String> baseSnapshot = GeneratedColumn<String>(
    'base_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unsyncedSinceMeta = const VerificationMeta(
    'unsyncedSince',
  );
  @override
  late final GeneratedColumn<DateTime> unsyncedSince =
      GeneratedColumn<DateTime>(
        'unsynced_since',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastAttemptAtMeta = const VerificationMeta(
    'lastAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAttemptAt =
      GeneratedColumn<DateTime>(
        'last_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextAttemptAt =
      GeneratedColumn<DateTime>(
        'next_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readOnlyReasonMeta = const VerificationMeta(
    'readOnlyReason',
  );
  @override
  late final GeneratedColumn<String> readOnlyReason = GeneratedColumn<String>(
    'read_only_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _splitLinesMeta = const VerificationMeta(
    'splitLines',
  );
  @override
  late final GeneratedColumn<String> splitLines = GeneratedColumn<String>(
    'split_lines',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _splitSentMeta = const VerificationMeta(
    'splitSent',
  );
  @override
  late final GeneratedColumn<bool> splitSent = GeneratedColumn<bool>(
    'split_sent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("split_sent" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _excludedMeta = const VerificationMeta(
    'excluded',
  );
  @override
  late final GeneratedColumn<bool> excluded = GeneratedColumn<bool>(
    'excluded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("excluded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    localId,
    serverId,
    externalId,
    type,
    transferGroupId,
    accountId,
    amountCents,
    currency,
    date,
    categoryId,
    merchantId,
    newMerchantName,
    tagIds,
    name,
    notes,
    origin,
    syncState,
    attempt,
    attemptedAccountId,
    baseSnapshot,
    unsyncedSince,
    attemptCount,
    lastAttemptAt,
    nextAttemptAt,
    lastError,
    readOnlyReason,
    splitLines,
    splitSent,
    kind,
    excluded,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('transfer_group_id')) {
      context.handle(
        _transferGroupIdMeta,
        transferGroupId.isAcceptableOrUnknown(
          data['transfer_group_id']!,
          _transferGroupIdMeta,
        ),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('merchant_id')) {
      context.handle(
        _merchantIdMeta,
        merchantId.isAcceptableOrUnknown(data['merchant_id']!, _merchantIdMeta),
      );
    }
    if (data.containsKey('new_merchant_name')) {
      context.handle(
        _newMerchantNameMeta,
        newMerchantName.isAcceptableOrUnknown(
          data['new_merchant_name']!,
          _newMerchantNameMeta,
        ),
      );
    }
    if (data.containsKey('tag_ids')) {
      context.handle(
        _tagIdsMeta,
        tagIds.isAcceptableOrUnknown(data['tag_ids']!, _tagIdsMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    } else if (isInserting) {
      context.missing(_syncStateMeta);
    }
    if (data.containsKey('attempt')) {
      context.handle(
        _attemptMeta,
        attempt.isAcceptableOrUnknown(data['attempt']!, _attemptMeta),
      );
    }
    if (data.containsKey('attempted_account_id')) {
      context.handle(
        _attemptedAccountIdMeta,
        attemptedAccountId.isAcceptableOrUnknown(
          data['attempted_account_id']!,
          _attemptedAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('base_snapshot')) {
      context.handle(
        _baseSnapshotMeta,
        baseSnapshot.isAcceptableOrUnknown(
          data['base_snapshot']!,
          _baseSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('unsynced_since')) {
      context.handle(
        _unsyncedSinceMeta,
        unsyncedSince.isAcceptableOrUnknown(
          data['unsynced_since']!,
          _unsyncedSinceMeta,
        ),
      );
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('last_attempt_at')) {
      context.handle(
        _lastAttemptAtMeta,
        lastAttemptAt.isAcceptableOrUnknown(
          data['last_attempt_at']!,
          _lastAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('read_only_reason')) {
      context.handle(
        _readOnlyReasonMeta,
        readOnlyReason.isAcceptableOrUnknown(
          data['read_only_reason']!,
          _readOnlyReasonMeta,
        ),
      );
    }
    if (data.containsKey('split_lines')) {
      context.handle(
        _splitLinesMeta,
        splitLines.isAcceptableOrUnknown(data['split_lines']!, _splitLinesMeta),
      );
    }
    if (data.containsKey('split_sent')) {
      context.handle(
        _splitSentMeta,
        splitSent.isAcceptableOrUnknown(data['split_sent']!, _splitSentMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('excluded')) {
      context.handle(
        _excludedMeta,
        excluded.isAcceptableOrUnknown(data['excluded']!, _excludedMeta),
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
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  EntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryRow(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      transferGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_group_id'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      merchantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_id'],
      ),
      newMerchantName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_merchant_name'],
      ),
      tagIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_ids'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      attempt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt'],
      )!,
      attemptedAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempted_account_id'],
      ),
      baseSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_snapshot'],
      ),
      unsyncedSince: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}unsynced_since'],
      ),
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      lastAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_attempt_at'],
      ),
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_attempt_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      readOnlyReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}read_only_reason'],
      ),
      splitLines: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}split_lines'],
      ),
      splitSent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}split_sent'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      ),
      excluded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}excluded'],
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
  $EntriesTableTable createAlias(String alias) {
    return $EntriesTableTable(attachedDatabase, alias);
  }
}

class EntryRow extends DataClass implements Insertable<EntryRow> {
  /// UUID made on the phone. For phone-made entries it is also the
  /// `external_id` sent to Sure.
  final String localId;

  /// Sure's transaction id, once known.
  final String? serverId;

  /// The `external_id` that creates of this entry carry, when it is not
  /// [localId]. Empty for almost every entry. Set only when a synced entry is
  /// moved to another account: that is "delete + create" and the new create
  /// needs a fresh id (plan 6.4 rule 3). Added in schema version 3.
  final String? externalId;

  /// `expense`, `income`, `transfer_out`, `transfer_in`.
  final String type;
  final String? transferGroupId;
  final String accountId;

  /// Always positive (the type says the direction). Never a double.
  final int amountCents;
  final String currency;

  /// The calendar date as `yyyy-MM-dd`. Text on purpose: a date without a time
  /// must not move with the time zone.
  final String date;
  final String? categoryId;
  final String? merchantId;

  /// A merchant the user typed that does not exist on the server yet (plan 6.2
  /// step 4, decision Q7). The sync creates it first, then writes its id to
  /// [merchantId] and clears this. Added in schema version 4.
  final String? newMerchantName;

  /// JSON list of tag ids.
  final String tagIds;

  /// Sure's visible description of the transaction (plan 5.3). This is the
  /// "note" the user types.
  final String name;
  final String? notes;

  /// `phone` or `server`.
  final String origin;

  /// `synced`, `pending_create`, `pending_update`, `pending_delete`,
  /// `needs_attention`.
  final String syncState;

  /// `none`, `in_flight`, `unknown`: did a request leave the phone, and do we
  /// know what became of it? (plan 6.4)
  final String attempt;

  /// The account used in the last create attempt. Locked while `attempt` is
  /// `unknown` (plan 6.4 rule 3).
  final String? attemptedAccountId;

  /// JSON: the server version we last saw (plan 7).
  final String? baseSnapshot;

  /// When this row first differed from the server.
  final DateTime? unsyncedSince;
  final int attemptCount;
  final DateTime? lastAttemptAt;
  final DateTime? nextAttemptAt;

  /// A short code (for example `validation_failed`), never a message with
  /// content.
  final String? lastError;

  /// `split`, `web_transfer`, ... or null.
  final String? readOnlyReason;

  /// A split made on the phone (plan 14, "Split entries"): JSON list of
  /// `{category_id, amount_cents}` lines that add up to [amountCents], two or
  /// more. Null for an entry that is not split. [categoryId] holds the first
  /// line's category, so every screen that knows only one category keeps
  /// working. After the split reached the server each line also holds the
  /// `server_id` of its part. Added in schema version 11.
  final String? splitLines;

  /// True once the server holds this split (Sure's `POST .../split` worked, or
  /// a repeat of it found the same split already there). Added in version 11.
  final bool splitSent;

  /// Sure's `kind` of a downloaded transaction (`standard`, `funds_movement`,
  /// `cc_payment`, `loan_payment`, `one_time`, `investment_contribution`), or
  /// null for an entry the server has not described yet. The monthly stats
  /// count it the way Sure's reports do (issue #106). Added in version 14.
  final String? kind;

  /// Sure's `excluded` mark: the transaction is left out of Sure's budgets and
  /// reports (also the original of a split made in the web app). Added in
  /// version 14.
  final bool excluded;
  final DateTime createdAt;
  final DateTime updatedAt;
  const EntryRow({
    required this.localId,
    this.serverId,
    this.externalId,
    required this.type,
    this.transferGroupId,
    required this.accountId,
    required this.amountCents,
    required this.currency,
    required this.date,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    required this.tagIds,
    required this.name,
    this.notes,
    required this.origin,
    required this.syncState,
    required this.attempt,
    this.attemptedAccountId,
    this.baseSnapshot,
    this.unsyncedSince,
    required this.attemptCount,
    this.lastAttemptAt,
    this.nextAttemptAt,
    this.lastError,
    this.readOnlyReason,
    this.splitLines,
    required this.splitSent,
    this.kind,
    required this.excluded,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || transferGroupId != null) {
      map['transfer_group_id'] = Variable<String>(transferGroupId);
    }
    map['account_id'] = Variable<String>(accountId);
    map['amount_cents'] = Variable<int>(amountCents);
    map['currency'] = Variable<String>(currency);
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || merchantId != null) {
      map['merchant_id'] = Variable<String>(merchantId);
    }
    if (!nullToAbsent || newMerchantName != null) {
      map['new_merchant_name'] = Variable<String>(newMerchantName);
    }
    map['tag_ids'] = Variable<String>(tagIds);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['origin'] = Variable<String>(origin);
    map['sync_state'] = Variable<String>(syncState);
    map['attempt'] = Variable<String>(attempt);
    if (!nullToAbsent || attemptedAccountId != null) {
      map['attempted_account_id'] = Variable<String>(attemptedAccountId);
    }
    if (!nullToAbsent || baseSnapshot != null) {
      map['base_snapshot'] = Variable<String>(baseSnapshot);
    }
    if (!nullToAbsent || unsyncedSince != null) {
      map['unsynced_since'] = Variable<DateTime>(unsyncedSince);
    }
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || lastAttemptAt != null) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt);
    }
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || readOnlyReason != null) {
      map['read_only_reason'] = Variable<String>(readOnlyReason);
    }
    if (!nullToAbsent || splitLines != null) {
      map['split_lines'] = Variable<String>(splitLines);
    }
    map['split_sent'] = Variable<bool>(splitSent);
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(kind);
    }
    map['excluded'] = Variable<bool>(excluded);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  EntriesTableCompanion toCompanion(bool nullToAbsent) {
    return EntriesTableCompanion(
      localId: Value(localId),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      type: Value(type),
      transferGroupId: transferGroupId == null && nullToAbsent
          ? const Value.absent()
          : Value(transferGroupId),
      accountId: Value(accountId),
      amountCents: Value(amountCents),
      currency: Value(currency),
      date: Value(date),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      merchantId: merchantId == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantId),
      newMerchantName: newMerchantName == null && nullToAbsent
          ? const Value.absent()
          : Value(newMerchantName),
      tagIds: Value(tagIds),
      name: Value(name),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      origin: Value(origin),
      syncState: Value(syncState),
      attempt: Value(attempt),
      attemptedAccountId: attemptedAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(attemptedAccountId),
      baseSnapshot: baseSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(baseSnapshot),
      unsyncedSince: unsyncedSince == null && nullToAbsent
          ? const Value.absent()
          : Value(unsyncedSince),
      attemptCount: Value(attemptCount),
      lastAttemptAt: lastAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptAt),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      readOnlyReason: readOnlyReason == null && nullToAbsent
          ? const Value.absent()
          : Value(readOnlyReason),
      splitLines: splitLines == null && nullToAbsent
          ? const Value.absent()
          : Value(splitLines),
      splitSent: Value(splitSent),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      excluded: Value(excluded),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory EntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryRow(
      localId: serializer.fromJson<String>(json['localId']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      externalId: serializer.fromJson<String?>(json['externalId']),
      type: serializer.fromJson<String>(json['type']),
      transferGroupId: serializer.fromJson<String?>(json['transferGroupId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      currency: serializer.fromJson<String>(json['currency']),
      date: serializer.fromJson<String>(json['date']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      merchantId: serializer.fromJson<String?>(json['merchantId']),
      newMerchantName: serializer.fromJson<String?>(json['newMerchantName']),
      tagIds: serializer.fromJson<String>(json['tagIds']),
      name: serializer.fromJson<String>(json['name']),
      notes: serializer.fromJson<String?>(json['notes']),
      origin: serializer.fromJson<String>(json['origin']),
      syncState: serializer.fromJson<String>(json['syncState']),
      attempt: serializer.fromJson<String>(json['attempt']),
      attemptedAccountId: serializer.fromJson<String?>(
        json['attemptedAccountId'],
      ),
      baseSnapshot: serializer.fromJson<String?>(json['baseSnapshot']),
      unsyncedSince: serializer.fromJson<DateTime?>(json['unsyncedSince']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      lastAttemptAt: serializer.fromJson<DateTime?>(json['lastAttemptAt']),
      nextAttemptAt: serializer.fromJson<DateTime?>(json['nextAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      readOnlyReason: serializer.fromJson<String?>(json['readOnlyReason']),
      splitLines: serializer.fromJson<String?>(json['splitLines']),
      splitSent: serializer.fromJson<bool>(json['splitSent']),
      kind: serializer.fromJson<String?>(json['kind']),
      excluded: serializer.fromJson<bool>(json['excluded']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'serverId': serializer.toJson<String?>(serverId),
      'externalId': serializer.toJson<String?>(externalId),
      'type': serializer.toJson<String>(type),
      'transferGroupId': serializer.toJson<String?>(transferGroupId),
      'accountId': serializer.toJson<String>(accountId),
      'amountCents': serializer.toJson<int>(amountCents),
      'currency': serializer.toJson<String>(currency),
      'date': serializer.toJson<String>(date),
      'categoryId': serializer.toJson<String?>(categoryId),
      'merchantId': serializer.toJson<String?>(merchantId),
      'newMerchantName': serializer.toJson<String?>(newMerchantName),
      'tagIds': serializer.toJson<String>(tagIds),
      'name': serializer.toJson<String>(name),
      'notes': serializer.toJson<String?>(notes),
      'origin': serializer.toJson<String>(origin),
      'syncState': serializer.toJson<String>(syncState),
      'attempt': serializer.toJson<String>(attempt),
      'attemptedAccountId': serializer.toJson<String?>(attemptedAccountId),
      'baseSnapshot': serializer.toJson<String?>(baseSnapshot),
      'unsyncedSince': serializer.toJson<DateTime?>(unsyncedSince),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'lastAttemptAt': serializer.toJson<DateTime?>(lastAttemptAt),
      'nextAttemptAt': serializer.toJson<DateTime?>(nextAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
      'readOnlyReason': serializer.toJson<String?>(readOnlyReason),
      'splitLines': serializer.toJson<String?>(splitLines),
      'splitSent': serializer.toJson<bool>(splitSent),
      'kind': serializer.toJson<String?>(kind),
      'excluded': serializer.toJson<bool>(excluded),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  EntryRow copyWith({
    String? localId,
    Value<String?> serverId = const Value.absent(),
    Value<String?> externalId = const Value.absent(),
    String? type,
    Value<String?> transferGroupId = const Value.absent(),
    String? accountId,
    int? amountCents,
    String? currency,
    String? date,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> merchantId = const Value.absent(),
    Value<String?> newMerchantName = const Value.absent(),
    String? tagIds,
    String? name,
    Value<String?> notes = const Value.absent(),
    String? origin,
    String? syncState,
    String? attempt,
    Value<String?> attemptedAccountId = const Value.absent(),
    Value<String?> baseSnapshot = const Value.absent(),
    Value<DateTime?> unsyncedSince = const Value.absent(),
    int? attemptCount,
    Value<DateTime?> lastAttemptAt = const Value.absent(),
    Value<DateTime?> nextAttemptAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    Value<String?> readOnlyReason = const Value.absent(),
    Value<String?> splitLines = const Value.absent(),
    bool? splitSent,
    Value<String?> kind = const Value.absent(),
    bool? excluded,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => EntryRow(
    localId: localId ?? this.localId,
    serverId: serverId.present ? serverId.value : this.serverId,
    externalId: externalId.present ? externalId.value : this.externalId,
    type: type ?? this.type,
    transferGroupId: transferGroupId.present
        ? transferGroupId.value
        : this.transferGroupId,
    accountId: accountId ?? this.accountId,
    amountCents: amountCents ?? this.amountCents,
    currency: currency ?? this.currency,
    date: date ?? this.date,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    merchantId: merchantId.present ? merchantId.value : this.merchantId,
    newMerchantName: newMerchantName.present
        ? newMerchantName.value
        : this.newMerchantName,
    tagIds: tagIds ?? this.tagIds,
    name: name ?? this.name,
    notes: notes.present ? notes.value : this.notes,
    origin: origin ?? this.origin,
    syncState: syncState ?? this.syncState,
    attempt: attempt ?? this.attempt,
    attemptedAccountId: attemptedAccountId.present
        ? attemptedAccountId.value
        : this.attemptedAccountId,
    baseSnapshot: baseSnapshot.present ? baseSnapshot.value : this.baseSnapshot,
    unsyncedSince: unsyncedSince.present
        ? unsyncedSince.value
        : this.unsyncedSince,
    attemptCount: attemptCount ?? this.attemptCount,
    lastAttemptAt: lastAttemptAt.present
        ? lastAttemptAt.value
        : this.lastAttemptAt,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    readOnlyReason: readOnlyReason.present
        ? readOnlyReason.value
        : this.readOnlyReason,
    splitLines: splitLines.present ? splitLines.value : this.splitLines,
    splitSent: splitSent ?? this.splitSent,
    kind: kind.present ? kind.value : this.kind,
    excluded: excluded ?? this.excluded,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  EntryRow copyWithCompanion(EntriesTableCompanion data) {
    return EntryRow(
      localId: data.localId.present ? data.localId.value : this.localId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      type: data.type.present ? data.type.value : this.type,
      transferGroupId: data.transferGroupId.present
          ? data.transferGroupId.value
          : this.transferGroupId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      currency: data.currency.present ? data.currency.value : this.currency,
      date: data.date.present ? data.date.value : this.date,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      merchantId: data.merchantId.present
          ? data.merchantId.value
          : this.merchantId,
      newMerchantName: data.newMerchantName.present
          ? data.newMerchantName.value
          : this.newMerchantName,
      tagIds: data.tagIds.present ? data.tagIds.value : this.tagIds,
      name: data.name.present ? data.name.value : this.name,
      notes: data.notes.present ? data.notes.value : this.notes,
      origin: data.origin.present ? data.origin.value : this.origin,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      attempt: data.attempt.present ? data.attempt.value : this.attempt,
      attemptedAccountId: data.attemptedAccountId.present
          ? data.attemptedAccountId.value
          : this.attemptedAccountId,
      baseSnapshot: data.baseSnapshot.present
          ? data.baseSnapshot.value
          : this.baseSnapshot,
      unsyncedSince: data.unsyncedSince.present
          ? data.unsyncedSince.value
          : this.unsyncedSince,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      lastAttemptAt: data.lastAttemptAt.present
          ? data.lastAttemptAt.value
          : this.lastAttemptAt,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      readOnlyReason: data.readOnlyReason.present
          ? data.readOnlyReason.value
          : this.readOnlyReason,
      splitLines: data.splitLines.present
          ? data.splitLines.value
          : this.splitLines,
      splitSent: data.splitSent.present ? data.splitSent.value : this.splitSent,
      kind: data.kind.present ? data.kind.value : this.kind,
      excluded: data.excluded.present ? data.excluded.value : this.excluded,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryRow(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('externalId: $externalId, ')
          ..write('type: $type, ')
          ..write('transferGroupId: $transferGroupId, ')
          ..write('accountId: $accountId, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('date: $date, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantId: $merchantId, ')
          ..write('newMerchantName: $newMerchantName, ')
          ..write('tagIds: $tagIds, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('origin: $origin, ')
          ..write('syncState: $syncState, ')
          ..write('attempt: $attempt, ')
          ..write('attemptedAccountId: $attemptedAccountId, ')
          ..write('baseSnapshot: $baseSnapshot, ')
          ..write('unsyncedSince: $unsyncedSince, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('readOnlyReason: $readOnlyReason, ')
          ..write('splitLines: $splitLines, ')
          ..write('splitSent: $splitSent, ')
          ..write('kind: $kind, ')
          ..write('excluded: $excluded, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    localId,
    serverId,
    externalId,
    type,
    transferGroupId,
    accountId,
    amountCents,
    currency,
    date,
    categoryId,
    merchantId,
    newMerchantName,
    tagIds,
    name,
    notes,
    origin,
    syncState,
    attempt,
    attemptedAccountId,
    baseSnapshot,
    unsyncedSince,
    attemptCount,
    lastAttemptAt,
    nextAttemptAt,
    lastError,
    readOnlyReason,
    splitLines,
    splitSent,
    kind,
    excluded,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryRow &&
          other.localId == this.localId &&
          other.serverId == this.serverId &&
          other.externalId == this.externalId &&
          other.type == this.type &&
          other.transferGroupId == this.transferGroupId &&
          other.accountId == this.accountId &&
          other.amountCents == this.amountCents &&
          other.currency == this.currency &&
          other.date == this.date &&
          other.categoryId == this.categoryId &&
          other.merchantId == this.merchantId &&
          other.newMerchantName == this.newMerchantName &&
          other.tagIds == this.tagIds &&
          other.name == this.name &&
          other.notes == this.notes &&
          other.origin == this.origin &&
          other.syncState == this.syncState &&
          other.attempt == this.attempt &&
          other.attemptedAccountId == this.attemptedAccountId &&
          other.baseSnapshot == this.baseSnapshot &&
          other.unsyncedSince == this.unsyncedSince &&
          other.attemptCount == this.attemptCount &&
          other.lastAttemptAt == this.lastAttemptAt &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError &&
          other.readOnlyReason == this.readOnlyReason &&
          other.splitLines == this.splitLines &&
          other.splitSent == this.splitSent &&
          other.kind == this.kind &&
          other.excluded == this.excluded &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class EntriesTableCompanion extends UpdateCompanion<EntryRow> {
  final Value<String> localId;
  final Value<String?> serverId;
  final Value<String?> externalId;
  final Value<String> type;
  final Value<String?> transferGroupId;
  final Value<String> accountId;
  final Value<int> amountCents;
  final Value<String> currency;
  final Value<String> date;
  final Value<String?> categoryId;
  final Value<String?> merchantId;
  final Value<String?> newMerchantName;
  final Value<String> tagIds;
  final Value<String> name;
  final Value<String?> notes;
  final Value<String> origin;
  final Value<String> syncState;
  final Value<String> attempt;
  final Value<String?> attemptedAccountId;
  final Value<String?> baseSnapshot;
  final Value<DateTime?> unsyncedSince;
  final Value<int> attemptCount;
  final Value<DateTime?> lastAttemptAt;
  final Value<DateTime?> nextAttemptAt;
  final Value<String?> lastError;
  final Value<String?> readOnlyReason;
  final Value<String?> splitLines;
  final Value<bool> splitSent;
  final Value<String?> kind;
  final Value<bool> excluded;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const EntriesTableCompanion({
    this.localId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.externalId = const Value.absent(),
    this.type = const Value.absent(),
    this.transferGroupId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.currency = const Value.absent(),
    this.date = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.newMerchantName = const Value.absent(),
    this.tagIds = const Value.absent(),
    this.name = const Value.absent(),
    this.notes = const Value.absent(),
    this.origin = const Value.absent(),
    this.syncState = const Value.absent(),
    this.attempt = const Value.absent(),
    this.attemptedAccountId = const Value.absent(),
    this.baseSnapshot = const Value.absent(),
    this.unsyncedSince = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.readOnlyReason = const Value.absent(),
    this.splitLines = const Value.absent(),
    this.splitSent = const Value.absent(),
    this.kind = const Value.absent(),
    this.excluded = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntriesTableCompanion.insert({
    required String localId,
    this.serverId = const Value.absent(),
    this.externalId = const Value.absent(),
    required String type,
    this.transferGroupId = const Value.absent(),
    required String accountId,
    required int amountCents,
    required String currency,
    required String date,
    this.categoryId = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.newMerchantName = const Value.absent(),
    this.tagIds = const Value.absent(),
    required String name,
    this.notes = const Value.absent(),
    required String origin,
    required String syncState,
    this.attempt = const Value.absent(),
    this.attemptedAccountId = const Value.absent(),
    this.baseSnapshot = const Value.absent(),
    this.unsyncedSince = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.readOnlyReason = const Value.absent(),
    this.splitLines = const Value.absent(),
    this.splitSent = const Value.absent(),
    this.kind = const Value.absent(),
    this.excluded = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       type = Value(type),
       accountId = Value(accountId),
       amountCents = Value(amountCents),
       currency = Value(currency),
       date = Value(date),
       name = Value(name),
       origin = Value(origin),
       syncState = Value(syncState),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<EntryRow> custom({
    Expression<String>? localId,
    Expression<String>? serverId,
    Expression<String>? externalId,
    Expression<String>? type,
    Expression<String>? transferGroupId,
    Expression<String>? accountId,
    Expression<int>? amountCents,
    Expression<String>? currency,
    Expression<String>? date,
    Expression<String>? categoryId,
    Expression<String>? merchantId,
    Expression<String>? newMerchantName,
    Expression<String>? tagIds,
    Expression<String>? name,
    Expression<String>? notes,
    Expression<String>? origin,
    Expression<String>? syncState,
    Expression<String>? attempt,
    Expression<String>? attemptedAccountId,
    Expression<String>? baseSnapshot,
    Expression<DateTime>? unsyncedSince,
    Expression<int>? attemptCount,
    Expression<DateTime>? lastAttemptAt,
    Expression<DateTime>? nextAttemptAt,
    Expression<String>? lastError,
    Expression<String>? readOnlyReason,
    Expression<String>? splitLines,
    Expression<bool>? splitSent,
    Expression<String>? kind,
    Expression<bool>? excluded,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (serverId != null) 'server_id': serverId,
      if (externalId != null) 'external_id': externalId,
      if (type != null) 'type': type,
      if (transferGroupId != null) 'transfer_group_id': transferGroupId,
      if (accountId != null) 'account_id': accountId,
      if (amountCents != null) 'amount_cents': amountCents,
      if (currency != null) 'currency': currency,
      if (date != null) 'date': date,
      if (categoryId != null) 'category_id': categoryId,
      if (merchantId != null) 'merchant_id': merchantId,
      if (newMerchantName != null) 'new_merchant_name': newMerchantName,
      if (tagIds != null) 'tag_ids': tagIds,
      if (name != null) 'name': name,
      if (notes != null) 'notes': notes,
      if (origin != null) 'origin': origin,
      if (syncState != null) 'sync_state': syncState,
      if (attempt != null) 'attempt': attempt,
      if (attemptedAccountId != null)
        'attempted_account_id': attemptedAccountId,
      if (baseSnapshot != null) 'base_snapshot': baseSnapshot,
      if (unsyncedSince != null) 'unsynced_since': unsyncedSince,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (lastAttemptAt != null) 'last_attempt_at': lastAttemptAt,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (readOnlyReason != null) 'read_only_reason': readOnlyReason,
      if (splitLines != null) 'split_lines': splitLines,
      if (splitSent != null) 'split_sent': splitSent,
      if (kind != null) 'kind': kind,
      if (excluded != null) 'excluded': excluded,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntriesTableCompanion copyWith({
    Value<String>? localId,
    Value<String?>? serverId,
    Value<String?>? externalId,
    Value<String>? type,
    Value<String?>? transferGroupId,
    Value<String>? accountId,
    Value<int>? amountCents,
    Value<String>? currency,
    Value<String>? date,
    Value<String?>? categoryId,
    Value<String?>? merchantId,
    Value<String?>? newMerchantName,
    Value<String>? tagIds,
    Value<String>? name,
    Value<String?>? notes,
    Value<String>? origin,
    Value<String>? syncState,
    Value<String>? attempt,
    Value<String?>? attemptedAccountId,
    Value<String?>? baseSnapshot,
    Value<DateTime?>? unsyncedSince,
    Value<int>? attemptCount,
    Value<DateTime?>? lastAttemptAt,
    Value<DateTime?>? nextAttemptAt,
    Value<String?>? lastError,
    Value<String?>? readOnlyReason,
    Value<String?>? splitLines,
    Value<bool>? splitSent,
    Value<String?>? kind,
    Value<bool>? excluded,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return EntriesTableCompanion(
      localId: localId ?? this.localId,
      serverId: serverId ?? this.serverId,
      externalId: externalId ?? this.externalId,
      type: type ?? this.type,
      transferGroupId: transferGroupId ?? this.transferGroupId,
      accountId: accountId ?? this.accountId,
      amountCents: amountCents ?? this.amountCents,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      categoryId: categoryId ?? this.categoryId,
      merchantId: merchantId ?? this.merchantId,
      newMerchantName: newMerchantName ?? this.newMerchantName,
      tagIds: tagIds ?? this.tagIds,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      origin: origin ?? this.origin,
      syncState: syncState ?? this.syncState,
      attempt: attempt ?? this.attempt,
      attemptedAccountId: attemptedAccountId ?? this.attemptedAccountId,
      baseSnapshot: baseSnapshot ?? this.baseSnapshot,
      unsyncedSince: unsyncedSince ?? this.unsyncedSince,
      attemptCount: attemptCount ?? this.attemptCount,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
      readOnlyReason: readOnlyReason ?? this.readOnlyReason,
      splitLines: splitLines ?? this.splitLines,
      splitSent: splitSent ?? this.splitSent,
      kind: kind ?? this.kind,
      excluded: excluded ?? this.excluded,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (transferGroupId.present) {
      map['transfer_group_id'] = Variable<String>(transferGroupId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (merchantId.present) {
      map['merchant_id'] = Variable<String>(merchantId.value);
    }
    if (newMerchantName.present) {
      map['new_merchant_name'] = Variable<String>(newMerchantName.value);
    }
    if (tagIds.present) {
      map['tag_ids'] = Variable<String>(tagIds.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (attempt.present) {
      map['attempt'] = Variable<String>(attempt.value);
    }
    if (attemptedAccountId.present) {
      map['attempted_account_id'] = Variable<String>(attemptedAccountId.value);
    }
    if (baseSnapshot.present) {
      map['base_snapshot'] = Variable<String>(baseSnapshot.value);
    }
    if (unsyncedSince.present) {
      map['unsynced_since'] = Variable<DateTime>(unsyncedSince.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (lastAttemptAt.present) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (readOnlyReason.present) {
      map['read_only_reason'] = Variable<String>(readOnlyReason.value);
    }
    if (splitLines.present) {
      map['split_lines'] = Variable<String>(splitLines.value);
    }
    if (splitSent.present) {
      map['split_sent'] = Variable<bool>(splitSent.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (excluded.present) {
      map['excluded'] = Variable<bool>(excluded.value);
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
    return (StringBuffer('EntriesTableCompanion(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('externalId: $externalId, ')
          ..write('type: $type, ')
          ..write('transferGroupId: $transferGroupId, ')
          ..write('accountId: $accountId, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('date: $date, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantId: $merchantId, ')
          ..write('newMerchantName: $newMerchantName, ')
          ..write('tagIds: $tagIds, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('origin: $origin, ')
          ..write('syncState: $syncState, ')
          ..write('attempt: $attempt, ')
          ..write('attemptedAccountId: $attemptedAccountId, ')
          ..write('baseSnapshot: $baseSnapshot, ')
          ..write('unsyncedSince: $unsyncedSince, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('readOnlyReason: $readOnlyReason, ')
          ..write('splitLines: $splitLines, ')
          ..write('splitSent: $splitSent, ')
          ..write('kind: $kind, ')
          ..write('excluded: $excluded, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagsTableTable extends TagsTable
    with TableInfo<$TagsTableTable, TagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTableTable(this.attachedDatabase, [this._alias]);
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
    true,
    type: DriftSqlType.string,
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
    color,
    fetchedAt,
    goneOnServerAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagRow> instance, {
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
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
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
  TagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      goneOnServerAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}gone_on_server_at'],
      ),
    );
  }

  @override
  $TagsTableTable createAlias(String alias) {
    return $TagsTableTable(attachedDatabase, alias);
  }
}

class TagRow extends DataClass implements Insertable<TagRow> {
  final String id;
  final String name;

  /// Hex such as `#3b82f6`.
  final String? color;
  final DateTime fetchedAt;
  final DateTime? goneOnServerAt;
  const TagRow({
    required this.id,
    required this.name,
    this.color,
    required this.fetchedAt,
    this.goneOnServerAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || goneOnServerAt != null) {
      map['gone_on_server_at'] = Variable<DateTime>(goneOnServerAt);
    }
    return map;
  }

  TagsTableCompanion toCompanion(bool nullToAbsent) {
    return TagsTableCompanion(
      id: Value(id),
      name: Value(name),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      fetchedAt: Value(fetchedAt),
      goneOnServerAt: goneOnServerAt == null && nullToAbsent
          ? const Value.absent()
          : Value(goneOnServerAt),
    );
  }

  factory TagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String?>(json['color']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      goneOnServerAt: serializer.fromJson<DateTime?>(json['goneOnServerAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String?>(color),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'goneOnServerAt': serializer.toJson<DateTime?>(goneOnServerAt),
    };
  }

  TagRow copyWith({
    String? id,
    String? name,
    Value<String?> color = const Value.absent(),
    DateTime? fetchedAt,
    Value<DateTime?> goneOnServerAt = const Value.absent(),
  }) => TagRow(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color.present ? color.value : this.color,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    goneOnServerAt: goneOnServerAt.present
        ? goneOnServerAt.value
        : this.goneOnServerAt,
  );
  TagRow copyWithCompanion(TagsTableCompanion data) {
    return TagRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      goneOnServerAt: data.goneOnServerAt.present
          ? data.goneOnServerAt.value
          : this.goneOnServerAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('goneOnServerAt: $goneOnServerAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, color, fetchedAt, goneOnServerAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.fetchedAt == this.fetchedAt &&
          other.goneOnServerAt == this.goneOnServerAt);
}

class TagsTableCompanion extends UpdateCompanion<TagRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> color;
  final Value<DateTime> fetchedAt;
  final Value<DateTime?> goneOnServerAt;
  final Value<int> rowid;
  const TagsTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsTableCompanion.insert({
    required String id,
    required String name,
    this.color = const Value.absent(),
    required DateTime fetchedAt,
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       fetchedAt = Value(fetchedAt);
  static Insertable<TagRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? goneOnServerAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (goneOnServerAt != null) 'gone_on_server_at': goneOnServerAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? color,
    Value<DateTime>? fetchedAt,
    Value<DateTime?>? goneOnServerAt,
    Value<int>? rowid,
  }) {
    return TagsTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      fetchedAt: fetchedAt ?? this.fetchedAt,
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
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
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
    return (StringBuffer('TagsTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('goneOnServerAt: $goneOnServerAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MerchantsTableTable extends MerchantsTable
    with TableInfo<$MerchantsTableTable, MerchantRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantsTableTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
    type,
    fetchedAt,
    goneOnServerAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchants';
  @override
  VerificationContext validateIntegrity(
    Insertable<MerchantRow> instance, {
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
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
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
  MerchantRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      goneOnServerAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}gone_on_server_at'],
      ),
    );
  }

  @override
  $MerchantsTableTable createAlias(String alias) {
    return $MerchantsTableTable(attachedDatabase, alias);
  }
}

class MerchantRow extends DataClass implements Insertable<MerchantRow> {
  final String id;
  final String name;

  /// `FamilyMerchant` or `ProviderMerchant`.
  final String? type;
  final DateTime fetchedAt;
  final DateTime? goneOnServerAt;
  const MerchantRow({
    required this.id,
    required this.name,
    this.type,
    required this.fetchedAt,
    this.goneOnServerAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || type != null) {
      map['type'] = Variable<String>(type);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || goneOnServerAt != null) {
      map['gone_on_server_at'] = Variable<DateTime>(goneOnServerAt);
    }
    return map;
  }

  MerchantsTableCompanion toCompanion(bool nullToAbsent) {
    return MerchantsTableCompanion(
      id: Value(id),
      name: Value(name),
      type: type == null && nullToAbsent ? const Value.absent() : Value(type),
      fetchedAt: Value(fetchedAt),
      goneOnServerAt: goneOnServerAt == null && nullToAbsent
          ? const Value.absent()
          : Value(goneOnServerAt),
    );
  }

  factory MerchantRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String?>(json['type']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      goneOnServerAt: serializer.fromJson<DateTime?>(json['goneOnServerAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String?>(type),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'goneOnServerAt': serializer.toJson<DateTime?>(goneOnServerAt),
    };
  }

  MerchantRow copyWith({
    String? id,
    String? name,
    Value<String?> type = const Value.absent(),
    DateTime? fetchedAt,
    Value<DateTime?> goneOnServerAt = const Value.absent(),
  }) => MerchantRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type.present ? type.value : this.type,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    goneOnServerAt: goneOnServerAt.present
        ? goneOnServerAt.value
        : this.goneOnServerAt,
  );
  MerchantRow copyWithCompanion(MerchantsTableCompanion data) {
    return MerchantRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      goneOnServerAt: data.goneOnServerAt.present
          ? data.goneOnServerAt.value
          : this.goneOnServerAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('goneOnServerAt: $goneOnServerAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, type, fetchedAt, goneOnServerAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.fetchedAt == this.fetchedAt &&
          other.goneOnServerAt == this.goneOnServerAt);
}

class MerchantsTableCompanion extends UpdateCompanion<MerchantRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> type;
  final Value<DateTime> fetchedAt;
  final Value<DateTime?> goneOnServerAt;
  final Value<int> rowid;
  const MerchantsTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MerchantsTableCompanion.insert({
    required String id,
    required String name,
    this.type = const Value.absent(),
    required DateTime fetchedAt,
    this.goneOnServerAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       fetchedAt = Value(fetchedAt);
  static Insertable<MerchantRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? goneOnServerAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (goneOnServerAt != null) 'gone_on_server_at': goneOnServerAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MerchantsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? type,
    Value<DateTime>? fetchedAt,
    Value<DateTime?>? goneOnServerAt,
    Value<int>? rowid,
  }) {
    return MerchantsTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      fetchedAt: fetchedAt ?? this.fetchedAt,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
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
    return (StringBuffer('MerchantsTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('goneOnServerAt: $goneOnServerAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryUsageTableTable extends CategoryUsageTable
    with TableInfo<$CategoryUsageTableTable, CategoryUsageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryUsageTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _useCount90dMeta = const VerificationMeta(
    'useCount90d',
  );
  @override
  late final GeneratedColumn<int> useCount90d = GeneratedColumn<int>(
    'use_count90d',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [categoryId, useCount90d];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'category_usage';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryUsageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('use_count90d')) {
      context.handle(
        _useCount90dMeta,
        useCount90d.isAcceptableOrUnknown(
          data['use_count90d']!,
          _useCount90dMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {categoryId};
  @override
  CategoryUsageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryUsageRow(
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      useCount90d: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}use_count90d'],
      )!,
    );
  }

  @override
  $CategoryUsageTableTable createAlias(String alias) {
    return $CategoryUsageTableTable(attachedDatabase, alias);
  }
}

class CategoryUsageRow extends DataClass
    implements Insertable<CategoryUsageRow> {
  final String categoryId;
  final int useCount90d;
  const CategoryUsageRow({required this.categoryId, required this.useCount90d});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['category_id'] = Variable<String>(categoryId);
    map['use_count90d'] = Variable<int>(useCount90d);
    return map;
  }

  CategoryUsageTableCompanion toCompanion(bool nullToAbsent) {
    return CategoryUsageTableCompanion(
      categoryId: Value(categoryId),
      useCount90d: Value(useCount90d),
    );
  }

  factory CategoryUsageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryUsageRow(
      categoryId: serializer.fromJson<String>(json['categoryId']),
      useCount90d: serializer.fromJson<int>(json['useCount90d']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'categoryId': serializer.toJson<String>(categoryId),
      'useCount90d': serializer.toJson<int>(useCount90d),
    };
  }

  CategoryUsageRow copyWith({String? categoryId, int? useCount90d}) =>
      CategoryUsageRow(
        categoryId: categoryId ?? this.categoryId,
        useCount90d: useCount90d ?? this.useCount90d,
      );
  CategoryUsageRow copyWithCompanion(CategoryUsageTableCompanion data) {
    return CategoryUsageRow(
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      useCount90d: data.useCount90d.present
          ? data.useCount90d.value
          : this.useCount90d,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryUsageRow(')
          ..write('categoryId: $categoryId, ')
          ..write('useCount90d: $useCount90d')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(categoryId, useCount90d);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryUsageRow &&
          other.categoryId == this.categoryId &&
          other.useCount90d == this.useCount90d);
}

class CategoryUsageTableCompanion extends UpdateCompanion<CategoryUsageRow> {
  final Value<String> categoryId;
  final Value<int> useCount90d;
  final Value<int> rowid;
  const CategoryUsageTableCompanion({
    this.categoryId = const Value.absent(),
    this.useCount90d = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryUsageTableCompanion.insert({
    required String categoryId,
    this.useCount90d = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : categoryId = Value(categoryId);
  static Insertable<CategoryUsageRow> custom({
    Expression<String>? categoryId,
    Expression<int>? useCount90d,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (categoryId != null) 'category_id': categoryId,
      if (useCount90d != null) 'use_count90d': useCount90d,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryUsageTableCompanion copyWith({
    Value<String>? categoryId,
    Value<int>? useCount90d,
    Value<int>? rowid,
  }) {
    return CategoryUsageTableCompanion(
      categoryId: categoryId ?? this.categoryId,
      useCount90d: useCount90d ?? this.useCount90d,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (useCount90d.present) {
      map['use_count90d'] = Variable<int>(useCount90d.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryUsageTableCompanion(')
          ..write('categoryId: $categoryId, ')
          ..write('useCount90d: $useCount90d, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NoteHistoryTableTable extends NoteHistoryTable
    with TableInfo<$NoteHistoryTableTable, NoteHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NoteHistoryTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _noteTextMeta = const VerificationMeta(
    'noteText',
  );
  @override
  late final GeneratedColumn<String> noteText = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _useCountMeta = const VerificationMeta(
    'useCount',
  );
  @override
  late final GeneratedColumn<int> useCount = GeneratedColumn<int>(
    'use_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _lastUsedAtMeta = const VerificationMeta(
    'lastUsedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastUsedAt = GeneratedColumn<DateTime>(
    'last_used_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [noteText, useCount, lastUsedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'note_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<NoteHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('text')) {
      context.handle(
        _noteTextMeta,
        noteText.isAcceptableOrUnknown(data['text']!, _noteTextMeta),
      );
    } else if (isInserting) {
      context.missing(_noteTextMeta);
    }
    if (data.containsKey('use_count')) {
      context.handle(
        _useCountMeta,
        useCount.isAcceptableOrUnknown(data['use_count']!, _useCountMeta),
      );
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
        _lastUsedAtMeta,
        lastUsedAt.isAcceptableOrUnknown(
          data['last_used_at']!,
          _lastUsedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastUsedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {noteText};
  @override
  NoteHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NoteHistoryRow(
      noteText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
      useCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}use_count'],
      )!,
      lastUsedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_used_at'],
      )!,
    );
  }

  @override
  $NoteHistoryTableTable createAlias(String alias) {
    return $NoteHistoryTableTable(attachedDatabase, alias);
  }
}

class NoteHistoryRow extends DataClass implements Insertable<NoteHistoryRow> {
  final String noteText;
  final int useCount;
  final DateTime lastUsedAt;
  const NoteHistoryRow({
    required this.noteText,
    required this.useCount,
    required this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['text'] = Variable<String>(noteText);
    map['use_count'] = Variable<int>(useCount);
    map['last_used_at'] = Variable<DateTime>(lastUsedAt);
    return map;
  }

  NoteHistoryTableCompanion toCompanion(bool nullToAbsent) {
    return NoteHistoryTableCompanion(
      noteText: Value(noteText),
      useCount: Value(useCount),
      lastUsedAt: Value(lastUsedAt),
    );
  }

  factory NoteHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NoteHistoryRow(
      noteText: serializer.fromJson<String>(json['noteText']),
      useCount: serializer.fromJson<int>(json['useCount']),
      lastUsedAt: serializer.fromJson<DateTime>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'noteText': serializer.toJson<String>(noteText),
      'useCount': serializer.toJson<int>(useCount),
      'lastUsedAt': serializer.toJson<DateTime>(lastUsedAt),
    };
  }

  NoteHistoryRow copyWith({
    String? noteText,
    int? useCount,
    DateTime? lastUsedAt,
  }) => NoteHistoryRow(
    noteText: noteText ?? this.noteText,
    useCount: useCount ?? this.useCount,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );
  NoteHistoryRow copyWithCompanion(NoteHistoryTableCompanion data) {
    return NoteHistoryRow(
      noteText: data.noteText.present ? data.noteText.value : this.noteText,
      useCount: data.useCount.present ? data.useCount.value : this.useCount,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NoteHistoryRow(')
          ..write('noteText: $noteText, ')
          ..write('useCount: $useCount, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(noteText, useCount, lastUsedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NoteHistoryRow &&
          other.noteText == this.noteText &&
          other.useCount == this.useCount &&
          other.lastUsedAt == this.lastUsedAt);
}

class NoteHistoryTableCompanion extends UpdateCompanion<NoteHistoryRow> {
  final Value<String> noteText;
  final Value<int> useCount;
  final Value<DateTime> lastUsedAt;
  final Value<int> rowid;
  const NoteHistoryTableCompanion({
    this.noteText = const Value.absent(),
    this.useCount = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NoteHistoryTableCompanion.insert({
    required String noteText,
    this.useCount = const Value.absent(),
    required DateTime lastUsedAt,
    this.rowid = const Value.absent(),
  }) : noteText = Value(noteText),
       lastUsedAt = Value(lastUsedAt);
  static Insertable<NoteHistoryRow> custom({
    Expression<String>? noteText,
    Expression<int>? useCount,
    Expression<DateTime>? lastUsedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (noteText != null) 'text': noteText,
      if (useCount != null) 'use_count': useCount,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NoteHistoryTableCompanion copyWith({
    Value<String>? noteText,
    Value<int>? useCount,
    Value<DateTime>? lastUsedAt,
    Value<int>? rowid,
  }) {
    return NoteHistoryTableCompanion(
      noteText: noteText ?? this.noteText,
      useCount: useCount ?? this.useCount,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (noteText.present) {
      map['text'] = Variable<String>(noteText.value);
    }
    if (useCount.present) {
      map['use_count'] = Variable<int>(useCount.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NoteHistoryTableCompanion(')
          ..write('noteText: $noteText, ')
          ..write('useCount: $useCount, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShortcutsTableTable extends ShortcutsTable
    with TableInfo<$ShortcutsTableTable, ShortcutRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShortcutsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('expense'),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _merchantIdMeta = const VerificationMeta(
    'merchantId',
  );
  @override
  late final GeneratedColumn<String> merchantId = GeneratedColumn<String>(
    'merchant_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newMerchantNameMeta = const VerificationMeta(
    'newMerchantName',
  );
  @override
  late final GeneratedColumn<String> newMerchantName = GeneratedColumn<String>(
    'new_merchant_name',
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
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagIdsMeta = const VerificationMeta('tagIds');
  @override
  late final GeneratedColumn<String> tagIds = GeneratedColumn<String>(
    'tag_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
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
    label,
    position,
    type,
    accountId,
    toAccountId,
    categoryId,
    merchantId,
    newMerchantName,
    note,
    amountCents,
    currency,
    tagIds,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shortcuts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShortcutRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('merchant_id')) {
      context.handle(
        _merchantIdMeta,
        merchantId.isAcceptableOrUnknown(data['merchant_id']!, _merchantIdMeta),
      );
    }
    if (data.containsKey('new_merchant_name')) {
      context.handle(
        _newMerchantNameMeta,
        newMerchantName.isAcceptableOrUnknown(
          data['new_merchant_name']!,
          _newMerchantNameMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('tag_ids')) {
      context.handle(
        _tagIdsMeta,
        tagIds.isAcceptableOrUnknown(data['tag_ids']!, _tagIdsMeta),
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
  ShortcutRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShortcutRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      merchantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_id'],
      ),
      newMerchantName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_merchant_name'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      tagIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_ids'],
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
  $ShortcutsTableTable createAlias(String alias) {
    return $ShortcutsTableTable(attachedDatabase, alias);
  }
}

class ShortcutRow extends DataClass implements Insertable<ShortcutRow> {
  /// UUID made on the phone.
  final String id;

  /// The button's text, chosen by the user.
  final String label;

  /// Place in the user's order, 0 first.
  final int position;

  /// `expense`, `income` or `transfer_out` (a transfer; names of `EntryType`).
  final String type;

  /// The account of an expense or income, or the one a transfer leaves.
  final String? accountId;

  /// The account a transfer goes to (transfer shortcuts only). Added in schema
  /// version 6.
  final String? toAccountId;
  final String? categoryId;
  final String? merchantId;

  /// A merchant the user typed that the server did not have yet (plan 6.2 step
  /// 4): the entry form hands it on and the sync creates it.
  final String? newMerchantName;

  /// The note the form starts with.
  final String? note;

  /// An amount the form starts with, in minor units of [currency]. Never a
  /// double. Set only together with an account (its currency is [currency]).
  /// Added in schema version 6.
  final int? amountCents;

  /// The currency [amountCents] is in. Added in schema version 6.
  final String? currency;

  /// JSON list of tag ids.
  final String tagIds;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ShortcutRow({
    required this.id,
    required this.label,
    required this.position,
    required this.type,
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    this.note,
    this.amountCents,
    this.currency,
    required this.tagIds,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['label'] = Variable<String>(label);
    map['position'] = Variable<int>(position);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || merchantId != null) {
      map['merchant_id'] = Variable<String>(merchantId);
    }
    if (!nullToAbsent || newMerchantName != null) {
      map['new_merchant_name'] = Variable<String>(newMerchantName);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || amountCents != null) {
      map['amount_cents'] = Variable<int>(amountCents);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    map['tag_ids'] = Variable<String>(tagIds);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ShortcutsTableCompanion toCompanion(bool nullToAbsent) {
    return ShortcutsTableCompanion(
      id: Value(id),
      label: Value(label),
      position: Value(position),
      type: Value(type),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      merchantId: merchantId == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantId),
      newMerchantName: newMerchantName == null && nullToAbsent
          ? const Value.absent()
          : Value(newMerchantName),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      amountCents: amountCents == null && nullToAbsent
          ? const Value.absent()
          : Value(amountCents),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      tagIds: Value(tagIds),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ShortcutRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShortcutRow(
      id: serializer.fromJson<String>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      position: serializer.fromJson<int>(json['position']),
      type: serializer.fromJson<String>(json['type']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      merchantId: serializer.fromJson<String?>(json['merchantId']),
      newMerchantName: serializer.fromJson<String?>(json['newMerchantName']),
      note: serializer.fromJson<String?>(json['note']),
      amountCents: serializer.fromJson<int?>(json['amountCents']),
      currency: serializer.fromJson<String?>(json['currency']),
      tagIds: serializer.fromJson<String>(json['tagIds']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'label': serializer.toJson<String>(label),
      'position': serializer.toJson<int>(position),
      'type': serializer.toJson<String>(type),
      'accountId': serializer.toJson<String?>(accountId),
      'toAccountId': serializer.toJson<String?>(toAccountId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'merchantId': serializer.toJson<String?>(merchantId),
      'newMerchantName': serializer.toJson<String?>(newMerchantName),
      'note': serializer.toJson<String?>(note),
      'amountCents': serializer.toJson<int?>(amountCents),
      'currency': serializer.toJson<String?>(currency),
      'tagIds': serializer.toJson<String>(tagIds),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ShortcutRow copyWith({
    String? id,
    String? label,
    int? position,
    String? type,
    Value<String?> accountId = const Value.absent(),
    Value<String?> toAccountId = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    Value<String?> merchantId = const Value.absent(),
    Value<String?> newMerchantName = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<int?> amountCents = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    String? tagIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ShortcutRow(
    id: id ?? this.id,
    label: label ?? this.label,
    position: position ?? this.position,
    type: type ?? this.type,
    accountId: accountId.present ? accountId.value : this.accountId,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    merchantId: merchantId.present ? merchantId.value : this.merchantId,
    newMerchantName: newMerchantName.present
        ? newMerchantName.value
        : this.newMerchantName,
    note: note.present ? note.value : this.note,
    amountCents: amountCents.present ? amountCents.value : this.amountCents,
    currency: currency.present ? currency.value : this.currency,
    tagIds: tagIds ?? this.tagIds,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ShortcutRow copyWithCompanion(ShortcutsTableCompanion data) {
    return ShortcutRow(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      position: data.position.present ? data.position.value : this.position,
      type: data.type.present ? data.type.value : this.type,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      merchantId: data.merchantId.present
          ? data.merchantId.value
          : this.merchantId,
      newMerchantName: data.newMerchantName.present
          ? data.newMerchantName.value
          : this.newMerchantName,
      note: data.note.present ? data.note.value : this.note,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      currency: data.currency.present ? data.currency.value : this.currency,
      tagIds: data.tagIds.present ? data.tagIds.value : this.tagIds,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShortcutRow(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('position: $position, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantId: $merchantId, ')
          ..write('newMerchantName: $newMerchantName, ')
          ..write('note: $note, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('tagIds: $tagIds, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    label,
    position,
    type,
    accountId,
    toAccountId,
    categoryId,
    merchantId,
    newMerchantName,
    note,
    amountCents,
    currency,
    tagIds,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShortcutRow &&
          other.id == this.id &&
          other.label == this.label &&
          other.position == this.position &&
          other.type == this.type &&
          other.accountId == this.accountId &&
          other.toAccountId == this.toAccountId &&
          other.categoryId == this.categoryId &&
          other.merchantId == this.merchantId &&
          other.newMerchantName == this.newMerchantName &&
          other.note == this.note &&
          other.amountCents == this.amountCents &&
          other.currency == this.currency &&
          other.tagIds == this.tagIds &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ShortcutsTableCompanion extends UpdateCompanion<ShortcutRow> {
  final Value<String> id;
  final Value<String> label;
  final Value<int> position;
  final Value<String> type;
  final Value<String?> accountId;
  final Value<String?> toAccountId;
  final Value<String?> categoryId;
  final Value<String?> merchantId;
  final Value<String?> newMerchantName;
  final Value<String?> note;
  final Value<int?> amountCents;
  final Value<String?> currency;
  final Value<String> tagIds;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ShortcutsTableCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.position = const Value.absent(),
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.newMerchantName = const Value.absent(),
    this.note = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.currency = const Value.absent(),
    this.tagIds = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShortcutsTableCompanion.insert({
    required String id,
    required String label,
    this.position = const Value.absent(),
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.newMerchantName = const Value.absent(),
    this.note = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.currency = const Value.absent(),
    this.tagIds = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       label = Value(label),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ShortcutRow> custom({
    Expression<String>? id,
    Expression<String>? label,
    Expression<int>? position,
    Expression<String>? type,
    Expression<String>? accountId,
    Expression<String>? toAccountId,
    Expression<String>? categoryId,
    Expression<String>? merchantId,
    Expression<String>? newMerchantName,
    Expression<String>? note,
    Expression<int>? amountCents,
    Expression<String>? currency,
    Expression<String>? tagIds,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (position != null) 'position': position,
      if (type != null) 'type': type,
      if (accountId != null) 'account_id': accountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (categoryId != null) 'category_id': categoryId,
      if (merchantId != null) 'merchant_id': merchantId,
      if (newMerchantName != null) 'new_merchant_name': newMerchantName,
      if (note != null) 'note': note,
      if (amountCents != null) 'amount_cents': amountCents,
      if (currency != null) 'currency': currency,
      if (tagIds != null) 'tag_ids': tagIds,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShortcutsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? label,
    Value<int>? position,
    Value<String>? type,
    Value<String?>? accountId,
    Value<String?>? toAccountId,
    Value<String?>? categoryId,
    Value<String?>? merchantId,
    Value<String?>? newMerchantName,
    Value<String?>? note,
    Value<int?>? amountCents,
    Value<String?>? currency,
    Value<String>? tagIds,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ShortcutsTableCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      position: position ?? this.position,
      type: type ?? this.type,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      categoryId: categoryId ?? this.categoryId,
      merchantId: merchantId ?? this.merchantId,
      newMerchantName: newMerchantName ?? this.newMerchantName,
      note: note ?? this.note,
      amountCents: amountCents ?? this.amountCents,
      currency: currency ?? this.currency,
      tagIds: tagIds ?? this.tagIds,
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
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (merchantId.present) {
      map['merchant_id'] = Variable<String>(merchantId.value);
    }
    if (newMerchantName.present) {
      map['new_merchant_name'] = Variable<String>(newMerchantName.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (tagIds.present) {
      map['tag_ids'] = Variable<String>(tagIds.value);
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
    return (StringBuffer('ShortcutsTableCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('position: $position, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantId: $merchantId, ')
          ..write('newMerchantName: $newMerchantName, ')
          ..write('note: $note, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('tagIds: $tagIds, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTableTable extends BudgetsTable
    with TableInfo<$BudgetsTableTable, BudgetLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _periodStartMeta = const VerificationMeta(
    'periodStart',
  );
  @override
  late final GeneratedColumn<String> periodStart = GeneratedColumn<String>(
    'period_start',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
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
  static const VerificationMeta _availableCentsMeta = const VerificationMeta(
    'availableCents',
  );
  @override
  late final GeneratedColumn<int> availableCents = GeneratedColumn<int>(
    'available_cents',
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
    periodStart,
    categoryId,
    parentId,
    currency,
    availableCents,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetLineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('period_start')) {
      context.handle(
        _periodStartMeta,
        periodStart.isAcceptableOrUnknown(
          data['period_start']!,
          _periodStartMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodStartMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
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
    if (data.containsKey('available_cents')) {
      context.handle(
        _availableCentsMeta,
        availableCents.isAcceptableOrUnknown(
          data['available_cents']!,
          _availableCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_availableCentsMeta);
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
  Set<GeneratedColumn> get $primaryKey => {periodStart, categoryId};
  @override
  BudgetLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetLineRow(
      periodStart: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_start'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      availableCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}available_cents'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $BudgetsTableTable createAlias(String alias) {
    return $BudgetsTableTable(attachedDatabase, alias);
  }
}

class BudgetLineRow extends DataClass implements Insertable<BudgetLineRow> {
  /// First day of the budget's period, `yyyy-MM-dd`.
  final String periodStart;
  final String categoryId;

  /// The parent category, for a subcategory without a line of its own.
  final String? parentId;
  final String currency;

  /// Budgeted minus spent, minor units, negative when over budget.
  final int availableCents;
  final DateTime fetchedAt;
  const BudgetLineRow({
    required this.periodStart,
    required this.categoryId,
    this.parentId,
    required this.currency,
    required this.availableCents,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['period_start'] = Variable<String>(periodStart);
    map['category_id'] = Variable<String>(categoryId);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['currency'] = Variable<String>(currency);
    map['available_cents'] = Variable<int>(availableCents);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  BudgetsTableCompanion toCompanion(bool nullToAbsent) {
    return BudgetsTableCompanion(
      periodStart: Value(periodStart),
      categoryId: Value(categoryId),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      currency: Value(currency),
      availableCents: Value(availableCents),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory BudgetLineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetLineRow(
      periodStart: serializer.fromJson<String>(json['periodStart']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      currency: serializer.fromJson<String>(json['currency']),
      availableCents: serializer.fromJson<int>(json['availableCents']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'periodStart': serializer.toJson<String>(periodStart),
      'categoryId': serializer.toJson<String>(categoryId),
      'parentId': serializer.toJson<String?>(parentId),
      'currency': serializer.toJson<String>(currency),
      'availableCents': serializer.toJson<int>(availableCents),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  BudgetLineRow copyWith({
    String? periodStart,
    String? categoryId,
    Value<String?> parentId = const Value.absent(),
    String? currency,
    int? availableCents,
    DateTime? fetchedAt,
  }) => BudgetLineRow(
    periodStart: periodStart ?? this.periodStart,
    categoryId: categoryId ?? this.categoryId,
    parentId: parentId.present ? parentId.value : this.parentId,
    currency: currency ?? this.currency,
    availableCents: availableCents ?? this.availableCents,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  BudgetLineRow copyWithCompanion(BudgetsTableCompanion data) {
    return BudgetLineRow(
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      currency: data.currency.present ? data.currency.value : this.currency,
      availableCents: data.availableCents.present
          ? data.availableCents.value
          : this.availableCents,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetLineRow(')
          ..write('periodStart: $periodStart, ')
          ..write('categoryId: $categoryId, ')
          ..write('parentId: $parentId, ')
          ..write('currency: $currency, ')
          ..write('availableCents: $availableCents, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    periodStart,
    categoryId,
    parentId,
    currency,
    availableCents,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetLineRow &&
          other.periodStart == this.periodStart &&
          other.categoryId == this.categoryId &&
          other.parentId == this.parentId &&
          other.currency == this.currency &&
          other.availableCents == this.availableCents &&
          other.fetchedAt == this.fetchedAt);
}

class BudgetsTableCompanion extends UpdateCompanion<BudgetLineRow> {
  final Value<String> periodStart;
  final Value<String> categoryId;
  final Value<String?> parentId;
  final Value<String> currency;
  final Value<int> availableCents;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const BudgetsTableCompanion({
    this.periodStart = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.currency = const Value.absent(),
    this.availableCents = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetsTableCompanion.insert({
    required String periodStart,
    required String categoryId,
    this.parentId = const Value.absent(),
    required String currency,
    required int availableCents,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : periodStart = Value(periodStart),
       categoryId = Value(categoryId),
       currency = Value(currency),
       availableCents = Value(availableCents),
       fetchedAt = Value(fetchedAt);
  static Insertable<BudgetLineRow> custom({
    Expression<String>? periodStart,
    Expression<String>? categoryId,
    Expression<String>? parentId,
    Expression<String>? currency,
    Expression<int>? availableCents,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (periodStart != null) 'period_start': periodStart,
      if (categoryId != null) 'category_id': categoryId,
      if (parentId != null) 'parent_id': parentId,
      if (currency != null) 'currency': currency,
      if (availableCents != null) 'available_cents': availableCents,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetsTableCompanion copyWith({
    Value<String>? periodStart,
    Value<String>? categoryId,
    Value<String?>? parentId,
    Value<String>? currency,
    Value<int>? availableCents,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return BudgetsTableCompanion(
      periodStart: periodStart ?? this.periodStart,
      categoryId: categoryId ?? this.categoryId,
      parentId: parentId ?? this.parentId,
      currency: currency ?? this.currency,
      availableCents: availableCents ?? this.availableCents,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (periodStart.present) {
      map['period_start'] = Variable<String>(periodStart.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (availableCents.present) {
      map['available_cents'] = Variable<int>(availableCents.value);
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
    return (StringBuffer('BudgetsTableCompanion(')
          ..write('periodStart: $periodStart, ')
          ..write('categoryId: $categoryId, ')
          ..write('parentId: $parentId, ')
          ..write('currency: $currency, ')
          ..write('availableCents: $availableCents, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DiagnosticsTableTable extends DiagnosticsTable
    with TableInfo<$DiagnosticsTableTable, DiagnosticRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DiagnosticsTableTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<DateTime> time = GeneratedColumn<DateTime>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventMeta = const VerificationMeta('event');
  @override
  late final GeneratedColumn<String> event = GeneratedColumn<String>(
    'event',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pathTemplateMeta = const VerificationMeta(
    'pathTemplate',
  );
  @override
  late final GeneratedColumn<String> pathTemplate = GeneratedColumn<String>(
    'path_template',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusCodeMeta = const VerificationMeta(
    'statusCode',
  );
  @override
  late final GeneratedColumn<int> statusCode = GeneratedColumn<int>(
    'status_code',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorTypeMeta = const VerificationMeta(
    'errorType',
  );
  @override
  late final GeneratedColumn<String> errorType = GeneratedColumn<String>(
    'error_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    time,
    event,
    method,
    pathTemplate,
    statusCode,
    count,
    durationMs,
    errorType,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'diagnostics';
  @override
  VerificationContext validateIntegrity(
    Insertable<DiagnosticRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('event')) {
      context.handle(
        _eventMeta,
        event.isAcceptableOrUnknown(data['event']!, _eventMeta),
      );
    } else if (isInserting) {
      context.missing(_eventMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    }
    if (data.containsKey('path_template')) {
      context.handle(
        _pathTemplateMeta,
        pathTemplate.isAcceptableOrUnknown(
          data['path_template']!,
          _pathTemplateMeta,
        ),
      );
    }
    if (data.containsKey('status_code')) {
      context.handle(
        _statusCodeMeta,
        statusCode.isAcceptableOrUnknown(data['status_code']!, _statusCodeMeta),
      );
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('error_type')) {
      context.handle(
        _errorTypeMeta,
        errorType.isAcceptableOrUnknown(data['error_type']!, _errorTypeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DiagnosticRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DiagnosticRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}time'],
      )!,
      event: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event'],
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      ),
      pathTemplate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path_template'],
      ),
      statusCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status_code'],
      ),
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      errorType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_type'],
      ),
    );
  }

  @override
  $DiagnosticsTableTable createAlias(String alias) {
    return $DiagnosticsTableTable(attachedDatabase, alias);
  }
}

class DiagnosticRow extends DataClass implements Insertable<DiagnosticRow> {
  /// Order of writing; the oldest rows (smallest id) are removed first.
  final int id;
  final DateTime time;

  /// The `LogEvent` name.
  final String event;

  /// The `LogHttpMethod` name.
  final String? method;
  final String? pathTemplate;
  final int? statusCode;
  final int? count;
  final int? durationMs;
  final String? errorType;
  const DiagnosticRow({
    required this.id,
    required this.time,
    required this.event,
    this.method,
    this.pathTemplate,
    this.statusCode,
    this.count,
    this.durationMs,
    this.errorType,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['time'] = Variable<DateTime>(time);
    map['event'] = Variable<String>(event);
    if (!nullToAbsent || method != null) {
      map['method'] = Variable<String>(method);
    }
    if (!nullToAbsent || pathTemplate != null) {
      map['path_template'] = Variable<String>(pathTemplate);
    }
    if (!nullToAbsent || statusCode != null) {
      map['status_code'] = Variable<int>(statusCode);
    }
    if (!nullToAbsent || count != null) {
      map['count'] = Variable<int>(count);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || errorType != null) {
      map['error_type'] = Variable<String>(errorType);
    }
    return map;
  }

  DiagnosticsTableCompanion toCompanion(bool nullToAbsent) {
    return DiagnosticsTableCompanion(
      id: Value(id),
      time: Value(time),
      event: Value(event),
      method: method == null && nullToAbsent
          ? const Value.absent()
          : Value(method),
      pathTemplate: pathTemplate == null && nullToAbsent
          ? const Value.absent()
          : Value(pathTemplate),
      statusCode: statusCode == null && nullToAbsent
          ? const Value.absent()
          : Value(statusCode),
      count: count == null && nullToAbsent
          ? const Value.absent()
          : Value(count),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      errorType: errorType == null && nullToAbsent
          ? const Value.absent()
          : Value(errorType),
    );
  }

  factory DiagnosticRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DiagnosticRow(
      id: serializer.fromJson<int>(json['id']),
      time: serializer.fromJson<DateTime>(json['time']),
      event: serializer.fromJson<String>(json['event']),
      method: serializer.fromJson<String?>(json['method']),
      pathTemplate: serializer.fromJson<String?>(json['pathTemplate']),
      statusCode: serializer.fromJson<int?>(json['statusCode']),
      count: serializer.fromJson<int?>(json['count']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      errorType: serializer.fromJson<String?>(json['errorType']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'time': serializer.toJson<DateTime>(time),
      'event': serializer.toJson<String>(event),
      'method': serializer.toJson<String?>(method),
      'pathTemplate': serializer.toJson<String?>(pathTemplate),
      'statusCode': serializer.toJson<int?>(statusCode),
      'count': serializer.toJson<int?>(count),
      'durationMs': serializer.toJson<int?>(durationMs),
      'errorType': serializer.toJson<String?>(errorType),
    };
  }

  DiagnosticRow copyWith({
    int? id,
    DateTime? time,
    String? event,
    Value<String?> method = const Value.absent(),
    Value<String?> pathTemplate = const Value.absent(),
    Value<int?> statusCode = const Value.absent(),
    Value<int?> count = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<String?> errorType = const Value.absent(),
  }) => DiagnosticRow(
    id: id ?? this.id,
    time: time ?? this.time,
    event: event ?? this.event,
    method: method.present ? method.value : this.method,
    pathTemplate: pathTemplate.present ? pathTemplate.value : this.pathTemplate,
    statusCode: statusCode.present ? statusCode.value : this.statusCode,
    count: count.present ? count.value : this.count,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    errorType: errorType.present ? errorType.value : this.errorType,
  );
  DiagnosticRow copyWithCompanion(DiagnosticsTableCompanion data) {
    return DiagnosticRow(
      id: data.id.present ? data.id.value : this.id,
      time: data.time.present ? data.time.value : this.time,
      event: data.event.present ? data.event.value : this.event,
      method: data.method.present ? data.method.value : this.method,
      pathTemplate: data.pathTemplate.present
          ? data.pathTemplate.value
          : this.pathTemplate,
      statusCode: data.statusCode.present
          ? data.statusCode.value
          : this.statusCode,
      count: data.count.present ? data.count.value : this.count,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      errorType: data.errorType.present ? data.errorType.value : this.errorType,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DiagnosticRow(')
          ..write('id: $id, ')
          ..write('time: $time, ')
          ..write('event: $event, ')
          ..write('method: $method, ')
          ..write('pathTemplate: $pathTemplate, ')
          ..write('statusCode: $statusCode, ')
          ..write('count: $count, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorType: $errorType')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    time,
    event,
    method,
    pathTemplate,
    statusCode,
    count,
    durationMs,
    errorType,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DiagnosticRow &&
          other.id == this.id &&
          other.time == this.time &&
          other.event == this.event &&
          other.method == this.method &&
          other.pathTemplate == this.pathTemplate &&
          other.statusCode == this.statusCode &&
          other.count == this.count &&
          other.durationMs == this.durationMs &&
          other.errorType == this.errorType);
}

class DiagnosticsTableCompanion extends UpdateCompanion<DiagnosticRow> {
  final Value<int> id;
  final Value<DateTime> time;
  final Value<String> event;
  final Value<String?> method;
  final Value<String?> pathTemplate;
  final Value<int?> statusCode;
  final Value<int?> count;
  final Value<int?> durationMs;
  final Value<String?> errorType;
  const DiagnosticsTableCompanion({
    this.id = const Value.absent(),
    this.time = const Value.absent(),
    this.event = const Value.absent(),
    this.method = const Value.absent(),
    this.pathTemplate = const Value.absent(),
    this.statusCode = const Value.absent(),
    this.count = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorType = const Value.absent(),
  });
  DiagnosticsTableCompanion.insert({
    this.id = const Value.absent(),
    required DateTime time,
    required String event,
    this.method = const Value.absent(),
    this.pathTemplate = const Value.absent(),
    this.statusCode = const Value.absent(),
    this.count = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorType = const Value.absent(),
  }) : time = Value(time),
       event = Value(event);
  static Insertable<DiagnosticRow> custom({
    Expression<int>? id,
    Expression<DateTime>? time,
    Expression<String>? event,
    Expression<String>? method,
    Expression<String>? pathTemplate,
    Expression<int>? statusCode,
    Expression<int>? count,
    Expression<int>? durationMs,
    Expression<String>? errorType,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (time != null) 'time': time,
      if (event != null) 'event': event,
      if (method != null) 'method': method,
      if (pathTemplate != null) 'path_template': pathTemplate,
      if (statusCode != null) 'status_code': statusCode,
      if (count != null) 'count': count,
      if (durationMs != null) 'duration_ms': durationMs,
      if (errorType != null) 'error_type': errorType,
    });
  }

  DiagnosticsTableCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? time,
    Value<String>? event,
    Value<String?>? method,
    Value<String?>? pathTemplate,
    Value<int?>? statusCode,
    Value<int?>? count,
    Value<int?>? durationMs,
    Value<String?>? errorType,
  }) {
    return DiagnosticsTableCompanion(
      id: id ?? this.id,
      time: time ?? this.time,
      event: event ?? this.event,
      method: method ?? this.method,
      pathTemplate: pathTemplate ?? this.pathTemplate,
      statusCode: statusCode ?? this.statusCode,
      count: count ?? this.count,
      durationMs: durationMs ?? this.durationMs,
      errorType: errorType ?? this.errorType,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (time.present) {
      map['time'] = Variable<DateTime>(time.value);
    }
    if (event.present) {
      map['event'] = Variable<String>(event.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (pathTemplate.present) {
      map['path_template'] = Variable<String>(pathTemplate.value);
    }
    if (statusCode.present) {
      map['status_code'] = Variable<int>(statusCode.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (errorType.present) {
      map['error_type'] = Variable<String>(errorType.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DiagnosticsTableCompanion(')
          ..write('id: $id, ')
          ..write('time: $time, ')
          ..write('event: $event, ')
          ..write('method: $method, ')
          ..write('pathTemplate: $pathTemplate, ')
          ..write('statusCode: $statusCode, ')
          ..write('count: $count, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorType: $errorType')
          ..write(')'))
        .toString();
  }
}

class $DraftsTableTable extends DraftsTable
    with TableInfo<$DraftsTableTable, DraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('expense'),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _merchantIdMeta = const VerificationMeta(
    'merchantId',
  );
  @override
  late final GeneratedColumn<String> merchantId = GeneratedColumn<String>(
    'merchant_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newMerchantNameMeta = const VerificationMeta(
    'newMerchantName',
  );
  @override
  late final GeneratedColumn<String> newMerchantName = GeneratedColumn<String>(
    'new_merchant_name',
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
  static const VerificationMeta _tagIdsMeta = const VerificationMeta('tagIds');
  @override
  late final GeneratedColumn<String> tagIds = GeneratedColumn<String>(
    'tag_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _accountSplitMeta = const VerificationMeta(
    'accountSplit',
  );
  @override
  late final GeneratedColumn<String> accountSplit = GeneratedColumn<String>(
    'account_split',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categorySplitMeta = const VerificationMeta(
    'categorySplit',
  );
  @override
  late final GeneratedColumn<String> categorySplit = GeneratedColumn<String>(
    'category_split',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceAppMeta = const VerificationMeta(
    'sourceApp',
  );
  @override
  late final GeneratedColumn<String> sourceApp = GeneratedColumn<String>(
    'source_app',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceTextMeta = const VerificationMeta(
    'sourceText',
  );
  @override
  late final GeneratedColumn<String> sourceText = GeneratedColumn<String>(
    'source_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _captureIdMeta = const VerificationMeta(
    'captureId',
  );
  @override
  late final GeneratedColumn<String> captureId = GeneratedColumn<String>(
    'capture_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
    type,
    accountId,
    toAccountId,
    amountCents,
    currency,
    date,
    categoryId,
    merchantId,
    newMerchantName,
    note,
    tagIds,
    accountSplit,
    categorySplit,
    origin,
    sourceApp,
    sourceText,
    captureId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('merchant_id')) {
      context.handle(
        _merchantIdMeta,
        merchantId.isAcceptableOrUnknown(data['merchant_id']!, _merchantIdMeta),
      );
    }
    if (data.containsKey('new_merchant_name')) {
      context.handle(
        _newMerchantNameMeta,
        newMerchantName.isAcceptableOrUnknown(
          data['new_merchant_name']!,
          _newMerchantNameMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('tag_ids')) {
      context.handle(
        _tagIdsMeta,
        tagIds.isAcceptableOrUnknown(data['tag_ids']!, _tagIdsMeta),
      );
    }
    if (data.containsKey('account_split')) {
      context.handle(
        _accountSplitMeta,
        accountSplit.isAcceptableOrUnknown(
          data['account_split']!,
          _accountSplitMeta,
        ),
      );
    }
    if (data.containsKey('category_split')) {
      context.handle(
        _categorySplitMeta,
        categorySplit.isAcceptableOrUnknown(
          data['category_split']!,
          _categorySplitMeta,
        ),
      );
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('source_app')) {
      context.handle(
        _sourceAppMeta,
        sourceApp.isAcceptableOrUnknown(data['source_app']!, _sourceAppMeta),
      );
    }
    if (data.containsKey('source_text')) {
      context.handle(
        _sourceTextMeta,
        sourceText.isAcceptableOrUnknown(data['source_text']!, _sourceTextMeta),
      );
    }
    if (data.containsKey('capture_id')) {
      context.handle(
        _captureIdMeta,
        captureId.isAcceptableOrUnknown(data['capture_id']!, _captureIdMeta),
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
  DraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      ),
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      merchantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_id'],
      ),
      newMerchantName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_merchant_name'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      tagIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_ids'],
      )!,
      accountSplit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_split'],
      ),
      categorySplit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_split'],
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      sourceApp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_app'],
      ),
      sourceText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_text'],
      ),
      captureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capture_id'],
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
  $DraftsTableTable createAlias(String alias) {
    return $DraftsTableTable(attachedDatabase, alias);
  }
}

class DraftRow extends DataClass implements Insertable<DraftRow> {
  /// UUID made on the phone.
  final String id;

  /// `expense`, `income` or `transfer_out` (names of `EntryType`).
  final String type;
  final String? accountId;

  /// The account a transfer goes to (transfer drafts only).
  final String? toAccountId;

  /// In minor units of [currency]. Never a double. Both set or both empty.
  final int? amountCents;
  final String? currency;

  /// `yyyy-MM-dd`.
  final String date;
  final String? categoryId;
  final String? merchantId;
  final String? newMerchantName;
  final String? note;

  /// JSON list of tag ids.
  final String tagIds;

  /// Issue #69: a split between accounts that is not finished yet, as JSON
  /// `[{account_id, amount_cents?, currency?}]` (two or more), or null. Added
  /// in schema version 13.
  final String? accountSplit;

  /// The same for an unfinished split between categories:
  /// `[{category_id, amount_cents?, currency?}]`, or null. Added in schema
  /// version 13.
  final String? categorySplit;

  /// `form` (saved from the entry form) or `notification`.
  final String origin;

  /// The package name of the app whose notification made this draft.
  final String? sourceApp;

  /// The notification's title and text (at most 1000 characters), so the user
  /// can check what was read. Never logged, never sent.
  final String? sourceText;

  /// The id of the notification capture this draft was made from: one capture
  /// never makes two drafts.
  final String? captureId;
  final DateTime createdAt;
  final DateTime updatedAt;
  const DraftRow({
    required this.id,
    required this.type,
    this.accountId,
    this.toAccountId,
    this.amountCents,
    this.currency,
    required this.date,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    this.note,
    required this.tagIds,
    this.accountSplit,
    this.categorySplit,
    required this.origin,
    this.sourceApp,
    this.sourceText,
    this.captureId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    if (!nullToAbsent || amountCents != null) {
      map['amount_cents'] = Variable<int>(amountCents);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || merchantId != null) {
      map['merchant_id'] = Variable<String>(merchantId);
    }
    if (!nullToAbsent || newMerchantName != null) {
      map['new_merchant_name'] = Variable<String>(newMerchantName);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['tag_ids'] = Variable<String>(tagIds);
    if (!nullToAbsent || accountSplit != null) {
      map['account_split'] = Variable<String>(accountSplit);
    }
    if (!nullToAbsent || categorySplit != null) {
      map['category_split'] = Variable<String>(categorySplit);
    }
    map['origin'] = Variable<String>(origin);
    if (!nullToAbsent || sourceApp != null) {
      map['source_app'] = Variable<String>(sourceApp);
    }
    if (!nullToAbsent || sourceText != null) {
      map['source_text'] = Variable<String>(sourceText);
    }
    if (!nullToAbsent || captureId != null) {
      map['capture_id'] = Variable<String>(captureId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DraftsTableCompanion toCompanion(bool nullToAbsent) {
    return DraftsTableCompanion(
      id: Value(id),
      type: Value(type),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      amountCents: amountCents == null && nullToAbsent
          ? const Value.absent()
          : Value(amountCents),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      date: Value(date),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      merchantId: merchantId == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantId),
      newMerchantName: newMerchantName == null && nullToAbsent
          ? const Value.absent()
          : Value(newMerchantName),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      tagIds: Value(tagIds),
      accountSplit: accountSplit == null && nullToAbsent
          ? const Value.absent()
          : Value(accountSplit),
      categorySplit: categorySplit == null && nullToAbsent
          ? const Value.absent()
          : Value(categorySplit),
      origin: Value(origin),
      sourceApp: sourceApp == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceApp),
      sourceText: sourceText == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceText),
      captureId: captureId == null && nullToAbsent
          ? const Value.absent()
          : Value(captureId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DraftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftRow(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
      amountCents: serializer.fromJson<int?>(json['amountCents']),
      currency: serializer.fromJson<String?>(json['currency']),
      date: serializer.fromJson<String>(json['date']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      merchantId: serializer.fromJson<String?>(json['merchantId']),
      newMerchantName: serializer.fromJson<String?>(json['newMerchantName']),
      note: serializer.fromJson<String?>(json['note']),
      tagIds: serializer.fromJson<String>(json['tagIds']),
      accountSplit: serializer.fromJson<String?>(json['accountSplit']),
      categorySplit: serializer.fromJson<String?>(json['categorySplit']),
      origin: serializer.fromJson<String>(json['origin']),
      sourceApp: serializer.fromJson<String?>(json['sourceApp']),
      sourceText: serializer.fromJson<String?>(json['sourceText']),
      captureId: serializer.fromJson<String?>(json['captureId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'accountId': serializer.toJson<String?>(accountId),
      'toAccountId': serializer.toJson<String?>(toAccountId),
      'amountCents': serializer.toJson<int?>(amountCents),
      'currency': serializer.toJson<String?>(currency),
      'date': serializer.toJson<String>(date),
      'categoryId': serializer.toJson<String?>(categoryId),
      'merchantId': serializer.toJson<String?>(merchantId),
      'newMerchantName': serializer.toJson<String?>(newMerchantName),
      'note': serializer.toJson<String?>(note),
      'tagIds': serializer.toJson<String>(tagIds),
      'accountSplit': serializer.toJson<String?>(accountSplit),
      'categorySplit': serializer.toJson<String?>(categorySplit),
      'origin': serializer.toJson<String>(origin),
      'sourceApp': serializer.toJson<String?>(sourceApp),
      'sourceText': serializer.toJson<String?>(sourceText),
      'captureId': serializer.toJson<String?>(captureId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DraftRow copyWith({
    String? id,
    String? type,
    Value<String?> accountId = const Value.absent(),
    Value<String?> toAccountId = const Value.absent(),
    Value<int?> amountCents = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    String? date,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> merchantId = const Value.absent(),
    Value<String?> newMerchantName = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? tagIds,
    Value<String?> accountSplit = const Value.absent(),
    Value<String?> categorySplit = const Value.absent(),
    String? origin,
    Value<String?> sourceApp = const Value.absent(),
    Value<String?> sourceText = const Value.absent(),
    Value<String?> captureId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => DraftRow(
    id: id ?? this.id,
    type: type ?? this.type,
    accountId: accountId.present ? accountId.value : this.accountId,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    amountCents: amountCents.present ? amountCents.value : this.amountCents,
    currency: currency.present ? currency.value : this.currency,
    date: date ?? this.date,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    merchantId: merchantId.present ? merchantId.value : this.merchantId,
    newMerchantName: newMerchantName.present
        ? newMerchantName.value
        : this.newMerchantName,
    note: note.present ? note.value : this.note,
    tagIds: tagIds ?? this.tagIds,
    accountSplit: accountSplit.present ? accountSplit.value : this.accountSplit,
    categorySplit: categorySplit.present
        ? categorySplit.value
        : this.categorySplit,
    origin: origin ?? this.origin,
    sourceApp: sourceApp.present ? sourceApp.value : this.sourceApp,
    sourceText: sourceText.present ? sourceText.value : this.sourceText,
    captureId: captureId.present ? captureId.value : this.captureId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DraftRow copyWithCompanion(DraftsTableCompanion data) {
    return DraftRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      currency: data.currency.present ? data.currency.value : this.currency,
      date: data.date.present ? data.date.value : this.date,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      merchantId: data.merchantId.present
          ? data.merchantId.value
          : this.merchantId,
      newMerchantName: data.newMerchantName.present
          ? data.newMerchantName.value
          : this.newMerchantName,
      note: data.note.present ? data.note.value : this.note,
      tagIds: data.tagIds.present ? data.tagIds.value : this.tagIds,
      accountSplit: data.accountSplit.present
          ? data.accountSplit.value
          : this.accountSplit,
      categorySplit: data.categorySplit.present
          ? data.categorySplit.value
          : this.categorySplit,
      origin: data.origin.present ? data.origin.value : this.origin,
      sourceApp: data.sourceApp.present ? data.sourceApp.value : this.sourceApp,
      sourceText: data.sourceText.present
          ? data.sourceText.value
          : this.sourceText,
      captureId: data.captureId.present ? data.captureId.value : this.captureId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('date: $date, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantId: $merchantId, ')
          ..write('newMerchantName: $newMerchantName, ')
          ..write('note: $note, ')
          ..write('tagIds: $tagIds, ')
          ..write('accountSplit: $accountSplit, ')
          ..write('categorySplit: $categorySplit, ')
          ..write('origin: $origin, ')
          ..write('sourceApp: $sourceApp, ')
          ..write('sourceText: $sourceText, ')
          ..write('captureId: $captureId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    accountId,
    toAccountId,
    amountCents,
    currency,
    date,
    categoryId,
    merchantId,
    newMerchantName,
    note,
    tagIds,
    accountSplit,
    categorySplit,
    origin,
    sourceApp,
    sourceText,
    captureId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.accountId == this.accountId &&
          other.toAccountId == this.toAccountId &&
          other.amountCents == this.amountCents &&
          other.currency == this.currency &&
          other.date == this.date &&
          other.categoryId == this.categoryId &&
          other.merchantId == this.merchantId &&
          other.newMerchantName == this.newMerchantName &&
          other.note == this.note &&
          other.tagIds == this.tagIds &&
          other.accountSplit == this.accountSplit &&
          other.categorySplit == this.categorySplit &&
          other.origin == this.origin &&
          other.sourceApp == this.sourceApp &&
          other.sourceText == this.sourceText &&
          other.captureId == this.captureId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DraftsTableCompanion extends UpdateCompanion<DraftRow> {
  final Value<String> id;
  final Value<String> type;
  final Value<String?> accountId;
  final Value<String?> toAccountId;
  final Value<int?> amountCents;
  final Value<String?> currency;
  final Value<String> date;
  final Value<String?> categoryId;
  final Value<String?> merchantId;
  final Value<String?> newMerchantName;
  final Value<String?> note;
  final Value<String> tagIds;
  final Value<String?> accountSplit;
  final Value<String?> categorySplit;
  final Value<String> origin;
  final Value<String?> sourceApp;
  final Value<String?> sourceText;
  final Value<String?> captureId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DraftsTableCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.currency = const Value.absent(),
    this.date = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.newMerchantName = const Value.absent(),
    this.note = const Value.absent(),
    this.tagIds = const Value.absent(),
    this.accountSplit = const Value.absent(),
    this.categorySplit = const Value.absent(),
    this.origin = const Value.absent(),
    this.sourceApp = const Value.absent(),
    this.sourceText = const Value.absent(),
    this.captureId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftsTableCompanion.insert({
    required String id,
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.currency = const Value.absent(),
    required String date,
    this.categoryId = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.newMerchantName = const Value.absent(),
    this.note = const Value.absent(),
    this.tagIds = const Value.absent(),
    this.accountSplit = const Value.absent(),
    this.categorySplit = const Value.absent(),
    required String origin,
    this.sourceApp = const Value.absent(),
    this.sourceText = const Value.absent(),
    this.captureId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       date = Value(date),
       origin = Value(origin),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DraftRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? accountId,
    Expression<String>? toAccountId,
    Expression<int>? amountCents,
    Expression<String>? currency,
    Expression<String>? date,
    Expression<String>? categoryId,
    Expression<String>? merchantId,
    Expression<String>? newMerchantName,
    Expression<String>? note,
    Expression<String>? tagIds,
    Expression<String>? accountSplit,
    Expression<String>? categorySplit,
    Expression<String>? origin,
    Expression<String>? sourceApp,
    Expression<String>? sourceText,
    Expression<String>? captureId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (accountId != null) 'account_id': accountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (amountCents != null) 'amount_cents': amountCents,
      if (currency != null) 'currency': currency,
      if (date != null) 'date': date,
      if (categoryId != null) 'category_id': categoryId,
      if (merchantId != null) 'merchant_id': merchantId,
      if (newMerchantName != null) 'new_merchant_name': newMerchantName,
      if (note != null) 'note': note,
      if (tagIds != null) 'tag_ids': tagIds,
      if (accountSplit != null) 'account_split': accountSplit,
      if (categorySplit != null) 'category_split': categorySplit,
      if (origin != null) 'origin': origin,
      if (sourceApp != null) 'source_app': sourceApp,
      if (sourceText != null) 'source_text': sourceText,
      if (captureId != null) 'capture_id': captureId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String?>? accountId,
    Value<String?>? toAccountId,
    Value<int?>? amountCents,
    Value<String?>? currency,
    Value<String>? date,
    Value<String?>? categoryId,
    Value<String?>? merchantId,
    Value<String?>? newMerchantName,
    Value<String?>? note,
    Value<String>? tagIds,
    Value<String?>? accountSplit,
    Value<String?>? categorySplit,
    Value<String>? origin,
    Value<String?>? sourceApp,
    Value<String?>? sourceText,
    Value<String?>? captureId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DraftsTableCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      amountCents: amountCents ?? this.amountCents,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      categoryId: categoryId ?? this.categoryId,
      merchantId: merchantId ?? this.merchantId,
      newMerchantName: newMerchantName ?? this.newMerchantName,
      note: note ?? this.note,
      tagIds: tagIds ?? this.tagIds,
      accountSplit: accountSplit ?? this.accountSplit,
      categorySplit: categorySplit ?? this.categorySplit,
      origin: origin ?? this.origin,
      sourceApp: sourceApp ?? this.sourceApp,
      sourceText: sourceText ?? this.sourceText,
      captureId: captureId ?? this.captureId,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (merchantId.present) {
      map['merchant_id'] = Variable<String>(merchantId.value);
    }
    if (newMerchantName.present) {
      map['new_merchant_name'] = Variable<String>(newMerchantName.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (tagIds.present) {
      map['tag_ids'] = Variable<String>(tagIds.value);
    }
    if (accountSplit.present) {
      map['account_split'] = Variable<String>(accountSplit.value);
    }
    if (categorySplit.present) {
      map['category_split'] = Variable<String>(categorySplit.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (sourceApp.present) {
      map['source_app'] = Variable<String>(sourceApp.value);
    }
    if (sourceText.present) {
      map['source_text'] = Variable<String>(sourceText.value);
    }
    if (captureId.present) {
      map['capture_id'] = Variable<String>(captureId.value);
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
    return (StringBuffer('DraftsTableCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('date: $date, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantId: $merchantId, ')
          ..write('newMerchantName: $newMerchantName, ')
          ..write('note: $note, ')
          ..write('tagIds: $tagIds, ')
          ..write('accountSplit: $accountSplit, ')
          ..write('categorySplit: $categorySplit, ')
          ..write('origin: $origin, ')
          ..write('sourceApp: $sourceApp, ')
          ..write('sourceText: $sourceText, ')
          ..write('captureId: $captureId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationAppsTableTable extends NotificationAppsTable
    with TableInfo<$NotificationAppsTableTable, NotificationAppRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationAppsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packageMeta = const VerificationMeta(
    'package',
  );
  @override
  late final GeneratedColumn<String> package = GeneratedColumn<String>(
    'package',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reminderDraftsMeta = const VerificationMeta(
    'reminderDrafts',
  );
  @override
  late final GeneratedColumn<bool> reminderDrafts = GeneratedColumn<bool>(
    'reminder_drafts',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminder_drafts" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
    package,
    label,
    reminderDrafts,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_apps';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationAppRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('package')) {
      context.handle(
        _packageMeta,
        package.isAcceptableOrUnknown(data['package']!, _packageMeta),
      );
    } else if (isInserting) {
      context.missing(_packageMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('reminder_drafts')) {
      context.handle(
        _reminderDraftsMeta,
        reminderDrafts.isAcceptableOrUnknown(
          data['reminder_drafts']!,
          _reminderDraftsMeta,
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {package};
  @override
  NotificationAppRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationAppRow(
      package: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      reminderDrafts: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminder_drafts'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $NotificationAppsTableTable createAlias(String alias) {
    return $NotificationAppsTableTable(attachedDatabase, alias);
  }
}

class NotificationAppRow extends DataClass
    implements Insertable<NotificationAppRow> {
  /// Android package name.
  final String package;

  /// The app's name when it was added. For display only.
  final String label;

  /// When no mask matches: make a draft with only the date and the text.
  final bool reminderDrafts;
  final DateTime createdAt;
  const NotificationAppRow({
    required this.package,
    required this.label,
    required this.reminderDrafts,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['package'] = Variable<String>(package);
    map['label'] = Variable<String>(label);
    map['reminder_drafts'] = Variable<bool>(reminderDrafts);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  NotificationAppsTableCompanion toCompanion(bool nullToAbsent) {
    return NotificationAppsTableCompanion(
      package: Value(package),
      label: Value(label),
      reminderDrafts: Value(reminderDrafts),
      createdAt: Value(createdAt),
    );
  }

  factory NotificationAppRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationAppRow(
      package: serializer.fromJson<String>(json['package']),
      label: serializer.fromJson<String>(json['label']),
      reminderDrafts: serializer.fromJson<bool>(json['reminderDrafts']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'package': serializer.toJson<String>(package),
      'label': serializer.toJson<String>(label),
      'reminderDrafts': serializer.toJson<bool>(reminderDrafts),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  NotificationAppRow copyWith({
    String? package,
    String? label,
    bool? reminderDrafts,
    DateTime? createdAt,
  }) => NotificationAppRow(
    package: package ?? this.package,
    label: label ?? this.label,
    reminderDrafts: reminderDrafts ?? this.reminderDrafts,
    createdAt: createdAt ?? this.createdAt,
  );
  NotificationAppRow copyWithCompanion(NotificationAppsTableCompanion data) {
    return NotificationAppRow(
      package: data.package.present ? data.package.value : this.package,
      label: data.label.present ? data.label.value : this.label,
      reminderDrafts: data.reminderDrafts.present
          ? data.reminderDrafts.value
          : this.reminderDrafts,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationAppRow(')
          ..write('package: $package, ')
          ..write('label: $label, ')
          ..write('reminderDrafts: $reminderDrafts, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(package, label, reminderDrafts, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationAppRow &&
          other.package == this.package &&
          other.label == this.label &&
          other.reminderDrafts == this.reminderDrafts &&
          other.createdAt == this.createdAt);
}

class NotificationAppsTableCompanion
    extends UpdateCompanion<NotificationAppRow> {
  final Value<String> package;
  final Value<String> label;
  final Value<bool> reminderDrafts;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const NotificationAppsTableCompanion({
    this.package = const Value.absent(),
    this.label = const Value.absent(),
    this.reminderDrafts = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationAppsTableCompanion.insert({
    required String package,
    required String label,
    this.reminderDrafts = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : package = Value(package),
       label = Value(label),
       createdAt = Value(createdAt);
  static Insertable<NotificationAppRow> custom({
    Expression<String>? package,
    Expression<String>? label,
    Expression<bool>? reminderDrafts,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (package != null) 'package': package,
      if (label != null) 'label': label,
      if (reminderDrafts != null) 'reminder_drafts': reminderDrafts,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationAppsTableCompanion copyWith({
    Value<String>? package,
    Value<String>? label,
    Value<bool>? reminderDrafts,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return NotificationAppsTableCompanion(
      package: package ?? this.package,
      label: label ?? this.label,
      reminderDrafts: reminderDrafts ?? this.reminderDrafts,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (package.present) {
      map['package'] = Variable<String>(package.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (reminderDrafts.present) {
      map['reminder_drafts'] = Variable<bool>(reminderDrafts.value);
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
    return (StringBuffer('NotificationAppsTableCompanion(')
          ..write('package: $package, ')
          ..write('label: $label, ')
          ..write('reminderDrafts: $reminderDrafts, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationMasksTableTable extends NotificationMasksTable
    with TableInfo<$NotificationMasksTableTable, NotificationMaskRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationMasksTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageMeta = const VerificationMeta(
    'package',
  );
  @override
  late final GeneratedColumn<String> package = GeneratedColumn<String>(
    'package',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _titlePatternMeta = const VerificationMeta(
    'titlePattern',
  );
  @override
  late final GeneratedColumn<String> titlePattern = GeneratedColumn<String>(
    'title_pattern',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _textPatternMeta = const VerificationMeta(
    'textPattern',
  );
  @override
  late final GeneratedColumn<String> textPattern = GeneratedColumn<String>(
    'text_pattern',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('expense'),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
    package,
    position,
    titlePattern,
    textPattern,
    type,
    accountId,
    categoryId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_masks';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationMaskRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('package')) {
      context.handle(
        _packageMeta,
        package.isAcceptableOrUnknown(data['package']!, _packageMeta),
      );
    } else if (isInserting) {
      context.missing(_packageMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('title_pattern')) {
      context.handle(
        _titlePatternMeta,
        titlePattern.isAcceptableOrUnknown(
          data['title_pattern']!,
          _titlePatternMeta,
        ),
      );
    }
    if (data.containsKey('text_pattern')) {
      context.handle(
        _textPatternMeta,
        textPattern.isAcceptableOrUnknown(
          data['text_pattern']!,
          _textPatternMeta,
        ),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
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
  NotificationMaskRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationMaskRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      package: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      titlePattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_pattern'],
      ),
      textPattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_pattern'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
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
  $NotificationMasksTableTable createAlias(String alias) {
    return $NotificationMasksTableTable(attachedDatabase, alias);
  }
}

class NotificationMaskRow extends DataClass
    implements Insertable<NotificationMaskRow> {
  /// UUID made on the phone.
  final String id;

  /// The watched app this mask belongs to.
  final String package;

  /// Place in the app's order, 0 first (tried first).
  final int position;

  /// Patterns with `{amount}`, `{merchant}` and `*`. At least one is set.
  final String? titlePattern;
  final String? textPattern;

  /// `expense` or `income`.
  final String type;
  final String? accountId;
  final String? categoryId;
  final DateTime createdAt;
  final DateTime updatedAt;
  const NotificationMaskRow({
    required this.id,
    required this.package,
    required this.position,
    this.titlePattern,
    this.textPattern,
    required this.type,
    this.accountId,
    this.categoryId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['package'] = Variable<String>(package);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || titlePattern != null) {
      map['title_pattern'] = Variable<String>(titlePattern);
    }
    if (!nullToAbsent || textPattern != null) {
      map['text_pattern'] = Variable<String>(textPattern);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  NotificationMasksTableCompanion toCompanion(bool nullToAbsent) {
    return NotificationMasksTableCompanion(
      id: Value(id),
      package: Value(package),
      position: Value(position),
      titlePattern: titlePattern == null && nullToAbsent
          ? const Value.absent()
          : Value(titlePattern),
      textPattern: textPattern == null && nullToAbsent
          ? const Value.absent()
          : Value(textPattern),
      type: Value(type),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory NotificationMaskRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationMaskRow(
      id: serializer.fromJson<String>(json['id']),
      package: serializer.fromJson<String>(json['package']),
      position: serializer.fromJson<int>(json['position']),
      titlePattern: serializer.fromJson<String?>(json['titlePattern']),
      textPattern: serializer.fromJson<String?>(json['textPattern']),
      type: serializer.fromJson<String>(json['type']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'package': serializer.toJson<String>(package),
      'position': serializer.toJson<int>(position),
      'titlePattern': serializer.toJson<String?>(titlePattern),
      'textPattern': serializer.toJson<String?>(textPattern),
      'type': serializer.toJson<String>(type),
      'accountId': serializer.toJson<String?>(accountId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  NotificationMaskRow copyWith({
    String? id,
    String? package,
    int? position,
    Value<String?> titlePattern = const Value.absent(),
    Value<String?> textPattern = const Value.absent(),
    String? type,
    Value<String?> accountId = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => NotificationMaskRow(
    id: id ?? this.id,
    package: package ?? this.package,
    position: position ?? this.position,
    titlePattern: titlePattern.present ? titlePattern.value : this.titlePattern,
    textPattern: textPattern.present ? textPattern.value : this.textPattern,
    type: type ?? this.type,
    accountId: accountId.present ? accountId.value : this.accountId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  NotificationMaskRow copyWithCompanion(NotificationMasksTableCompanion data) {
    return NotificationMaskRow(
      id: data.id.present ? data.id.value : this.id,
      package: data.package.present ? data.package.value : this.package,
      position: data.position.present ? data.position.value : this.position,
      titlePattern: data.titlePattern.present
          ? data.titlePattern.value
          : this.titlePattern,
      textPattern: data.textPattern.present
          ? data.textPattern.value
          : this.textPattern,
      type: data.type.present ? data.type.value : this.type,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationMaskRow(')
          ..write('id: $id, ')
          ..write('package: $package, ')
          ..write('position: $position, ')
          ..write('titlePattern: $titlePattern, ')
          ..write('textPattern: $textPattern, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    package,
    position,
    titlePattern,
    textPattern,
    type,
    accountId,
    categoryId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationMaskRow &&
          other.id == this.id &&
          other.package == this.package &&
          other.position == this.position &&
          other.titlePattern == this.titlePattern &&
          other.textPattern == this.textPattern &&
          other.type == this.type &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class NotificationMasksTableCompanion
    extends UpdateCompanion<NotificationMaskRow> {
  final Value<String> id;
  final Value<String> package;
  final Value<int> position;
  final Value<String?> titlePattern;
  final Value<String?> textPattern;
  final Value<String> type;
  final Value<String?> accountId;
  final Value<String?> categoryId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const NotificationMasksTableCompanion({
    this.id = const Value.absent(),
    this.package = const Value.absent(),
    this.position = const Value.absent(),
    this.titlePattern = const Value.absent(),
    this.textPattern = const Value.absent(),
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationMasksTableCompanion.insert({
    required String id,
    required String package,
    this.position = const Value.absent(),
    this.titlePattern = const Value.absent(),
    this.textPattern = const Value.absent(),
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       package = Value(package),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NotificationMaskRow> custom({
    Expression<String>? id,
    Expression<String>? package,
    Expression<int>? position,
    Expression<String>? titlePattern,
    Expression<String>? textPattern,
    Expression<String>? type,
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (package != null) 'package': package,
      if (position != null) 'position': position,
      if (titlePattern != null) 'title_pattern': titlePattern,
      if (textPattern != null) 'text_pattern': textPattern,
      if (type != null) 'type': type,
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationMasksTableCompanion copyWith({
    Value<String>? id,
    Value<String>? package,
    Value<int>? position,
    Value<String?>? titlePattern,
    Value<String?>? textPattern,
    Value<String>? type,
    Value<String?>? accountId,
    Value<String?>? categoryId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return NotificationMasksTableCompanion(
      id: id ?? this.id,
      package: package ?? this.package,
      position: position ?? this.position,
      titlePattern: titlePattern ?? this.titlePattern,
      textPattern: textPattern ?? this.textPattern,
      type: type ?? this.type,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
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
    if (package.present) {
      map['package'] = Variable<String>(package.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (titlePattern.present) {
      map['title_pattern'] = Variable<String>(titlePattern.value);
    }
    if (textPattern.present) {
      map['text_pattern'] = Variable<String>(textPattern.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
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
    return (StringBuffer('NotificationMasksTableCompanion(')
          ..write('id: $id, ')
          ..write('package: $package, ')
          ..write('position: $position, ')
          ..write('titlePattern: $titlePattern, ')
          ..write('textPattern: $textPattern, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingTagsTableTable extends PendingTagsTable
    with TableInfo<$PendingTagsTableTable, PendingTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingTagsTableTable(this.attachedDatabase, [this._alias]);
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
  List<GeneratedColumn> get $columns => [id, name, color, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingTagRow> instance, {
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
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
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
  PendingTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingTagRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PendingTagsTableTable createAlias(String alias) {
    return $PendingTagsTableTable(attachedDatabase, alias);
  }
}

class PendingTagRow extends DataClass implements Insertable<PendingTagRow> {
  final String id;
  final String name;

  /// Hex such as `#3b82f6`, chosen by the app.
  final String color;
  final DateTime createdAt;
  const PendingTagRow({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<String>(color);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PendingTagsTableCompanion toCompanion(bool nullToAbsent) {
    return PendingTagsTableCompanion(
      id: Value(id),
      name: Value(name),
      color: Value(color),
      createdAt: Value(createdAt),
    );
  }

  factory PendingTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingTagRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String>(json['color']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String>(color),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PendingTagRow copyWith({
    String? id,
    String? name,
    String? color,
    DateTime? createdAt,
  }) => PendingTagRow(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    createdAt: createdAt ?? this.createdAt,
  );
  PendingTagRow copyWithCompanion(PendingTagsTableCompanion data) {
    return PendingTagRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingTagRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, color, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingTagRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.createdAt == this.createdAt);
}

class PendingTagsTableCompanion extends UpdateCompanion<PendingTagRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> color;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PendingTagsTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingTagsTableCompanion.insert({
    required String id,
    required String name,
    required String color,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       color = Value(color),
       createdAt = Value(createdAt);
  static Insertable<PendingTagRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingTagsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? color,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PendingTagsTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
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
    return (StringBuffer('PendingTagsTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('createdAt: $createdAt, ')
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
  late final $CategoriesTableTable categoriesTable = $CategoriesTableTable(
    this,
  );
  late final $EntriesTableTable entriesTable = $EntriesTableTable(this);
  late final $TagsTableTable tagsTable = $TagsTableTable(this);
  late final $MerchantsTableTable merchantsTable = $MerchantsTableTable(this);
  late final $CategoryUsageTableTable categoryUsageTable =
      $CategoryUsageTableTable(this);
  late final $NoteHistoryTableTable noteHistoryTable = $NoteHistoryTableTable(
    this,
  );
  late final $ShortcutsTableTable shortcutsTable = $ShortcutsTableTable(this);
  late final $BudgetsTableTable budgetsTable = $BudgetsTableTable(this);
  late final $DiagnosticsTableTable diagnosticsTable = $DiagnosticsTableTable(
    this,
  );
  late final $DraftsTableTable draftsTable = $DraftsTableTable(this);
  late final $NotificationAppsTableTable notificationAppsTable =
      $NotificationAppsTableTable(this);
  late final $NotificationMasksTableTable notificationMasksTable =
      $NotificationMasksTableTable(this);
  late final $PendingTagsTableTable pendingTagsTable = $PendingTagsTableTable(
    this,
  );
  late final Index entriesSyncState = Index(
    'entries_sync_state',
    'CREATE INDEX entries_sync_state ON entries (sync_state)',
  );
  late final Index entriesDate = Index(
    'entries_date',
    'CREATE INDEX entries_date ON entries (date)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    settingsTable,
    familySettingsTable,
    accountsTable,
    categoriesTable,
    entriesTable,
    tagsTable,
    merchantsTable,
    categoryUsageTable,
    noteHistoryTable,
    shortcutsTable,
    budgetsTable,
    diagnosticsTable,
    draftsTable,
    notificationAppsTable,
    notificationMasksTable,
    pendingTagsTable,
    entriesSyncState,
    entriesDate,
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
      Value<bool> showOnHome,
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
      Value<bool> showOnHome,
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

  ColumnFilters<bool> get showOnHome => $composableBuilder(
    column: $table.showOnHome,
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

  ColumnOrderings<bool> get showOnHome => $composableBuilder(
    column: $table.showOnHome,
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

  GeneratedColumn<bool> get showOnHome => $composableBuilder(
    column: $table.showOnHome,
    builder: (column) => column,
  );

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
                Value<bool> showOnHome = const Value.absent(),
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
                showOnHome: showOnHome,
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
                Value<bool> showOnHome = const Value.absent(),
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
                showOnHome: showOnHome,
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
typedef $$CategoriesTableTableCreateCompanionBuilder =
    CategoriesTableCompanion Function({
      required String id,
      required String name,
      Value<String?> color,
      Value<String?> icon,
      Value<String?> parentId,
      Value<String?> parentName,
      required DateTime fetchedAt,
      Value<DateTime?> goneOnServerAt,
      Value<int> rowid,
    });
typedef $$CategoriesTableTableUpdateCompanionBuilder =
    CategoriesTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> color,
      Value<String?> icon,
      Value<String?> parentId,
      Value<String?> parentName,
      Value<DateTime> fetchedAt,
      Value<DateTime?> goneOnServerAt,
      Value<int> rowid,
    });

class $$CategoriesTableTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTableTable> {
  $$CategoriesTableTableFilterComposer({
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

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentName => $composableBuilder(
    column: $table.parentName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTableTable> {
  $$CategoriesTableTableOrderingComposer({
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

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentName => $composableBuilder(
    column: $table.parentName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTableTable> {
  $$CategoriesTableTableAnnotationComposer({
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

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get parentName => $composableBuilder(
    column: $table.parentName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => column,
  );
}

class $$CategoriesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTableTable,
          CategoryRow,
          $$CategoriesTableTableFilterComposer,
          $$CategoriesTableTableOrderingComposer,
          $$CategoriesTableTableAnnotationComposer,
          $$CategoriesTableTableCreateCompanionBuilder,
          $$CategoriesTableTableUpdateCompanionBuilder,
          (
            CategoryRow,
            BaseReferences<_$AppDatabase, $CategoriesTableTable, CategoryRow>,
          ),
          CategoryRow,
          PrefetchHooks Function()
        > {
  $$CategoriesTableTableTableManager(
    _$AppDatabase db,
    $CategoriesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String?> parentName = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesTableCompanion(
                id: id,
                name: name,
                color: color,
                icon: icon,
                parentId: parentId,
                parentName: parentName,
                fetchedAt: fetchedAt,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> color = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String?> parentName = const Value.absent(),
                required DateTime fetchedAt,
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesTableCompanion.insert(
                id: id,
                name: name,
                color: color,
                icon: icon,
                parentId: parentId,
                parentName: parentName,
                fetchedAt: fetchedAt,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTableTable, CategoryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CategoriesTableTable,
                    CategoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTableTable,
      CategoryRow,
      $$CategoriesTableTableFilterComposer,
      $$CategoriesTableTableOrderingComposer,
      $$CategoriesTableTableAnnotationComposer,
      $$CategoriesTableTableCreateCompanionBuilder,
      $$CategoriesTableTableUpdateCompanionBuilder,
      (
        CategoryRow,
        BaseReferences<_$AppDatabase, $CategoriesTableTable, CategoryRow>,
      ),
      CategoryRow,
      PrefetchHooks Function()
    >;
typedef $$EntriesTableTableCreateCompanionBuilder =
    EntriesTableCompanion Function({
      required String localId,
      Value<String?> serverId,
      Value<String?> externalId,
      required String type,
      Value<String?> transferGroupId,
      required String accountId,
      required int amountCents,
      required String currency,
      required String date,
      Value<String?> categoryId,
      Value<String?> merchantId,
      Value<String?> newMerchantName,
      Value<String> tagIds,
      required String name,
      Value<String?> notes,
      required String origin,
      required String syncState,
      Value<String> attempt,
      Value<String?> attemptedAccountId,
      Value<String?> baseSnapshot,
      Value<DateTime?> unsyncedSince,
      Value<int> attemptCount,
      Value<DateTime?> lastAttemptAt,
      Value<DateTime?> nextAttemptAt,
      Value<String?> lastError,
      Value<String?> readOnlyReason,
      Value<String?> splitLines,
      Value<bool> splitSent,
      Value<String?> kind,
      Value<bool> excluded,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$EntriesTableTableUpdateCompanionBuilder =
    EntriesTableCompanion Function({
      Value<String> localId,
      Value<String?> serverId,
      Value<String?> externalId,
      Value<String> type,
      Value<String?> transferGroupId,
      Value<String> accountId,
      Value<int> amountCents,
      Value<String> currency,
      Value<String> date,
      Value<String?> categoryId,
      Value<String?> merchantId,
      Value<String?> newMerchantName,
      Value<String> tagIds,
      Value<String> name,
      Value<String?> notes,
      Value<String> origin,
      Value<String> syncState,
      Value<String> attempt,
      Value<String?> attemptedAccountId,
      Value<String?> baseSnapshot,
      Value<DateTime?> unsyncedSince,
      Value<int> attemptCount,
      Value<DateTime?> lastAttemptAt,
      Value<DateTime?> nextAttemptAt,
      Value<String?> lastError,
      Value<String?> readOnlyReason,
      Value<String?> splitLines,
      Value<bool> splitSent,
      Value<String?> kind,
      Value<bool> excluded,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$EntriesTableTableFilterComposer
    extends Composer<_$AppDatabase, $EntriesTableTable> {
  $$EntriesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferGroupId => $composableBuilder(
    column: $table.transferGroupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagIds => $composableBuilder(
    column: $table.tagIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attemptedAccountId => $composableBuilder(
    column: $table.attemptedAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseSnapshot => $composableBuilder(
    column: $table.baseSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get unsyncedSince => $composableBuilder(
    column: $table.unsyncedSince,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readOnlyReason => $composableBuilder(
    column: $table.readOnlyReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get splitLines => $composableBuilder(
    column: $table.splitLines,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get splitSent => $composableBuilder(
    column: $table.splitSent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get excluded => $composableBuilder(
    column: $table.excluded,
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

class $$EntriesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EntriesTableTable> {
  $$EntriesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferGroupId => $composableBuilder(
    column: $table.transferGroupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagIds => $composableBuilder(
    column: $table.tagIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attemptedAccountId => $composableBuilder(
    column: $table.attemptedAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseSnapshot => $composableBuilder(
    column: $table.baseSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get unsyncedSince => $composableBuilder(
    column: $table.unsyncedSince,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readOnlyReason => $composableBuilder(
    column: $table.readOnlyReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get splitLines => $composableBuilder(
    column: $table.splitLines,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get splitSent => $composableBuilder(
    column: $table.splitSent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get excluded => $composableBuilder(
    column: $table.excluded,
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

class $$EntriesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntriesTableTable> {
  $$EntriesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get transferGroupId => $composableBuilder(
    column: $table.transferGroupId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagIds =>
      $composableBuilder(column: $table.tagIds, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get attempt =>
      $composableBuilder(column: $table.attempt, builder: (column) => column);

  GeneratedColumn<String> get attemptedAccountId => $composableBuilder(
    column: $table.attemptedAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseSnapshot => $composableBuilder(
    column: $table.baseSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get unsyncedSince => $composableBuilder(
    column: $table.unsyncedSince,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get readOnlyReason => $composableBuilder(
    column: $table.readOnlyReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get splitLines => $composableBuilder(
    column: $table.splitLines,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get splitSent =>
      $composableBuilder(column: $table.splitSent, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<bool> get excluded =>
      $composableBuilder(column: $table.excluded, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EntriesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntriesTableTable,
          EntryRow,
          $$EntriesTableTableFilterComposer,
          $$EntriesTableTableOrderingComposer,
          $$EntriesTableTableAnnotationComposer,
          $$EntriesTableTableCreateCompanionBuilder,
          $$EntriesTableTableUpdateCompanionBuilder,
          (
            EntryRow,
            BaseReferences<_$AppDatabase, $EntriesTableTable, EntryRow>,
          ),
          EntryRow,
          PrefetchHooks Function()
        > {
  $$EntriesTableTableTableManager(_$AppDatabase db, $EntriesTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntriesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntriesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntriesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> transferGroupId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchantId = const Value.absent(),
                Value<String?> newMerchantName = const Value.absent(),
                Value<String> tagIds = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> attempt = const Value.absent(),
                Value<String?> attemptedAccountId = const Value.absent(),
                Value<String?> baseSnapshot = const Value.absent(),
                Value<DateTime?> unsyncedSince = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> readOnlyReason = const Value.absent(),
                Value<String?> splitLines = const Value.absent(),
                Value<bool> splitSent = const Value.absent(),
                Value<String?> kind = const Value.absent(),
                Value<bool> excluded = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntriesTableCompanion(
                localId: localId,
                serverId: serverId,
                externalId: externalId,
                type: type,
                transferGroupId: transferGroupId,
                accountId: accountId,
                amountCents: amountCents,
                currency: currency,
                date: date,
                categoryId: categoryId,
                merchantId: merchantId,
                newMerchantName: newMerchantName,
                tagIds: tagIds,
                name: name,
                notes: notes,
                origin: origin,
                syncState: syncState,
                attempt: attempt,
                attemptedAccountId: attemptedAccountId,
                baseSnapshot: baseSnapshot,
                unsyncedSince: unsyncedSince,
                attemptCount: attemptCount,
                lastAttemptAt: lastAttemptAt,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                readOnlyReason: readOnlyReason,
                splitLines: splitLines,
                splitSent: splitSent,
                kind: kind,
                excluded: excluded,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<String?> serverId = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                required String type,
                Value<String?> transferGroupId = const Value.absent(),
                required String accountId,
                required int amountCents,
                required String currency,
                required String date,
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchantId = const Value.absent(),
                Value<String?> newMerchantName = const Value.absent(),
                Value<String> tagIds = const Value.absent(),
                required String name,
                Value<String?> notes = const Value.absent(),
                required String origin,
                required String syncState,
                Value<String> attempt = const Value.absent(),
                Value<String?> attemptedAccountId = const Value.absent(),
                Value<String?> baseSnapshot = const Value.absent(),
                Value<DateTime?> unsyncedSince = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> readOnlyReason = const Value.absent(),
                Value<String?> splitLines = const Value.absent(),
                Value<bool> splitSent = const Value.absent(),
                Value<String?> kind = const Value.absent(),
                Value<bool> excluded = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => EntriesTableCompanion.insert(
                localId: localId,
                serverId: serverId,
                externalId: externalId,
                type: type,
                transferGroupId: transferGroupId,
                accountId: accountId,
                amountCents: amountCents,
                currency: currency,
                date: date,
                categoryId: categoryId,
                merchantId: merchantId,
                newMerchantName: newMerchantName,
                tagIds: tagIds,
                name: name,
                notes: notes,
                origin: origin,
                syncState: syncState,
                attempt: attempt,
                attemptedAccountId: attemptedAccountId,
                baseSnapshot: baseSnapshot,
                unsyncedSince: unsyncedSince,
                attemptCount: attemptCount,
                lastAttemptAt: lastAttemptAt,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                readOnlyReason: readOnlyReason,
                splitLines: splitLines,
                splitSent: splitSent,
                kind: kind,
                excluded: excluded,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntriesTableTable, EntryRow>(table),
                  BaseReferences<_$AppDatabase, $EntriesTableTable, EntryRow>(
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

typedef $$EntriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntriesTableTable,
      EntryRow,
      $$EntriesTableTableFilterComposer,
      $$EntriesTableTableOrderingComposer,
      $$EntriesTableTableAnnotationComposer,
      $$EntriesTableTableCreateCompanionBuilder,
      $$EntriesTableTableUpdateCompanionBuilder,
      (EntryRow, BaseReferences<_$AppDatabase, $EntriesTableTable, EntryRow>),
      EntryRow,
      PrefetchHooks Function()
    >;
typedef $$TagsTableTableCreateCompanionBuilder = TagsTableCompanion Function({
  required String id,
  required String name,
  Value<String?> color,
  required DateTime fetchedAt,
  Value<DateTime?> goneOnServerAt,
  Value<int> rowid,
});
typedef $$TagsTableTableUpdateCompanionBuilder = TagsTableCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> color,
  Value<DateTime> fetchedAt,
  Value<DateTime?> goneOnServerAt,
  Value<int> rowid,
});

class $$TagsTableTableFilterComposer
    extends Composer<_$AppDatabase, $TagsTableTable> {
  $$TagsTableTableFilterComposer({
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

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TagsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $TagsTableTable> {
  $$TagsTableTableOrderingComposer({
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

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagsTableTable> {
  $$TagsTableTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => column,
  );
}

class $$TagsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagsTableTable,
          TagRow,
          $$TagsTableTableFilterComposer,
          $$TagsTableTableOrderingComposer,
          $$TagsTableTableAnnotationComposer,
          $$TagsTableTableCreateCompanionBuilder,
          $$TagsTableTableUpdateCompanionBuilder,
          (TagRow, BaseReferences<_$AppDatabase, $TagsTableTable, TagRow>),
          TagRow,
          PrefetchHooks Function()
        > {
  $$TagsTableTableTableManager(_$AppDatabase db, $TagsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsTableCompanion(
                id: id,
                name: name,
                color: color,
                fetchedAt: fetchedAt,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> color = const Value.absent(),
                required DateTime fetchedAt,
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsTableCompanion.insert(
                id: id,
                name: name,
                color: color,
                fetchedAt: fetchedAt,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TagsTableTable, TagRow>(table),
                  BaseReferences<_$AppDatabase, $TagsTableTable, TagRow>(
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

typedef $$TagsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagsTableTable,
      TagRow,
      $$TagsTableTableFilterComposer,
      $$TagsTableTableOrderingComposer,
      $$TagsTableTableAnnotationComposer,
      $$TagsTableTableCreateCompanionBuilder,
      $$TagsTableTableUpdateCompanionBuilder,
      (TagRow, BaseReferences<_$AppDatabase, $TagsTableTable, TagRow>),
      TagRow,
      PrefetchHooks Function()
    >;
typedef $$MerchantsTableTableCreateCompanionBuilder =
    MerchantsTableCompanion Function({
      required String id,
      required String name,
      Value<String?> type,
      required DateTime fetchedAt,
      Value<DateTime?> goneOnServerAt,
      Value<int> rowid,
    });
typedef $$MerchantsTableTableUpdateCompanionBuilder =
    MerchantsTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> type,
      Value<DateTime> fetchedAt,
      Value<DateTime?> goneOnServerAt,
      Value<int> rowid,
    });

class $$MerchantsTableTableFilterComposer
    extends Composer<_$AppDatabase, $MerchantsTableTable> {
  $$MerchantsTableTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MerchantsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MerchantsTableTable> {
  $$MerchantsTableTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MerchantsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MerchantsTableTable> {
  $$MerchantsTableTableAnnotationComposer({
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

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get goneOnServerAt => $composableBuilder(
    column: $table.goneOnServerAt,
    builder: (column) => column,
  );
}

class $$MerchantsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MerchantsTableTable,
          MerchantRow,
          $$MerchantsTableTableFilterComposer,
          $$MerchantsTableTableOrderingComposer,
          $$MerchantsTableTableAnnotationComposer,
          $$MerchantsTableTableCreateCompanionBuilder,
          $$MerchantsTableTableUpdateCompanionBuilder,
          (
            MerchantRow,
            BaseReferences<_$AppDatabase, $MerchantsTableTable, MerchantRow>,
          ),
          MerchantRow,
          PrefetchHooks Function()
        > {
  $$MerchantsTableTableTableManager(
    _$AppDatabase db,
    $MerchantsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> type = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MerchantsTableCompanion(
                id: id,
                name: name,
                type: type,
                fetchedAt: fetchedAt,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> type = const Value.absent(),
                required DateTime fetchedAt,
                Value<DateTime?> goneOnServerAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MerchantsTableCompanion.insert(
                id: id,
                name: name,
                type: type,
                fetchedAt: fetchedAt,
                goneOnServerAt: goneOnServerAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantsTableTable, MerchantRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MerchantsTableTable,
                    MerchantRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MerchantsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MerchantsTableTable,
      MerchantRow,
      $$MerchantsTableTableFilterComposer,
      $$MerchantsTableTableOrderingComposer,
      $$MerchantsTableTableAnnotationComposer,
      $$MerchantsTableTableCreateCompanionBuilder,
      $$MerchantsTableTableUpdateCompanionBuilder,
      (
        MerchantRow,
        BaseReferences<_$AppDatabase, $MerchantsTableTable, MerchantRow>,
      ),
      MerchantRow,
      PrefetchHooks Function()
    >;
typedef $$CategoryUsageTableTableCreateCompanionBuilder =
    CategoryUsageTableCompanion Function({
      required String categoryId,
      Value<int> useCount90d,
      Value<int> rowid,
    });
typedef $$CategoryUsageTableTableUpdateCompanionBuilder =
    CategoryUsageTableCompanion Function({
      Value<String> categoryId,
      Value<int> useCount90d,
      Value<int> rowid,
    });

class $$CategoryUsageTableTableFilterComposer
    extends Composer<_$AppDatabase, $CategoryUsageTableTable> {
  $$CategoryUsageTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get useCount90d => $composableBuilder(
    column: $table.useCount90d,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoryUsageTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoryUsageTableTable> {
  $$CategoryUsageTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get useCount90d => $composableBuilder(
    column: $table.useCount90d,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoryUsageTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoryUsageTableTable> {
  $$CategoryUsageTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get useCount90d => $composableBuilder(
    column: $table.useCount90d,
    builder: (column) => column,
  );
}

class $$CategoryUsageTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoryUsageTableTable,
          CategoryUsageRow,
          $$CategoryUsageTableTableFilterComposer,
          $$CategoryUsageTableTableOrderingComposer,
          $$CategoryUsageTableTableAnnotationComposer,
          $$CategoryUsageTableTableCreateCompanionBuilder,
          $$CategoryUsageTableTableUpdateCompanionBuilder,
          (
            CategoryUsageRow,
            BaseReferences<
              _$AppDatabase,
              $CategoryUsageTableTable,
              CategoryUsageRow
            >,
          ),
          CategoryUsageRow,
          PrefetchHooks Function()
        > {
  $$CategoryUsageTableTableTableManager(
    _$AppDatabase db,
    $CategoryUsageTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoryUsageTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoryUsageTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoryUsageTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> categoryId = const Value.absent(),
                Value<int> useCount90d = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryUsageTableCompanion(
                categoryId: categoryId,
                useCount90d: useCount90d,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String categoryId,
                Value<int> useCount90d = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryUsageTableCompanion.insert(
                categoryId: categoryId,
                useCount90d: useCount90d,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoryUsageTableTable, CategoryUsageRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CategoryUsageTableTable,
                    CategoryUsageRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoryUsageTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoryUsageTableTable,
      CategoryUsageRow,
      $$CategoryUsageTableTableFilterComposer,
      $$CategoryUsageTableTableOrderingComposer,
      $$CategoryUsageTableTableAnnotationComposer,
      $$CategoryUsageTableTableCreateCompanionBuilder,
      $$CategoryUsageTableTableUpdateCompanionBuilder,
      (
        CategoryUsageRow,
        BaseReferences<
          _$AppDatabase,
          $CategoryUsageTableTable,
          CategoryUsageRow
        >,
      ),
      CategoryUsageRow,
      PrefetchHooks Function()
    >;
typedef $$NoteHistoryTableTableCreateCompanionBuilder =
    NoteHistoryTableCompanion Function({
      required String noteText,
      Value<int> useCount,
      required DateTime lastUsedAt,
      Value<int> rowid,
    });
typedef $$NoteHistoryTableTableUpdateCompanionBuilder =
    NoteHistoryTableCompanion Function({
      Value<String> noteText,
      Value<int> useCount,
      Value<DateTime> lastUsedAt,
      Value<int> rowid,
    });

class $$NoteHistoryTableTableFilterComposer
    extends Composer<_$AppDatabase, $NoteHistoryTableTable> {
  $$NoteHistoryTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get noteText => $composableBuilder(
    column: $table.noteText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get useCount => $composableBuilder(
    column: $table.useCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NoteHistoryTableTableOrderingComposer
    extends Composer<_$AppDatabase, $NoteHistoryTableTable> {
  $$NoteHistoryTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get noteText => $composableBuilder(
    column: $table.noteText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get useCount => $composableBuilder(
    column: $table.useCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NoteHistoryTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $NoteHistoryTableTable> {
  $$NoteHistoryTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get noteText =>
      $composableBuilder(column: $table.noteText, builder: (column) => column);

  GeneratedColumn<int> get useCount =>
      $composableBuilder(column: $table.useCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => column,
  );
}

class $$NoteHistoryTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NoteHistoryTableTable,
          NoteHistoryRow,
          $$NoteHistoryTableTableFilterComposer,
          $$NoteHistoryTableTableOrderingComposer,
          $$NoteHistoryTableTableAnnotationComposer,
          $$NoteHistoryTableTableCreateCompanionBuilder,
          $$NoteHistoryTableTableUpdateCompanionBuilder,
          (
            NoteHistoryRow,
            BaseReferences<
              _$AppDatabase,
              $NoteHistoryTableTable,
              NoteHistoryRow
            >,
          ),
          NoteHistoryRow,
          PrefetchHooks Function()
        > {
  $$NoteHistoryTableTableTableManager(
    _$AppDatabase db,
    $NoteHistoryTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NoteHistoryTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NoteHistoryTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NoteHistoryTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> noteText = const Value.absent(),
                Value<int> useCount = const Value.absent(),
                Value<DateTime> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NoteHistoryTableCompanion(
                noteText: noteText,
                useCount: useCount,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String noteText,
                Value<int> useCount = const Value.absent(),
                required DateTime lastUsedAt,
                Value<int> rowid = const Value.absent(),
              }) => NoteHistoryTableCompanion.insert(
                noteText: noteText,
                useCount: useCount,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NoteHistoryTableTable, NoteHistoryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $NoteHistoryTableTable,
                    NoteHistoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NoteHistoryTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NoteHistoryTableTable,
      NoteHistoryRow,
      $$NoteHistoryTableTableFilterComposer,
      $$NoteHistoryTableTableOrderingComposer,
      $$NoteHistoryTableTableAnnotationComposer,
      $$NoteHistoryTableTableCreateCompanionBuilder,
      $$NoteHistoryTableTableUpdateCompanionBuilder,
      (
        NoteHistoryRow,
        BaseReferences<_$AppDatabase, $NoteHistoryTableTable, NoteHistoryRow>,
      ),
      NoteHistoryRow,
      PrefetchHooks Function()
    >;
typedef $$ShortcutsTableTableCreateCompanionBuilder =
    ShortcutsTableCompanion Function({
      required String id,
      required String label,
      Value<int> position,
      Value<String> type,
      Value<String?> accountId,
      Value<String?> toAccountId,
      Value<String?> categoryId,
      Value<String?> merchantId,
      Value<String?> newMerchantName,
      Value<String?> note,
      Value<int?> amountCents,
      Value<String?> currency,
      Value<String> tagIds,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ShortcutsTableTableUpdateCompanionBuilder =
    ShortcutsTableCompanion Function({
      Value<String> id,
      Value<String> label,
      Value<int> position,
      Value<String> type,
      Value<String?> accountId,
      Value<String?> toAccountId,
      Value<String?> categoryId,
      Value<String?> merchantId,
      Value<String?> newMerchantName,
      Value<String?> note,
      Value<int?> amountCents,
      Value<String?> currency,
      Value<String> tagIds,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ShortcutsTableTableFilterComposer
    extends Composer<_$AppDatabase, $ShortcutsTableTable> {
  $$ShortcutsTableTableFilterComposer({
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

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagIds => $composableBuilder(
    column: $table.tagIds,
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

class $$ShortcutsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ShortcutsTableTable> {
  $$ShortcutsTableTableOrderingComposer({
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

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagIds => $composableBuilder(
    column: $table.tagIds,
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

class $$ShortcutsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShortcutsTableTable> {
  $$ShortcutsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get tagIds =>
      $composableBuilder(column: $table.tagIds, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ShortcutsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShortcutsTableTable,
          ShortcutRow,
          $$ShortcutsTableTableFilterComposer,
          $$ShortcutsTableTableOrderingComposer,
          $$ShortcutsTableTableAnnotationComposer,
          $$ShortcutsTableTableCreateCompanionBuilder,
          $$ShortcutsTableTableUpdateCompanionBuilder,
          (
            ShortcutRow,
            BaseReferences<_$AppDatabase, $ShortcutsTableTable, ShortcutRow>,
          ),
          ShortcutRow,
          PrefetchHooks Function()
        > {
  $$ShortcutsTableTableTableManager(
    _$AppDatabase db,
    $ShortcutsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShortcutsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShortcutsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShortcutsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> toAccountId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchantId = const Value.absent(),
                Value<String?> newMerchantName = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> amountCents = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String> tagIds = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShortcutsTableCompanion(
                id: id,
                label: label,
                position: position,
                type: type,
                accountId: accountId,
                toAccountId: toAccountId,
                categoryId: categoryId,
                merchantId: merchantId,
                newMerchantName: newMerchantName,
                note: note,
                amountCents: amountCents,
                currency: currency,
                tagIds: tagIds,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String label,
                Value<int> position = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> toAccountId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchantId = const Value.absent(),
                Value<String?> newMerchantName = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> amountCents = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String> tagIds = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ShortcutsTableCompanion.insert(
                id: id,
                label: label,
                position: position,
                type: type,
                accountId: accountId,
                toAccountId: toAccountId,
                categoryId: categoryId,
                merchantId: merchantId,
                newMerchantName: newMerchantName,
                note: note,
                amountCents: amountCents,
                currency: currency,
                tagIds: tagIds,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ShortcutsTableTable, ShortcutRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ShortcutsTableTable,
                    ShortcutRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ShortcutsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShortcutsTableTable,
      ShortcutRow,
      $$ShortcutsTableTableFilterComposer,
      $$ShortcutsTableTableOrderingComposer,
      $$ShortcutsTableTableAnnotationComposer,
      $$ShortcutsTableTableCreateCompanionBuilder,
      $$ShortcutsTableTableUpdateCompanionBuilder,
      (
        ShortcutRow,
        BaseReferences<_$AppDatabase, $ShortcutsTableTable, ShortcutRow>,
      ),
      ShortcutRow,
      PrefetchHooks Function()
    >;
typedef $$BudgetsTableTableCreateCompanionBuilder =
    BudgetsTableCompanion Function({
      required String periodStart,
      required String categoryId,
      Value<String?> parentId,
      required String currency,
      required int availableCents,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$BudgetsTableTableUpdateCompanionBuilder =
    BudgetsTableCompanion Function({
      Value<String> periodStart,
      Value<String> categoryId,
      Value<String?> parentId,
      Value<String> currency,
      Value<int> availableCents,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$BudgetsTableTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetsTableTable> {
  $$BudgetsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get availableCents => $composableBuilder(
    column: $table.availableCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetsTableTable> {
  $$BudgetsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get availableCents => $composableBuilder(
    column: $table.availableCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetsTableTable> {
  $$BudgetsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<int> get availableCents => $composableBuilder(
    column: $table.availableCents,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$BudgetsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetsTableTable,
          BudgetLineRow,
          $$BudgetsTableTableFilterComposer,
          $$BudgetsTableTableOrderingComposer,
          $$BudgetsTableTableAnnotationComposer,
          $$BudgetsTableTableCreateCompanionBuilder,
          $$BudgetsTableTableUpdateCompanionBuilder,
          (
            BudgetLineRow,
            BaseReferences<_$AppDatabase, $BudgetsTableTable, BudgetLineRow>,
          ),
          BudgetLineRow,
          PrefetchHooks Function()
        > {
  $$BudgetsTableTableTableManager(_$AppDatabase db, $BudgetsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> periodStart = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> availableCents = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetsTableCompanion(
                periodStart: periodStart,
                categoryId: categoryId,
                parentId: parentId,
                currency: currency,
                availableCents: availableCents,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String periodStart,
                required String categoryId,
                Value<String?> parentId = const Value.absent(),
                required String currency,
                required int availableCents,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetsTableCompanion.insert(
                periodStart: periodStart,
                categoryId: categoryId,
                parentId: parentId,
                currency: currency,
                availableCents: availableCents,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BudgetsTableTable, BudgetLineRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BudgetsTableTable,
                    BudgetLineRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BudgetsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetsTableTable,
      BudgetLineRow,
      $$BudgetsTableTableFilterComposer,
      $$BudgetsTableTableOrderingComposer,
      $$BudgetsTableTableAnnotationComposer,
      $$BudgetsTableTableCreateCompanionBuilder,
      $$BudgetsTableTableUpdateCompanionBuilder,
      (
        BudgetLineRow,
        BaseReferences<_$AppDatabase, $BudgetsTableTable, BudgetLineRow>,
      ),
      BudgetLineRow,
      PrefetchHooks Function()
    >;
typedef $$DiagnosticsTableTableCreateCompanionBuilder =
    DiagnosticsTableCompanion Function({
      Value<int> id,
      required DateTime time,
      required String event,
      Value<String?> method,
      Value<String?> pathTemplate,
      Value<int?> statusCode,
      Value<int?> count,
      Value<int?> durationMs,
      Value<String?> errorType,
    });
typedef $$DiagnosticsTableTableUpdateCompanionBuilder =
    DiagnosticsTableCompanion Function({
      Value<int> id,
      Value<DateTime> time,
      Value<String> event,
      Value<String?> method,
      Value<String?> pathTemplate,
      Value<int?> statusCode,
      Value<int?> count,
      Value<int?> durationMs,
      Value<String?> errorType,
    });

class $$DiagnosticsTableTableFilterComposer
    extends Composer<_$AppDatabase, $DiagnosticsTableTable> {
  $$DiagnosticsTableTableFilterComposer({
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

  ColumnFilters<DateTime> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pathTemplate => $composableBuilder(
    column: $table.pathTemplate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorType => $composableBuilder(
    column: $table.errorType,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DiagnosticsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DiagnosticsTableTable> {
  $$DiagnosticsTableTableOrderingComposer({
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

  ColumnOrderings<DateTime> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pathTemplate => $composableBuilder(
    column: $table.pathTemplate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorType => $composableBuilder(
    column: $table.errorType,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DiagnosticsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DiagnosticsTableTable> {
  $$DiagnosticsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get event =>
      $composableBuilder(column: $table.event, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get pathTemplate => $composableBuilder(
    column: $table.pathTemplate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorType =>
      $composableBuilder(column: $table.errorType, builder: (column) => column);
}

class $$DiagnosticsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DiagnosticsTableTable,
          DiagnosticRow,
          $$DiagnosticsTableTableFilterComposer,
          $$DiagnosticsTableTableOrderingComposer,
          $$DiagnosticsTableTableAnnotationComposer,
          $$DiagnosticsTableTableCreateCompanionBuilder,
          $$DiagnosticsTableTableUpdateCompanionBuilder,
          (
            DiagnosticRow,
            BaseReferences<
              _$AppDatabase,
              $DiagnosticsTableTable,
              DiagnosticRow
            >,
          ),
          DiagnosticRow,
          PrefetchHooks Function()
        > {
  $$DiagnosticsTableTableTableManager(
    _$AppDatabase db,
    $DiagnosticsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DiagnosticsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DiagnosticsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DiagnosticsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> time = const Value.absent(),
                Value<String> event = const Value.absent(),
                Value<String?> method = const Value.absent(),
                Value<String?> pathTemplate = const Value.absent(),
                Value<int?> statusCode = const Value.absent(),
                Value<int?> count = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> errorType = const Value.absent(),
              }) => DiagnosticsTableCompanion(
                id: id,
                time: time,
                event: event,
                method: method,
                pathTemplate: pathTemplate,
                statusCode: statusCode,
                count: count,
                durationMs: durationMs,
                errorType: errorType,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime time,
                required String event,
                Value<String?> method = const Value.absent(),
                Value<String?> pathTemplate = const Value.absent(),
                Value<int?> statusCode = const Value.absent(),
                Value<int?> count = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> errorType = const Value.absent(),
              }) => DiagnosticsTableCompanion.insert(
                id: id,
                time: time,
                event: event,
                method: method,
                pathTemplate: pathTemplate,
                statusCode: statusCode,
                count: count,
                durationMs: durationMs,
                errorType: errorType,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DiagnosticsTableTable, DiagnosticRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DiagnosticsTableTable,
                    DiagnosticRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DiagnosticsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DiagnosticsTableTable,
      DiagnosticRow,
      $$DiagnosticsTableTableFilterComposer,
      $$DiagnosticsTableTableOrderingComposer,
      $$DiagnosticsTableTableAnnotationComposer,
      $$DiagnosticsTableTableCreateCompanionBuilder,
      $$DiagnosticsTableTableUpdateCompanionBuilder,
      (
        DiagnosticRow,
        BaseReferences<_$AppDatabase, $DiagnosticsTableTable, DiagnosticRow>,
      ),
      DiagnosticRow,
      PrefetchHooks Function()
    >;
typedef $$DraftsTableTableCreateCompanionBuilder =
    DraftsTableCompanion Function({
      required String id,
      Value<String> type,
      Value<String?> accountId,
      Value<String?> toAccountId,
      Value<int?> amountCents,
      Value<String?> currency,
      required String date,
      Value<String?> categoryId,
      Value<String?> merchantId,
      Value<String?> newMerchantName,
      Value<String?> note,
      Value<String> tagIds,
      Value<String?> accountSplit,
      Value<String?> categorySplit,
      required String origin,
      Value<String?> sourceApp,
      Value<String?> sourceText,
      Value<String?> captureId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$DraftsTableTableUpdateCompanionBuilder =
    DraftsTableCompanion Function({
      Value<String> id,
      Value<String> type,
      Value<String?> accountId,
      Value<String?> toAccountId,
      Value<int?> amountCents,
      Value<String?> currency,
      Value<String> date,
      Value<String?> categoryId,
      Value<String?> merchantId,
      Value<String?> newMerchantName,
      Value<String?> note,
      Value<String> tagIds,
      Value<String?> accountSplit,
      Value<String?> categorySplit,
      Value<String> origin,
      Value<String?> sourceApp,
      Value<String?> sourceText,
      Value<String?> captureId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$DraftsTableTableFilterComposer
    extends Composer<_$AppDatabase, $DraftsTableTable> {
  $$DraftsTableTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagIds => $composableBuilder(
    column: $table.tagIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountSplit => $composableBuilder(
    column: $table.accountSplit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categorySplit => $composableBuilder(
    column: $table.categorySplit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceApp => $composableBuilder(
    column: $table.sourceApp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceText => $composableBuilder(
    column: $table.sourceText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get captureId => $composableBuilder(
    column: $table.captureId,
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

class $$DraftsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DraftsTableTable> {
  $$DraftsTableTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagIds => $composableBuilder(
    column: $table.tagIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountSplit => $composableBuilder(
    column: $table.accountSplit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categorySplit => $composableBuilder(
    column: $table.categorySplit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceApp => $composableBuilder(
    column: $table.sourceApp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceText => $composableBuilder(
    column: $table.sourceText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get captureId => $composableBuilder(
    column: $table.captureId,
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

class $$DraftsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DraftsTableTable> {
  $$DraftsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get merchantId => $composableBuilder(
    column: $table.merchantId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get newMerchantName => $composableBuilder(
    column: $table.newMerchantName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get tagIds =>
      $composableBuilder(column: $table.tagIds, builder: (column) => column);

  GeneratedColumn<String> get accountSplit => $composableBuilder(
    column: $table.accountSplit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categorySplit => $composableBuilder(
    column: $table.categorySplit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get sourceApp =>
      $composableBuilder(column: $table.sourceApp, builder: (column) => column);

  GeneratedColumn<String> get sourceText => $composableBuilder(
    column: $table.sourceText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get captureId =>
      $composableBuilder(column: $table.captureId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DraftsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DraftsTableTable,
          DraftRow,
          $$DraftsTableTableFilterComposer,
          $$DraftsTableTableOrderingComposer,
          $$DraftsTableTableAnnotationComposer,
          $$DraftsTableTableCreateCompanionBuilder,
          $$DraftsTableTableUpdateCompanionBuilder,
          (
            DraftRow,
            BaseReferences<_$AppDatabase, $DraftsTableTable, DraftRow>,
          ),
          DraftRow,
          PrefetchHooks Function()
        > {
  $$DraftsTableTableTableManager(_$AppDatabase db, $DraftsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> toAccountId = const Value.absent(),
                Value<int?> amountCents = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchantId = const Value.absent(),
                Value<String?> newMerchantName = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> tagIds = const Value.absent(),
                Value<String?> accountSplit = const Value.absent(),
                Value<String?> categorySplit = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<String?> sourceApp = const Value.absent(),
                Value<String?> sourceText = const Value.absent(),
                Value<String?> captureId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsTableCompanion(
                id: id,
                type: type,
                accountId: accountId,
                toAccountId: toAccountId,
                amountCents: amountCents,
                currency: currency,
                date: date,
                categoryId: categoryId,
                merchantId: merchantId,
                newMerchantName: newMerchantName,
                note: note,
                tagIds: tagIds,
                accountSplit: accountSplit,
                categorySplit: categorySplit,
                origin: origin,
                sourceApp: sourceApp,
                sourceText: sourceText,
                captureId: captureId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> type = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> toAccountId = const Value.absent(),
                Value<int?> amountCents = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                required String date,
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchantId = const Value.absent(),
                Value<String?> newMerchantName = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> tagIds = const Value.absent(),
                Value<String?> accountSplit = const Value.absent(),
                Value<String?> categorySplit = const Value.absent(),
                required String origin,
                Value<String?> sourceApp = const Value.absent(),
                Value<String?> sourceText = const Value.absent(),
                Value<String?> captureId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DraftsTableCompanion.insert(
                id: id,
                type: type,
                accountId: accountId,
                toAccountId: toAccountId,
                amountCents: amountCents,
                currency: currency,
                date: date,
                categoryId: categoryId,
                merchantId: merchantId,
                newMerchantName: newMerchantName,
                note: note,
                tagIds: tagIds,
                accountSplit: accountSplit,
                categorySplit: categorySplit,
                origin: origin,
                sourceApp: sourceApp,
                sourceText: sourceText,
                captureId: captureId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DraftsTableTable, DraftRow>(table),
                  BaseReferences<_$AppDatabase, $DraftsTableTable, DraftRow>(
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

typedef $$DraftsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DraftsTableTable,
      DraftRow,
      $$DraftsTableTableFilterComposer,
      $$DraftsTableTableOrderingComposer,
      $$DraftsTableTableAnnotationComposer,
      $$DraftsTableTableCreateCompanionBuilder,
      $$DraftsTableTableUpdateCompanionBuilder,
      (DraftRow, BaseReferences<_$AppDatabase, $DraftsTableTable, DraftRow>),
      DraftRow,
      PrefetchHooks Function()
    >;
typedef $$NotificationAppsTableTableCreateCompanionBuilder =
    NotificationAppsTableCompanion Function({
      required String package,
      required String label,
      Value<bool> reminderDrafts,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$NotificationAppsTableTableUpdateCompanionBuilder =
    NotificationAppsTableCompanion Function({
      Value<String> package,
      Value<String> label,
      Value<bool> reminderDrafts,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$NotificationAppsTableTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationAppsTableTable> {
  $$NotificationAppsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get package => $composableBuilder(
    column: $table.package,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reminderDrafts => $composableBuilder(
    column: $table.reminderDrafts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotificationAppsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationAppsTableTable> {
  $$NotificationAppsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get package => $composableBuilder(
    column: $table.package,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reminderDrafts => $composableBuilder(
    column: $table.reminderDrafts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotificationAppsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationAppsTableTable> {
  $$NotificationAppsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get package =>
      $composableBuilder(column: $table.package, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<bool> get reminderDrafts => $composableBuilder(
    column: $table.reminderDrafts,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$NotificationAppsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationAppsTableTable,
          NotificationAppRow,
          $$NotificationAppsTableTableFilterComposer,
          $$NotificationAppsTableTableOrderingComposer,
          $$NotificationAppsTableTableAnnotationComposer,
          $$NotificationAppsTableTableCreateCompanionBuilder,
          $$NotificationAppsTableTableUpdateCompanionBuilder,
          (
            NotificationAppRow,
            BaseReferences<
              _$AppDatabase,
              $NotificationAppsTableTable,
              NotificationAppRow
            >,
          ),
          NotificationAppRow,
          PrefetchHooks Function()
        > {
  $$NotificationAppsTableTableTableManager(
    _$AppDatabase db,
    $NotificationAppsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationAppsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$NotificationAppsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NotificationAppsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> package = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<bool> reminderDrafts = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationAppsTableCompanion(
                package: package,
                label: label,
                reminderDrafts: reminderDrafts,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String package,
                required String label,
                Value<bool> reminderDrafts = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => NotificationAppsTableCompanion.insert(
                package: package,
                label: label,
                reminderDrafts: reminderDrafts,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationAppsTableTable, NotificationAppRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $NotificationAppsTableTable,
                    NotificationAppRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationAppsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationAppsTableTable,
      NotificationAppRow,
      $$NotificationAppsTableTableFilterComposer,
      $$NotificationAppsTableTableOrderingComposer,
      $$NotificationAppsTableTableAnnotationComposer,
      $$NotificationAppsTableTableCreateCompanionBuilder,
      $$NotificationAppsTableTableUpdateCompanionBuilder,
      (
        NotificationAppRow,
        BaseReferences<
          _$AppDatabase,
          $NotificationAppsTableTable,
          NotificationAppRow
        >,
      ),
      NotificationAppRow,
      PrefetchHooks Function()
    >;
typedef $$NotificationMasksTableTableCreateCompanionBuilder =
    NotificationMasksTableCompanion Function({
      required String id,
      required String package,
      Value<int> position,
      Value<String?> titlePattern,
      Value<String?> textPattern,
      Value<String> type,
      Value<String?> accountId,
      Value<String?> categoryId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$NotificationMasksTableTableUpdateCompanionBuilder =
    NotificationMasksTableCompanion Function({
      Value<String> id,
      Value<String> package,
      Value<int> position,
      Value<String?> titlePattern,
      Value<String?> textPattern,
      Value<String> type,
      Value<String?> accountId,
      Value<String?> categoryId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$NotificationMasksTableTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationMasksTableTable> {
  $$NotificationMasksTableTableFilterComposer({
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

  ColumnFilters<String> get package => $composableBuilder(
    column: $table.package,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titlePattern => $composableBuilder(
    column: $table.titlePattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textPattern => $composableBuilder(
    column: $table.textPattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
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

class $$NotificationMasksTableTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationMasksTableTable> {
  $$NotificationMasksTableTableOrderingComposer({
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

  ColumnOrderings<String> get package => $composableBuilder(
    column: $table.package,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titlePattern => $composableBuilder(
    column: $table.titlePattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textPattern => $composableBuilder(
    column: $table.textPattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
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

class $$NotificationMasksTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationMasksTableTable> {
  $$NotificationMasksTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get package =>
      $composableBuilder(column: $table.package, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get titlePattern => $composableBuilder(
    column: $table.titlePattern,
    builder: (column) => column,
  );

  GeneratedColumn<String> get textPattern => $composableBuilder(
    column: $table.textPattern,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$NotificationMasksTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationMasksTableTable,
          NotificationMaskRow,
          $$NotificationMasksTableTableFilterComposer,
          $$NotificationMasksTableTableOrderingComposer,
          $$NotificationMasksTableTableAnnotationComposer,
          $$NotificationMasksTableTableCreateCompanionBuilder,
          $$NotificationMasksTableTableUpdateCompanionBuilder,
          (
            NotificationMaskRow,
            BaseReferences<
              _$AppDatabase,
              $NotificationMasksTableTable,
              NotificationMaskRow
            >,
          ),
          NotificationMaskRow,
          PrefetchHooks Function()
        > {
  $$NotificationMasksTableTableTableManager(
    _$AppDatabase db,
    $NotificationMasksTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationMasksTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$NotificationMasksTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NotificationMasksTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> package = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> titlePattern = const Value.absent(),
                Value<String?> textPattern = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationMasksTableCompanion(
                id: id,
                package: package,
                position: position,
                titlePattern: titlePattern,
                textPattern: textPattern,
                type: type,
                accountId: accountId,
                categoryId: categoryId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String package,
                Value<int> position = const Value.absent(),
                Value<String?> titlePattern = const Value.absent(),
                Value<String?> textPattern = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => NotificationMasksTableCompanion.insert(
                id: id,
                package: package,
                position: position,
                titlePattern: titlePattern,
                textPattern: textPattern,
                type: type,
                accountId: accountId,
                categoryId: categoryId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $NotificationMasksTableTable,
                    NotificationMaskRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $NotificationMasksTableTable,
                    NotificationMaskRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationMasksTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationMasksTableTable,
      NotificationMaskRow,
      $$NotificationMasksTableTableFilterComposer,
      $$NotificationMasksTableTableOrderingComposer,
      $$NotificationMasksTableTableAnnotationComposer,
      $$NotificationMasksTableTableCreateCompanionBuilder,
      $$NotificationMasksTableTableUpdateCompanionBuilder,
      (
        NotificationMaskRow,
        BaseReferences<
          _$AppDatabase,
          $NotificationMasksTableTable,
          NotificationMaskRow
        >,
      ),
      NotificationMaskRow,
      PrefetchHooks Function()
    >;
typedef $$PendingTagsTableTableCreateCompanionBuilder =
    PendingTagsTableCompanion Function({
      required String id,
      required String name,
      required String color,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$PendingTagsTableTableUpdateCompanionBuilder =
    PendingTagsTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> color,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$PendingTagsTableTableFilterComposer
    extends Composer<_$AppDatabase, $PendingTagsTableTable> {
  $$PendingTagsTableTableFilterComposer({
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

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingTagsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingTagsTableTable> {
  $$PendingTagsTableTableOrderingComposer({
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

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingTagsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingTagsTableTable> {
  $$PendingTagsTableTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PendingTagsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingTagsTableTable,
          PendingTagRow,
          $$PendingTagsTableTableFilterComposer,
          $$PendingTagsTableTableOrderingComposer,
          $$PendingTagsTableTableAnnotationComposer,
          $$PendingTagsTableTableCreateCompanionBuilder,
          $$PendingTagsTableTableUpdateCompanionBuilder,
          (
            PendingTagRow,
            BaseReferences<
              _$AppDatabase,
              $PendingTagsTableTable,
              PendingTagRow
            >,
          ),
          PendingTagRow,
          PrefetchHooks Function()
        > {
  $$PendingTagsTableTableTableManager(
    _$AppDatabase db,
    $PendingTagsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingTagsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingTagsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingTagsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingTagsTableCompanion(
                id: id,
                name: name,
                color: color,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String color,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PendingTagsTableCompanion.insert(
                id: id,
                name: name,
                color: color,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingTagsTableTable, PendingTagRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingTagsTableTable,
                    PendingTagRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingTagsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingTagsTableTable,
      PendingTagRow,
      $$PendingTagsTableTableFilterComposer,
      $$PendingTagsTableTableOrderingComposer,
      $$PendingTagsTableTableAnnotationComposer,
      $$PendingTagsTableTableCreateCompanionBuilder,
      $$PendingTagsTableTableUpdateCompanionBuilder,
      (
        PendingTagRow,
        BaseReferences<_$AppDatabase, $PendingTagsTableTable, PendingTagRow>,
      ),
      PendingTagRow,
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
  $$CategoriesTableTableTableManager get categoriesTable =>
      $$CategoriesTableTableTableManager(_db, _db.categoriesTable);
  $$EntriesTableTableTableManager get entriesTable =>
      $$EntriesTableTableTableManager(_db, _db.entriesTable);
  $$TagsTableTableTableManager get tagsTable =>
      $$TagsTableTableTableManager(_db, _db.tagsTable);
  $$MerchantsTableTableTableManager get merchantsTable =>
      $$MerchantsTableTableTableManager(_db, _db.merchantsTable);
  $$CategoryUsageTableTableTableManager get categoryUsageTable =>
      $$CategoryUsageTableTableTableManager(_db, _db.categoryUsageTable);
  $$NoteHistoryTableTableTableManager get noteHistoryTable =>
      $$NoteHistoryTableTableTableManager(_db, _db.noteHistoryTable);
  $$ShortcutsTableTableTableManager get shortcutsTable =>
      $$ShortcutsTableTableTableManager(_db, _db.shortcutsTable);
  $$BudgetsTableTableTableManager get budgetsTable =>
      $$BudgetsTableTableTableManager(_db, _db.budgetsTable);
  $$DiagnosticsTableTableTableManager get diagnosticsTable =>
      $$DiagnosticsTableTableTableManager(_db, _db.diagnosticsTable);
  $$DraftsTableTableTableManager get draftsTable =>
      $$DraftsTableTableTableManager(_db, _db.draftsTable);
  $$NotificationAppsTableTableTableManager get notificationAppsTable =>
      $$NotificationAppsTableTableTableManager(_db, _db.notificationAppsTable);
  $$NotificationMasksTableTableTableManager get notificationMasksTable =>
      $$NotificationMasksTableTableTableManager(
        _db,
        _db.notificationMasksTable,
      );
  $$PendingTagsTableTableTableManager get pendingTagsTable =>
      $$PendingTagsTableTableTableManager(_db, _db.pendingTagsTable);
}
