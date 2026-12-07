import '../../../../core/error/result.dart';
import '../entities/product.dart';

abstract interface class ProductRepository {
  Future<Result<List<Product>>> getActiveProducts({String? categoryId, int limit});
  Future<Result<Product>> getBySlug(String slug);
  Future<Result<List<Category>>> getCategories();

  /// Backoffice: todos os produtos (inclusive inativos).
  Stream<List<Product>> watchAll();
  Future<Result<Product>> getById(String id);

  /// Cria (id vazio) ou atualiza. Retorna o id. Imagens novas são enviadas antes de gravar.
  Future<Result<String>> save(Product product, {List<NewImage> newImages = const []});
  Future<Result<void>> setStock(String productId, int stock);
}

/// Imagem escolhida no dispositivo, ainda não enviada ao Storage.
class NewImage {
  const NewImage({required this.name, required this.bytes, required this.contentType});
  final String name;
  final List<int> bytes;
  final String contentType;
}
