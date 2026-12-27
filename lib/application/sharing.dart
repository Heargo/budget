import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/budget_error.dart';
import '../domain/log_entry.dart';
import '../domain/model/account.dart';
import '../domain/model/color_ref.dart';
import '../domain/model/joint_people.dart';
import '../domain/model/person.dart';
import '../domain/model/scheduled_payment.dart';
import '../domain/money.dart';
import '../domain/sharing/merge.dart';
import '../domain/sharing/phone_link.dart';
import '../domain/sharing/shared_state.dart';
import '../domain/sharing/sharing_repository.dart';
import '../domain/sharing/wire.dart';
import 'app_log.dart';
import 'joint_people.dart';
import 'providers.dart';
import 'sharing_data.dart';

const _uuid = Uuid();

/// Exchanges tried while this phone changes during them.
const _attempts = 4;

enum SyncOutcome { done, unreachable, stopped, updateRequired }

/// One phone's side of a disagreement; empty but [changedAt] when it deleted
/// the record.
class DisagreementVersion {
  const DisagreementVersion({
    this.amount,
    this.date,
    this.label,
    this.categoryId,
    this.personId,
    this.value,
    this.changedAt,
  });

  final Money? amount;
  final DateTime? date;
  final String? label;
  final String? categoryId;
  final String? personId;

  /// The raw value of the field in question.
  final Object? value;
  final DateTime? changedAt;
}

/// A field or record changed on both phones, waiting for a choice.
class Disagreement {
  const Disagreement({
    required this.id,
    required this.recordId,
    required this.mineDeleted,
    required this.theirsDeleted,
    this.field,
    this.isPayment = false,
    this.label = '',
    this.mine,
    this.theirs,
  });

  final String id;

  /// The operation, payment or account concerned.
  final String recordId;

  /// The record is a scheduled payment.
  final bool isPayment;
  final bool mineDeleted;
  final bool theirsDeleted;

  /// The field in question; null for a deletion against a change.
  final String? field;

  /// What the operation, payment or account is called.
  final String label;
  final DisagreementVersion? mine;
  final DisagreementVersion? theirs;
}

class SharingState {
  const SharingState({
    this.accountId,
    this.disagreements = const [],
    this.pending = 0,
    this.lastSync,
    this.unreachable = false,
    this.updateRequired = false,
  });

  /// The shared account on this phone; null when none is.
  final String? accountId;
  final List<Disagreement> disagreements;

  /// Changes the other phone has not received.
  final int pending;

  /// Last successful exchange.
  final DateTime? lastSync;

  /// The last attempt did not find the other phone.
  final bool unreachable;

  /// The two apps do not understand each other.
  final bool updateRequired;
}

/// A transfer received from the other phone, without its other account.
bool isLoneTransfer(ScheduledPayment p) =>
    p.kind == ScheduledPaymentKind.transfer && p.toAccountId == null;

/// Whether what the other phone alone may change in a lone transfer of
/// [accountId] is locked: the account is shared, or [share] is not known yet.
bool lockedByShare(SharingState? share, String? accountId) =>
    share == null || share.accountId == accountId;

/// What reuniting two histories does, seen from the phone that scanned.
class UnionSummary {
  const UnionSummary({
    required this.merged,
    required this.received,
    required this.sent,
    this.otherName = '',
    this.accountName = '',
  });

  /// The person of the phone that showed the code; empty when unnamed.
  final String otherName;
  final String accountName;
  final int merged;
  final int received;
  final int sent;
}

/// The stored share, decoded.
class _Data {
  _Data({
    required this.role,
    this.agreedId,
    this.agreed,
    this.offer,
    List<Clash>? clashes,
    Aliases? aliases,
    BankLinks? links,
    this.seq = 0,
    this.lastSync,
    this.unreachable = false,
    this.updateRequired = false,
    Map<String, Object?>? changed,
    Map<String, Object?>? theirsAt,
  }) : changed = changed ?? {},
       theirsAt = theirsAt ?? {},
       clashes = clashes ?? [],
       aliases = aliases ?? {},
       links = links ?? {};

  factory _Data.of(Share share) {
    final d = share.data;
    final offer = d['offer'] as Map<String, Object?>?;
    return _Data(
      role: d['role']! as String,
      agreedId: d['agreedId'] as String?,
      agreed: d['agreed'] == null ? null : readState(d['agreed']),
      offer: offer == null
          ? null
          : (
              id: offer['id']! as String,
              seq: offer['seq']! as int,
              result: readState(offer['result']),
              peer: readState(offer['peer']),
              resolved: readClashes(offer['resolved']),
            ),
      clashes: readClashes(d['clashes'] ?? const <Object?>[]),
      aliases: Map<String, String>.from(d['aliases'] as Map? ?? const {}),
      links: readLinks(d['links']),
      seq: d['seq'] as int? ?? 0,
      lastSync: DateTime.tryParse(d['lastSync'] as String? ?? ''),
      unreachable: d['unreachable'] as bool? ?? false,
      updateRequired: d['updateRequired'] as bool? ?? false,
      changed: Map.of(d['changed'] as Map<String, Object?>? ?? const {}),
      theirsAt: Map.of(d['theirsAt'] as Map<String, Object?>? ?? const {}),
    );
  }

