import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/auth_browser.dart';
import '../../domain/budget_error.dart';

/// [AuthBrowser] on the system browser (`url_launcher`) and the deep link
/// back into the app (`app_links`).
class SystemAuthBrowser implements AuthBrowser {
  SystemAuthBrowser({
    Uri? redirect,
    this.timeout = const Duration(minutes: 15),
    AppLinks? links,
  }) : redirect = redirect ?? Uri.parse(bankCallbackLink),
       _links = links ?? AppLinks();

  final Uri redirect;
  final Duration timeout;
  final AppLinks _links;

  @override
  Future<void> openLink(Uri url) async {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Future<Uri> authorize(Uri url) async {
    final back = Completer<Uri>();
    // Listen before leaving the app so the return link cannot be missed.
    final subscription = _links.uriLinkStream.listen((uri) {
      if (uri.scheme == redirect.scheme &&
          uri.host == redirect.host &&
          !back.isCompleted) {
        back.complete(uri);
      }
    });
    try {
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) throw const AuthDenied();
      return await back.future.timeout(
        timeout,
        onTimeout: () => throw const AuthDenied(),
      );
    } finally {
      await subscription.cancel();
    }
  }
}
