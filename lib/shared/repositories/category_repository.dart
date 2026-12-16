import '../models/category_model.dart';

/// Read access to expense categories stored in SQLite (`categories`).
abstract interface class CategoryRepository {
  Future<List<CategoryModel>> getCategories();

  Future<CategoryModel?> getCategoryById(String id);
}