  final String role;
  String? agreedId;
  SharedState? agreed;

  /// What this phone last answered, until the other one says it has it.
  ({
    String id,
    int seq,
    SharedState result,
    SharedState peer,
    List<Clash> resolved,
  })?
  offer;
  List<Clash> clashes;
  Aliases aliases;
  BankLinks links;
  int seq;
  DateTime? lastSync;
  bool unreachable;
  bool updateRequired;

  /// Record → when this phone last changed it.
  Map<String, Object?> changed;

  /// Record → when the other phone changed it, for the open disagreements.
  Map<String, Object?> theirsAt;

  SharedState? get base => offer?.result ?? agreed;

  void exchanged(DateTime at) {
    lastSync = at;
    unreachable = false;
    updateRequired = false;
  }

  /// Record → date of its last change here, of the records of [state] the
  /// other phone has not seen and of those in disagreement.
  Map<String, Object?> changeDates(SharedState state) {
    final common = base;
    if (common == null) return {};
    final open = {for (final c in clashes) c.record};
    return {
      for (final e in changed.entries)
        if (open.contains(e.key) || !sameRecord(state[e.key], common[e.key]))
          e.key: e.value,
    };
  }

  /// After a merge: only the disagreements keep a date.
  void restamp() {
    final open = {for (final c in clashes) c.record};
    changed.removeWhere((key, _) => !open.contains(key));
    theirsAt.removeWhere((key, _) => !open.contains(key));
  }

  bool get united => agreed != null || offer != null;

  Share toShare(String accountId) => Share(
    accountId: accountId,
    data: {
      'role': role,
      'agreedId': agreedId,
      'agreed': agreed == null ? null : writeState(agreed!),
      'offer': offer == null
          ? null
          : {
              'id': offer!.id,
              'seq': offer!.seq,
              'result': writeState(offer!.result),
              'peer': writeState(offer!.peer),
              'resolved': [for (final c in offer!.resolved) writeClash(c)],
            },
      'clashes': [for (final c in clashes) writeClash(c, withTheirs: true)],
      'aliases': aliases,
      'links': links,
      'seq': seq,
      'lastSync': lastSync?.toIso8601String(),
      'unreachable': unreachable,
      'updateRequired': updateRequired,
      'changed': changed,
      'theirsAt': theirsAt,
    },
  );
}

/// Runs its actions one after the other.
class _Queue {
  Future<void> _last = Future.value();

  Future<T> run<T>(Future<T> Function() action) {
    final result = _last.then((_) => action());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }
}

Map<String, Object?> _message(Map<String, Object?> content) => {
  'version': sharingVersion,
  ...content,
};

Map<String, Object?> _status(String status) => _message({'status': status});

Iterable<Object?> _categoryIds(SharedState state) =>
    state.values.map((r) => r['category']);

/// [state] with its category identifiers replaced through [ids]. A record
/// whose category in [current] is one of the identifiers of the incoming one
/// keeps it.
SharedState _translate(
  SharedState state,
  Map<String, String> ids,
  Map<String, SharedCategory> categories,
  SharedState current,
) => {
  for (final e in state.entries)
    e.key: {
      ...e.value,
      if (e.value['category'] case final String id)
        'category': switch (current[e.key]?['category']) {
          final String here
              when here == id || categories[id]!.aliases.contains(here) =>
            here,
          _ => ids[id],
        },
    },
};

/// Sharing of one joint account with a second phone (ADR 0008). Requests are
/// answered and sent by two queues: two phones starting together never wait
/// for each other.
class Sharing {
  Sharing(this._ref) {
    // Dates each change as it happens, for the disagreements.
    final changes = _shares.changes.listen((_) => _stamping.run(_stamp));
    _ref.onDispose(() {
      _disposed = true;
      changes.cancel();
    });
  }

  final Ref _ref;
  final _stamping = _Queue();
  var _disposed = false;

  /// An association is under way: the link must not be closed.
  var _pairing = false;

  /// The state last offered to the other phone.
  String? _sent;
  final _initiating = _Queue();
  final _responding = _Queue();

  /// The account of the QR code on screen.
  String? _offering;

