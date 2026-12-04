import 'package:flutter/material.dart';

import 'transaction_type.dart';

/// A category used to group income or expense transactions.
class CategoryModel {
  const CategoryModel({
    this.id = 0,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorValue,
    this.isDefault = false,
  });

  final int id;
  final String name;
  final TransactionType type;

  /// Key resolved through `CategoryIcons.of`.
  final String icon;

  /// ARGB value stored as an integer so it survives the database round trip.
  final int colorValue;

  final bool isDefault;

  Color get color => Color(colorValue);

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: map['name'] as String? ?? 'Lainnya',
      type: TransactionType.fromDb(map['type']),
      icon: map['icon'] as String? ?? 'other_expense',
      colorValue: (map['color'] as num?)?.toInt() ?? 0xFF8490A5,
      isDefault: ((map['is_default'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id > 0) 'id': id,
      'name': name,
      'type': type.dbValue,
      'icon': icon,
      'color': colorValue,
      'is_default': isDefault ? 1 : 0,
    };
  }

  @override
  String toString() => 'CategoryModel($id, $name, ${type.dbValue})';
}
