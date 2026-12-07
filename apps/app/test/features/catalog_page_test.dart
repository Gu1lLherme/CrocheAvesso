import 'package:avesso_croche/app/theme.dart';
import 'package:avesso_croche/core/error/result.dart';
import 'package:avesso_croche/core/utils/money.dart';
import 'package:avesso_croche/features/catalog/domain/entities/product.dart';
import 'package:avesso_croche/features/catalog/domain/repositories/product_repository.dart';
import 'package:avesso_croche/features/catalog/presentation/pages/catalog_page.dart';
import 'package:avesso_croche/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeProducts implements ProductRepository {
  FakeProducts(this.items);
  final List<Product> items;

  @override
  Future<Result<List<Product>>> getActiveProducts({String? categoryId, int limit = 40}) async => Success(items);
  @override
  Future<Result<List<Category>>> getCategories() async => const Success([Category(id: 'c1', name: 'Cestos')]);
  @override
  Future<Result<Product>> getBySlug(String slug) async => Success(items.first);
  @override
  Future<Result<Product>> getById(String id) async => Success(items.first);
  @override
  Stream<List<Product>> watchAll() => Stream.value(items);
  @override
  Future<Result<String>> save(Product product, {List<NewImage> newImages = const []}) async => const Success('id');
  @override
  Future<Result<void>> setStock(String productId, int stock) async => const Success(null);
}

Product p(String id, String name) => Product(
      id: id, name: name, slug: id, description: '', categoryId: 'c1', price: const Money(8900),
      images: const [], trackStock: true, stock: 3, customizable: false, featured: false,
    );

void main() {
  Widget app(List<Product> items) => ProviderScope(
        overrides: [productRepositoryProvider.overrideWithValue(FakeProducts(items))],
        child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: CatalogPage())),
      );

  testWidgets('lista produtos e filtra pela busca (sem acento)', (tester) async {
    await tester.pumpWidget(app([p('a', 'Cesto organizador'), p('b', 'Tapete mandala')]));
    await tester.pumpAndSettle();

    expect(find.text('Cesto organizador'), findsOneWidget);
    expect(find.text('Tapete mandala'), findsOneWidget);
    expect(find.text('Cestos'), findsOneWidget); // chip de categoria

    await tester.enterText(find.byType(TextField), 'MANDALA');
    await tester.pumpAndSettle();
    expect(find.text('Cesto organizador'), findsNothing);
    expect(find.text('Tapete mandala'), findsOneWidget);
  });

  testWidgets('estado vazio', (tester) async {
    await tester.pumpWidget(app([]));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum produto disponível ainda.'), findsOneWidget);
  });
}