  PhoneLink get _link => _ref.read(phoneLinkProvider);
  SharingRepository get _shares => _ref.read(sharingRepositoryProvider);
  AppLog get _log => _ref.read(appLogProvider);

  /// False when the share ended while the link was opening: it is closed
  /// again.
  Future<bool> _listen() async {
    final link = _link;
    await link.start();
    if (!_pairing && await _shares.read() == null) {
      link.responder = null;
      await link.stop();
      return false;
    }
    link.responder = _respond;
    return true;
  }

  Future<bool> isShared() async {
    final share = await _shares.read();
    return share != null && _Data.of(share).united;
  }

  bool get isPairing => _pairing;

  /// The account shared right now on this phone; null when none is.
  Future<String?> sharedAccountId() async {
    final share = await _shares.read();
    return share != null && _Data.of(share).united ? share.accountId : null;
  }

  /// Stores what [change] does to the data of the share.
  Future<void> _update(Future<bool> Function(String, _Data) change) =>
      _shares.inTransaction(() async {
        final share = await _shares.read();
        if (share == null) return;
        final data = _Data.of(share);
        if (!data.united) return;
        if (await change(share.accountId, data)) {
          await _shares.write(data.toShare(share.accountId));
        }
      });

  /// Dates what was just written, without reading the account: this runs
  /// after every write.
  Future<void> _stamp() async {
    if (_disposed) return;
    try {
      await _shares.dateTouched(_ref.read(clockProvider).now());
    } on Object catch (e) {
      if (_disposed) return;
      await _log.warning(
        LogCategory.sync,
        'Sharing change not dated: ${describeError(e)}',
      );
    }
  }

  /// Brings the dates of the latest writes into [data].
  Future<void> _date(_Data data) async {
    await _shares.dateTouched(_ref.read(clockProvider).now());
    data.changed.addAll(await _shares.touched());
  }

  Future<void> _failed({bool update = false}) => _update((_, data) async {
    data
      ..unreachable = !update
      ..updateRequired = update;
    return true;
  });

  /// Listens with the QR code of [accountId] to show.
  Future<void> offer(String accountId) async {
    final account = await _ref
        .read(accountRepositoryProvider)
        .getById(accountId);
    if (account?.kind != AccountKind.joint || await isShared()) {
      throw const SharingRefused();
    }
    // A pairing never reunited is dropped.
    await _shares.clear();
    _pairing = true;
    await _listen();
    if (_link.paired != null) await _link.forget();
    _offering = accountId;
  }

  Future<PairingAttempt> join(String invitation) async {
    if (await isShared()) throw const SharingRefused();
    await _shares.clear();
    _offering = null;
    _pairing = true;
    await _listen();
    return _link.join(invitation);
  }

  Stream<PairingAttempt> get pairingRequests => _link.pairingRequests;

  /// Text of the QR code to show, once [offer] has completed.
  String? get invitation => _link.invitation;

  Future<bool> confirm(PairingAttempt attempt) async {
    final offering = _offering;
    final paired = await attempt.confirm();
    if (paired && offering != null) {
      await _shares.write(_Data(role: hostRole).toShare(offering));
    }
    return paired;
  }

  Future<void> reject(PairingAttempt attempt) => attempt.reject();

  /// Gives up a pairing under way.
  Future<void> cancel() async {
    _pairing = false;
    if (await isShared()) return;
    await _shares.clear();
    await _unlink();
  }

  /// [link] is read first: the end of this may outlive the provider.
  Future<void> _unlink([PhoneLink? known]) async {
    final link = known ?? _link;
    _offering = null;
    _pairing = false;
    await link.forget();
    await link.stop();
    link.responder = null;
  }

  /// Listens again after a restart, when an account is shared.
  Future<void> resume() async {
    if (await _shares.read() != null) await _listen();
  }

  /// Stops listening, the share being kept (app in the background).
  Future<void> suspend() => _link.stop();

  /// Whether the shared account holds changes not yet offered to the other
  /// phone.
  Future<bool> hasUnsent() => _shares.inTransaction(() async {
    final share = await _shares.read();
    if (share == null) return false;
    final data = _Data.of(share);
    if (!data.united) return false;
    final state = await readSharedState(_ref, share.accountId, data.links);
    return differences(
              state,
              data.base!,
              except: {for (final c in data.clashes) c.record},
            ) >
            0 &&
        jsonEncode(writeState(state)) != _sent;
  });

  Future<Map<String, Object?>> _exchange(Map<String, Object?> request) {
    if (_link.paired == null) throw const PhoneUnreachable();
    return _link.exchange(request);
  }

