import 'package:budget/domain/import/savings_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('savings names are recognised without case or accents', () {
    for (final name in [
      'Livret A',
      'LDDS',
      'Compte Épargne',
      'compte epargne',
      'PEL',
      'LEP',
      'Mon LEP Boursorama',
      'livret jeune',
    ]) {
      expect(isSavingsAccountName(name), isTrue, reason: name);
    }
  });

  test('other names are not savings, and LEP is matched as a whole word', () {
    for (final name in [
      'Compte courant',
      'Compte joint',
      'Principal',
      'Lepage',
      'Pelletier',
      '',
    ]) {
      expect(isSavingsAccountName(name), isFalse, reason: name);
    }
  });
}
