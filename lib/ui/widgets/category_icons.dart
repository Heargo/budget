import 'package:material_ui/material_ui.dart';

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
  _ => Icons.label_rounded,
};