  /// Ends the share on this phone and, when reachable, on the other one.
  Future<void> stop() async {
    if (await _shares.read() != null) {
      try {
        await _listen();
        await _exchange(_message({'type': 'stop'}));
      } on Exception {
        // The other phone will find this one gone.
      }
    }
    await _shares.clear();
    await _unlink();
    await _log.info(LogCategory.sync, 'Sharing stopped');
  }

  // Reuniting, on the phone that scanned.

  Future<Map<String, Object?>> _unionRequest(
    String type,
    String? accountId,
  ) async {
    final account = accountId == null
        ? null
        : await _ref.read(accountRepositoryProvider).getById(accountId);
    final state = accountId == null
        ? <String, Rec>{}
        : await readSharedState(_ref, accountId, {});
    final joint = account == null ? null : jointPeopleOf(account);
    return _message({
      'type': type,
      'state': writeState(state),
      'categories': writeCategories(
        await sharedCategories(_ref, _categoryIds(state), {}),
      ),
      'me': joint?.me,
      'other': joint?.people.firstWhere((p) => p.id != joint.me).id,
    });
  }

  Future<Map<String, Object?>> _askUnion(Map<String, Object?> request) async {
    final response = await _exchange(request);
    if (response['version'] != sharingVersion || response['status'] != 'ok') {
      throw const PhoneUnreachable();
    }
    return response;
  }

  String _name(Object? v) => v is String && v.length <= 200 ? v : '';

  UnionSummary _summary(Map<String, Object?> response) => UnionSummary(
    otherName: _name(response['hostName']),
    accountName: _name(response['accountName']),
    merged: readInt(response['merged'], min: 0),
    received: readInt(response['received'], min: 0),
    sent: readInt(response['sent'], min: 0),
  );

  /// What [unite] would do; writes nothing.
  /// Only the offered account travels: nothing of [accountId] leaves this
  /// phone before [unite].
  Future<UnionSummary> preview({String? accountId}) async {
    final response = await _askUnion(_message({'type': 'preview'}));
    final union = uniteStates(
      readState(response['state']),
      accountId == null
          ? <String, Rec>{}
          : await readSharedState(_ref, accountId, {}),
    );
    return UnionSummary(
      otherName: _name(response['hostName']),
      accountName: _name(response['accountName']),
      merged: union.merged,
      received: union.received,
      sent: union.sent,
    );
  }

  /// Reunites [accountId] (null: a new account) with the offered one.
  Future<UnionSummary> unite({String? accountId}) => _initiating.run(() async {
    if (await isShared()) throw const SharingRefused();
    for (var i = 0; i < _attempts; i++) {
      final request = await _shares.inTransaction(
        () => _unionRequest('unite', accountId),
      );
      final response = await _askUnion(request);
      final state = readState(response['state']);
      final categories = readCategories(response['categories']);
      checkCategories(state, categories);
      final stateId = readId(response['stateId']);
      final me = readId(response['me']);
      final persons = _readPairs(response['persons']);
      final renames = _readPairs(response['renames']);
      final summary = _summary(response);
      final written = await _shares.inTransaction(() async {
        final now = await _unionRequest('unite', accountId);
        if (jsonEncode(now) != jsonEncode(request)) return false;
        await _writeUnion(
          accountId,
          state,
          categories,
          stateId,
          me,
          persons,
          renames,
        );
        return true;
      });
      if (written) {
        _pairing = false;
        await _log.info(
          LogCategory.sync,
          'Histories reunited: ${summary.merged} merged, '
          '${summary.received} received, ${summary.sent} sent',
        );
        return summary;
      }
    }
    throw const PhoneUnreachable();
  });

  Map<String, String> _readPairs(Object? v) => {
    for (final e in readMap(v).entries) readId(e.key): readId(e.value),
  };

