import 'package:flutter/material.dart';

import '../constants/category_icons.dart';
import '../../data/models/category_model.dart';

/// Circular, tinted category icon.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    required this.iconKey,
    required this.color,
    this.size = 44,
    this.iconSize,
    this.iconOverride,
  });

  factory CategoryAvatar.of(CategoryModel category, {double size = 44}) {
    return CategoryAvatar(
      iconKey: category.icon,
      color: category.color,
      size: size,
    );
  }

  final String? iconKey;
  final Color color;
  final double size;
  final double? iconSize;
  final IconData? iconOverride;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      alignment: Alignment.center,
      child: Icon(
        iconOverride ?? CategoryIcons.of(iconKey ?? ''),
        size: iconSize ?? size * 0.48,
        color: color,
      ),
    );
  }
}
