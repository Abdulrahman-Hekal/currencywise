import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../models/category_model.dart';

/// Displays a rounded, color-tinted icon badge for an expense category.
///
/// Maps every seeded `iconKey` from `CategoryConstants.seedCategories`
/// consistently across Dashboard, Transactions, Budgets, and Analytics.
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.iconKey,
    required this.colorHex,
    this.size = 44,
    this.iconSize,
    this.semanticLabel,
  });

  factory CategoryIconBadge.fromCategory(
    CategoryModel category, {
    Key? key,
    double size = 44,
    double? iconSize,
  }) {
    return CategoryIconBadge(
      key: key,
      iconKey: category.iconKey,
      colorHex: category.colorHex,
      size: size,
      iconSize: iconSize,
      semanticLabel: category.name,
    );
  }

  final String iconKey;
  final String colorHex;
  final double size;
  final double? iconSize;
  final String? semanticLabel;

  /// Resolves a canonical category `iconKey` to a Material [IconData].
  static IconData iconForKey(String iconKey) {
    return switch (iconKey.trim()) {
      'restaurant' => Icons.restaurant_rounded,
      'directions_car' => Icons.directions_car_rounded,
      'shopping_bag' => Icons.shopping_bag_rounded,
      'receipt_long' => Icons.receipt_long_rounded,
      'favorite' => Icons.favorite_rounded,
      'school' => Icons.school_rounded,
      'movie' => Icons.movie_rounded,
      'flight' => Icons.flight_rounded,
      'category' => Icons.category_rounded,
      _ => Icons.category_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tintColor = AppColors.fromHex(colorHex);
    final resolvedIconSize = iconSize ?? size * 0.5;

    return Semantics(
      label: semanticLabel,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.softTint(tintColor, isDark: isDark),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        alignment: Alignment.center,
        child: Icon(
          iconForKey(iconKey),
          size: resolvedIconSize,
          color: tintColor,
        ),
      ),
    );
  }
}
