import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show PlatformException;
import 'package:http/http.dart' as web;

import '../../domain/banking_key.dart';
import '../../domain/budget_error.dart';
import '../../domain/clock.dart';
import '../../domain/log_entry.dart';
import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';
import 'banking_jwt.dart';
import 'banking_mapping.dart';

typedef Aspsp = ({
  String name,
  String country,
  Duration maximumConsentValidity,
});
typedef BankAccountRef = ({String uid});
typedef BankSession = ({
  String sessionId,
  List<BankAccountRef> accounts,
  DateTime validUntil,
});
typedef BankBalance = ({String type, Money amount});

/// Enable Banking REST client; every call is signed with a fresh JWT.
class EnableBankingClient {
  EnableBankingClient({
    required this.http,
    required this.key,
    required this.applicationId,
    required this.clock,
    this.log,
  });

  static const _maxPages = 100;
  static const _maxConsent = Duration(days: 180);
  static const _host = 'api.enablebanking.com';

  final web.Client http;
  final BankingKey key;
  final String applicationId;
  final Clock clock;

  /// Journal of the calls; none in most tests.
  final AppLogger? log;

  Future<List<Aspsp>> listAspsps(String country) async {
    final json = await _send('GET', '/aspsps', query: {'country': country});
    return _guard(
      () => [
        for (final a in json['aspsps'] as List<dynamic>)
          (
            name: (a as Map<String, dynamic>)['name'] as String,
            country: a['country'] as String,
            maximumConsentValidity: Duration(
              seconds: (a['maximum_consent_validity'] as num).toInt(),
            ),
          ),
      ],
    );
  }

  Future<({String url})> startAuth({
    required String aspspName,
    required String aspspCountry,
    required String state,
    required String redirectUrl,
    required Duration maximumConsentValidity,
  }) async {
    final validity = maximumConsentValidity < _maxConsent
        ? maximumConsentValidity
        : _maxConsent;
    final json = await _send(
      'POST',
      '/auth',
      body: {
        'access': {'valid_until': _utcIso(clock.now().add(validity))},
        'aspsp': {'name': aspspName, 'country': aspspCountry},
        'state': state,
        'redirect_url': redirectUrl,
        'psu_type': 'personal',
      },
    );
    return _guard(() => (url: json['url'] as String));
  }

  Future<BankSession> createSession(String code) async =>
      _session(await _send('POST', '/sessions', body: {'code': code}));

  Future<BankSession> getSession(String id) async =>
      _session(await _send('GET', '/sessions/$id', logPath: '/sessions/{id}'));

  Future<List<BankBalance>> getBalances(String uid) async {
    final json = await _send(
      'GET',
      '/accounts/$uid/balances',
      logPath: '/accounts/{id}/balances',
    );
    return _guard(
      () => [
        for (final b in json['balances'] as List<dynamic>)
          (
            type: (b as Map<String, dynamic>)['balance_type'] as String,
            amount: parseBankAmount(
              (b['balance_amount'] as Map<String, dynamic>)['amount'] as String,
            ),
          ),
      ],
    );
  }

  Future<List<BankTransaction>> getTransactions(
    String uid, {
    required DateTime from,
    required DateTime to,
  }) async {
    final result = <BankTransaction>[];
    String? continuation;
    final seen = <String>{};
    do {
      final json = await _send(
        'GET',
        '/accounts/$uid/transactions',
        logPath: '/accounts/{id}/transactions',
        query: {
          'date_from': _day(from),
          'date_to': _day(to),
          'continuation_key': ?continuation,
        },
      );
      _guard(() {
        for (final t in json['transactions'] as List<dynamic>? ?? const []) {
          if ((t as Map<String, dynamic>)['status'] != 'BOOK') continue;
          final mapped = mapBankTransaction(t, accountId: uid);
          if (mapped != null) result.add(mapped);
        }
        continuation = json['continuation_key'] as String?;
      });
      // A repeated key (or too many pages) would loop forever.
      if (!seen.add(continuation ?? '') || seen.length > _maxPages) {
        throw const BankUnavailable();
      }
    } while (continuation != null && continuation!.isNotEmpty);
    return result;
  }

