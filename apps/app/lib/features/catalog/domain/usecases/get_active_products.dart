import '../../../../core/error/result.dart';
import '../entities/product.dart';
import '../repositories/product_repository.dart';

class GetActiveProducts {
  const GetActiveProducts(this._repository);
  final ProductRepository _repository;

  Future<Result<List<Product>>> call({String? categoryId, int limit = 20}) =>
      _repository.getActiveProducts(categoryId: categoryId, limit: limit);
}
