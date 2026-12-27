import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/banking/enable_banking_client.dart';
import '../domain/auth_browser.dart';
import '../domain/bank_access_expiry.dart';
import '../domain/budget_error.dart';
import '../domain/log_entry.dart';
import '../domain/secret_store.dart';
import 'app_log.dart';
import 'providers.dart';

const _uuid = Uuid();

/// Country whose banks are listed.
const bankCountry = 'FR';

/// Start of the `state` sent to the bank, read by `docs/bank-callback/`.
final bankStatePrefixProvider = Provider<String>((ref) => bankAppId);

/// Connecting a bank: consent in the browser, session, account links.
final bankConnectionProvider = Provider<BankConnection>(
  (ref) => BankConnection(ref),
);

/// End of the consent, null when no bank is connected.
final bankValidUntilProvider = FutureProvider.autoDispose<DateTime?>(
  (ref) => ref.watch(bankConnectionProvider).validUntil(),
);

/// Whether an application id is saved: a bank can be connected.
final bankAppIdSetProvider = FutureProvider.autoDispose<bool>((ref) async {
  final id = await ref
      .watch(secretStoreProvider)
      .read(SecretKeys.applicationId);
  return id != null && id.isNotEmpty;
});

/// Whether the home screen should warn that the consent ends soon.
final bankExpiryAlertProvider = FutureProvider.autoDispose<bool>((ref) async {
  final validUntil = await ref.watch(bankValidUntilProvider.future);
  if (validUntil == null) return false;
  return bankAccessExpiresSoon(validUntil, ref.watch(clockProvider).now());
});

/// Whether the bank answered 401 during a sync since the last consent.
final bankAuthRejectedProvider =
    NotifierProvider<BankAuthRejectedNotifier, bool>(
      BankAuthRejectedNotifier.new,
    );

class BankAuthRejectedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void reject() => state = true;

  void clear() => state = false;
}

/// Whether the access must be renewed: a 401 during a sync, or `valid_until`
/// passed according to the clock.
final bankAccessExpiredProvider = FutureProvider.autoDispose<bool>((ref) async {
  final rejected = ref.watch(bankAuthRejectedProvider);
  final validUntil = await ref.watch(bankValidUntilProvider.future);
  if (rejected) return true;
  if (validUntil == null) return false;
  return !ref.watch(clockProvider).now().toUtc().isBefore(validUntil);
});

class BankConnection {
  BankConnection(this._ref);

  final Ref _ref;

  SecretStore get _store => _ref.read(secretStoreProvider);

  /// The client of the saved application id; [BankNotConfigured] without one.
  Future<EnableBankingClient> client() async {
    final id = await _store.read(SecretKeys.applicationId);
    if (id == null || id.isEmpty) throw const BankNotConfigured();
    return EnableBankingClient(
      http: _ref.read(bankHttpClientProvider),
      key: _ref.read(bankingKeyProvider),
      applicationId: id,
      clock: _ref.read(clockProvider),
      log: _ref.read(appLogProvider),
    );
  }

  Future<List<Aspsp>> listBanks() async =>
      (await client()).listAspsps(bankCountry);

  /// Consent in the browser, then the session. Nothing is stored unless the
  /// `state` coming back is the one sent.
  Future<BankSession> connect(Aspsp bank) async {
    final log = _ref.read(appLogProvider);
    await log.info(LogCategory.bank, 'Bank connection started');
    try {
      return await _connect(bank, log);
    } on Object catch (e) {
      await log.error(
        LogCategory.bank,
        'Bank connection failed: ${describeError(e)}',
      );
      rethrow;
    }
  }

  Future<BankSession> _connect(Aspsp bank, AppLog log) async {
    final client = await this.client();
    final state = '${_ref.read(bankStatePrefixProvider)}.${_uuid.v4()}';
    final auth = await client.startAuth(
      aspspName: bank.name,
      aspspCountry: bank.country,
      state: state,
      redirectUrl: bankRedirectUrl,
      maximumConsentValidity: bank.maximumConsentValidity,
    );
    final back = await _ref
        .read(authBrowserProvider)
        .authorize(Uri.parse(auth.url));
    await log.info(LogCategory.bank, 'Callback received');
    if (back.queryParameters['state'] != state) {
      await log.warning(LogCategory.bank, 'Callback state mismatch');
      throw const BankStateMismatch();
    }
    await log.info(LogCategory.bank, 'Callback state matches');
    final code = back.queryParameters['code'];
    if (code == null || code.isEmpty) {
      await log.warning(LogCategory.bank, 'Callback without code');
      throw const AuthDenied();
    }
    final session = await client.createSession(code);
    await log.info(
      LogCategory.bank,
      'Session created (${session.accounts.length} accounts)',
    );
    _ref.read(bankAuthRejectedProvider.notifier).clear();
    await _store.write(SecretKeys.sessionId, session.sessionId);
    await _store.write(
      SecretKeys.sessionValidUntil,
      session.validUntil.toUtc().toIso8601String(),
    );
    await _store.write(SecretKeys.bankName, bank.name);
    await _store.write(SecretKeys.bankCountry, bank.country);
    await _store.write(
      SecretKeys.bankMaxConsentSeconds,
      bank.maximumConsentValidity.inSeconds.toString(),
    );
    return session;
  }

  /// Consent again on the bank of the current session; null when none.
  Future<BankSession?> renew() async {
    final name = await _store.read(SecretKeys.bankName);
    final country = await _store.read(SecretKeys.bankCountry);
    if (name == null || country == null) return null;
    final seconds = int.tryParse(
      await _store.read(SecretKeys.bankMaxConsentSeconds) ?? '',
    );
    if (seconds != null) {
      return connect((
        name: name,
        country: country,
        maximumConsentValidity: Duration(seconds: seconds),
      ));
    }
    // Connection older than the remembered value: ask the bank list again.
    final banks = await (await client()).listAspsps(country);
    final bank = banks.where((b) => b.name == name).firstOrNull;
    return connect(
      bank ??
          (
            name: name,
            country: country,
            maximumConsentValidity: const Duration(days: 180),
          ),
    );
  }

  /// Replaces the links (bank account `uid` → app account id).
  Future<void> linkAccounts(Map<String, String> links) =>
      _store.write(SecretKeys.linkedAccounts, jsonEncode(links));

  Future<Map<String, String>> linkedAccounts() async {
    final raw = await _store.read(SecretKeys.linkedAccounts);
    if (raw == null || raw.isEmpty) return const {};
    return (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
  }

  Future<DateTime?> validUntil() async {
    final raw = await _store.read(SecretKeys.sessionValidUntil);
    return raw == null ? null : DateTime.tryParse(raw)?.toUtc();
  }
}