  Future<void> _writeUnion(
    String? chosen,
    SharedState state,
    Map<String, SharedCategory> categories,
    String stateId,
    String me,
    Map<String, String> persons,
    Map<String, String> renames,
  ) async {
    final settings = state[accountKey];
    if (settings == null || !settings.containsKey('$personPrefix$me')) {
      throw const FormatException('Invalid account');
    }
    final repository = _ref.read(accountRepositoryProvider);
    final accountId = chosen ?? _uuid.v4();
    final existing = chosen == null ? null : await repository.getById(chosen);
    if (chosen != null && existing == null) throw AccountNotFound(chosen);
    final people = [
      for (final e in settings.entries)
        if (e.key.startsWith(personPrefix))
          Person(
            id: e.key.substring(personPrefix.length),
            name: e.value! as String,
          ),
    ];
    final account = Account(
      id: accountId,
      name: existing?.name ?? settings['name']! as String,
      shortName: existing?.shortName ?? settings['name']! as String,
      number: existing?.number ?? '',
      kind: AccountKind.joint,
      colorRef: existing?.colorRef ?? const ColorRef.palette(0),
      openingBalance:
          existing?.openingBalance ?? Money(settings['openingBalance']! as int),
      bankAccountUid: existing?.bankAccountUid,
      monthlyBudget: existing?.monthlyBudget,
      people: people,
      myPersonId: me,
    );
    await (existing == null
        ? repository.add(account)
        : repository.update(account));
    await checkScope(_ref, accountId, [state]);

    final operations = _ref.read(transactionRepositoryProvider);
    for (final e in renames.entries) {
      final from = await operations.getById(e.key);
      if (from?.accountId != accountId ||
          await operations.getById(e.value) != null) {
        throw const FormatException('Invalid rename');
      }
      await _shares.renameOperation(e.key, e.value);
    }
    // Persons of this account only: identifiers already shared stay.
    final old = existing == null
        ? const <String>{}
        : {for (final p in jointPeopleOf(existing).people) p.id};
    await _shares.relabelPersons({
      for (final e in persons.entries)
        if (old.contains(e.key)) e.key: e.value,
    });

    final data = _Data(role: guestRole, agreedId: stateId)
      ..exchanged(_ref.read(clockProvider).now());
    final ids = await localCategories(_ref, categories, data.aliases);
    data.agreed = _translate(
      state,
      ids,
      categories,
      await readSharedState(_ref, accountId, {}),
    );
    await applySharedState(_ref, accountId, data.agreed!, data.links);
    await _shares.forgetTouched();
    await _shares.write(data.toShare(accountId));
  }

  // Synchronising.

  /// The request of this phone as things stand, null when nothing is shared.
  Future<Map<String, Object?>?> _syncRequest() async {
    final share = await _shares.read();
    if (share == null) return null;
    final data = _Data.of(share);
    if (!data.united) return null;
    final state = await readSharedState(_ref, share.accountId, data.links);
    await _date(data);
    final offer = data.offer;
    return _message({
      'type': 'sync',
      'agreedId': data.agreedId,
      'seq': data.seq,
      'state': writeState(state),
      'changed': data.changeDates(state),
      'offer': offer == null
          ? null
          : {
              'id': offer.id,
              'seq': offer.seq,
              'ancestor': writeState(offer.peer),
            },
      'clashes': [
        for (final c in data.clashes) writeClash(c),
        for (final c in offer?.resolved ?? const <Clash>[]) writeClash(c),
      ],
      'categories': writeCategories(
        await sharedCategories(_ref, [
          ..._categoryIds(state),
          if (offer != null) ..._categoryIds(offer.peer),
        ], data.aliases),
      ),
    });
  }

  Future<SyncOutcome> synchronize() => _initiating.run(() async {
    try {
      for (var i = 0; i < _attempts; i++) {
        final request = await _shares.inTransaction(_syncRequest);
        if (request == null) return SyncOutcome.stopped;
        if (!await _listen()) return SyncOutcome.stopped;
        _sent = jsonEncode(request['state']);
        final response = await _exchange(request);
        if (response['version'] != sharingVersion ||
            response['status'] == 'update') {
          await _failed(update: true);
          return SyncOutcome.updateRequired;
        }
        switch (response['status']) {
          case 'ok':
            if (await _writeResponse(request, response)) {
              return SyncOutcome.done;
            }
          case 'unrelated':
            // The two phones no longer share a history: pair again.
            await _shares.clear();
            await _unlink();
            return SyncOutcome.stopped;
          default:
            await _failed();
            return SyncOutcome.unreachable;
        }
      }
      await _failed();
      return SyncOutcome.unreachable;
    } on PhoneUnreachable {
      await _failed();
      return SyncOutcome.unreachable;
    } on Object catch (e) {
      await _log.error(
        LogCategory.sync,
        'Sharing sync failed: ${describeError(e)}',
      );
      await _failed();
      return SyncOutcome.unreachable;
    }
  });

