import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/result.dart';
import '../../data/datasources/product_firestore_datasource.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../../domain/usecases/get_active_products.dart';

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepositoryImpl(
    ProductFirestoreDataSource(FirebaseFirestore.instance),
  ),
);

final getActiveProductsProvider = Provider(
  (ref) => GetActiveProducts(ref.watch(productRepositoryProvider)),
);

/// Lista de produtos ativos; erros viram `AsyncError` com a mensagem da Failure.
final activeProductsProvider = FutureProvider.autoDispose<List<Product>>((ref) async {
  final result = await ref.watch(getActiveProductsProvider)();
  return switch (result) {
    Success(:final value) => value,
    Err(:final failure) => throw failure,
  };
});
