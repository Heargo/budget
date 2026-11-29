/// Where the bank sends the user back after the consent.
///
/// Must be declared in the Enable Banking application and match the intent
/// filter of `AndroidManifest.xml`; the one place to change it.
const bankRedirectUrl = 'dev.budget.app://bank-callback';

/// Opens the bank's consent page and waits for the user to come back.
abstract interface class AuthBrowser {
  /// Opens [url]; returns the return link (`redirect_url?code=…&state=…`).
  /// Throws `AuthDenied` when the user cancels.
  Future<Uri> authorize(Uri url);
}