  /// Writes the response, unless this phone changed during the exchange.
  Future<bool> _writeResponse(
    Map<String, Object?> request,
    Map<String, Object?> response,
  ) async {
    final state = readState(response['state']);
    final categories = readCategories(response['categories']);
    checkCategories(state, categories);
    final stateId = readId(response['stateId']);
    final seq = readInt(response['seq'], min: 0);
    final clashes = readClashes(response['clashes']);
    final theirDates = _readDates(response['changed']);
    return _shares.inTransaction(() async {
      final now = await _syncRequest();
      if (jsonEncode(now) != jsonEncode(request)) return false;
      final share = (await _shares.read())!;
      final data = _Data.of(share);
      // Before the response is written over the records.
      await _date(data);
      await checkScope(_ref, share.accountId, [state]);
      _checkPersons(state, readState(request['state']));
      final ids = await localCategories(
        _ref,
        categories,
        data.aliases,
        shared: _categoryIds(data.base ?? const {}),
      );
      data
        ..agreedId = stateId
        ..agreed = _translate(
          state,
          ids,
          categories,
          readState(request['state']),
        )
        ..offer = null
        ..seq = seq
        ..clashes = [for (final c in clashes) _localClash(c, ids)]
        ..theirsAt = theirDates
        ..exchanged(_ref.read(clockProvider).now());
      await applySharedState(_ref, share.accountId, data.agreed!, data.links);
      data.restamp();
      await _shares.forgetTouched();
      await _shares.write(data.toShare(share.accountId));
      await _log.info(
        LogCategory.sync,
        'Shared account synced: ${data.agreed!.length - 1} records, '
        '${clashes.length} disagreements',
      );
      return true;
    });
  }

  /// Record → date of a change, as received.
  Map<String, Object?> _readDates(Object? v) => {
    if (v != null)
      for (final e in readMap(v).entries)
        if (e.value case final String at
            when at.length <= 40 && DateTime.tryParse(at) != null)
          e.key: at,
  };

  /// The persons of a paired account do not change.
  void _checkPersons(SharedState incoming, SharedState local) {
    Set<String> ids(SharedState s) => {
      ...?s[accountKey]?.keys.where((k) => k.startsWith(personPrefix)),
    };
    final received = ids(incoming);
    if (received.length != 2 || !received.containsAll(ids(local))) {
      throw const FormatException('Invalid account');
    }
  }

  Clash _localClash(Clash c, Map<String, String> ids) {
    Object? theirs = c.theirs;
    if (c.field == 'category') theirs = ids[theirs] ?? theirs;
    if (c.field == null && theirs is Rec && theirs['category'] != null) {
      theirs = {...theirs, 'category': ids[theirs['category']]};
    }
    return Clash(c.record, c.field, choice: c.choice, theirs: theirs);
  }

  // Answering.

  Future<Map<String, Object?>> _respond(Map<String, Object?> request) =>
      _responding.run(() async {
        if (request['version'] != sharingVersion) {
          await _failed(update: true);
          return _status('update');
        }
        try {
          switch (request['type']) {
            case 'stop':
              return await _answerStop();
            case 'preview':
              return await _shares.inTransaction(_answerPreview);
            case 'unite':
              return await _shares.inTransaction(() => _answerUnion(request));
            case 'sync':
              return await _shares.inTransaction(() => _answerSync(request));
            default:
              return _status('refused');
          }
        } on Object catch (e) {
          await _log.error(
            LogCategory.sync,
            'Sharing request refused: ${describeError(e)}',
          );
          return _status('refused');
        }
      });

  Future<Map<String, Object?>> _answerStop() async {
    if (await _shares.read() == null) return _status('refused');
    await _shares.clear();
    // Once the answer is on its way.
    final link = _link;
    unawaited(Future(() => _unlink(link)));
    await _log.info(LogCategory.sync, 'Sharing stopped by the other phone');
    return _status('ok');
  }

  /// The share of an account offered to the other phone, both having
  /// confirmed: it may ask again after a lost answer, never once it has
  /// synchronised.
  Future<Share?> _offered() async {
    final share = await _shares.read();
    if (share == null) return null;
    final data = _Data.of(share);
    return data.role == hostRole && data.agreed == null ? share : null;
  }

  Future<Map<String, Object?>> _unionNames(String accountId) async {
    final account = (await _ref
        .read(accountRepositoryProvider)
        .getById(accountId))!;
    final joint = jointPeopleOf(account);
    return {
      'hostName': joint.people.firstWhere((p) => p.id == joint.me).name,
      'accountName': account.name,
    };
  }

  Future<Map<String, Object?>> _answerPreview() async {
    final share = await _offered();
    if (share == null) return _status('refused');
    final state = await readSharedState(
      _ref,
      share.accountId,
      _Data.of(share).links,
    );
    return _message({
      'status': 'ok',
      ...await _unionNames(share.accountId),
      'state': writeState(state),
    });
  }

