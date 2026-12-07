import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_firestore_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._dataSource);
  final ProductFirestoreDataSource _dataSource;

  @override
  Future<Result<List<Product>>> getActiveProducts({
    String? categoryId,
    int limit = 20,
  }) =>
      _guard(() => _dataSource.fetchActive(categoryId: categoryId, limit: limit));

  @override
  Future<Result<Product>> getBySlug(String slug) async {
    final result = await _guard(() => _dataSource.fetchBySlug(slug));
    return result.when(
      success: (p) => p == null ? const Err(NotFoundFailure()) : Success(p),
      failure: Err.new,
    );
  }

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } on FirebaseException catch (e) {
      return Err(switch (e.code) {
        'permission-denied' => const PermissionFailure(),
        'unavailable' => const NetworkFailure(),
        _ => UnexpectedFailure(e.message ?? 'Erro inesperado.'),
      });
    }
  }
}
