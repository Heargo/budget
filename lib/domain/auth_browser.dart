/// The `redirect_url` sent to Enable Banking (`POST /auth`) and declared in the
/// Enable Banking application: a static https page that forwards the browser
/// to [bankCallbackLink] (`docs/bank-callback/index.html`).
const bankRedirectUrl = 'https://heargo.github.io/budget/bank-callback/';

/// The pages Enable Banking asks for at registration, under the same root as
/// [bankRedirectUrl].
const bankPrivacyUrl = 'https://heargo.github.io/budget/privacy/';
const bankTermsUrl = 'https://heargo.github.io/budget/terms/';

/// The id of the release app (`applicationId` in Gradle). The `state` sent to
/// the bank starts with it: the https page picks the app to open from there.
const bankAppId = 'fr.heargo.budget';

/// The link the app listens to, reached through the https page above.
///
/// Must match the intent filter of `AndroidManifest.xml`.
const bankCallbackLink = '$bankAppId://bank-callback';

/// Opens the bank's consent page and waits for the user to come back.
abstract interface class AuthBrowser {
  /// Opens [url]; returns the return link (`bankCallbackLink?code=…&state=…`).
  /// Throws `AuthDenied` when the user cancels.
  Future<Uri> authorize(Uri url);

  /// Opens [url] in the browser, without waiting for a return.
  Future<void> openLink(Uri url);
}