  Future<Map<String, Object?>> _answerUnion(
    Map<String, Object?> request,
  ) async {
    final share = await _offered();
    if (share == null) return _status('refused');
    final data = _Data.of(share);
    final guest = readState(request['state']);
    final categories = readCategories(request['categories']);
    checkCategories(guest, categories);
    final guestMe = readOptionalId(request['me']);
    final guestOther = readOptionalId(request['other']);
    await checkScope(_ref, share.accountId, [guest]);

    final account = (await _ref
        .read(accountRepositoryProvider)
        .getById(share.accountId))!;
    final joint = jointPeopleOf(account);
    final other = joint.people.firstWhere((p) => p.id != joint.me).id;
    final sameIds = {guestMe, guestOther}.containsAll([joint.me, other]);
    final persons = <String, String>{
      if (!sameIds) ?guestMe: other,
      if (!sameIds) ?guestOther: joint.me,
    };
    for (final record in guest.values) {
      final person = record['person'];
      if (persons.containsKey(person)) record['person'] = persons[person];
    }

    var host = await readSharedState(_ref, share.accountId, data.links);
    final names = await _unionNames(share.accountId);
    // Stores the persons of an account that never did.
    await _ref
        .read(accountRepositoryProvider)
        .update(withJointPeople(account, joint));
    final ids = await localCategories(_ref, categories, data.aliases);
    final incoming = _translate(guest, ids, categories, host);
    final union = uniteStates(host, incoming);
    await applySharedState(_ref, share.accountId, union.state, data.links);
    host = await readSharedState(_ref, share.accountId, data.links);
    final stateId = _uuid.v4();
    data
      ..seq = data.seq + 1
      ..offer = (
        id: stateId,
        seq: data.seq,
        result: host,
        peer: incoming,
        resolved: const [],
      )
      ..clashes = []
      ..changed = {}
      ..theirsAt = {}
      ..exchanged(_ref.read(clockProvider).now());
    _pairing = false;
    await _shares.forgetTouched();
    await _shares.write(data.toShare(share.accountId));
    return _message({
      'status': 'ok',
      ...names,
      'stateId': stateId,
      'state': writeState(host),
      'categories': writeCategories(
        await sharedCategories(_ref, _categoryIds(host), data.aliases),
      ),
      'me': persons[guestMe] ?? (sameIds ? guestMe : other),
      'persons': persons,
      'renames': union.renames,
      'merged': union.merged,
      'received': union.received,
      'sent': union.sent,
    });
  }

  Future<Map<String, Object?>> _answerSync(Map<String, Object?> request) async {
    final share = await _shares.read();
    if (share == null) return _status('refused');
    final data = _Data.of(share);
    if (!data.united) return _status('refused');

    // Everything is read and checked before anything is written.
    var theirs = readState(request['state']);
    final categories = readCategories(request['categories']);
    checkCategories(theirs, categories);
    final theirAgreed = readOptionalId(request['agreedId']);
    final theirSeq = readInt(request['seq'], min: 0);
    final theirClashes = readClashes(request['clashes']);
    final rawOffer = request['offer'] == null
        ? null
        : readMap(request['offer']);
    var theirOffer = rawOffer == null
        ? null
        : (
            id: readId(rawOffer['id']),
            seq: readInt(rawOffer['seq'], min: 0),
            ancestor: readState(rawOffer['ancestor']),
          );
    if (theirOffer != null) {
      checkCategories(theirOffer.ancestor, categories);
    }
    await checkScope(_ref, share.accountId, [theirs, ?theirOffer?.ancestor]);
    final mine = await readSharedState(_ref, share.accountId, data.links);
    _checkPersons(theirs, mine);
    final theirDates = _readDates(request['changed']);
    await _date(data);

    // The common ancestor. First, what the other phone says it received.
    final ids = await localCategories(
      _ref,
      categories,
      data.aliases,
      shared: _categoryIds(data.base!),
    );
    theirs = _translate(theirs, ids, categories, mine);
    var offer = data.offer;
    var lost = const <Clash>[];
    if (offer != null && theirAgreed == offer.id) {
      data
        ..agreed = offer.result
        ..agreedId = offer.id;
      offer = null;
    }
    var agreedByThem = theirAgreed;
    if (theirOffer != null && theirOffer.id == data.agreedId) {
      agreedByThem = data.agreedId;
      theirOffer = null;
    }
    // Then the answer one of them never received: the latest one.
    SharedState? base;
    if (agreedByThem == data.agreedId) {
      lost = offer?.resolved ?? const [];
      if (offer != null &&
          (theirOffer == null || offer.seq >= theirOffer.seq)) {
        base = offer.peer;
      } else if (theirOffer != null) {
        base = _translate(theirOffer.ancestor, ids, categories, mine);
      } else {
        base = data.agreed;
      }
    }
    if (base == null) return _status('unrelated');

    final merge = mergeStates(
      local: mine,
      remote: theirs,
      base: base,
      open: openClashes([...data.clashes, ...lost, ...theirClashes]),
      localRole: data.role,
    );
    await applySharedState(_ref, share.accountId, merge.local, data.links);
    final result = await readSharedState(_ref, share.accountId, data.links);
    final stateId = _uuid.v4();
    final seq = (data.seq > theirSeq ? data.seq : theirSeq) + 1;
    data
      ..seq = seq
      ..offer = (
        id: stateId,
        seq: seq,
        result: result,
        peer: theirs,
        resolved: merge.resolved,
      )
      ..clashes = merge.clashes
      ..theirsAt = theirDates
      ..exchanged(_ref.read(clockProvider).now());
    final myDates = data.changeDates(mine);
    data.restamp();
    await _shares.forgetTouched();
    await _shares.write(data.toShare(share.accountId));
    return _message({
      'changed': {for (final c in merge.mirrored) c.record: ?myDates[c.record]},
      'status': 'ok',
      'stateId': stateId,
      'seq': seq,
      'state': writeState(merge.remote),
      'clashes': [
        for (final c in merge.mirrored) writeClash(c, withTheirs: true),
      ],
      'categories': writeCategories(
        await sharedCategories(_ref, [
          ..._categoryIds(merge.remote),
          for (final c in merge.mirrored)
            if (c.field == 'category') c.theirs,
          for (final c in merge.mirrored)
            if (c.field == null) (c.theirs as Rec?)?['category'],
        ], data.aliases),
      ),
    });
  }

