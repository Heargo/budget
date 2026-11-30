/// Whether an account name looks like a savings account: contains livret,
/// epargne or LDDS, or the whole word LEP or PEL (case and accents ignored).
bool isSavingsAccountName(String name) {
  final n = _fold(name);
  return n.contains('livret') ||
      n.contains('epargne') ||
      n.contains('ldds') ||
      RegExp(r'(^|[^a-z0-9])(lep|pel)($|[^a-z0-9])').hasMatch(n);
}

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
};

String _fold(String s) =>
    s.toLowerCase().split('').map((c) => _accents[c] ?? c).join();
