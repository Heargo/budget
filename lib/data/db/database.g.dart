// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _shortNameMeta = const VerificationMeta(
    'shortName',
  );
  @override
  late final GeneratedColumn<String> shortName = GeneratedColumn<String>(
    'short_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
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
  static const VerificationMeta _colorIndexMeta = const VerificationMeta(
    'colorIndex',
  );
  @override
  late final GeneratedColumn<int> colorIndex = GeneratedColumn<int>(
    'color_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorArgbMeta = const VerificationMeta(
    'colorArgb',
  );
  @override
  late final GeneratedColumn<int> colorArgb = GeneratedColumn<int>(
    'color_argb',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openingBalanceMeta = const VerificationMeta(
    'openingBalance',
  );
  @override
  late final GeneratedColumn<int> openingBalance = GeneratedColumn<int>(
    'opening_balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankAccountUidMeta = const VerificationMeta(
    'bankAccountUid',
  );
  @override
  late final GeneratedColumn<String> bankAccountUid = GeneratedColumn<String>(
    'bank_account_uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _monthlyBudgetMeta = const VerificationMeta(
    'monthlyBudget',
  );
  @override
  late final GeneratedColumn<int> monthlyBudget = GeneratedColumn<int>(
    'monthly_budget',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _peopleMeta = const VerificationMeta('people');
  @override
  late final GeneratedColumn<String> people = GeneratedColumn<String>(
    'people',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _myPersonIdMeta = const VerificationMeta(
    'myPersonId',
  );
  @override
  late final GeneratedColumn<String> myPersonId = GeneratedColumn<String>(
    'my_person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    shortName,
    number,
    kind,
    colorIndex,
    colorArgb,
    openingBalance,
    bankAccountUid,
    monthlyBudget,
    sortOrder,
    people,
    myPersonId,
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
    if (data.containsKey('short_name')) {
      context.handle(
        _shortNameMeta,
        shortName.isAcceptableOrUnknown(data['short_name']!, _shortNameMeta),
      );
    } else if (isInserting) {
      context.missing(_shortNameMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('color_index')) {
      context.handle(
        _colorIndexMeta,
        colorIndex.isAcceptableOrUnknown(data['color_index']!, _colorIndexMeta),
      );
    }
    if (data.containsKey('color_argb')) {
      context.handle(
        _colorArgbMeta,
        colorArgb.isAcceptableOrUnknown(data['color_argb']!, _colorArgbMeta),
      );
    }
    if (data.containsKey('opening_balance')) {
      context.handle(
        _openingBalanceMeta,
        openingBalance.isAcceptableOrUnknown(
          data['opening_balance']!,
          _openingBalanceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_openingBalanceMeta);
    }
    if (data.containsKey('bank_account_uid')) {
      context.handle(
        _bankAccountUidMeta,
        bankAccountUid.isAcceptableOrUnknown(
          data['bank_account_uid']!,
          _bankAccountUidMeta,
        ),
      );
    }
    if (data.containsKey('monthly_budget')) {
      context.handle(
        _monthlyBudgetMeta,
        monthlyBudget.isAcceptableOrUnknown(
          data['monthly_budget']!,
          _monthlyBudgetMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('people')) {
      context.handle(
        _peopleMeta,
        people.isAcceptableOrUnknown(data['people']!, _peopleMeta),
      );
    }
    if (data.containsKey('my_person_id')) {
      context.handle(
        _myPersonIdMeta,
        myPersonId.isAcceptableOrUnknown(
          data['my_person_id']!,
          _myPersonIdMeta,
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
      shortName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}short_name'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      colorIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_index'],
      ),
      colorArgb: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_argb'],
      ),
      openingBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_balance'],
      )!,
      bankAccountUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_account_uid'],
      ),
      monthlyBudget: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monthly_budget'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      people: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}people'],
      ),
      myPersonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}my_person_id'],
      ),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String name;
  final String shortName;
  final String number;
  final String kind;
  final int? colorIndex;
  final int? colorArgb;
  final int openingBalance;
  final String? bankAccountUid;
  final int? monthlyBudget;

  /// Position chosen by the user (ascending).
  final int sortOrder;

  /// The persons of a joint account, as JSON `[{"id", "name"}]`.
  final String? people;
  final String? myPersonId;
  const AccountRow({
    required this.id,
    required this.name,
    required this.shortName,
    required this.number,
    required this.kind,
    this.colorIndex,
    this.colorArgb,
    required this.openingBalance,
    this.bankAccountUid,
    this.monthlyBudget,
    required this.sortOrder,
    this.people,
    this.myPersonId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['short_name'] = Variable<String>(shortName);
    map['number'] = Variable<String>(number);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || colorIndex != null) {
      map['color_index'] = Variable<int>(colorIndex);
    }
    if (!nullToAbsent || colorArgb != null) {
      map['color_argb'] = Variable<int>(colorArgb);
    }
    map['opening_balance'] = Variable<int>(openingBalance);
    if (!nullToAbsent || bankAccountUid != null) {
      map['bank_account_uid'] = Variable<String>(bankAccountUid);
    }
    if (!nullToAbsent || monthlyBudget != null) {
      map['monthly_budget'] = Variable<int>(monthlyBudget);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || people != null) {
      map['people'] = Variable<String>(people);
    }
    if (!nullToAbsent || myPersonId != null) {
      map['my_person_id'] = Variable<String>(myPersonId);
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      shortName: Value(shortName),
      number: Value(number),
      kind: Value(kind),
      colorIndex: colorIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(colorIndex),
      colorArgb: colorArgb == null && nullToAbsent
          ? const Value.absent()
          : Value(colorArgb),
      openingBalance: Value(openingBalance),
      bankAccountUid: bankAccountUid == null && nullToAbsent
          ? const Value.absent()
          : Value(bankAccountUid),
      monthlyBudget: monthlyBudget == null && nullToAbsent
          ? const Value.absent()
          : Value(monthlyBudget),
      sortOrder: Value(sortOrder),
      people: people == null && nullToAbsent
          ? const Value.absent()
          : Value(people),
      myPersonId: myPersonId == null && nullToAbsent
          ? const Value.absent()
          : Value(myPersonId),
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
      shortName: serializer.fromJson<String>(json['shortName']),
      number: serializer.fromJson<String>(json['number']),
      kind: serializer.fromJson<String>(json['kind']),
      colorIndex: serializer.fromJson<int?>(json['colorIndex']),
      colorArgb: serializer.fromJson<int?>(json['colorArgb']),
      openingBalance: serializer.fromJson<int>(json['openingBalance']),
      bankAccountUid: serializer.fromJson<String?>(json['bankAccountUid']),
      monthlyBudget: serializer.fromJson<int?>(json['monthlyBudget']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      people: serializer.fromJson<String?>(json['people']),
      myPersonId: serializer.fromJson<String?>(json['myPersonId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'shortName': serializer.toJson<String>(shortName),
      'number': serializer.toJson<String>(number),
      'kind': serializer.toJson<String>(kind),
      'colorIndex': serializer.toJson<int?>(colorIndex),
      'colorArgb': serializer.toJson<int?>(colorArgb),
      'openingBalance': serializer.toJson<int>(openingBalance),
      'bankAccountUid': serializer.toJson<String?>(bankAccountUid),
      'monthlyBudget': serializer.toJson<int?>(monthlyBudget),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'people': serializer.toJson<String?>(people),
      'myPersonId': serializer.toJson<String?>(myPersonId),
    };
  }

  AccountRow copyWith({
    String? id,
    String? name,
    String? shortName,
    String? number,
    String? kind,
    Value<int?> colorIndex = const Value.absent(),
    Value<int?> colorArgb = const Value.absent(),
    int? openingBalance,
    Value<String?> bankAccountUid = const Value.absent(),
    Value<int?> monthlyBudget = const Value.absent(),
    int? sortOrder,
    Value<String?> people = const Value.absent(),
    Value<String?> myPersonId = const Value.absent(),
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    shortName: shortName ?? this.shortName,
    number: number ?? this.number,
    kind: kind ?? this.kind,
    colorIndex: colorIndex.present ? colorIndex.value : this.colorIndex,
    colorArgb: colorArgb.present ? colorArgb.value : this.colorArgb,
    openingBalance: openingBalance ?? this.openingBalance,
    bankAccountUid: bankAccountUid.present
        ? bankAccountUid.value
        : this.bankAccountUid,
    monthlyBudget: monthlyBudget.present
        ? monthlyBudget.value
        : this.monthlyBudget,
    sortOrder: sortOrder ?? this.sortOrder,
    people: people.present ? people.value : this.people,
    myPersonId: myPersonId.present ? myPersonId.value : this.myPersonId,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      shortName: data.shortName.present ? data.shortName.value : this.shortName,
      number: data.number.present ? data.number.value : this.number,
      kind: data.kind.present ? data.kind.value : this.kind,
      colorIndex: data.colorIndex.present
          ? data.colorIndex.value
          : this.colorIndex,
      colorArgb: data.colorArgb.present ? data.colorArgb.value : this.colorArgb,
      openingBalance: data.openingBalance.present
          ? data.openingBalance.value
          : this.openingBalance,
      bankAccountUid: data.bankAccountUid.present
          ? data.bankAccountUid.value
          : this.bankAccountUid,
      monthlyBudget: data.monthlyBudget.present
          ? data.monthlyBudget.value
          : this.monthlyBudget,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      people: data.people.present ? data.people.value : this.people,
      myPersonId: data.myPersonId.present
          ? data.myPersonId.value
          : this.myPersonId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shortName: $shortName, ')
          ..write('number: $number, ')
          ..write('kind: $kind, ')
          ..write('colorIndex: $colorIndex, ')
          ..write('colorArgb: $colorArgb, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('bankAccountUid: $bankAccountUid, ')
          ..write('monthlyBudget: $monthlyBudget, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('people: $people, ')
          ..write('myPersonId: $myPersonId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    shortName,
    number,
    kind,
    colorIndex,
    colorArgb,
    openingBalance,
    bankAccountUid,
    monthlyBudget,
    sortOrder,
    people,
    myPersonId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.shortName == this.shortName &&
          other.number == this.number &&
          other.kind == this.kind &&
          other.colorIndex == this.colorIndex &&
          other.colorArgb == this.colorArgb &&
          other.openingBalance == this.openingBalance &&
          other.bankAccountUid == this.bankAccountUid &&
          other.monthlyBudget == this.monthlyBudget &&
          other.sortOrder == this.sortOrder &&
          other.people == this.people &&
          other.myPersonId == this.myPersonId);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> shortName;
  final Value<String> number;
  final Value<String> kind;
  final Value<int?> colorIndex;
  final Value<int?> colorArgb;
  final Value<int> openingBalance;
  final Value<String?> bankAccountUid;
  final Value<int?> monthlyBudget;
  final Value<int> sortOrder;
  final Value<String?> people;
  final Value<String?> myPersonId;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.shortName = const Value.absent(),
    this.number = const Value.absent(),
    this.kind = const Value.absent(),
    this.colorIndex = const Value.absent(),
    this.colorArgb = const Value.absent(),
    this.openingBalance = const Value.absent(),
    this.bankAccountUid = const Value.absent(),
    this.monthlyBudget = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.people = const Value.absent(),
    this.myPersonId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    required String shortName,
    required String number,
    required String kind,
    this.colorIndex = const Value.absent(),
    this.colorArgb = const Value.absent(),
    required int openingBalance,
    this.bankAccountUid = const Value.absent(),
    this.monthlyBudget = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.people = const Value.absent(),
    this.myPersonId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       shortName = Value(shortName),
       number = Value(number),
       kind = Value(kind),
       openingBalance = Value(openingBalance);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? shortName,
    Expression<String>? number,
    Expression<String>? kind,
    Expression<int>? colorIndex,
    Expression<int>? colorArgb,
    Expression<int>? openingBalance,
    Expression<String>? bankAccountUid,
    Expression<int>? monthlyBudget,
    Expression<int>? sortOrder,
    Expression<String>? people,
    Expression<String>? myPersonId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (shortName != null) 'short_name': shortName,
      if (number != null) 'number': number,
      if (kind != null) 'kind': kind,
      if (colorIndex != null) 'color_index': colorIndex,
      if (colorArgb != null) 'color_argb': colorArgb,
      if (openingBalance != null) 'opening_balance': openingBalance,
      if (bankAccountUid != null) 'bank_account_uid': bankAccountUid,
      if (monthlyBudget != null) 'monthly_budget': monthlyBudget,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (people != null) 'people': people,
      if (myPersonId != null) 'my_person_id': myPersonId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? shortName,
    Value<String>? number,
    Value<String>? kind,
    Value<int?>? colorIndex,
    Value<int?>? colorArgb,
    Value<int>? openingBalance,
    Value<String?>? bankAccountUid,
    Value<int?>? monthlyBudget,
    Value<int>? sortOrder,
    Value<String?>? people,
    Value<String?>? myPersonId,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      number: number ?? this.number,
      kind: kind ?? this.kind,
      colorIndex: colorIndex ?? this.colorIndex,
      colorArgb: colorArgb ?? this.colorArgb,
      openingBalance: openingBalance ?? this.openingBalance,
      bankAccountUid: bankAccountUid ?? this.bankAccountUid,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      sortOrder: sortOrder ?? this.sortOrder,
      people: people ?? this.people,
      myPersonId: myPersonId ?? this.myPersonId,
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
    if (shortName.present) {
      map['short_name'] = Variable<String>(shortName.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (colorIndex.present) {
      map['color_index'] = Variable<int>(colorIndex.value);
    }
    if (colorArgb.present) {
      map['color_argb'] = Variable<int>(colorArgb.value);
    }
    if (openingBalance.present) {
      map['opening_balance'] = Variable<int>(openingBalance.value);
    }
    if (bankAccountUid.present) {
      map['bank_account_uid'] = Variable<String>(bankAccountUid.value);
    }
    if (monthlyBudget.present) {
      map['monthly_budget'] = Variable<int>(monthlyBudget.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (people.present) {
      map['people'] = Variable<String>(people.value);
    }
    if (myPersonId.present) {
      map['my_person_id'] = Variable<String>(myPersonId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shortName: $shortName, ')
          ..write('number: $number, ')
          ..write('kind: $kind, ')
          ..write('colorIndex: $colorIndex, ')
          ..write('colorArgb: $colorArgb, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('bankAccountUid: $bankAccountUid, ')
          ..write('monthlyBudget: $monthlyBudget, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('people: $people, ')
          ..write('myPersonId: $myPersonId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BankTransactionsTable extends BankTransactions
    with TableInfo<$BankTransactionsTable, BankTransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BankTransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookingDateMeta = const VerificationMeta(
    'bookingDate',
  );
  @override
  late final GeneratedColumn<DateTime> bookingDate = GeneratedColumn<DateTime>(
    'booking_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawLabelMeta = const VerificationMeta(
    'rawLabel',
  );
  @override
  late final GeneratedColumn<String> rawLabel = GeneratedColumn<String>(
    'raw_label',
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
  static const VerificationMeta _isEntryReferenceMeta = const VerificationMeta(
    'isEntryReference',
  );
  @override
  late final GeneratedColumn<bool> isEntryReference = GeneratedColumn<bool>(
    'is_entry_reference',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_entry_reference" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    reference,
    bookingDate,
    amount,
    rawLabel,
    status,
    isEntryReference,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bank_transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<BankTransactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    } else if (isInserting) {
      context.missing(_referenceMeta);
    }
    if (data.containsKey('booking_date')) {
      context.handle(
        _bookingDateMeta,
        bookingDate.isAcceptableOrUnknown(
          data['booking_date']!,
          _bookingDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bookingDateMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('raw_label')) {
      context.handle(
        _rawLabelMeta,
        rawLabel.isAcceptableOrUnknown(data['raw_label']!, _rawLabelMeta),
      );
    } else if (isInserting) {
      context.missing(_rawLabelMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('is_entry_reference')) {
      context.handle(
        _isEntryReferenceMeta,
        isEntryReference.isAcceptableOrUnknown(
          data['is_entry_reference']!,
          _isEntryReferenceMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {accountId, reference},
  ];
  @override
  BankTransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BankTransactionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      )!,
      bookingDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}booking_date'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      rawLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_label'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      isEntryReference: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_entry_reference'],
      ),
    );
  }

  @override
  $BankTransactionsTable createAlias(String alias) {
    return $BankTransactionsTable(attachedDatabase, alias);
  }
}

class BankTransactionRow extends DataClass
    implements Insertable<BankTransactionRow> {
  final String id;
  final String accountId;
  final String reference;
  final DateTime bookingDate;
  final int amount;
  final String rawLabel;
  final String status;

  /// Null for a line stored before v15.
  final bool? isEntryReference;
  const BankTransactionRow({
    required this.id,
    required this.accountId,
    required this.reference,
    required this.bookingDate,
    required this.amount,
    required this.rawLabel,
    required this.status,
    this.isEntryReference,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['reference'] = Variable<String>(reference);
    map['booking_date'] = Variable<DateTime>(bookingDate);
    map['amount'] = Variable<int>(amount);
    map['raw_label'] = Variable<String>(rawLabel);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || isEntryReference != null) {
      map['is_entry_reference'] = Variable<bool>(isEntryReference);
    }
    return map;
  }

  BankTransactionsCompanion toCompanion(bool nullToAbsent) {
    return BankTransactionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      reference: Value(reference),
      bookingDate: Value(bookingDate),
      amount: Value(amount),
      rawLabel: Value(rawLabel),
      status: Value(status),
      isEntryReference: isEntryReference == null && nullToAbsent
          ? const Value.absent()
          : Value(isEntryReference),
    );
  }

  factory BankTransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BankTransactionRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      reference: serializer.fromJson<String>(json['reference']),
      bookingDate: serializer.fromJson<DateTime>(json['bookingDate']),
      amount: serializer.fromJson<int>(json['amount']),
      rawLabel: serializer.fromJson<String>(json['rawLabel']),
      status: serializer.fromJson<String>(json['status']),
      isEntryReference: serializer.fromJson<bool?>(json['isEntryReference']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'reference': serializer.toJson<String>(reference),
      'bookingDate': serializer.toJson<DateTime>(bookingDate),
      'amount': serializer.toJson<int>(amount),
      'rawLabel': serializer.toJson<String>(rawLabel),
      'status': serializer.toJson<String>(status),
      'isEntryReference': serializer.toJson<bool?>(isEntryReference),
    };
  }

  BankTransactionRow copyWith({
    String? id,
    String? accountId,
    String? reference,
    DateTime? bookingDate,
    int? amount,
    String? rawLabel,
    String? status,
    Value<bool?> isEntryReference = const Value.absent(),
  }) => BankTransactionRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    reference: reference ?? this.reference,
    bookingDate: bookingDate ?? this.bookingDate,
    amount: amount ?? this.amount,
    rawLabel: rawLabel ?? this.rawLabel,
    status: status ?? this.status,
    isEntryReference: isEntryReference.present
        ? isEntryReference.value
        : this.isEntryReference,
  );
  BankTransactionRow copyWithCompanion(BankTransactionsCompanion data) {
    return BankTransactionRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      reference: data.reference.present ? data.reference.value : this.reference,
      bookingDate: data.bookingDate.present
          ? data.bookingDate.value
          : this.bookingDate,
      amount: data.amount.present ? data.amount.value : this.amount,
      rawLabel: data.rawLabel.present ? data.rawLabel.value : this.rawLabel,
      status: data.status.present ? data.status.value : this.status,
      isEntryReference: data.isEntryReference.present
          ? data.isEntryReference.value
          : this.isEntryReference,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BankTransactionRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('reference: $reference, ')
          ..write('bookingDate: $bookingDate, ')
          ..write('amount: $amount, ')
          ..write('rawLabel: $rawLabel, ')
          ..write('status: $status, ')
          ..write('isEntryReference: $isEntryReference')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    reference,
    bookingDate,
    amount,
    rawLabel,
    status,
    isEntryReference,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BankTransactionRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.reference == this.reference &&
          other.bookingDate == this.bookingDate &&
          other.amount == this.amount &&
          other.rawLabel == this.rawLabel &&
          other.status == this.status &&
          other.isEntryReference == this.isEntryReference);
}

class BankTransactionsCompanion extends UpdateCompanion<BankTransactionRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> reference;
  final Value<DateTime> bookingDate;
  final Value<int> amount;
  final Value<String> rawLabel;
  final Value<String> status;
  final Value<bool?> isEntryReference;
  final Value<int> rowid;
  const BankTransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.reference = const Value.absent(),
    this.bookingDate = const Value.absent(),
    this.amount = const Value.absent(),
    this.rawLabel = const Value.absent(),
    this.status = const Value.absent(),
    this.isEntryReference = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BankTransactionsCompanion.insert({
    required String id,
    required String accountId,
    required String reference,
    required DateTime bookingDate,
    required int amount,
    required String rawLabel,
    this.status = const Value.absent(),
    this.isEntryReference = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       reference = Value(reference),
       bookingDate = Value(bookingDate),
       amount = Value(amount),
       rawLabel = Value(rawLabel);
  static Insertable<BankTransactionRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? reference,
    Expression<DateTime>? bookingDate,
    Expression<int>? amount,
    Expression<String>? rawLabel,
    Expression<String>? status,
    Expression<bool>? isEntryReference,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (reference != null) 'reference': reference,
      if (bookingDate != null) 'booking_date': bookingDate,
      if (amount != null) 'amount': amount,
      if (rawLabel != null) 'raw_label': rawLabel,
      if (status != null) 'status': status,
      if (isEntryReference != null) 'is_entry_reference': isEntryReference,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BankTransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? reference,
    Value<DateTime>? bookingDate,
    Value<int>? amount,
    Value<String>? rawLabel,
    Value<String>? status,
    Value<bool?>? isEntryReference,
    Value<int>? rowid,
  }) {
    return BankTransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      reference: reference ?? this.reference,
      bookingDate: bookingDate ?? this.bookingDate,
      amount: amount ?? this.amount,
      rawLabel: rawLabel ?? this.rawLabel,
      status: status ?? this.status,
      isEntryReference: isEntryReference ?? this.isEntryReference,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (bookingDate.present) {
      map['booking_date'] = Variable<DateTime>(bookingDate.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (rawLabel.present) {
      map['raw_label'] = Variable<String>(rawLabel.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isEntryReference.present) {
      map['is_entry_reference'] = Variable<bool>(isEntryReference.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BankTransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('reference: $reference, ')
          ..write('bookingDate: $bookingDate, ')
          ..write('amount: $amount, ')
          ..write('rawLabel: $rawLabel, ')
          ..write('status: $status, ')
          ..write('isEntryReference: $isEntryReference, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReconciliationItemsTable extends ReconciliationItems
    with TableInfo<$ReconciliationItemsTable, ReconciliationItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReconciliationItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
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
  static const VerificationMeta _bankIdMeta = const VerificationMeta('bankId');
  @override
  late final GeneratedColumn<String> bankId = GeneratedColumn<String>(
    'bank_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _candidateIdsMeta = const VerificationMeta(
    'candidateIds',
  );
  @override
  late final GeneratedColumn<String> candidateIds = GeneratedColumn<String>(
    'candidate_ids',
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
  static const VerificationMeta _decisionMeta = const VerificationMeta(
    'decision',
  );
  @override
  late final GeneratedColumn<String> decision = GeneratedColumn<String>(
    'decision',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    key,
    kind,
    bankId,
    candidateIds,
    status,
    decision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reconciliation_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReconciliationItemRow> instance, {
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
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('bank_id')) {
      context.handle(
        _bankIdMeta,
        bankId.isAcceptableOrUnknown(data['bank_id']!, _bankIdMeta),
      );
    }
    if (data.containsKey('candidate_ids')) {
      context.handle(
        _candidateIdsMeta,
        candidateIds.isAcceptableOrUnknown(
          data['candidate_ids']!,
          _candidateIdsMeta,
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
    if (data.containsKey('decision')) {
      context.handle(
        _decisionMeta,
        decision.isAcceptableOrUnknown(data['decision']!, _decisionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  ReconciliationItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReconciliationItemRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      bankId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_id'],
      ),
      candidateIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}candidate_ids'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      decision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decision'],
      ),
    );
  }

  @override
  $ReconciliationItemsTable createAlias(String alias) {
    return $ReconciliationItemsTable(attachedDatabase, alias);
  }
}

class ReconciliationItemRow extends DataClass
    implements Insertable<ReconciliationItemRow> {
  final String key;
  final String kind;
  final String? bankId;

  /// Balance gap: the bank and app balances in cents, comma-separated.
  final String? candidateIds;
  final String status;
  final String? decision;
  const ReconciliationItemRow({
    required this.key,
    required this.kind,
    this.bankId,
    this.candidateIds,
    required this.status,
    this.decision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || bankId != null) {
      map['bank_id'] = Variable<String>(bankId);
    }
    if (!nullToAbsent || candidateIds != null) {
      map['candidate_ids'] = Variable<String>(candidateIds);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || decision != null) {
      map['decision'] = Variable<String>(decision);
    }
    return map;
  }

  ReconciliationItemsCompanion toCompanion(bool nullToAbsent) {
    return ReconciliationItemsCompanion(
      key: Value(key),
      kind: Value(kind),
      bankId: bankId == null && nullToAbsent
          ? const Value.absent()
          : Value(bankId),
      candidateIds: candidateIds == null && nullToAbsent
          ? const Value.absent()
          : Value(candidateIds),
      status: Value(status),
      decision: decision == null && nullToAbsent
          ? const Value.absent()
          : Value(decision),
    );
  }

  factory ReconciliationItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReconciliationItemRow(
      key: serializer.fromJson<String>(json['key']),
      kind: serializer.fromJson<String>(json['kind']),
      bankId: serializer.fromJson<String?>(json['bankId']),
      candidateIds: serializer.fromJson<String?>(json['candidateIds']),
      status: serializer.fromJson<String>(json['status']),
      decision: serializer.fromJson<String?>(json['decision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'kind': serializer.toJson<String>(kind),
      'bankId': serializer.toJson<String?>(bankId),
      'candidateIds': serializer.toJson<String?>(candidateIds),
      'status': serializer.toJson<String>(status),
      'decision': serializer.toJson<String?>(decision),
    };
  }

  ReconciliationItemRow copyWith({
    String? key,
    String? kind,
    Value<String?> bankId = const Value.absent(),
    Value<String?> candidateIds = const Value.absent(),
    String? status,
    Value<String?> decision = const Value.absent(),
  }) => ReconciliationItemRow(
    key: key ?? this.key,
    kind: kind ?? this.kind,
    bankId: bankId.present ? bankId.value : this.bankId,
    candidateIds: candidateIds.present ? candidateIds.value : this.candidateIds,
    status: status ?? this.status,
    decision: decision.present ? decision.value : this.decision,
  );
  ReconciliationItemRow copyWithCompanion(ReconciliationItemsCompanion data) {
    return ReconciliationItemRow(
      key: data.key.present ? data.key.value : this.key,
      kind: data.kind.present ? data.kind.value : this.kind,
      bankId: data.bankId.present ? data.bankId.value : this.bankId,
      candidateIds: data.candidateIds.present
          ? data.candidateIds.value
          : this.candidateIds,
      status: data.status.present ? data.status.value : this.status,
      decision: data.decision.present ? data.decision.value : this.decision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReconciliationItemRow(')
          ..write('key: $key, ')
          ..write('kind: $kind, ')
          ..write('bankId: $bankId, ')
          ..write('candidateIds: $candidateIds, ')
          ..write('status: $status, ')
          ..write('decision: $decision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(key, kind, bankId, candidateIds, status, decision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReconciliationItemRow &&
          other.key == this.key &&
          other.kind == this.kind &&
          other.bankId == this.bankId &&
          other.candidateIds == this.candidateIds &&
          other.status == this.status &&
          other.decision == this.decision);
}

class ReconciliationItemsCompanion
    extends UpdateCompanion<ReconciliationItemRow> {
  final Value<String> key;
  final Value<String> kind;
  final Value<String?> bankId;
  final Value<String?> candidateIds;
  final Value<String> status;
  final Value<String?> decision;
  final Value<int> rowid;
  const ReconciliationItemsCompanion({
    this.key = const Value.absent(),
    this.kind = const Value.absent(),
    this.bankId = const Value.absent(),
    this.candidateIds = const Value.absent(),
    this.status = const Value.absent(),
    this.decision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReconciliationItemsCompanion.insert({
    required String key,
    required String kind,
    this.bankId = const Value.absent(),
    this.candidateIds = const Value.absent(),
    required String status,
    this.decision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       kind = Value(kind),
       status = Value(status);
  static Insertable<ReconciliationItemRow> custom({
    Expression<String>? key,
    Expression<String>? kind,
    Expression<String>? bankId,
    Expression<String>? candidateIds,
    Expression<String>? status,
    Expression<String>? decision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (kind != null) 'kind': kind,
      if (bankId != null) 'bank_id': bankId,
      if (candidateIds != null) 'candidate_ids': candidateIds,
      if (status != null) 'status': status,
      if (decision != null) 'decision': decision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReconciliationItemsCompanion copyWith({
    Value<String>? key,
    Value<String>? kind,
    Value<String?>? bankId,
    Value<String?>? candidateIds,
    Value<String>? status,
    Value<String?>? decision,
    Value<int>? rowid,
  }) {
    return ReconciliationItemsCompanion(
      key: key ?? this.key,
      kind: kind ?? this.kind,
      bankId: bankId ?? this.bankId,
      candidateIds: candidateIds ?? this.candidateIds,
      status: status ?? this.status,
      decision: decision ?? this.decision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (bankId.present) {
      map['bank_id'] = Variable<String>(bankId.value);
    }
    if (candidateIds.present) {
      map['candidate_ids'] = Variable<String>(candidateIds.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (decision.present) {
      map['decision'] = Variable<String>(decision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReconciliationItemsCompanion(')
          ..write('key: $key, ')
          ..write('kind: $kind, ')
          ..write('bankId: $bankId, ')
          ..write('candidateIds: $candidateIds, ')
          ..write('status: $status, ')
          ..write('decision: $decision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LearnedRulesTable extends LearnedRules
    with TableInfo<$LearnedRulesTable, LearnedRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LearnedRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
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
  @override
  List<GeneratedColumn> get $columns => [pattern, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'learned_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<LearnedRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pattern};
  @override
  LearnedRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LearnedRuleRow(
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
    );
  }

  @override
  $LearnedRulesTable createAlias(String alias) {
    return $LearnedRulesTable(attachedDatabase, alias);
  }
}

class LearnedRuleRow extends DataClass implements Insertable<LearnedRuleRow> {
  final String pattern;
  final String categoryId;
  const LearnedRuleRow({required this.pattern, required this.categoryId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pattern'] = Variable<String>(pattern);
    map['category_id'] = Variable<String>(categoryId);
    return map;
  }

  LearnedRulesCompanion toCompanion(bool nullToAbsent) {
    return LearnedRulesCompanion(
      pattern: Value(pattern),
      categoryId: Value(categoryId),
    );
  }

  factory LearnedRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LearnedRuleRow(
      pattern: serializer.fromJson<String>(json['pattern']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pattern': serializer.toJson<String>(pattern),
      'categoryId': serializer.toJson<String>(categoryId),
    };
  }

  LearnedRuleRow copyWith({String? pattern, String? categoryId}) =>
      LearnedRuleRow(
        pattern: pattern ?? this.pattern,
        categoryId: categoryId ?? this.categoryId,
      );
  LearnedRuleRow copyWithCompanion(LearnedRulesCompanion data) {
    return LearnedRuleRow(
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LearnedRuleRow(')
          ..write('pattern: $pattern, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(pattern, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LearnedRuleRow &&
          other.pattern == this.pattern &&
          other.categoryId == this.categoryId);
}

class LearnedRulesCompanion extends UpdateCompanion<LearnedRuleRow> {
  final Value<String> pattern;
  final Value<String> categoryId;
  final Value<int> rowid;
  const LearnedRulesCompanion({
    this.pattern = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LearnedRulesCompanion.insert({
    required String pattern,
    required String categoryId,
    this.rowid = const Value.absent(),
  }) : pattern = Value(pattern),
       categoryId = Value(categoryId);
  static Insertable<LearnedRuleRow> custom({
    Expression<String>? pattern,
    Expression<String>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (pattern != null) 'pattern': pattern,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LearnedRulesCompanion copyWith({
    Value<String>? pattern,
    Value<String>? categoryId,
    Value<int>? rowid,
  }) {
    return LearnedRulesCompanion(
      pattern: pattern ?? this.pattern,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LearnedRulesCompanion(')
          ..write('pattern: $pattern, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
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
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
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
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  final String key;
  final String value;
  const SyncStateRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(key: Value(key), value: Value(value));
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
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

  SyncStateRow copyWith({String? key, String? value}) =>
      SyncStateRow(key: key ?? this.key, value: value ?? this.value);
  SyncStateRow copyWithCompanion(SyncStateCompanion data) {
    return SyncStateRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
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
      (other is SyncStateRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateRow> {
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
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SyncStateRow> custom({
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

  SyncStateCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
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

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _iconIdMeta = const VerificationMeta('iconId');
  @override
  late final GeneratedColumn<String> iconId = GeneratedColumn<String>(
    'icon_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorIndexMeta = const VerificationMeta(
    'colorIndex',
  );
  @override
  late final GeneratedColumn<int> colorIndex = GeneratedColumn<int>(
    'color_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorArgbMeta = const VerificationMeta(
    'colorArgb',
  );
  @override
  late final GeneratedColumn<int> colorArgb = GeneratedColumn<int>(
    'color_argb',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _monthlyBudgetMeta = const VerificationMeta(
    'monthlyBudget',
  );
  @override
  late final GeneratedColumn<int> monthlyBudget = GeneratedColumn<int>(
    'monthly_budget',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    name,
    iconId,
    colorIndex,
    colorArgb,
    monthlyBudget,
    archived,
    sortOrder,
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
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_id')) {
      context.handle(
        _iconIdMeta,
        iconId.isAcceptableOrUnknown(data['icon_id']!, _iconIdMeta),
      );
    } else if (isInserting) {
      context.missing(_iconIdMeta);
    }
    if (data.containsKey('color_index')) {
      context.handle(
        _colorIndexMeta,
        colorIndex.isAcceptableOrUnknown(data['color_index']!, _colorIndexMeta),
      );
    }
    if (data.containsKey('color_argb')) {
      context.handle(
        _colorArgbMeta,
        colorArgb.isAcceptableOrUnknown(data['color_argb']!, _colorArgbMeta),
      );
    }
    if (data.containsKey('monthly_budget')) {
      context.handle(
        _monthlyBudgetMeta,
        monthlyBudget.isAcceptableOrUnknown(
          data['monthly_budget']!,
          _monthlyBudgetMeta,
        ),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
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
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      iconId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_id'],
      )!,
      colorIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_index'],
      ),
      colorArgb: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_argb'],
      ),
      monthlyBudget: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monthly_budget'],
      ),
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String type;
  final String name;
  final String iconId;
  final int? colorIndex;
  final int? colorArgb;
  final int? monthlyBudget;
  final bool archived;

  /// Position chosen by the user within its type (ascending).
  final int sortOrder;
  const CategoryRow({
    required this.id,
    required this.type,
    required this.name,
    required this.iconId,
    this.colorIndex,
    this.colorArgb,
    this.monthlyBudget,
    required this.archived,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['name'] = Variable<String>(name);
    map['icon_id'] = Variable<String>(iconId);
    if (!nullToAbsent || colorIndex != null) {
      map['color_index'] = Variable<int>(colorIndex);
    }
    if (!nullToAbsent || colorArgb != null) {
      map['color_argb'] = Variable<int>(colorArgb);
    }
    if (!nullToAbsent || monthlyBudget != null) {
      map['monthly_budget'] = Variable<int>(monthlyBudget);
    }
    map['archived'] = Variable<bool>(archived);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      type: Value(type),
      name: Value(name),
      iconId: Value(iconId),
      colorIndex: colorIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(colorIndex),
      colorArgb: colorArgb == null && nullToAbsent
          ? const Value.absent()
          : Value(colorArgb),
      monthlyBudget: monthlyBudget == null && nullToAbsent
          ? const Value.absent()
          : Value(monthlyBudget),
      archived: Value(archived),
      sortOrder: Value(sortOrder),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      name: serializer.fromJson<String>(json['name']),
      iconId: serializer.fromJson<String>(json['iconId']),
      colorIndex: serializer.fromJson<int?>(json['colorIndex']),
      colorArgb: serializer.fromJson<int?>(json['colorArgb']),
      monthlyBudget: serializer.fromJson<int?>(json['monthlyBudget']),
      archived: serializer.fromJson<bool>(json['archived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'name': serializer.toJson<String>(name),
      'iconId': serializer.toJson<String>(iconId),
      'colorIndex': serializer.toJson<int?>(colorIndex),
      'colorArgb': serializer.toJson<int?>(colorArgb),
      'monthlyBudget': serializer.toJson<int?>(monthlyBudget),
      'archived': serializer.toJson<bool>(archived),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  CategoryRow copyWith({
    String? id,
    String? type,
    String? name,
    String? iconId,
    Value<int?> colorIndex = const Value.absent(),
    Value<int?> colorArgb = const Value.absent(),
    Value<int?> monthlyBudget = const Value.absent(),
    bool? archived,
    int? sortOrder,
  }) => CategoryRow(
    id: id ?? this.id,
    type: type ?? this.type,
    name: name ?? this.name,
    iconId: iconId ?? this.iconId,
    colorIndex: colorIndex.present ? colorIndex.value : this.colorIndex,
    colorArgb: colorArgb.present ? colorArgb.value : this.colorArgb,
    monthlyBudget: monthlyBudget.present
        ? monthlyBudget.value
        : this.monthlyBudget,
    archived: archived ?? this.archived,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      name: data.name.present ? data.name.value : this.name,
      iconId: data.iconId.present ? data.iconId.value : this.iconId,
      colorIndex: data.colorIndex.present
          ? data.colorIndex.value
          : this.colorIndex,
      colorArgb: data.colorArgb.present ? data.colorArgb.value : this.colorArgb,
      monthlyBudget: data.monthlyBudget.present
          ? data.monthlyBudget.value
          : this.monthlyBudget,
      archived: data.archived.present ? data.archived.value : this.archived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('name: $name, ')
          ..write('iconId: $iconId, ')
          ..write('colorIndex: $colorIndex, ')
          ..write('colorArgb: $colorArgb, ')
          ..write('monthlyBudget: $monthlyBudget, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    name,
    iconId,
    colorIndex,
    colorArgb,
    monthlyBudget,
    archived,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.name == this.name &&
          other.iconId == this.iconId &&
          other.colorIndex == this.colorIndex &&
          other.colorArgb == this.colorArgb &&
          other.monthlyBudget == this.monthlyBudget &&
          other.archived == this.archived &&
          other.sortOrder == this.sortOrder);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> name;
  final Value<String> iconId;
  final Value<int?> colorIndex;
  final Value<int?> colorArgb;
  final Value<int?> monthlyBudget;
  final Value<bool> archived;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.name = const Value.absent(),
    this.iconId = const Value.absent(),
    this.colorIndex = const Value.absent(),
    this.colorArgb = const Value.absent(),
    this.monthlyBudget = const Value.absent(),
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String type,
    required String name,
    required String iconId,
    this.colorIndex = const Value.absent(),
    this.colorArgb = const Value.absent(),
    this.monthlyBudget = const Value.absent(),
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       name = Value(name),
       iconId = Value(iconId);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? name,
    Expression<String>? iconId,
    Expression<int>? colorIndex,
    Expression<int>? colorArgb,
    Expression<int>? monthlyBudget,
    Expression<bool>? archived,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (name != null) 'name': name,
      if (iconId != null) 'icon_id': iconId,
      if (colorIndex != null) 'color_index': colorIndex,
      if (colorArgb != null) 'color_argb': colorArgb,
      if (monthlyBudget != null) 'monthly_budget': monthlyBudget,
      if (archived != null) 'archived': archived,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String>? name,
    Value<String>? iconId,
    Value<int?>? colorIndex,
    Value<int?>? colorArgb,
    Value<int?>? monthlyBudget,
    Value<bool>? archived,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      iconId: iconId ?? this.iconId,
      colorIndex: colorIndex ?? this.colorIndex,
      colorArgb: colorArgb ?? this.colorArgb,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconId.present) {
      map['icon_id'] = Variable<String>(iconId.value);
    }
    if (colorIndex.present) {
      map['color_index'] = Variable<int>(colorIndex.value);
    }
    if (colorArgb.present) {
      map['color_argb'] = Variable<int>(colorArgb.value);
    }
    if (monthlyBudget.present) {
      map['monthly_budget'] = Variable<int>(monthlyBudget.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('name: $name, ')
          ..write('iconId: $iconId, ')
          ..write('colorIndex: $colorIndex, ')
          ..write('colorArgb: $colorArgb, ')
          ..write('monthlyBudget: $monthlyBudget, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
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
  static const VerificationMeta _transferIdMeta = const VerificationMeta(
    'transferId',
  );
  @override
  late final GeneratedColumn<String> transferId = GeneratedColumn<String>(
    'transfer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledPaymentIdMeta =
      const VerificationMeta('scheduledPaymentId');
  @override
  late final GeneratedColumn<String> scheduledPaymentId =
      GeneratedColumn<String>(
        'scheduled_payment_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _bankReferenceMeta = const VerificationMeta(
    'bankReference',
  );
  @override
  late final GeneratedColumn<String> bankReference = GeneratedColumn<String>(
    'bank_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    date,
    amount,
    categoryId,
    label,
    source,
    transferId,
    scheduledPaymentId,
    bankReference,
    personId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('transfer_id')) {
      context.handle(
        _transferIdMeta,
        transferId.isAcceptableOrUnknown(data['transfer_id']!, _transferIdMeta),
      );
    }
    if (data.containsKey('scheduled_payment_id')) {
      context.handle(
        _scheduledPaymentIdMeta,
        scheduledPaymentId.isAcceptableOrUnknown(
          data['scheduled_payment_id']!,
          _scheduledPaymentIdMeta,
        ),
      );
    }
    if (data.containsKey('bank_reference')) {
      context.handle(
        _bankReferenceMeta,
        bankReference.isAcceptableOrUnknown(
          data['bank_reference']!,
          _bankReferenceMeta,
        ),
      );
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      transferId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_id'],
      ),
      scheduledPaymentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_payment_id'],
      ),
      bankReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_reference'],
      ),
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      ),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  final String id;
  final String accountId;
  final DateTime date;
  final int amount;
  final String? categoryId;
  final String label;
  final String source;
  final String? transferId;
  final String? scheduledPaymentId;
  final String? bankReference;
  final String? personId;
  const TransactionRow({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amount,
    this.categoryId,
    required this.label,
    required this.source,
    this.transferId,
    this.scheduledPaymentId,
    this.bankReference,
    this.personId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['date'] = Variable<DateTime>(date);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['label'] = Variable<String>(label);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || transferId != null) {
      map['transfer_id'] = Variable<String>(transferId);
    }
    if (!nullToAbsent || scheduledPaymentId != null) {
      map['scheduled_payment_id'] = Variable<String>(scheduledPaymentId);
    }
    if (!nullToAbsent || bankReference != null) {
      map['bank_reference'] = Variable<String>(bankReference);
    }
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<String>(personId);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      date: Value(date),
      amount: Value(amount),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      label: Value(label),
      source: Value(source),
      transferId: transferId == null && nullToAbsent
          ? const Value.absent()
          : Value(transferId),
      scheduledPaymentId: scheduledPaymentId == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledPaymentId),
      bankReference: bankReference == null && nullToAbsent
          ? const Value.absent()
          : Value(bankReference),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
    );
  }

  factory TransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      date: serializer.fromJson<DateTime>(json['date']),
      amount: serializer.fromJson<int>(json['amount']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      label: serializer.fromJson<String>(json['label']),
      source: serializer.fromJson<String>(json['source']),
      transferId: serializer.fromJson<String?>(json['transferId']),
      scheduledPaymentId: serializer.fromJson<String?>(
        json['scheduledPaymentId'],
      ),
      bankReference: serializer.fromJson<String?>(json['bankReference']),
      personId: serializer.fromJson<String?>(json['personId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'date': serializer.toJson<DateTime>(date),
      'amount': serializer.toJson<int>(amount),
      'categoryId': serializer.toJson<String?>(categoryId),
      'label': serializer.toJson<String>(label),
      'source': serializer.toJson<String>(source),
      'transferId': serializer.toJson<String?>(transferId),
      'scheduledPaymentId': serializer.toJson<String?>(scheduledPaymentId),
      'bankReference': serializer.toJson<String?>(bankReference),
      'personId': serializer.toJson<String?>(personId),
    };
  }

  TransactionRow copyWith({
    String? id,
    String? accountId,
    DateTime? date,
    int? amount,
    Value<String?> categoryId = const Value.absent(),
    String? label,
    String? source,
    Value<String?> transferId = const Value.absent(),
    Value<String?> scheduledPaymentId = const Value.absent(),
    Value<String?> bankReference = const Value.absent(),
    Value<String?> personId = const Value.absent(),
  }) => TransactionRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    date: date ?? this.date,
    amount: amount ?? this.amount,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    label: label ?? this.label,
    source: source ?? this.source,
    transferId: transferId.present ? transferId.value : this.transferId,
    scheduledPaymentId: scheduledPaymentId.present
        ? scheduledPaymentId.value
        : this.scheduledPaymentId,
    bankReference: bankReference.present
        ? bankReference.value
        : this.bankReference,
    personId: personId.present ? personId.value : this.personId,
  );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      date: data.date.present ? data.date.value : this.date,
      amount: data.amount.present ? data.amount.value : this.amount,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      label: data.label.present ? data.label.value : this.label,
      source: data.source.present ? data.source.value : this.source,
      transferId: data.transferId.present
          ? data.transferId.value
          : this.transferId,
      scheduledPaymentId: data.scheduledPaymentId.present
          ? data.scheduledPaymentId.value
          : this.scheduledPaymentId,
      bankReference: data.bankReference.present
          ? data.bankReference.value
          : this.bankReference,
      personId: data.personId.present ? data.personId.value : this.personId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('label: $label, ')
          ..write('source: $source, ')
          ..write('transferId: $transferId, ')
          ..write('scheduledPaymentId: $scheduledPaymentId, ')
          ..write('bankReference: $bankReference, ')
          ..write('personId: $personId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    date,
    amount,
    categoryId,
    label,
    source,
    transferId,
    scheduledPaymentId,
    bankReference,
    personId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.date == this.date &&
          other.amount == this.amount &&
          other.categoryId == this.categoryId &&
          other.label == this.label &&
          other.source == this.source &&
          other.transferId == this.transferId &&
          other.scheduledPaymentId == this.scheduledPaymentId &&
          other.bankReference == this.bankReference &&
          other.personId == this.personId);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<DateTime> date;
  final Value<int> amount;
  final Value<String?> categoryId;
  final Value<String> label;
  final Value<String> source;
  final Value<String?> transferId;
  final Value<String?> scheduledPaymentId;
  final Value<String?> bankReference;
  final Value<String?> personId;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.date = const Value.absent(),
    this.amount = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.label = const Value.absent(),
    this.source = const Value.absent(),
    this.transferId = const Value.absent(),
    this.scheduledPaymentId = const Value.absent(),
    this.bankReference = const Value.absent(),
    this.personId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String accountId,
    required DateTime date,
    required int amount,
    this.categoryId = const Value.absent(),
    required String label,
    required String source,
    this.transferId = const Value.absent(),
    this.scheduledPaymentId = const Value.absent(),
    this.bankReference = const Value.absent(),
    this.personId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       date = Value(date),
       amount = Value(amount),
       label = Value(label),
       source = Value(source);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<DateTime>? date,
    Expression<int>? amount,
    Expression<String>? categoryId,
    Expression<String>? label,
    Expression<String>? source,
    Expression<String>? transferId,
    Expression<String>? scheduledPaymentId,
    Expression<String>? bankReference,
    Expression<String>? personId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (date != null) 'date': date,
      if (amount != null) 'amount': amount,
      if (categoryId != null) 'category_id': categoryId,
      if (label != null) 'label': label,
      if (source != null) 'source': source,
      if (transferId != null) 'transfer_id': transferId,
      if (scheduledPaymentId != null)
        'scheduled_payment_id': scheduledPaymentId,
      if (bankReference != null) 'bank_reference': bankReference,
      if (personId != null) 'person_id': personId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<DateTime>? date,
    Value<int>? amount,
    Value<String?>? categoryId,
    Value<String>? label,
    Value<String>? source,
    Value<String?>? transferId,
    Value<String?>? scheduledPaymentId,
    Value<String?>? bankReference,
    Value<String?>? personId,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      label: label ?? this.label,
      source: source ?? this.source,
      transferId: transferId ?? this.transferId,
      scheduledPaymentId: scheduledPaymentId ?? this.scheduledPaymentId,
      bankReference: bankReference ?? this.bankReference,
      personId: personId ?? this.personId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (transferId.present) {
      map['transfer_id'] = Variable<String>(transferId.value);
    }
    if (scheduledPaymentId.present) {
      map['scheduled_payment_id'] = Variable<String>(scheduledPaymentId.value);
    }
    if (bankReference.present) {
      map['bank_reference'] = Variable<String>(bankReference.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('label: $label, ')
          ..write('source: $source, ')
          ..write('transferId: $transferId, ')
          ..write('scheduledPaymentId: $scheduledPaymentId, ')
          ..write('bankReference: $bankReference, ')
          ..write('personId: $personId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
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
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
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

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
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
  SettingRow copyWithCompanion(SettingsCompanion data) {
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

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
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

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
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
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduledPaymentsTable extends ScheduledPayments
    with TableInfo<$ScheduledPaymentsTable, ScheduledPaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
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
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalNMeta = const VerificationMeta(
    'intervalN',
  );
  @override
  late final GeneratedColumn<int> intervalN = GeneratedColumn<int>(
    'interval_n',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalUnitMeta = const VerificationMeta(
    'intervalUnit',
  );
  @override
  late final GeneratedColumn<String> intervalUnit = GeneratedColumn<String>(
    'interval_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endKindMeta = const VerificationMeta(
    'endKind',
  );
  @override
  late final GeneratedColumn<String> endKind = GeneratedColumn<String>(
    'end_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUntilMeta = const VerificationMeta(
    'endUntil',
  );
  @override
  late final GeneratedColumn<DateTime> endUntil = GeneratedColumn<DateTime>(
    'end_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endCountMeta = const VerificationMeta(
    'endCount',
  );
  @override
  late final GeneratedColumn<int> endCount = GeneratedColumn<int>(
    'end_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
  static const VerificationMeta _materializedThroughMeta =
      const VerificationMeta('materializedThrough');
  @override
  late final GeneratedColumn<DateTime> materializedThrough =
      GeneratedColumn<DateTime>(
        'materialized_through',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _anchorDateMeta = const VerificationMeta(
    'anchorDate',
  );
  @override
  late final GeneratedColumn<DateTime> anchorDate = GeneratedColumn<DateTime>(
    'anchor_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shiftFromMeta = const VerificationMeta(
    'shiftFrom',
  );
  @override
  late final GeneratedColumn<DateTime> shiftFrom = GeneratedColumn<DateTime>(
    'shift_from',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shiftToMeta = const VerificationMeta(
    'shiftTo',
  );
  @override
  late final GeneratedColumn<DateTime> shiftTo = GeneratedColumn<DateTime>(
    'shift_to',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    amount,
    categoryId,
    label,
    kind,
    startDate,
    intervalN,
    intervalUnit,
    endKind,
    endUntil,
    endCount,
    toAccountId,
    materializedThrough,
    active,
    anchorDate,
    shiftFrom,
    shiftTo,
    personId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledPaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('interval_n')) {
      context.handle(
        _intervalNMeta,
        intervalN.isAcceptableOrUnknown(data['interval_n']!, _intervalNMeta),
      );
    } else if (isInserting) {
      context.missing(_intervalNMeta);
    }
    if (data.containsKey('interval_unit')) {
      context.handle(
        _intervalUnitMeta,
        intervalUnit.isAcceptableOrUnknown(
          data['interval_unit']!,
          _intervalUnitMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_intervalUnitMeta);
    }
    if (data.containsKey('end_kind')) {
      context.handle(
        _endKindMeta,
        endKind.isAcceptableOrUnknown(data['end_kind']!, _endKindMeta),
      );
    } else if (isInserting) {
      context.missing(_endKindMeta);
    }
    if (data.containsKey('end_until')) {
      context.handle(
        _endUntilMeta,
        endUntil.isAcceptableOrUnknown(data['end_until']!, _endUntilMeta),
      );
    }
    if (data.containsKey('end_count')) {
      context.handle(
        _endCountMeta,
        endCount.isAcceptableOrUnknown(data['end_count']!, _endCountMeta),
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
    if (data.containsKey('materialized_through')) {
      context.handle(
        _materializedThroughMeta,
        materializedThrough.isAcceptableOrUnknown(
          data['materialized_through']!,
          _materializedThroughMeta,
        ),
      );
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    }
    if (data.containsKey('anchor_date')) {
      context.handle(
        _anchorDateMeta,
        anchorDate.isAcceptableOrUnknown(data['anchor_date']!, _anchorDateMeta),
      );
    }
    if (data.containsKey('shift_from')) {
      context.handle(
        _shiftFromMeta,
        shiftFrom.isAcceptableOrUnknown(data['shift_from']!, _shiftFromMeta),
      );
    }
    if (data.containsKey('shift_to')) {
      context.handle(
        _shiftToMeta,
        shiftTo.isAcceptableOrUnknown(data['shift_to']!, _shiftToMeta),
      );
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduledPaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledPaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      intervalN: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_n'],
      )!,
      intervalUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interval_unit'],
      )!,
      endKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_kind'],
      )!,
      endUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_until'],
      ),
      endCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_count'],
      ),
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      ),
      materializedThrough: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}materialized_through'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      anchorDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}anchor_date'],
      ),
      shiftFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}shift_from'],
      ),
      shiftTo: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}shift_to'],
      ),
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      ),
    );
  }

  @override
  $ScheduledPaymentsTable createAlias(String alias) {
    return $ScheduledPaymentsTable(attachedDatabase, alias);
  }
}

class ScheduledPaymentRow extends DataClass
    implements Insertable<ScheduledPaymentRow> {
  final String id;
  final String accountId;
  final int amount;
  final String? categoryId;
  final String label;
  final String kind;
  final DateTime startDate;
  final int intervalN;
  final String intervalUnit;
  final String endKind;
  final DateTime? endUntil;
  final int? endCount;
  final String? toAccountId;

  /// Last occurrence already turned into a transaction.
  final DateTime? materializedThrough;

  /// False while the payment is paused.
  final bool active;

  /// Recurrence anchor when [startDate] holds the first due date instead.
  final DateTime? anchorDate;

  /// Original due date of the occurrence moved to [shiftTo], if any.
  final DateTime? shiftFrom;

  /// New date of the occurrence moved from [shiftFrom].
  final DateTime? shiftTo;
  final String? personId;
  const ScheduledPaymentRow({
    required this.id,
    required this.accountId,
    required this.amount,
    this.categoryId,
    required this.label,
    required this.kind,
    required this.startDate,
    required this.intervalN,
    required this.intervalUnit,
    required this.endKind,
    this.endUntil,
    this.endCount,
    this.toAccountId,
    this.materializedThrough,
    required this.active,
    this.anchorDate,
    this.shiftFrom,
    this.shiftTo,
    this.personId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['label'] = Variable<String>(label);
    map['kind'] = Variable<String>(kind);
    map['start_date'] = Variable<DateTime>(startDate);
    map['interval_n'] = Variable<int>(intervalN);
    map['interval_unit'] = Variable<String>(intervalUnit);
    map['end_kind'] = Variable<String>(endKind);
    if (!nullToAbsent || endUntil != null) {
      map['end_until'] = Variable<DateTime>(endUntil);
    }
    if (!nullToAbsent || endCount != null) {
      map['end_count'] = Variable<int>(endCount);
    }
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    if (!nullToAbsent || materializedThrough != null) {
      map['materialized_through'] = Variable<DateTime>(materializedThrough);
    }
    map['active'] = Variable<bool>(active);
    if (!nullToAbsent || anchorDate != null) {
      map['anchor_date'] = Variable<DateTime>(anchorDate);
    }
    if (!nullToAbsent || shiftFrom != null) {
      map['shift_from'] = Variable<DateTime>(shiftFrom);
    }
    if (!nullToAbsent || shiftTo != null) {
      map['shift_to'] = Variable<DateTime>(shiftTo);
    }
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<String>(personId);
    }
    return map;
  }

  ScheduledPaymentsCompanion toCompanion(bool nullToAbsent) {
    return ScheduledPaymentsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      amount: Value(amount),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      label: Value(label),
      kind: Value(kind),
      startDate: Value(startDate),
      intervalN: Value(intervalN),
      intervalUnit: Value(intervalUnit),
      endKind: Value(endKind),
      endUntil: endUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(endUntil),
      endCount: endCount == null && nullToAbsent
          ? const Value.absent()
          : Value(endCount),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      materializedThrough: materializedThrough == null && nullToAbsent
          ? const Value.absent()
          : Value(materializedThrough),
      active: Value(active),
      anchorDate: anchorDate == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorDate),
      shiftFrom: shiftFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(shiftFrom),
      shiftTo: shiftTo == null && nullToAbsent
          ? const Value.absent()
          : Value(shiftTo),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
    );
  }

  factory ScheduledPaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledPaymentRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      amount: serializer.fromJson<int>(json['amount']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      label: serializer.fromJson<String>(json['label']),
      kind: serializer.fromJson<String>(json['kind']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      intervalN: serializer.fromJson<int>(json['intervalN']),
      intervalUnit: serializer.fromJson<String>(json['intervalUnit']),
      endKind: serializer.fromJson<String>(json['endKind']),
      endUntil: serializer.fromJson<DateTime?>(json['endUntil']),
      endCount: serializer.fromJson<int?>(json['endCount']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
      materializedThrough: serializer.fromJson<DateTime?>(
        json['materializedThrough'],
      ),
      active: serializer.fromJson<bool>(json['active']),
      anchorDate: serializer.fromJson<DateTime?>(json['anchorDate']),
      shiftFrom: serializer.fromJson<DateTime?>(json['shiftFrom']),
      shiftTo: serializer.fromJson<DateTime?>(json['shiftTo']),
      personId: serializer.fromJson<String?>(json['personId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'amount': serializer.toJson<int>(amount),
      'categoryId': serializer.toJson<String?>(categoryId),
      'label': serializer.toJson<String>(label),
      'kind': serializer.toJson<String>(kind),
      'startDate': serializer.toJson<DateTime>(startDate),
      'intervalN': serializer.toJson<int>(intervalN),
      'intervalUnit': serializer.toJson<String>(intervalUnit),
      'endKind': serializer.toJson<String>(endKind),
      'endUntil': serializer.toJson<DateTime?>(endUntil),
      'endCount': serializer.toJson<int?>(endCount),
      'toAccountId': serializer.toJson<String?>(toAccountId),
      'materializedThrough': serializer.toJson<DateTime?>(materializedThrough),
      'active': serializer.toJson<bool>(active),
      'anchorDate': serializer.toJson<DateTime?>(anchorDate),
      'shiftFrom': serializer.toJson<DateTime?>(shiftFrom),
      'shiftTo': serializer.toJson<DateTime?>(shiftTo),
      'personId': serializer.toJson<String?>(personId),
    };
  }

  ScheduledPaymentRow copyWith({
    String? id,
    String? accountId,
    int? amount,
    Value<String?> categoryId = const Value.absent(),
    String? label,
    String? kind,
    DateTime? startDate,
    int? intervalN,
    String? intervalUnit,
    String? endKind,
    Value<DateTime?> endUntil = const Value.absent(),
    Value<int?> endCount = const Value.absent(),
    Value<String?> toAccountId = const Value.absent(),
    Value<DateTime?> materializedThrough = const Value.absent(),
    bool? active,
    Value<DateTime?> anchorDate = const Value.absent(),
    Value<DateTime?> shiftFrom = const Value.absent(),
    Value<DateTime?> shiftTo = const Value.absent(),
    Value<String?> personId = const Value.absent(),
  }) => ScheduledPaymentRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    amount: amount ?? this.amount,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    label: label ?? this.label,
    kind: kind ?? this.kind,
    startDate: startDate ?? this.startDate,
    intervalN: intervalN ?? this.intervalN,
    intervalUnit: intervalUnit ?? this.intervalUnit,
    endKind: endKind ?? this.endKind,
    endUntil: endUntil.present ? endUntil.value : this.endUntil,
    endCount: endCount.present ? endCount.value : this.endCount,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    materializedThrough: materializedThrough.present
        ? materializedThrough.value
        : this.materializedThrough,
    active: active ?? this.active,
    anchorDate: anchorDate.present ? anchorDate.value : this.anchorDate,
    shiftFrom: shiftFrom.present ? shiftFrom.value : this.shiftFrom,
    shiftTo: shiftTo.present ? shiftTo.value : this.shiftTo,
    personId: personId.present ? personId.value : this.personId,
  );
  ScheduledPaymentRow copyWithCompanion(ScheduledPaymentsCompanion data) {
    return ScheduledPaymentRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amount: data.amount.present ? data.amount.value : this.amount,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      label: data.label.present ? data.label.value : this.label,
      kind: data.kind.present ? data.kind.value : this.kind,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      intervalN: data.intervalN.present ? data.intervalN.value : this.intervalN,
      intervalUnit: data.intervalUnit.present
          ? data.intervalUnit.value
          : this.intervalUnit,
      endKind: data.endKind.present ? data.endKind.value : this.endKind,
      endUntil: data.endUntil.present ? data.endUntil.value : this.endUntil,
      endCount: data.endCount.present ? data.endCount.value : this.endCount,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      materializedThrough: data.materializedThrough.present
          ? data.materializedThrough.value
          : this.materializedThrough,
      active: data.active.present ? data.active.value : this.active,
      anchorDate: data.anchorDate.present
          ? data.anchorDate.value
          : this.anchorDate,
      shiftFrom: data.shiftFrom.present ? data.shiftFrom.value : this.shiftFrom,
      shiftTo: data.shiftTo.present ? data.shiftTo.value : this.shiftTo,
      personId: data.personId.present ? data.personId.value : this.personId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledPaymentRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('label: $label, ')
          ..write('kind: $kind, ')
          ..write('startDate: $startDate, ')
          ..write('intervalN: $intervalN, ')
          ..write('intervalUnit: $intervalUnit, ')
          ..write('endKind: $endKind, ')
          ..write('endUntil: $endUntil, ')
          ..write('endCount: $endCount, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('materializedThrough: $materializedThrough, ')
          ..write('active: $active, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('shiftFrom: $shiftFrom, ')
          ..write('shiftTo: $shiftTo, ')
          ..write('personId: $personId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    amount,
    categoryId,
    label,
    kind,
    startDate,
    intervalN,
    intervalUnit,
    endKind,
    endUntil,
    endCount,
    toAccountId,
    materializedThrough,
    active,
    anchorDate,
    shiftFrom,
    shiftTo,
    personId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledPaymentRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.amount == this.amount &&
          other.categoryId == this.categoryId &&
          other.label == this.label &&
          other.kind == this.kind &&
          other.startDate == this.startDate &&
          other.intervalN == this.intervalN &&
          other.intervalUnit == this.intervalUnit &&
          other.endKind == this.endKind &&
          other.endUntil == this.endUntil &&
          other.endCount == this.endCount &&
          other.toAccountId == this.toAccountId &&
          other.materializedThrough == this.materializedThrough &&
          other.active == this.active &&
          other.anchorDate == this.anchorDate &&
          other.shiftFrom == this.shiftFrom &&
          other.shiftTo == this.shiftTo &&
          other.personId == this.personId);
}

class ScheduledPaymentsCompanion extends UpdateCompanion<ScheduledPaymentRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<int> amount;
  final Value<String?> categoryId;
  final Value<String> label;
  final Value<String> kind;
  final Value<DateTime> startDate;
  final Value<int> intervalN;
  final Value<String> intervalUnit;
  final Value<String> endKind;
  final Value<DateTime?> endUntil;
  final Value<int?> endCount;
  final Value<String?> toAccountId;
  final Value<DateTime?> materializedThrough;
  final Value<bool> active;
  final Value<DateTime?> anchorDate;
  final Value<DateTime?> shiftFrom;
  final Value<DateTime?> shiftTo;
  final Value<String?> personId;
  final Value<int> rowid;
  const ScheduledPaymentsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amount = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.label = const Value.absent(),
    this.kind = const Value.absent(),
    this.startDate = const Value.absent(),
    this.intervalN = const Value.absent(),
    this.intervalUnit = const Value.absent(),
    this.endKind = const Value.absent(),
    this.endUntil = const Value.absent(),
    this.endCount = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.materializedThrough = const Value.absent(),
    this.active = const Value.absent(),
    this.anchorDate = const Value.absent(),
    this.shiftFrom = const Value.absent(),
    this.shiftTo = const Value.absent(),
    this.personId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduledPaymentsCompanion.insert({
    required String id,
    required String accountId,
    required int amount,
    this.categoryId = const Value.absent(),
    required String label,
    required String kind,
    required DateTime startDate,
    required int intervalN,
    required String intervalUnit,
    required String endKind,
    this.endUntil = const Value.absent(),
    this.endCount = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.materializedThrough = const Value.absent(),
    this.active = const Value.absent(),
    this.anchorDate = const Value.absent(),
    this.shiftFrom = const Value.absent(),
    this.shiftTo = const Value.absent(),
    this.personId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       amount = Value(amount),
       label = Value(label),
       kind = Value(kind),
       startDate = Value(startDate),
       intervalN = Value(intervalN),
       intervalUnit = Value(intervalUnit),
       endKind = Value(endKind);
  static Insertable<ScheduledPaymentRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<int>? amount,
    Expression<String>? categoryId,
    Expression<String>? label,
    Expression<String>? kind,
    Expression<DateTime>? startDate,
    Expression<int>? intervalN,
    Expression<String>? intervalUnit,
    Expression<String>? endKind,
    Expression<DateTime>? endUntil,
    Expression<int>? endCount,
    Expression<String>? toAccountId,
    Expression<DateTime>? materializedThrough,
    Expression<bool>? active,
    Expression<DateTime>? anchorDate,
    Expression<DateTime>? shiftFrom,
    Expression<DateTime>? shiftTo,
    Expression<String>? personId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (amount != null) 'amount': amount,
      if (categoryId != null) 'category_id': categoryId,
      if (label != null) 'label': label,
      if (kind != null) 'kind': kind,
      if (startDate != null) 'start_date': startDate,
      if (intervalN != null) 'interval_n': intervalN,
      if (intervalUnit != null) 'interval_unit': intervalUnit,
      if (endKind != null) 'end_kind': endKind,
      if (endUntil != null) 'end_until': endUntil,
      if (endCount != null) 'end_count': endCount,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (materializedThrough != null)
        'materialized_through': materializedThrough,
      if (active != null) 'active': active,
      if (anchorDate != null) 'anchor_date': anchorDate,
      if (shiftFrom != null) 'shift_from': shiftFrom,
      if (shiftTo != null) 'shift_to': shiftTo,
      if (personId != null) 'person_id': personId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduledPaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<int>? amount,
    Value<String?>? categoryId,
    Value<String>? label,
    Value<String>? kind,
    Value<DateTime>? startDate,
    Value<int>? intervalN,
    Value<String>? intervalUnit,
    Value<String>? endKind,
    Value<DateTime?>? endUntil,
    Value<int?>? endCount,
    Value<String?>? toAccountId,
    Value<DateTime?>? materializedThrough,
    Value<bool>? active,
    Value<DateTime?>? anchorDate,
    Value<DateTime?>? shiftFrom,
    Value<DateTime?>? shiftTo,
    Value<String?>? personId,
    Value<int>? rowid,
  }) {
    return ScheduledPaymentsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      label: label ?? this.label,
      kind: kind ?? this.kind,
      startDate: startDate ?? this.startDate,
      intervalN: intervalN ?? this.intervalN,
      intervalUnit: intervalUnit ?? this.intervalUnit,
      endKind: endKind ?? this.endKind,
      endUntil: endUntil ?? this.endUntil,
      endCount: endCount ?? this.endCount,
      toAccountId: toAccountId ?? this.toAccountId,
      materializedThrough: materializedThrough ?? this.materializedThrough,
      active: active ?? this.active,
      anchorDate: anchorDate ?? this.anchorDate,
      shiftFrom: shiftFrom ?? this.shiftFrom,
      shiftTo: shiftTo ?? this.shiftTo,
      personId: personId ?? this.personId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (intervalN.present) {
      map['interval_n'] = Variable<int>(intervalN.value);
    }
    if (intervalUnit.present) {
      map['interval_unit'] = Variable<String>(intervalUnit.value);
    }
    if (endKind.present) {
      map['end_kind'] = Variable<String>(endKind.value);
    }
    if (endUntil.present) {
      map['end_until'] = Variable<DateTime>(endUntil.value);
    }
    if (endCount.present) {
      map['end_count'] = Variable<int>(endCount.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (materializedThrough.present) {
      map['materialized_through'] = Variable<DateTime>(
        materializedThrough.value,
      );
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (anchorDate.present) {
      map['anchor_date'] = Variable<DateTime>(anchorDate.value);
    }
    if (shiftFrom.present) {
      map['shift_from'] = Variable<DateTime>(shiftFrom.value);
    }
    if (shiftTo.present) {
      map['shift_to'] = Variable<DateTime>(shiftTo.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('label: $label, ')
          ..write('kind: $kind, ')
          ..write('startDate: $startDate, ')
          ..write('intervalN: $intervalN, ')
          ..write('intervalUnit: $intervalUnit, ')
          ..write('endKind: $endKind, ')
          ..write('endUntil: $endUntil, ')
          ..write('endCount: $endCount, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('materializedThrough: $materializedThrough, ')
          ..write('active: $active, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('shiftFrom: $shiftFrom, ')
          ..write('shiftTo: $shiftTo, ')
          ..write('personId: $personId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnnualHabitsTable extends AnnualHabits
    with TableInfo<$AnnualHabitsTable, AnnualHabitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnnualHabitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, state];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'annual_habits';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnnualHabitRow> instance, {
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
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AnnualHabitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnnualHabitRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
    );
  }

  @override
  $AnnualHabitsTable createAlias(String alias) {
    return $AnnualHabitsTable(attachedDatabase, alias);
  }
}

class AnnualHabitRow extends DataClass implements Insertable<AnnualHabitRow> {
  final String key;

  /// `enabled`, `disabled` or `deleted`.
  final String state;
  const AnnualHabitRow({required this.key, required this.state});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['state'] = Variable<String>(state);
    return map;
  }

  AnnualHabitsCompanion toCompanion(bool nullToAbsent) {
    return AnnualHabitsCompanion(key: Value(key), state: Value(state));
  }

  factory AnnualHabitRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnnualHabitRow(
      key: serializer.fromJson<String>(json['key']),
      state: serializer.fromJson<String>(json['state']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'state': serializer.toJson<String>(state),
    };
  }

  AnnualHabitRow copyWith({String? key, String? state}) =>
      AnnualHabitRow(key: key ?? this.key, state: state ?? this.state);
  AnnualHabitRow copyWithCompanion(AnnualHabitsCompanion data) {
    return AnnualHabitRow(
      key: data.key.present ? data.key.value : this.key,
      state: data.state.present ? data.state.value : this.state,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnnualHabitRow(')
          ..write('key: $key, ')
          ..write('state: $state')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, state);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnnualHabitRow &&
          other.key == this.key &&
          other.state == this.state);
}

class AnnualHabitsCompanion extends UpdateCompanion<AnnualHabitRow> {
  final Value<String> key;
  final Value<String> state;
  final Value<int> rowid;
  const AnnualHabitsCompanion({
    this.key = const Value.absent(),
    this.state = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnnualHabitsCompanion.insert({
    required String key,
    required String state,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       state = Value(state);
  static Insertable<AnnualHabitRow> custom({
    Expression<String>? key,
    Expression<String>? state,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (state != null) 'state': state,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnnualHabitsCompanion copyWith({
    Value<String>? key,
    Value<String>? state,
    Value<int>? rowid,
  }) {
    return AnnualHabitsCompanion(
      key: key ?? this.key,
      state: state ?? this.state,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnnualHabitsCompanion(')
          ..write('key: $key, ')
          ..write('state: $state, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LogEntriesTable extends LogEntries
    with TableInfo<$LogEntriesTable, LogEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LogEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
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
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    timestamp,
    level,
    category,
    message,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'log_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LogEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LogEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LogEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
    );
  }

  @override
  $LogEntriesTable createAlias(String alias) {
    return $LogEntriesTable(attachedDatabase, alias);
  }
}

class LogEntryRow extends DataClass implements Insertable<LogEntryRow> {
  final int id;
  final DateTime timestamp;
  final String level;
  final String category;
  final String message;
  const LogEntryRow({
    required this.id,
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['level'] = Variable<String>(level);
    map['category'] = Variable<String>(category);
    map['message'] = Variable<String>(message);
    return map;
  }

  LogEntriesCompanion toCompanion(bool nullToAbsent) {
    return LogEntriesCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      level: Value(level),
      category: Value(category),
      message: Value(message),
    );
  }

  factory LogEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LogEntryRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      level: serializer.fromJson<String>(json['level']),
      category: serializer.fromJson<String>(json['category']),
      message: serializer.fromJson<String>(json['message']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'level': serializer.toJson<String>(level),
      'category': serializer.toJson<String>(category),
      'message': serializer.toJson<String>(message),
    };
  }

  LogEntryRow copyWith({
    int? id,
    DateTime? timestamp,
    String? level,
    String? category,
    String? message,
  }) => LogEntryRow(
    id: id ?? this.id,
    timestamp: timestamp ?? this.timestamp,
    level: level ?? this.level,
    category: category ?? this.category,
    message: message ?? this.message,
  );
  LogEntryRow copyWithCompanion(LogEntriesCompanion data) {
    return LogEntryRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      level: data.level.present ? data.level.value : this.level,
      category: data.category.present ? data.category.value : this.category,
      message: data.message.present ? data.message.value : this.message,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LogEntryRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('level: $level, ')
          ..write('category: $category, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, timestamp, level, category, message);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LogEntryRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.level == this.level &&
          other.category == this.category &&
          other.message == this.message);
}

class LogEntriesCompanion extends UpdateCompanion<LogEntryRow> {
  final Value<int> id;
  final Value<DateTime> timestamp;
  final Value<String> level;
  final Value<String> category;
  final Value<String> message;
  const LogEntriesCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.level = const Value.absent(),
    this.category = const Value.absent(),
    this.message = const Value.absent(),
  });
  LogEntriesCompanion.insert({
    this.id = const Value.absent(),
    required DateTime timestamp,
    required String level,
    required String category,
    required String message,
  }) : timestamp = Value(timestamp),
       level = Value(level),
       category = Value(category),
       message = Value(message);
  static Insertable<LogEntryRow> custom({
    Expression<int>? id,
    Expression<DateTime>? timestamp,
    Expression<String>? level,
    Expression<String>? category,
    Expression<String>? message,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (level != null) 'level': level,
      if (category != null) 'category': category,
      if (message != null) 'message': message,
    });
  }

  LogEntriesCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? timestamp,
    Value<String>? level,
    Value<String>? category,
    Value<String>? message,
  }) {
    return LogEntriesCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      level: level ?? this.level,
      category: category ?? this.category,
      message: message ?? this.message,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LogEntriesCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('level: $level, ')
          ..write('category: $category, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }
}

class $SharesTable extends Shares with TableInfo<$SharesTable, ShareRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SharesTable(this.attachedDatabase, [this._alias]);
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
  List<GeneratedColumn> get $columns => [accountId, data];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shares';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShareRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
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
  Set<GeneratedColumn> get $primaryKey => {accountId};
  @override
  ShareRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShareRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      )!,
    );
  }

  @override
  $SharesTable createAlias(String alias) {
    return $SharesTable(attachedDatabase, alias);
  }
}

class ShareRow extends DataClass implements Insertable<ShareRow> {
  final String accountId;
  final String data;
  const ShareRow({required this.accountId, required this.data});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['data'] = Variable<String>(data);
    return map;
  }

  SharesCompanion toCompanion(bool nullToAbsent) {
    return SharesCompanion(accountId: Value(accountId), data: Value(data));
  }

  factory ShareRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShareRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      data: serializer.fromJson<String>(json['data']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'data': serializer.toJson<String>(data),
    };
  }

  ShareRow copyWith({String? accountId, String? data}) =>
      ShareRow(accountId: accountId ?? this.accountId, data: data ?? this.data);
  ShareRow copyWithCompanion(SharesCompanion data) {
    return ShareRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      data: data.data.present ? data.data.value : this.data,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShareRow(')
          ..write('accountId: $accountId, ')
          ..write('data: $data')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, data);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShareRow &&
          other.accountId == this.accountId &&
          other.data == this.data);
}

class SharesCompanion extends UpdateCompanion<ShareRow> {
  final Value<String> accountId;
  final Value<String> data;
  final Value<int> rowid;
  const SharesCompanion({
    this.accountId = const Value.absent(),
    this.data = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SharesCompanion.insert({
    required String accountId,
    required String data,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       data = Value(data);
  static Insertable<ShareRow> custom({
    Expression<String>? accountId,
    Expression<String>? data,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (data != null) 'data': data,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SharesCompanion copyWith({
    Value<String>? accountId,
    Value<String>? data,
    Value<int>? rowid,
  }) {
    return SharesCompanion(
      accountId: accountId ?? this.accountId,
      data: data ?? this.data,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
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
    return (StringBuffer('SharesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('data: $data, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShareTouchesTable extends ShareTouches
    with TableInfo<$ShareTouchesTable, ShareTouche> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShareTouchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _recordMeta = const VerificationMeta('record');
  @override
  late final GeneratedColumn<String> record = GeneratedColumn<String>(
    'record',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<String> at = GeneratedColumn<String>(
    'at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [record, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'share_touches';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShareTouche> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('record')) {
      context.handle(
        _recordMeta,
        record.isAcceptableOrUnknown(data['record']!, _recordMeta),
      );
    } else if (isInserting) {
      context.missing(_recordMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {record};
  @override
  ShareTouche map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShareTouche(
      record: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}at'],
      ),
    );
  }

  @override
  $ShareTouchesTable createAlias(String alias) {
    return $ShareTouchesTable(attachedDatabase, alias);
  }
}

class ShareTouche extends DataClass implements Insertable<ShareTouche> {
  final String record;
  final String? at;
  const ShareTouche({required this.record, this.at});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['record'] = Variable<String>(record);
    if (!nullToAbsent || at != null) {
      map['at'] = Variable<String>(at);
    }
    return map;
  }

  ShareTouchesCompanion toCompanion(bool nullToAbsent) {
    return ShareTouchesCompanion(
      record: Value(record),
      at: at == null && nullToAbsent ? const Value.absent() : Value(at),
    );
  }

  factory ShareTouche.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShareTouche(
      record: serializer.fromJson<String>(json['record']),
      at: serializer.fromJson<String?>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'record': serializer.toJson<String>(record),
      'at': serializer.toJson<String?>(at),
    };
  }

  ShareTouche copyWith({
    String? record,
    Value<String?> at = const Value.absent(),
  }) => ShareTouche(
    record: record ?? this.record,
    at: at.present ? at.value : this.at,
  );
  ShareTouche copyWithCompanion(ShareTouchesCompanion data) {
    return ShareTouche(
      record: data.record.present ? data.record.value : this.record,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShareTouche(')
          ..write('record: $record, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(record, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShareTouche &&
          other.record == this.record &&
          other.at == this.at);
}

class ShareTouchesCompanion extends UpdateCompanion<ShareTouche> {
  final Value<String> record;
  final Value<String?> at;
  final Value<int> rowid;
  const ShareTouchesCompanion({
    this.record = const Value.absent(),
    this.at = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShareTouchesCompanion.insert({
    required String record,
    this.at = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : record = Value(record);
  static Insertable<ShareTouche> custom({
    Expression<String>? record,
    Expression<String>? at,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (record != null) 'record': record,
      if (at != null) 'at': at,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShareTouchesCompanion copyWith({
    Value<String>? record,
    Value<String?>? at,
    Value<int>? rowid,
  }) {
    return ShareTouchesCompanion(
      record: record ?? this.record,
      at: at ?? this.at,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (record.present) {
      map['record'] = Variable<String>(record.value);
    }
    if (at.present) {
      map['at'] = Variable<String>(at.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShareTouchesCompanion(')
          ..write('record: $record, ')
          ..write('at: $at, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $BankTransactionsTable bankTransactions = $BankTransactionsTable(
    this,
  );
  late final $ReconciliationItemsTable reconciliationItems =
      $ReconciliationItemsTable(this);
  late final $LearnedRulesTable learnedRules = $LearnedRulesTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $ScheduledPaymentsTable scheduledPayments =
      $ScheduledPaymentsTable(this);
  late final $AnnualHabitsTable annualHabits = $AnnualHabitsTable(this);
  late final $LogEntriesTable logEntries = $LogEntriesTable(this);
  late final $SharesTable shares = $SharesTable(this);
  late final $ShareTouchesTable shareTouches = $ShareTouchesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    accounts,
    bankTransactions,
    reconciliationItems,
    learnedRules,
    syncState,
    categories,
    transactions,
    settings,
    scheduledPayments,
    annualHabits,
    logEntries,
    shares,
    shareTouches,
  ];
}

typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String name,
  required String shortName,
  required String number,
  required String kind,
  Value<int?> colorIndex,
  Value<int?> colorArgb,
  required int openingBalance,
  Value<String?> bankAccountUid,
  Value<int?> monthlyBudget,
  Value<int> sortOrder,
  Value<String?> people,
  Value<String?> myPersonId,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> shortName,
  Value<String> number,
  Value<String> kind,
  Value<int?> colorIndex,
  Value<int?> colorArgb,
  Value<int> openingBalance,
  Value<String?> bankAccountUid,
  Value<int?> monthlyBudget,
  Value<int> sortOrder,
  Value<String?> people,
  Value<String?> myPersonId,
  Value<int> rowid,
});

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, AccountRow> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$BankTransactionsTable, List<BankTransactionRow>>
  _bankTransactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.bankTransactions,
    aliasName: 'accounts__id__bank_transactions__account_id',
  );

  $$BankTransactionsTableProcessedTableManager get bankTransactionsRefs {
    final manager = $$BankTransactionsTableTableManager(
      $_db,
      $_db.bankTransactions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _bankTransactionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'accounts__id__transactions__account_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ScheduledPaymentsTable, List<ScheduledPaymentRow>>
  _scheduledPaymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.scheduledPayments,
        aliasName: 'accounts__id__scheduled_payments__account_id',
      );

  $$ScheduledPaymentsTableProcessedTableManager get scheduledPaymentsRefs {
    final manager = $$ScheduledPaymentsTableTableManager(
      $_db,
      $_db.scheduledPayments,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _scheduledPaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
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

  ColumnFilters<String> get shortName => $composableBuilder(
    column: $table.shortName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorArgb => $composableBuilder(
    column: $table.colorArgb,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openingBalance => $composableBuilder(
    column: $table.openingBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankAccountUid => $composableBuilder(
    column: $table.bankAccountUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthlyBudget => $composableBuilder(
    column: $table.monthlyBudget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get people => $composableBuilder(
    column: $table.people,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get myPersonId => $composableBuilder(
    column: $table.myPersonId,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> bankTransactionsRefs(
    Expression<bool> Function($$BankTransactionsTableFilterComposer f) f,
  ) {
    final $$BankTransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bankTransactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BankTransactionsTableFilterComposer(
            $db: $db,
            $table: $db.bankTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> scheduledPaymentsRefs(
    Expression<bool> Function($$ScheduledPaymentsTableFilterComposer f) f,
  ) {
    final $$ScheduledPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduledPayments,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.scheduledPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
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

  ColumnOrderings<String> get shortName => $composableBuilder(
    column: $table.shortName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorArgb => $composableBuilder(
    column: $table.colorArgb,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openingBalance => $composableBuilder(
    column: $table.openingBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankAccountUid => $composableBuilder(
    column: $table.bankAccountUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthlyBudget => $composableBuilder(
    column: $table.monthlyBudget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get people => $composableBuilder(
    column: $table.people,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get myPersonId => $composableBuilder(
    column: $table.myPersonId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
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

  GeneratedColumn<String> get shortName =>
      $composableBuilder(column: $table.shortName, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorArgb =>
      $composableBuilder(column: $table.colorArgb, builder: (column) => column);

  GeneratedColumn<int> get openingBalance => $composableBuilder(
    column: $table.openingBalance,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bankAccountUid => $composableBuilder(
    column: $table.bankAccountUid,
    builder: (column) => column,
  );

  GeneratedColumn<int> get monthlyBudget => $composableBuilder(
    column: $table.monthlyBudget,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get people =>
      $composableBuilder(column: $table.people, builder: (column) => column);

  GeneratedColumn<String> get myPersonId => $composableBuilder(
    column: $table.myPersonId,
    builder: (column) => column,
  );

  Expression<T> bankTransactionsRefs<T extends Object>(
    Expression<T> Function($$BankTransactionsTableAnnotationComposer a) f,
  ) {
    final $$BankTransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bankTransactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BankTransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.bankTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> scheduledPaymentsRefs<T extends Object>(
    Expression<T> Function($$ScheduledPaymentsTableAnnotationComposer a) f,
  ) {
    final $$ScheduledPaymentsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.scheduledPayments,
          getReferencedColumn: (t) => t.accountId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ScheduledPaymentsTableAnnotationComposer(
                $db: $db,
                $table: $db.scheduledPayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (AccountRow, $$AccountsTableReferences),
          AccountRow,
          PrefetchHooks Function({
            bool bankTransactionsRefs,
            bool transactionsRefs,
            bool scheduledPaymentsRefs,
          })
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> shortName = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> colorIndex = const Value.absent(),
                Value<int?> colorArgb = const Value.absent(),
                Value<int> openingBalance = const Value.absent(),
                Value<String?> bankAccountUid = const Value.absent(),
                Value<int?> monthlyBudget = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> people = const Value.absent(),
                Value<String?> myPersonId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                shortName: shortName,
                number: number,
                kind: kind,
                colorIndex: colorIndex,
                colorArgb: colorArgb,
                openingBalance: openingBalance,
                bankAccountUid: bankAccountUid,
                monthlyBudget: monthlyBudget,
                sortOrder: sortOrder,
                people: people,
                myPersonId: myPersonId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String shortName,
                required String number,
                required String kind,
                Value<int?> colorIndex = const Value.absent(),
                Value<int?> colorArgb = const Value.absent(),
                required int openingBalance,
                Value<String?> bankAccountUid = const Value.absent(),
                Value<int?> monthlyBudget = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> people = const Value.absent(),
                Value<String?> myPersonId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                shortName: shortName,
                number: number,
                kind: kind,
                colorIndex: colorIndex,
                colorArgb: colorArgb,
                openingBalance: openingBalance,
                bankAccountUid: bankAccountUid,
                monthlyBudget: monthlyBudget,
                sortOrder: sortOrder,
                people: people,
                myPersonId: myPersonId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                bankTransactionsRefs = false,
                transactionsRefs = false,
                scheduledPaymentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (bankTransactionsRefs) db.bankTransactions,
                    if (transactionsRefs) db.transactions,
                    if (scheduledPaymentsRefs) db.scheduledPayments,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (bankTransactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          BankTransactionRow,
                          $BankTransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._bankTransactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).bankTransactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (scheduledPaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          ScheduledPaymentRow,
                          $ScheduledPaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._scheduledPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).scheduledPaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, $$AccountsTableReferences),
      AccountRow,
      PrefetchHooks Function({
        bool bankTransactionsRefs,
        bool transactionsRefs,
        bool scheduledPaymentsRefs,
      })
    >;
typedef $$BankTransactionsTableCreateCompanionBuilder =
    BankTransactionsCompanion Function({
      required String id,
      required String accountId,
      required String reference,
      required DateTime bookingDate,
      required int amount,
      required String rawLabel,
      Value<String> status,
      Value<bool?> isEntryReference,
      Value<int> rowid,
    });
typedef $$BankTransactionsTableUpdateCompanionBuilder =
    BankTransactionsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> reference,
      Value<DateTime> bookingDate,
      Value<int> amount,
      Value<String> rawLabel,
      Value<String> status,
      Value<bool?> isEntryReference,
      Value<int> rowid,
    });

final class $$BankTransactionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $BankTransactionsTable,
          BankTransactionRow
        > {
  $$BankTransactionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('bank_transactions__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BankTransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $BankTransactionsTable> {
  $$BankTransactionsTableFilterComposer({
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

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get bookingDate => $composableBuilder(
    column: $table.bookingDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawLabel => $composableBuilder(
    column: $table.rawLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEntryReference => $composableBuilder(
    column: $table.isEntryReference,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BankTransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $BankTransactionsTable> {
  $$BankTransactionsTableOrderingComposer({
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

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get bookingDate => $composableBuilder(
    column: $table.bookingDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawLabel => $composableBuilder(
    column: $table.rawLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEntryReference => $composableBuilder(
    column: $table.isEntryReference,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BankTransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BankTransactionsTable> {
  $$BankTransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<DateTime> get bookingDate => $composableBuilder(
    column: $table.bookingDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get rawLabel =>
      $composableBuilder(column: $table.rawLabel, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isEntryReference => $composableBuilder(
    column: $table.isEntryReference,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BankTransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BankTransactionsTable,
          BankTransactionRow,
          $$BankTransactionsTableFilterComposer,
          $$BankTransactionsTableOrderingComposer,
          $$BankTransactionsTableAnnotationComposer,
          $$BankTransactionsTableCreateCompanionBuilder,
          $$BankTransactionsTableUpdateCompanionBuilder,
          (BankTransactionRow, $$BankTransactionsTableReferences),
          BankTransactionRow,
          PrefetchHooks Function({bool accountId})
        > {
  $$BankTransactionsTableTableManager(
    _$AppDatabase db,
    $BankTransactionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BankTransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BankTransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BankTransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> reference = const Value.absent(),
                Value<DateTime> bookingDate = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> rawLabel = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool?> isEntryReference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankTransactionsCompanion(
                id: id,
                accountId: accountId,
                reference: reference,
                bookingDate: bookingDate,
                amount: amount,
                rawLabel: rawLabel,
                status: status,
                isEntryReference: isEntryReference,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String reference,
                required DateTime bookingDate,
                required int amount,
                required String rawLabel,
                Value<String> status = const Value.absent(),
                Value<bool?> isEntryReference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankTransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                reference: reference,
                bookingDate: bookingDate,
                amount: amount,
                rawLabel: rawLabel,
                status: status,
                isEntryReference: isEntryReference,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BankTransactionsTable, BankTransactionRow>(
                    table,
                  ),
                  $$BankTransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$BankTransactionsTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$BankTransactionsTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BankTransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BankTransactionsTable,
      BankTransactionRow,
      $$BankTransactionsTableFilterComposer,
      $$BankTransactionsTableOrderingComposer,
      $$BankTransactionsTableAnnotationComposer,
      $$BankTransactionsTableCreateCompanionBuilder,
      $$BankTransactionsTableUpdateCompanionBuilder,
      (BankTransactionRow, $$BankTransactionsTableReferences),
      BankTransactionRow,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$ReconciliationItemsTableCreateCompanionBuilder =
    ReconciliationItemsCompanion Function({
      required String key,
      required String kind,
      Value<String?> bankId,
      Value<String?> candidateIds,
      required String status,
      Value<String?> decision,
      Value<int> rowid,
    });
typedef $$ReconciliationItemsTableUpdateCompanionBuilder =
    ReconciliationItemsCompanion Function({
      Value<String> key,
      Value<String> kind,
      Value<String?> bankId,
      Value<String?> candidateIds,
      Value<String> status,
      Value<String?> decision,
      Value<int> rowid,
    });

class $$ReconciliationItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ReconciliationItemsTable> {
  $$ReconciliationItemsTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get candidateIds => $composableBuilder(
    column: $table.candidateIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReconciliationItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReconciliationItemsTable> {
  $$ReconciliationItemsTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get candidateIds => $composableBuilder(
    column: $table.candidateIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReconciliationItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReconciliationItemsTable> {
  $$ReconciliationItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get bankId =>
      $composableBuilder(column: $table.bankId, builder: (column) => column);

  GeneratedColumn<String> get candidateIds => $composableBuilder(
    column: $table.candidateIds,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get decision =>
      $composableBuilder(column: $table.decision, builder: (column) => column);
}

class $$ReconciliationItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReconciliationItemsTable,
          ReconciliationItemRow,
          $$ReconciliationItemsTableFilterComposer,
          $$ReconciliationItemsTableOrderingComposer,
          $$ReconciliationItemsTableAnnotationComposer,
          $$ReconciliationItemsTableCreateCompanionBuilder,
          $$ReconciliationItemsTableUpdateCompanionBuilder,
          (
            ReconciliationItemRow,
            BaseReferences<
              _$AppDatabase,
              $ReconciliationItemsTable,
              ReconciliationItemRow
            >,
          ),
          ReconciliationItemRow,
          PrefetchHooks Function()
        > {
  $$ReconciliationItemsTableTableManager(
    _$AppDatabase db,
    $ReconciliationItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReconciliationItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReconciliationItemsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReconciliationItemsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> bankId = const Value.absent(),
                Value<String?> candidateIds = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> decision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReconciliationItemsCompanion(
                key: key,
                kind: kind,
                bankId: bankId,
                candidateIds: candidateIds,
                status: status,
                decision: decision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String kind,
                Value<String?> bankId = const Value.absent(),
                Value<String?> candidateIds = const Value.absent(),
                required String status,
                Value<String?> decision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReconciliationItemsCompanion.insert(
                key: key,
                kind: kind,
                bankId: bankId,
                candidateIds: candidateIds,
                status: status,
                decision: decision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReconciliationItemsTable, ReconciliationItemRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ReconciliationItemsTable,
                    ReconciliationItemRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReconciliationItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReconciliationItemsTable,
      ReconciliationItemRow,
      $$ReconciliationItemsTableFilterComposer,
      $$ReconciliationItemsTableOrderingComposer,
      $$ReconciliationItemsTableAnnotationComposer,
      $$ReconciliationItemsTableCreateCompanionBuilder,
      $$ReconciliationItemsTableUpdateCompanionBuilder,
      (
        ReconciliationItemRow,
        BaseReferences<
          _$AppDatabase,
          $ReconciliationItemsTable,
          ReconciliationItemRow
        >,
      ),
      ReconciliationItemRow,
      PrefetchHooks Function()
    >;
typedef $$LearnedRulesTableCreateCompanionBuilder =
    LearnedRulesCompanion Function({
      required String pattern,
      required String categoryId,
      Value<int> rowid,
    });
typedef $$LearnedRulesTableUpdateCompanionBuilder =
    LearnedRulesCompanion Function({
      Value<String> pattern,
      Value<String> categoryId,
      Value<int> rowid,
    });

class $$LearnedRulesTableFilterComposer
    extends Composer<_$AppDatabase, $LearnedRulesTable> {
  $$LearnedRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LearnedRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $LearnedRulesTable> {
  $$LearnedRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LearnedRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LearnedRulesTable> {
  $$LearnedRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );
}

class $$LearnedRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LearnedRulesTable,
          LearnedRuleRow,
          $$LearnedRulesTableFilterComposer,
          $$LearnedRulesTableOrderingComposer,
          $$LearnedRulesTableAnnotationComposer,
          $$LearnedRulesTableCreateCompanionBuilder,
          $$LearnedRulesTableUpdateCompanionBuilder,
          (
            LearnedRuleRow,
            BaseReferences<_$AppDatabase, $LearnedRulesTable, LearnedRuleRow>,
          ),
          LearnedRuleRow,
          PrefetchHooks Function()
        > {
  $$LearnedRulesTableTableManager(_$AppDatabase db, $LearnedRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LearnedRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LearnedRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LearnedRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> pattern = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LearnedRulesCompanion(
                pattern: pattern,
                categoryId: categoryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String pattern,
                required String categoryId,
                Value<int> rowid = const Value.absent(),
              }) => LearnedRulesCompanion.insert(
                pattern: pattern,
                categoryId: categoryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LearnedRulesTable, LearnedRuleRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LearnedRulesTable,
                    LearnedRuleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LearnedRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LearnedRulesTable,
      LearnedRuleRow,
      $$LearnedRulesTableFilterComposer,
      $$LearnedRulesTableOrderingComposer,
      $$LearnedRulesTableAnnotationComposer,
      $$LearnedRulesTableCreateCompanionBuilder,
      $$LearnedRulesTableUpdateCompanionBuilder,
      (
        LearnedRuleRow,
        BaseReferences<_$AppDatabase, $LearnedRulesTable, LearnedRuleRow>,
      ),
      LearnedRuleRow,
      PrefetchHooks Function()
    >;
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
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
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

class $$SyncStateTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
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

class $$SyncStateTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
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

class $$SyncStateTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateTable,
          SyncStateRow,
          $$SyncStateTableFilterComposer,
          $$SyncStateTableOrderingComposer,
          $$SyncStateTableAnnotationComposer,
          $$SyncStateTableCreateCompanionBuilder,
          $$SyncStateTableUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableManager(_$AppDatabase db, $SyncStateTable table)
    : super(
        TableManagerState(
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
          }) => SyncStateCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SyncStateCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStateTable, SyncStateRow>(table),
                  BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>(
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

typedef $$SyncStateTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateTable,
      SyncStateRow,
      $$SyncStateTableFilterComposer,
      $$SyncStateTableOrderingComposer,
      $$SyncStateTableAnnotationComposer,
      $$SyncStateTableCreateCompanionBuilder,
      $$SyncStateTableUpdateCompanionBuilder,
      (
        SyncStateRow,
        BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>,
      ),
      SyncStateRow,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String type,
  required String name,
  required String iconId,
  Value<int?> colorIndex,
  Value<int?> colorArgb,
  Value<int?> monthlyBudget,
  Value<bool> archived,
  Value<int> sortOrder,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> type,
  Value<String> name,
  Value<String> iconId,
  Value<int?> colorIndex,
  Value<int?> colorArgb,
  Value<int?> monthlyBudget,
  Value<bool> archived,
  Value<int> sortOrder,
  Value<int> rowid,
});

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconId => $composableBuilder(
    column: $table.iconId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorArgb => $composableBuilder(
    column: $table.colorArgb,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthlyBudget => $composableBuilder(
    column: $table.monthlyBudget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconId => $composableBuilder(
    column: $table.iconId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorArgb => $composableBuilder(
    column: $table.colorArgb,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthlyBudget => $composableBuilder(
    column: $table.monthlyBudget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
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

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iconId =>
      $composableBuilder(column: $table.iconId, builder: (column) => column);

  GeneratedColumn<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorArgb =>
      $composableBuilder(column: $table.colorArgb, builder: (column) => column);

  GeneratedColumn<int> get monthlyBudget => $composableBuilder(
    column: $table.monthlyBudget,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (
            CategoryRow,
            BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
          ),
          CategoryRow,
          PrefetchHooks Function()
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> iconId = const Value.absent(),
                Value<int?> colorIndex = const Value.absent(),
                Value<int?> colorArgb = const Value.absent(),
                Value<int?> monthlyBudget = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                type: type,
                name: name,
                iconId: iconId,
                colorIndex: colorIndex,
                colorArgb: colorArgb,
                monthlyBudget: monthlyBudget,
                archived: archived,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required String name,
                required String iconId,
                Value<int?> colorIndex = const Value.absent(),
                Value<int?> colorArgb = const Value.absent(),
                Value<int?> monthlyBudget = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                type: type,
                name: name,
                iconId: iconId,
                colorIndex: colorIndex,
                colorArgb: colorArgb,
                monthlyBudget: monthlyBudget,
                archived: archived,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryRow>(table),
                  BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>(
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

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (
        CategoryRow,
        BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
      ),
      CategoryRow,
      PrefetchHooks Function()
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      required String accountId,
      required DateTime date,
      required int amount,
      Value<String?> categoryId,
      required String label,
      required String source,
      Value<String?> transferId,
      Value<String?> scheduledPaymentId,
      Value<String?> bankReference,
      Value<String?> personId,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<DateTime> date,
      Value<int> amount,
      Value<String?> categoryId,
      Value<String> label,
      Value<String> source,
      Value<String?> transferId,
      Value<String?> scheduledPaymentId,
      Value<String?> bankReference,
      Value<String?> personId,
      Value<int> rowid,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, TransactionRow> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('transactions__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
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

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledPaymentId => $composableBuilder(
    column: $table.scheduledPaymentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledPaymentId => $composableBuilder(
    column: $table.scheduledPaymentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduledPaymentId => $composableBuilder(
    column: $table.scheduledPaymentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          TransactionRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (TransactionRow, $$TransactionsTableReferences),
          TransactionRow,
          PrefetchHooks Function({bool accountId})
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> transferId = const Value.absent(),
                Value<String?> scheduledPaymentId = const Value.absent(),
                Value<String?> bankReference = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                date: date,
                amount: amount,
                categoryId: categoryId,
                label: label,
                source: source,
                transferId: transferId,
                scheduledPaymentId: scheduledPaymentId,
                bankReference: bankReference,
                personId: personId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required DateTime date,
                required int amount,
                Value<String?> categoryId = const Value.absent(),
                required String label,
                required String source,
                Value<String?> transferId = const Value.absent(),
                Value<String?> scheduledPaymentId = const Value.absent(),
                Value<String?> bankReference = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                date: date,
                amount: amount,
                categoryId: categoryId,
                label: label,
                source: source,
                transferId: transferId,
                scheduledPaymentId: scheduledPaymentId,
                bankReference: bankReference,
                personId: personId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TransactionRow>(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$TransactionsTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$TransactionsTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      TransactionRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (TransactionRow, $$TransactionsTableReferences),
      TransactionRow,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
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

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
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

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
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

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(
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

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$ScheduledPaymentsTableCreateCompanionBuilder =
    ScheduledPaymentsCompanion Function({
      required String id,
      required String accountId,
      required int amount,
      Value<String?> categoryId,
      required String label,
      required String kind,
      required DateTime startDate,
      required int intervalN,
      required String intervalUnit,
      required String endKind,
      Value<DateTime?> endUntil,
      Value<int?> endCount,
      Value<String?> toAccountId,
      Value<DateTime?> materializedThrough,
      Value<bool> active,
      Value<DateTime?> anchorDate,
      Value<DateTime?> shiftFrom,
      Value<DateTime?> shiftTo,
      Value<String?> personId,
      Value<int> rowid,
    });
typedef $$ScheduledPaymentsTableUpdateCompanionBuilder =
    ScheduledPaymentsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<int> amount,
      Value<String?> categoryId,
      Value<String> label,
      Value<String> kind,
      Value<DateTime> startDate,
      Value<int> intervalN,
      Value<String> intervalUnit,
      Value<String> endKind,
      Value<DateTime?> endUntil,
      Value<int?> endCount,
      Value<String?> toAccountId,
      Value<DateTime?> materializedThrough,
      Value<bool> active,
      Value<DateTime?> anchorDate,
      Value<DateTime?> shiftFrom,
      Value<DateTime?> shiftTo,
      Value<String?> personId,
      Value<int> rowid,
    });

final class $$ScheduledPaymentsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ScheduledPaymentsTable,
          ScheduledPaymentRow
        > {
  $$ScheduledPaymentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('scheduled_payments__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ScheduledPaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduledPaymentsTable> {
  $$ScheduledPaymentsTableFilterComposer({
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

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalN => $composableBuilder(
    column: $table.intervalN,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get intervalUnit => $composableBuilder(
    column: $table.intervalUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endKind => $composableBuilder(
    column: $table.endKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endUntil => $composableBuilder(
    column: $table.endUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endCount => $composableBuilder(
    column: $table.endCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get materializedThrough => $composableBuilder(
    column: $table.materializedThrough,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get shiftFrom => $composableBuilder(
    column: $table.shiftFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get shiftTo => $composableBuilder(
    column: $table.shiftTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledPaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduledPaymentsTable> {
  $$ScheduledPaymentsTableOrderingComposer({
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

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalN => $composableBuilder(
    column: $table.intervalN,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get intervalUnit => $composableBuilder(
    column: $table.intervalUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endKind => $composableBuilder(
    column: $table.endKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endUntil => $composableBuilder(
    column: $table.endUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endCount => $composableBuilder(
    column: $table.endCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get materializedThrough => $composableBuilder(
    column: $table.materializedThrough,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get shiftFrom => $composableBuilder(
    column: $table.shiftFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get shiftTo => $composableBuilder(
    column: $table.shiftTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledPaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduledPaymentsTable> {
  $$ScheduledPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<int> get intervalN =>
      $composableBuilder(column: $table.intervalN, builder: (column) => column);

  GeneratedColumn<String> get intervalUnit => $composableBuilder(
    column: $table.intervalUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endKind =>
      $composableBuilder(column: $table.endKind, builder: (column) => column);

  GeneratedColumn<DateTime> get endUntil =>
      $composableBuilder(column: $table.endUntil, builder: (column) => column);

  GeneratedColumn<int> get endCount =>
      $composableBuilder(column: $table.endCount, builder: (column) => column);

  GeneratedColumn<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get materializedThrough => $composableBuilder(
    column: $table.materializedThrough,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<DateTime> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get shiftFrom =>
      $composableBuilder(column: $table.shiftFrom, builder: (column) => column);

  GeneratedColumn<DateTime> get shiftTo =>
      $composableBuilder(column: $table.shiftTo, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduledPaymentsTable,
          ScheduledPaymentRow,
          $$ScheduledPaymentsTableFilterComposer,
          $$ScheduledPaymentsTableOrderingComposer,
          $$ScheduledPaymentsTableAnnotationComposer,
          $$ScheduledPaymentsTableCreateCompanionBuilder,
          $$ScheduledPaymentsTableUpdateCompanionBuilder,
          (ScheduledPaymentRow, $$ScheduledPaymentsTableReferences),
          ScheduledPaymentRow,
          PrefetchHooks Function({bool accountId})
        > {
  $$ScheduledPaymentsTableTableManager(
    _$AppDatabase db,
    $ScheduledPaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduledPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduledPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScheduledPaymentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<int> intervalN = const Value.absent(),
                Value<String> intervalUnit = const Value.absent(),
                Value<String> endKind = const Value.absent(),
                Value<DateTime?> endUntil = const Value.absent(),
                Value<int?> endCount = const Value.absent(),
                Value<String?> toAccountId = const Value.absent(),
                Value<DateTime?> materializedThrough = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<DateTime?> anchorDate = const Value.absent(),
                Value<DateTime?> shiftFrom = const Value.absent(),
                Value<DateTime?> shiftTo = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledPaymentsCompanion(
                id: id,
                accountId: accountId,
                amount: amount,
                categoryId: categoryId,
                label: label,
                kind: kind,
                startDate: startDate,
                intervalN: intervalN,
                intervalUnit: intervalUnit,
                endKind: endKind,
                endUntil: endUntil,
                endCount: endCount,
                toAccountId: toAccountId,
                materializedThrough: materializedThrough,
                active: active,
                anchorDate: anchorDate,
                shiftFrom: shiftFrom,
                shiftTo: shiftTo,
                personId: personId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required int amount,
                Value<String?> categoryId = const Value.absent(),
                required String label,
                required String kind,
                required DateTime startDate,
                required int intervalN,
                required String intervalUnit,
                required String endKind,
                Value<DateTime?> endUntil = const Value.absent(),
                Value<int?> endCount = const Value.absent(),
                Value<String?> toAccountId = const Value.absent(),
                Value<DateTime?> materializedThrough = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<DateTime?> anchorDate = const Value.absent(),
                Value<DateTime?> shiftFrom = const Value.absent(),
                Value<DateTime?> shiftTo = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledPaymentsCompanion.insert(
                id: id,
                accountId: accountId,
                amount: amount,
                categoryId: categoryId,
                label: label,
                kind: kind,
                startDate: startDate,
                intervalN: intervalN,
                intervalUnit: intervalUnit,
                endKind: endKind,
                endUntil: endUntil,
                endCount: endCount,
                toAccountId: toAccountId,
                materializedThrough: materializedThrough,
                active: active,
                anchorDate: anchorDate,
                shiftFrom: shiftFrom,
                shiftTo: shiftTo,
                personId: personId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduledPaymentsTable, ScheduledPaymentRow>(
                    table,
                  ),
                  $$ScheduledPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$ScheduledPaymentsTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$ScheduledPaymentsTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ScheduledPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduledPaymentsTable,
      ScheduledPaymentRow,
      $$ScheduledPaymentsTableFilterComposer,
      $$ScheduledPaymentsTableOrderingComposer,
      $$ScheduledPaymentsTableAnnotationComposer,
      $$ScheduledPaymentsTableCreateCompanionBuilder,
      $$ScheduledPaymentsTableUpdateCompanionBuilder,
      (ScheduledPaymentRow, $$ScheduledPaymentsTableReferences),
      ScheduledPaymentRow,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$AnnualHabitsTableCreateCompanionBuilder =
    AnnualHabitsCompanion Function({
      required String key,
      required String state,
      Value<int> rowid,
    });
typedef $$AnnualHabitsTableUpdateCompanionBuilder =
    AnnualHabitsCompanion Function({
      Value<String> key,
      Value<String> state,
      Value<int> rowid,
    });

class $$AnnualHabitsTableFilterComposer
    extends Composer<_$AppDatabase, $AnnualHabitsTable> {
  $$AnnualHabitsTableFilterComposer({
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

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AnnualHabitsTableOrderingComposer
    extends Composer<_$AppDatabase, $AnnualHabitsTable> {
  $$AnnualHabitsTableOrderingComposer({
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

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AnnualHabitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnnualHabitsTable> {
  $$AnnualHabitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);
}

class $$AnnualHabitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnnualHabitsTable,
          AnnualHabitRow,
          $$AnnualHabitsTableFilterComposer,
          $$AnnualHabitsTableOrderingComposer,
          $$AnnualHabitsTableAnnotationComposer,
          $$AnnualHabitsTableCreateCompanionBuilder,
          $$AnnualHabitsTableUpdateCompanionBuilder,
          (
            AnnualHabitRow,
            BaseReferences<_$AppDatabase, $AnnualHabitsTable, AnnualHabitRow>,
          ),
          AnnualHabitRow,
          PrefetchHooks Function()
        > {
  $$AnnualHabitsTableTableManager(_$AppDatabase db, $AnnualHabitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnnualHabitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnnualHabitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnnualHabitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> state = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AnnualHabitsCompanion(key: key, state: state, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String state,
                Value<int> rowid = const Value.absent(),
              }) => AnnualHabitsCompanion.insert(
                key: key,
                state: state,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnnualHabitsTable, AnnualHabitRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AnnualHabitsTable,
                    AnnualHabitRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnnualHabitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnnualHabitsTable,
      AnnualHabitRow,
      $$AnnualHabitsTableFilterComposer,
      $$AnnualHabitsTableOrderingComposer,
      $$AnnualHabitsTableAnnotationComposer,
      $$AnnualHabitsTableCreateCompanionBuilder,
      $$AnnualHabitsTableUpdateCompanionBuilder,
      (
        AnnualHabitRow,
        BaseReferences<_$AppDatabase, $AnnualHabitsTable, AnnualHabitRow>,
      ),
      AnnualHabitRow,
      PrefetchHooks Function()
    >;
typedef $$LogEntriesTableCreateCompanionBuilder = LogEntriesCompanion Function({
  Value<int> id,
  required DateTime timestamp,
  required String level,
  required String category,
  required String message,
});
typedef $$LogEntriesTableUpdateCompanionBuilder = LogEntriesCompanion Function({
  Value<int> id,
  Value<DateTime> timestamp,
  Value<String> level,
  Value<String> category,
  Value<String> message,
});

class $$LogEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $LogEntriesTable> {
  $$LogEntriesTableFilterComposer({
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

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LogEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $LogEntriesTable> {
  $$LogEntriesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LogEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LogEntriesTable> {
  $$LogEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);
}

class $$LogEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LogEntriesTable,
          LogEntryRow,
          $$LogEntriesTableFilterComposer,
          $$LogEntriesTableOrderingComposer,
          $$LogEntriesTableAnnotationComposer,
          $$LogEntriesTableCreateCompanionBuilder,
          $$LogEntriesTableUpdateCompanionBuilder,
          (
            LogEntryRow,
            BaseReferences<_$AppDatabase, $LogEntriesTable, LogEntryRow>,
          ),
          LogEntryRow,
          PrefetchHooks Function()
        > {
  $$LogEntriesTableTableManager(_$AppDatabase db, $LogEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LogEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LogEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LogEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> message = const Value.absent(),
              }) => LogEntriesCompanion(
                id: id,
                timestamp: timestamp,
                level: level,
                category: category,
                message: message,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime timestamp,
                required String level,
                required String category,
                required String message,
              }) => LogEntriesCompanion.insert(
                id: id,
                timestamp: timestamp,
                level: level,
                category: category,
                message: message,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LogEntriesTable, LogEntryRow>(table),
                  BaseReferences<_$AppDatabase, $LogEntriesTable, LogEntryRow>(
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

typedef $$LogEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LogEntriesTable,
      LogEntryRow,
      $$LogEntriesTableFilterComposer,
      $$LogEntriesTableOrderingComposer,
      $$LogEntriesTableAnnotationComposer,
      $$LogEntriesTableCreateCompanionBuilder,
      $$LogEntriesTableUpdateCompanionBuilder,
      (
        LogEntryRow,
        BaseReferences<_$AppDatabase, $LogEntriesTable, LogEntryRow>,
      ),
      LogEntryRow,
      PrefetchHooks Function()
    >;
typedef $$SharesTableCreateCompanionBuilder = SharesCompanion Function({
  required String accountId,
  required String data,
  Value<int> rowid,
});
typedef $$SharesTableUpdateCompanionBuilder = SharesCompanion Function({
  Value<String> accountId,
  Value<String> data,
  Value<int> rowid,
});

class $$SharesTableFilterComposer
    extends Composer<_$AppDatabase, $SharesTable> {
  $$SharesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SharesTableOrderingComposer
    extends Composer<_$AppDatabase, $SharesTable> {
  $$SharesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SharesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SharesTable> {
  $$SharesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);
}

class $$SharesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SharesTable,
          ShareRow,
          $$SharesTableFilterComposer,
          $$SharesTableOrderingComposer,
          $$SharesTableAnnotationComposer,
          $$SharesTableCreateCompanionBuilder,
          $$SharesTableUpdateCompanionBuilder,
          (ShareRow, BaseReferences<_$AppDatabase, $SharesTable, ShareRow>),
          ShareRow,
          PrefetchHooks Function()
        > {
  $$SharesTableTableManager(_$AppDatabase db, $SharesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SharesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SharesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SharesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> accountId = const Value.absent(),
            Value<String> data = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SharesCompanion(accountId: accountId, data: data, rowid: rowid),
          createCompanionCallback:
              ({
                required String accountId,
                required String data,
                Value<int> rowid = const Value.absent(),
              }) => SharesCompanion.insert(
                accountId: accountId,
                data: data,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SharesTable, ShareRow>(table),
                  BaseReferences<_$AppDatabase, $SharesTable, ShareRow>(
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

typedef $$SharesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SharesTable,
      ShareRow,
      $$SharesTableFilterComposer,
      $$SharesTableOrderingComposer,
      $$SharesTableAnnotationComposer,
      $$SharesTableCreateCompanionBuilder,
      $$SharesTableUpdateCompanionBuilder,
      (ShareRow, BaseReferences<_$AppDatabase, $SharesTable, ShareRow>),
      ShareRow,
      PrefetchHooks Function()
    >;
typedef $$ShareTouchesTableCreateCompanionBuilder =
    ShareTouchesCompanion Function({
      required String record,
      Value<String?> at,
      Value<int> rowid,
    });
typedef $$ShareTouchesTableUpdateCompanionBuilder =
    ShareTouchesCompanion Function({
      Value<String> record,
      Value<String?> at,
      Value<int> rowid,
    });

class $$ShareTouchesTableFilterComposer
    extends Composer<_$AppDatabase, $ShareTouchesTable> {
  $$ShareTouchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get record => $composableBuilder(
    column: $table.record,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ShareTouchesTableOrderingComposer
    extends Composer<_$AppDatabase, $ShareTouchesTable> {
  $$ShareTouchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get record => $composableBuilder(
    column: $table.record,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ShareTouchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShareTouchesTable> {
  $$ShareTouchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get record =>
      $composableBuilder(column: $table.record, builder: (column) => column);

  GeneratedColumn<String> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$ShareTouchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShareTouchesTable,
          ShareTouche,
          $$ShareTouchesTableFilterComposer,
          $$ShareTouchesTableOrderingComposer,
          $$ShareTouchesTableAnnotationComposer,
          $$ShareTouchesTableCreateCompanionBuilder,
          $$ShareTouchesTableUpdateCompanionBuilder,
          (
            ShareTouche,
            BaseReferences<_$AppDatabase, $ShareTouchesTable, ShareTouche>,
          ),
          ShareTouche,
          PrefetchHooks Function()
        > {
  $$ShareTouchesTableTableManager(_$AppDatabase db, $ShareTouchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShareTouchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShareTouchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShareTouchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> record = const Value.absent(),
            Value<String?> at = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ShareTouchesCompanion(record: record, at: at, rowid: rowid),
          createCompanionCallback:
              ({
                required String record,
                Value<String?> at = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShareTouchesCompanion.insert(
                record: record,
                at: at,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ShareTouchesTable, ShareTouche>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ShareTouchesTable,
                    ShareTouche
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ShareTouchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShareTouchesTable,
      ShareTouche,
      $$ShareTouchesTableFilterComposer,
      $$ShareTouchesTableOrderingComposer,
      $$ShareTouchesTableAnnotationComposer,
      $$ShareTouchesTableCreateCompanionBuilder,
      $$ShareTouchesTableUpdateCompanionBuilder,
      (
        ShareTouche,
        BaseReferences<_$AppDatabase, $ShareTouchesTable, ShareTouche>,
      ),
      ShareTouche,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$BankTransactionsTableTableManager get bankTransactions =>
      $$BankTransactionsTableTableManager(_db, _db.bankTransactions);
  $$ReconciliationItemsTableTableManager get reconciliationItems =>
      $$ReconciliationItemsTableTableManager(_db, _db.reconciliationItems);
  $$LearnedRulesTableTableManager get learnedRules =>
      $$LearnedRulesTableTableManager(_db, _db.learnedRules);
  $$SyncStateTableTableManager get syncState =>
      $$SyncStateTableTableManager(_db, _db.syncState);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$ScheduledPaymentsTableTableManager get scheduledPayments =>
      $$ScheduledPaymentsTableTableManager(_db, _db.scheduledPayments);
  $$AnnualHabitsTableTableManager get annualHabits =>
      $$AnnualHabitsTableTableManager(_db, _db.annualHabits);
  $$LogEntriesTableTableManager get logEntries =>
      $$LogEntriesTableTableManager(_db, _db.logEntries);
  $$SharesTableTableManager get shares =>
      $$SharesTableTableManager(_db, _db.shares);
  $$ShareTouchesTableTableManager get shareTouches =>
      $$ShareTouchesTableTableManager(_db, _db.shareTouches);
}
