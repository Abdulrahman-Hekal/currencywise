import 'package:equatable/equatable.dart';

/// Expense category persisted in the SQLite `categories` table.
class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorHex,
    required this.isDefault,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String iconKey;
  final String colorHex;
  final bool isDefault;
  final DateTime createdAt;

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id']! as String,
      name: map['name']! as String,
      iconKey: map['icon_key']! as String,
      colorHex: map['color_hex']! as String,
      isDefault: (map['is_default']! as int) == 1,
      createdAt: DateTime.parse(map['created_at']! as String).toUtc(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'icon_key': iconKey,
      'color_hex': colorHex,
      'is_default': isDefault ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  CategoryModel copyWith({
    String? id,
    String? name,
    String? iconKey,
    String? colorHex,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        iconKey,
        colorHex,
        isDefault,
        createdAt,
      ];
}
