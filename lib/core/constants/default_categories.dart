import 'package:flutter/material.dart';

import '../../data/models/category_model.dart';
import '../../data/models/transaction_type.dart';
import 'app_colors.dart';

/// Built-in categories inserted on first launch (and after a full reset).
class DefaultCategories {
  const DefaultCategories._();

  static const List<CategoryModel> income = <CategoryModel>[
    CategoryModel(
      id: 0,
      name: 'Uang saku',
      type: TransactionType.income,
      icon: 'wallet',
      colorValue: 0xFF10B981,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Gaji',
      type: TransactionType.income,
      icon: 'salary',
      colorValue: 0xFF0EA5E9,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Bonus',
      type: TransactionType.income,
      icon: 'bonus',
      colorValue: 0xFF8B5CF6,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Hadiah',
      type: TransactionType.income,
      icon: 'gift',
      colorValue: 0xFFF59E0B,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Penjualan',
      type: TransactionType.income,
      icon: 'store',
      colorValue: 0xFF14B8A6,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Pemasukan lainnya',
      type: TransactionType.income,
      icon: 'other_income',
      colorValue: 0xFF64748B,
      isDefault: true,
    ),
  ];

  static const List<CategoryModel> expense = <CategoryModel>[
    CategoryModel(
      id: 0,
      name: 'Makanan',
      type: TransactionType.expense,
      icon: 'food',
      colorValue: 0xFFEF4444,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Transportasi',
      type: TransactionType.expense,
      icon: 'transport',
      colorValue: 0xFF3B82F6,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Pendidikan',
      type: TransactionType.expense,
      icon: 'education',
      colorValue: 0xFF6366F1,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Belanja',
      type: TransactionType.expense,
      icon: 'shopping',
      colorValue: 0xFFEC4899,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Hiburan',
      type: TransactionType.expense,
      icon: 'entertainment',
      colorValue: 0xFFA855F7,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Tagihan',
      type: TransactionType.expense,
      icon: 'bill',
      colorValue: 0xFFF97316,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Kesehatan',
      type: TransactionType.expense,
      icon: 'health',
      colorValue: 0xFF06B6D4,
      isDefault: true,
    ),
    CategoryModel(
      id: 0,
      name: 'Kebutuhan lainnya',
      type: TransactionType.expense,
      icon: 'other_expense',
      colorValue: 0xFF8490A5,
      isDefault: true,
    ),
  ];

  static List<CategoryModel> get all => <CategoryModel>[...income, ...expense];

  /// Palette used when the app needs a fallback tint.
  static const Color fallbackColor = AppColors.textSecondary;
}
