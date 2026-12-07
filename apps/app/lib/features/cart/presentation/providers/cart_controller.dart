import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/money.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../domain/cart_item.dart';

/// Carrinho em memória (preço é sempre recalculado no servidor ao criar o pedido).
class CartController extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => const [];

  /// Retorna false se o limite de estoque foi atingido.
  bool add(Product product, {int qty = 1}) {
    final i = state.indexWhere((c) => c.product.id == product.id);
    if (i < 0) {
      final item = CartItem(product: product, qty: 1);
      if (item.maxQty < 1) return false;
      state = [...state, item.copyWith(qty: qty.clamp(1, item.maxQty))];
      return true;
    }
    final current = state[i];
    final wanted = current.qty + qty;
    final next = wanted.clamp(1, current.maxQty);
    state = [...state]..[i] = current.copyWith(qty: next);
    return wanted <= current.maxQty;
  }

  void setQty(String productId, int qty) {
    if (qty <= 0) return remove(productId);
    state = [
      for (final c in state) c.product.id == productId ? c.copyWith(qty: qty.clamp(1, c.maxQty)) : c,
    ];
  }

  void remove(String productId) => state = state.where((c) => c.product.id != productId).toList();

  void clear() => state = const [];
}

final cartProvider = NotifierProvider<CartController, List<CartItem>>(CartController.new);

final cartCountProvider = Provider<int>((ref) => ref.watch(cartProvider).fold(0, (n, c) => n + c.qty));

final cartSubtotalProvider = Provider<Money>(
  (ref) => ref.watch(cartProvider).fold(const Money.zero(), (sum, c) => sum + c.subtotal),
);