  // What the screens show.

  /// Keeps this phone's version or the other's; sent at the next sync.
  Future<void> settle(String disagreementId, {required bool keepMine}) =>
      _shares.inTransaction(() async {
        final share = await _shares.read();
        if (share == null) return;
        final data = _Data.of(share);
        data.clashes = [
          for (final c in data.clashes)
            c.id != disagreementId
                ? c
                : Clash(
                    c.record,
                    c.field,
                    theirs: c.theirs,
                    choice: (
                      winner: keepMine ? data.role : otherRole(data.role),
                      at: _ref.read(clockProvider).now(),
                    ),
                  ),
        ];
        await _shares.write(data.toShare(share.accountId));
      });

  Future<SharingState> _state() => _shares.inTransaction(() async {
    final share = await _shares.read();
    if (share == null) return const SharingState();
    final data = _Data.of(share);
    if (!data.united) return const SharingState();
    final state = await readSharedState(_ref, share.accountId, data.links);
    await _date(data);
    return SharingState(
      accountId: share.accountId,
      disagreements: [
        for (final c in data.clashes)
          if (c.choice == null) _disagreement(data, share.accountId, state, c),
      ],
      pending: differences(
        state,
        data.base!,
        except: {for (final c in data.clashes) c.record},
      ),
      lastSync: data.lastSync,
      unreachable: data.unreachable,
      updateRequired: data.updateRequired,
    );
  });

  Disagreement _disagreement(
    _Data data,
    String accountId,
    SharedState state,
    Clash c,
  ) {
    final mine = state[c.record];
    final field = c.field;
    final theirs = field == null
        ? c.theirs as Rec?
        : {...?mine, field: c.theirs};
    DisagreementVersion version(Rec? record, Object? at) {
      final amount = record?['amount'] ?? record?['openingBalance'];
      final date = record?['date'] ?? record?['start'];
      return DisagreementVersion(
        amount: amount is int ? Money(amount) : null,
        date: date is String ? parseDay(date) : null,
        label: (record?['label'] ?? record?['name']) as String?,
        categoryId: record?['category'] as String?,
        personId: record?['person'] as String?,
        value: field == null ? null : record?[field],
        changedAt: DateTime.tryParse(at as String? ?? ''),
      );
    }

    final local = version(mine, data.changed[c.record]);
    final other = version(theirs, data.theirsAt[c.record]);
    return Disagreement(
      id: c.id,
      recordId: c.record == accountKey ? accountId : recordIdOf(c.record),
      field: field,
      isPayment: c.record.startsWith(paymentPrefix),
      label: local.label ?? other.label ?? '',
      mine: local,
      theirs: other,
      mineDeleted: mine == null,
      theirsDeleted: field == null && c.theirs == null,
    );
  }

  /// The current state, then each change.
  Stream<SharingState> watchState() {
    late final StreamController<SharingState> controller;
    StreamSubscription<void>? changes;
    Future<void> emit() async {
      try {
        final state = await _state();
        if (!controller.isClosed) controller.add(state);
      } on Object catch (e, stack) {
        if (!controller.isClosed) controller.addError(e, stack);
      }
    }

    controller = StreamController<SharingState>(
      onListen: () {
        changes = _shares.changes.listen((_) => emit());
        emit();
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }
}

final sharingProvider = Provider<Sharing>(Sharing.new);

/// What the screens show of the share.
final sharingStateProvider = StreamProvider.autoDispose<SharingState>(
  (ref) => ref.watch(sharingProvider).watchState(),
);
