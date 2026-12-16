/// Specification for a seeded expense category (PRD Section 10.2).
class SeedCategorySpec {
  const SeedCategorySpec({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String iconKey;
  final String colorHex;
}

/// Canonical seeded categories shared by database seeding, UI icons, and tests.
abstract final class CategoryConstants {
  static const String foodDrinksId = 'food_drinks';
  static const String transportationId = 'transportation';
  static const String shoppingId = 'shopping';
  static const String billsUtilitiesId = 'bills_utilities';
  static const String healthId = 'health';
  static const String educationId = 'education';
  static const String entertainmentId = 'entertainment';
  static const String travelId = 'travel';
  static const String otherId = 'other';

  static const List<SeedCategorySpec> seedCategories = [
    SeedCategorySpec(
      id: foodDrinksId,
      name: 'Food & Drinks',
      iconKey: 'restaurant',
      colorHex: '#EA580C',
    ),
    SeedCategorySpec(
      id: transportationId,
      name: 'Transportation',
      iconKey: 'directions_car',
      colorHex: '#2563EB',
    ),
    SeedCategorySpec(
      id: shoppingId,
      name: 'Shopping',
      iconKey: 'shopping_bag',
      colorHex: '#9333EA',
    ),
    SeedCategorySpec(
      id: billsUtilitiesId,
      name: 'Bills & Utilities',
      iconKey: 'receipt_long',
      colorHex: '#0D9488',
    ),
    SeedCategorySpec(
      id: healthId,
      name: 'Health',
      iconKey: 'favorite',
      colorHex: '#DC2626',
    ),
    SeedCategorySpec(
      id: educationId,
      name: 'Education',
      iconKey: 'school',
      colorHex: '#4F46E5',
    ),
    SeedCategorySpec(
      id: entertainmentId,
      name: 'Entertainment',
      iconKey: 'movie',
      colorHex: '#DB2777',
    ),
    SeedCategorySpec(
      id: travelId,
      name: 'Travel',
      iconKey: 'flight',
      colorHex: '#0284C7',
    ),
    SeedCategorySpec(
      id: otherId,
      name: 'Other',
      iconKey: 'category',
      colorHex: '#64748B',
    ),
  ];
}