  BankSession _session(Map<String, dynamic> json) => _guard(
    () => (
      sessionId: json['session_id'] as String,
      accounts: [
        for (final a in json['accounts'] as List<dynamic>)
          (uid: (a as Map<String, dynamic>)['uid'] as String),
      ],
      validUntil: DateTime.parse(
        (json['access'] as Map<String, dynamic>)['valid_until'] as String,
      ).toUtc(),
    ),
  );

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    String? logPath,
    Map<String, String>? query,
    Map<String, Object?>? body,
  }) async {
    final shownPath = logPath ?? path;
    final timer = Stopwatch()..start();
    // Signing first: a refused authentication sends nothing.
    final String jwt;
    try {
      jwt = await buildBankingJwt(
        key: key,
        applicationId: applicationId,
        clock: clock,
      );
    } on PlatformException catch (e) {
      await log?.error(LogCategory.bank, 'Keystore error ${e.code}');
      rethrow;
    }
    final request = web.Request(
      method,
      Uri.https(_host, path, query == null || query.isEmpty ? null : query),
    )..headers['Authorization'] = 'Bearer $jwt';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final web.Response response;
    try {
      response = await web.Response.fromStream(await http.send(request));
    } on web.ClientException {
      await log?.warning(
        LogCategory.http,
        '$method $shownPath failed (network) in ${timer.elapsedMilliseconds} ms',
      );
      throw await _failed(const BankUnavailable());
    }
    final status = response.statusCode;
    final ok = status >= 200 && status < 300;
    final level = ok ? log?.info : log?.warning;
    await level?.call(
      LogCategory.http,
      '$method $shownPath $status in ${timer.elapsedMilliseconds} ms',
    );
    final code = _errorCode(response);
    if (status == 401 || _expiredSession(response)) {
      throw await _failed(const BankAuthExpired(), status: status, code: code);
    }
    if (status == 429 || code == 'ASPSP_RATE_LIMIT_EXCEEDED') {
      throw await _failed(const BankRateLimited(), status: status, code: code);
    }
    if (!ok) {
      throw await _failed(const BankUnavailable(), status: status, code: code);
    }
    return _guard(
      () => jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// Journals [error] (with the HTTP [status] and the error [code] of the
  /// response when there is one), then returns it for the caller to throw.
  ///
  /// Not a `Future<Never>`: awaiting one inside a `catch` crashed the AOT
  /// compiler (linear scan "unreachable code") in release builds.
  Future<BudgetError> _failed(
    BudgetError error, {
    int? status,
    String? code,
  }) async {
    final details = [
      if (status != null) 'HTTP $status',
      if (code != null && _plainCode.hasMatch(code)) code,
    ];
    await log?.error(
      LogCategory.bank,
      'Enable Banking error ${budgetErrorName(error)}'
      '${details.isEmpty ? '' : ' (${details.join(', ')})'}',
    );
    return error;
  }

  /// Runs [parse], turning a malformed response into [BankUnavailable].
  T _guard<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      _malformed('FormatException');
      throw const BankUnavailable();
    } on TypeError {
      _malformed('TypeError');
      throw const BankUnavailable();
    } on BankUnavailable {
      rethrow;
    }
  }

  void _malformed(String type) => unawaited(
    log?.error(LogCategory.bank, 'Malformed Enable Banking response ($type)'),
  );
}

final _plainCode = RegExp(r'^[A-Z0-9_]{1,64}$');

/// Whether an error body says the session is gone, whatever the HTTP status.
bool _expiredSession(web.Response response) {
  final error = _errorCode(response);
  return error == 'EXPIRED_SESSION' || error == 'SESSION_DOES_NOT_EXIST';
}

/// The `error` field of an ErrorResponse; null on success or another body.
String? _errorCode(web.Response response) {
  if (response.statusCode >= 200 && response.statusCode < 300) return null;
  try {
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final error = body is Map<String, dynamic> ? body['error'] : null;
    return error is String ? error : null;
  } on FormatException {
    return null;
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

String _day(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

String _utcIso(DateTime d) {
  final u = d.toUtc();
  return '${_day(u)}T${_two(u.hour)}:${_two(u.minute)}:${_two(u.second)}Z';
}
