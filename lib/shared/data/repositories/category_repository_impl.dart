import 'package:currencywise/shared/models/category_model.dart';
import 'package:currencywise/shared/repositories/category_repository.dart';
import 'package:currencywise/shared/data/datasources/category_local_data_source.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl({required this._dataSource});

  final CategoryLocalDataSource _dataSource;

  @override
  Future<List<CategoryModel>> getCategories() {
    return _dataSource.getCategories();
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) {
    return _dataSource.getCategoryById(id);
  }
}
