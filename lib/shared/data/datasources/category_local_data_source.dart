import 'package:currencywise/shared/data/database/app_database.dart';
import 'package:currencywise/shared/models/category_model.dart';

class CategoryLocalDataSource {
  CategoryLocalDataSource({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<List<CategoryModel>> getCategories() async {
    final db = await _appDatabase.database;

    final result = await db.query('categories', orderBy: 'name ASC');

    return result.map((row) => CategoryModel.fromMap(row)).toList();
  }

  Future<CategoryModel?> getCategoryById(String id) async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return CategoryModel.fromMap(result.first);
  }
}
