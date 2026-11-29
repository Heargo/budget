final _patterns = <RegExp>[
  // JWT
  RegExp(r'eyJ[A-Za-z0-9_\-]*(?:\.[A-Za-z0-9_\-]*)*'),
  RegExp(r'Bearer\s+[^\s]+', caseSensitive: false),
  // Query string, up to the next space.
  RegExp(r'\?\S*'),
  // UUID
  RegExp(
    r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{12}',
  ),
  // IBAN, with or without spaces
  RegExp(r'\b[A-Z]{2}\d{2} ?(?:[A-Z0-9]{4} ?){2,7}[A-Z0-9]{1,4}\b'),
  // Decimal amounts
  RegExp(r'\d+[.,]\d+'),
  // Long digit runs
  RegExp(r'\d{6,}'),
];

const _replacements = <String>[
  '[jwt]',
  'Bearer [token]',
  '?[query]',
  '[uuid]',
  '[iban]',
  '[amount]',
  '[number]',
];

/// Safety net applied to every journal message: hides what looks like a
/// token, an identifier, an IBAN, an amount or a query string.
String maskSensitive(String message) {
  var masked = message;
  for (var i = 0; i < _patterns.length; i++) {
    masked = masked.replaceAll(_patterns[i], _replacements[i]);
  }
  return masked;
}
