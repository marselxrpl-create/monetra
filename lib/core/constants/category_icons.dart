import 'package:flutter/material.dart';

/// Maps the icon keys stored in the `categories` table to Material icons.
///
/// Storing a key instead of a code point keeps the database readable and lets
/// the icon set change without a migration.
class CategoryIcons {
  const CategoryIcons._();

  static const Map<String, IconData> _icons = <String, IconData>{
    'wallet': Icons.account_balance_wallet_rounded,
    'salary': Icons.payments_rounded,
    'bonus': Icons.star_rounded,
    'gift': Icons.card_giftcard_rounded,
    'store': Icons.storefront_rounded,
    'other_income': Icons.savings_rounded,
    'food': Icons.restaurant_rounded,
    'transport': Icons.directions_bus_rounded,
    'education': Icons.school_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'entertainment': Icons.movie_rounded,
    'bill': Icons.receipt_long_rounded,
    'health': Icons.health_and_safety_rounded,
    'other_expense': Icons.category_rounded,
  };

  static IconData of(String key) => _icons[key] ?? Icons.category_rounded;

  static List<String> get keys => _icons.keys.toList(growable: false);
}
