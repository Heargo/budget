import 'package:budget/ui/widgets/category_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// The icons of the spec (.scratch/icons/spec.md), group by group.
const _expected = <String, List<String>>{
  'quotidien': ['courses', 'restaurant', 'cafe', 'bar', 'boulangerie', 'tabac'],
  'maison': [
    'maison',
    'loyer',
    'energie',
    'eau',
    'internet',
    'telephone',
    'meubles',
    'bricolage',
    'jardin',
    'menage',
  ],
  'transport': [
    'voiture',
    'carburant',
    'parking',
    'train',
    'bus',
    'velo',
    'avion',
    'taxi',
  ],
  'sante': ['sante', 'pharmacie', 'sport', 'beaute', 'coiffeur'],
  'loisirs': [
    'loisirs',
    'cinema',
    'musique',
    'jeux',
    'livres',
    'voyage',
    'vacances',
    'sorties',
  ],
  'famille': [
    'famille',
    'enfants',
    'bebe',
    'animaux',
    'cadeau',
    'amis',
    'anniversaire',
  ],
  'argent': [
    'salaire',
    'banque',
    'epargne',
    'investissement',
    'impots',
    'assurance',
    'remboursement',
    'dons',
    'abonnements',
    'frais',
  ],
  'divers': ['vetements', 'electronique', 'education', 'travail', 'autre'],
};

void main() {
  test('categoryIconGroups has the 8 groups of the spec, in order, with their '
      'icon ids in order', () {
    expect(
      categoryIconGroups.map((g) => g.id).toList(),
      _expected.keys.toList(),
    );
    for (final g in categoryIconGroups) {
      expect(g.iconIds, _expected[g.id], reason: g.id);
    }
  });

  test('categoryIconGroups offers at least 50 unique icons', () {
    final all = [for (final g in categoryIconGroups) ...g.iconIds];

    expect(all.length, greaterThanOrEqualTo(50));
    expect(all.toSet(), hasLength(all.length));
  });

  test('categoryIcon knows every new id (none falls back to the tag)', () {
    for (final g in categoryIconGroups) {
      for (final id in g.iconIds) {
        expect(
          categoryIcon(id),
          isNot(Icons.label_rounded),
          reason: 'categoryIcon($id)',
        );
      }
    }
    expect(categoryIcon('animaux'), Icons.pets_rounded);
    expect(categoryIcon('unknown-id'), Icons.label_rounded);
  });

  test('the 12 former ids and the demo ids keep their icon', () {
    const kept = <String, IconData>{
      'courses': Icons.shopping_cart_rounded,
      'restaurant': Icons.restaurant_rounded,
      'transport': Icons.directions_car_rounded,
      'maison': Icons.home_rounded,
      'vacances': Icons.wb_sunny_rounded,
      'voyage': Icons.flight_rounded,
      'cadeau': Icons.card_giftcard_rounded,
      'vetements': Icons.checkroom_rounded,
      'energie': Icons.bolt_rounded,
      'education': Icons.school_rounded,
      'travail': Icons.work_rounded,
      'loisirs': Icons.sports_esports_rounded,
      'cart': Icons.shopping_cart_rounded,
      'home': Icons.home_rounded,
      'car': Icons.directions_car_rounded,
      'fork': Icons.restaurant_rounded,
      'ticket': Icons.confirmation_number_rounded,
      'repeat': Icons.repeat_rounded,
      'heart': Icons.favorite_rounded,
      'dots': Icons.more_horiz_rounded,
      'wallet': Icons.account_balance_wallet_rounded,
      'undo': Icons.undo_rounded,
      'plus': Icons.add_rounded,
    };
    kept.forEach(
      (id, icon) => expect(categoryIcon(id), icon, reason: 'categoryIcon($id)'),
    );
  });
}
