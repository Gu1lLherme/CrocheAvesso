import 'package:avesso_croche/core/utils/money.dart';
import 'package:avesso_croche/features/cart/presentation/providers/cart_controller.dart';
import 'package:avesso_croche/features/catalog/domain/entities/product.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Product product({String id = 'p1', int stock = 2, bool track = true, int cents = 1000}) => Product(
      id: id, name: 'Cesto', slug: 'cesto', description: '', categoryId: '', price: Money(cents),
      images: const [], trackStock: track, stock: stock, customizable: false, featured: false,
    );

void main() {
  test('soma quantidades e respeita o estoque', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final cart = c.read(cartProvider.notifier);

    expect(cart.add(product()), isTrue);
    expect(cart.add(product()), isTrue);
    expect(cart.add(product()), isFalse); // estoque 2
    expect(c.read(cartCountProvider), 2);
    expect(c.read(cartSubtotalProvider), const Money(2000));
  });

  test('sem estoque não entra; sob demanda usa limite 20', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final cart = c.read(cartProvider.notifier);
    expect(cart.add(product(stock: 0)), isFalse);
    expect(c.read(cartProvider), isEmpty);
    expect(cart.add(product(track: false), qty: 50), isTrue);
    expect(c.read(cartCountProvider), 20);
  });

  test('setQty 0 remove; clear esvazia', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final cart = c.read(cartProvider.notifier);
    cart.add(product());
    cart.setQty('p1', 0);
    expect(c.read(cartProvider), isEmpty);
    cart.add(product());
    cart.clear();
    expect(c.read(cartCountProvider), 0);
  });
}
