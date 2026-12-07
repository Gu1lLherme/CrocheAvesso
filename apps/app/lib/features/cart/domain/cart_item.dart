import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../catalog/domain/entities/product.dart';

class CartItem extends Equatable {
  const CartItem({required this.product, required this.qty});
  final Product product;
  final int qty;

  Money get subtotal => product.price * qty;

  /// Limite de unidades: estoque (se controlado) ou 20.
  int get maxQty => product.trackStock ? product.stock : 20;

  CartItem copyWith({int? qty}) => CartItem(product: product, qty: qty ?? this.qty);

  @override
  List<Object?> get props => [product, qty];
}
