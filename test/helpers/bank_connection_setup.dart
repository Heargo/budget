import 'dart:convert';

import 'package:budget/application/providers.dart';
import 'package:budget/domain/auth_browser.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'bank_access_setup.dart';
import 'enable_banking_fixtures.dart';
import 'fake_certificate_sharer.dart';
import 'fake_secret_store.dart';

/// The Enable Banking API on [MockClient]: serves the recorded fixtures and
/// remembers what the app sent.
class FakeBankServer {
  FakeBankServer() {
    client = MockClient((request) async {
      sent.add(request);
      final route = '${request.method} ${request.url.path}';
      if (route == 'POST /auth') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        sentState = body['state'] as String?;
        sentRedirect = body['redirect_url'] as String?;
        authBodies.add(body);
      }
      final fixture = switch (route) {
        'GET /aspsps' => 'aspsps',
        'POST /auth' => 'auth',
        'POST /sessions' => 'session',
        _ => null,
      };
      if (fixture == null) return http.Response('{}', 404);
      return http.Response(
        enableBankingFixture(fixture),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
  }

  late final MockClient client;
  final List<http.Request> sent = [];
  final List<Map<String, dynamic>> authBodies = [];
  String? sentState;
  String? sentRedirect;

  List<String> get routes => [
    for (final r in sent) '${r.method} ${r.url.path}',
  ];

  List<http.Request> posts(String path) => [
    for (final r in sent)
      if (r.method == 'POST' && r.url.path == path) r,
  ];
}

/// Stands for the system browser: records the consent url, then comes back on
/// the app's custom-scheme link with [code] and the `state` the app sent (or
/// [stateOverride] to simulate a forged callback).
class FakeAuthBrowser implements AuthBrowser {
  FakeAuthBrowser(this.server, {this.code = 'code-123', this.stateOverride});

  final FakeBankServer server;
  final String code;
  final String? stateOverride;
  final List<Uri> opened = [];

  /// Links opened for reading only (`openLink`), such as the Control Panel.
  final List<Uri> links = [];

  @override
  Future<void> openLink(Uri url) async {
    links.add(url);
  }

  @override
  Future<Uri> authorize(Uri url) async {
    opened.add(url);
    // The app listens on the custom scheme, whatever redirect_url was sent.
    return Uri.parse('fr.heargo.budget://bank-callback').replace(
      queryParameters: {
        'code': code,
        'state': stateOverride ?? server.sentState ?? '',
      },
    );
  }
}

/// [bankAccessOverrides] plus the HTTP client and the browser.
List<Override> bankConnectionOverrides({
  required FakeBankServer server,
  required FakeAuthBrowser browser,
  required FakeSecretStore store,
}) => [
  ...bankAccessOverrides(
    key: testBankingKey(),
    store: store,
    sharer: FakeCertificateSharer(),
  ),
  bankHttpClientProvider.overrideWithValue(server.client),
  authBrowserProvider.overrideWithValue(browser),
];
