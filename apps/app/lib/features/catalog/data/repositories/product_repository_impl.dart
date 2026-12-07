import '../../../../core/error/failure.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_firestore_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._ds);
  final ProductFirestoreDataSource _ds;

  @override
  Future<Result<List<Product>>> getActiveProducts({String? categoryId, int limit = 40}) =>
      guard(() => _ds.fetchActive(categoryId: categoryId, limit: limit));

  @override
  Future<Result<Product>> getBySlug(String slug) async {
    final r = await guard(() => _ds.fetchBySlug(slug));
    return r.when(
      success: (p) => p == null ? const Err(NotFoundFailure('Produto não encontrado.')) : Success(p),
      failure: Err.new,
    );
  }

  @override
  Future<Result<Product>> getById(String id) async {
    final r = await guard(() => _ds.fetchById(id));
    return r.when(
      success: (p) => p == null ? const Err(NotFoundFailure('Produto não encontrado.')) : Success(p),
      failure: Err.new,
    );
  }

  @override
  Future<Result<List<Category>>> getCategories() => guard(_ds.fetchCategories);

  @override
  Stream<List<Product>> watchAll() => _ds.watchAll();

  @override
  Future<Result<String>> save(Product product, {List<NewImage> newImages = const []}) =>
      guard(() => _ds.save(product, newImages));

  @override
  Future<Result<void>> setStock(String productId, int stock) => guard(() => _ds.setStock(productId, stock));
}
