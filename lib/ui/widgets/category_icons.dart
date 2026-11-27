import 'package:material_ui/material_ui.dart';

/// The icons offered when creating a category, in display order.
const categoryIconChoices = <String>[
  'courses',
  'restaurant',
  'transport',
  'maison',
  'vacances',
  'voyage',
  'cadeau',
  'vetements',
  'energie',
  'education',
  'travail',
  'loisirs',
];

/// Material icon for a category `iconId` (a fixed set); a tag when unknown.
IconData categoryIcon(String iconId) => switch (iconId) {
  'cart' => Icons.shopping_cart_rounded,
  'home' => Icons.home_rounded,
  'car' => Icons.directions_car_rounded,
  'fork' => Icons.restaurant_rounded,
  'ticket' => Icons.confirmation_number_rounded,
  'repeat' => Icons.repeat_rounded,
  'heart' => Icons.favorite_rounded,
  'dots' => Icons.more_horiz_rounded,
  'wallet' => Icons.account_balance_wallet_rounded,
  'undo' => Icons.undo_rounded,
  'plus' => Icons.add_rounded,
  'courses' => Icons.shopping_cart_rounded,
  'restaurant' => Icons.restaurant_rounded,
  'transport' => Icons.directions_car_rounded,
  'maison' => Icons.home_rounded,
  'vacances' => Icons.wb_sunny_rounded,
  'voyage' => Icons.flight_rounded,
  'cadeau' => Icons.card_giftcard_rounded,
  'vetements' => Icons.checkroom_rounded,
  'energie' => Icons.bolt_rounded,
  'education' => Icons.school_rounded,
  'travail' => Icons.work_rounded,
  'loisirs' => Icons.sports_esports_rounded,
  _ => Icons.label_rounded,
};
