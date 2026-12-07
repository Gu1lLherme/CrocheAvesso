import '../../../../core/error/result.dart';
import '../entities/product.dart';

abstract interface class ProductRepository {
  Future<Result<List<Product>>> getActiveProducts({String? categoryId, int limit});
  Future<Result<Product>> getBySlug(String slug);
}
