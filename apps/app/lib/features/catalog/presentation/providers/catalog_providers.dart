import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/result.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../data/datasources/product_firestore_datasource.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../../domain/usecases/get_active_products.dart';

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepositoryImpl(
    ProductFirestoreDataSource(ref.watch(firestoreProvider), ref.watch(storageProvider)),
  ),
);

final getActiveProductsProvider = Provider(
  (ref) => GetActiveProducts(ref.watch(productRepositoryProvider)),
);

T _unwrap<T>(Result<T> r) => switch (r) {
      Success(:final value) => value,
      Err(:final failure) => throw failure,
    };

/// Categoria selecionada no catálogo (null = todas).
class SelectedCategory extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? id) => state = id;
}

final selectedCategoryProvider = NotifierProvider<SelectedCategory, String?>(SelectedCategory.new);

/// Texto de busca do catálogo (filtro local sobre a página carregada).
class CatalogSearch extends Notifier<String> {
  @override
  String build() => '';
  void update(String v) => state = v;
}

final catalogSearchProvider = NotifierProvider<CatalogSearch, String>(CatalogSearch.new);

final activeProductsProvider = FutureProvider.autoDispose<List<Product>>((ref) async {
  final category = ref.watch(selectedCategoryProvider);
  return _unwrap(await ref.watch(getActiveProductsProvider)(categoryId: category));
});

final categoriesProvider = FutureProvider.autoDispose<List<Category>>((ref) async =>
    _unwrap(await ref.watch(productRepositoryProvider).getCategories()));

final productBySlugProvider = FutureProvider.autoDispose.family<Product, String>((ref, slug) async =>
    _unwrap(await ref.watch(productRepositoryProvider).getBySlug(slug)));

final adminProductsProvider = StreamProvider.autoDispose<List<Product>>(
    (ref) => ref.watch(productRepositoryProvider).watchAll());

final adminProductProvider = FutureProvider.autoDispose.family<Product, String>((ref, id) async =>
    _unwrap(await ref.watch(productRepositoryProvider).getById(id)));
