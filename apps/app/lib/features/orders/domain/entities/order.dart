import 'package:equatable/equatable.dart';

import '../../../../core/utils/money.dart';
import 'order_status.dart';

class OrderItem extends Equatable {
  const OrderItem({required this.name, required this.unit, required this.qty, this.imageUrl});
  final String name;
  final Money unit;
  final int qty;
  final String? imageUrl;

  Money get subtotal => unit * qty;

  @override
  List<Object?> get props => [name, unit, qty, imageUrl];
}

class Order extends Equatable {
  const Order({
    required this.id,
    required this.number,
    required this.userId,
    required this.status,
    required this.items,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.createdAt,
    this.type = 'stock',
    this.shippingMethod = 'delivery',
    this.trackingCode,
    this.payerName,
    this.addressSummary,
    this.customRequestId,
    this.paid = const Money.zero(),
  });

  final String id;
  final int number;
  final String userId;
  final OrderStatus status;
  final List<OrderItem> items;
  final Money subtotal;
  final Money shipping;
  final Money total;
  final DateTime? createdAt;
  final String type;
  final String shippingMethod;
  final String? trackingCode;
  final String? payerName;
  final String? addressSummary;
  final String? customRequestId;

  /// Soma dos pagamentos aprovados (definida só pelo servidor).
  final Money paid;

  bool get isPickup => shippingMethod == 'pickup';
  bool get isCustom => type == 'custom';

  /// Falta pagar o saldo de uma encomenda (sinal já pago, peça ainda não quitada).
  bool get hasBalanceDue =>
      isCustom &&
      total > paid &&
      paid.cents > 0 &&
      (status == OrderStatus.paid || status == OrderStatus.preparing || status == OrderStatus.readyForPickup);

  /// A tela de Pix deve cobrar algo agora (pedido novo ou saldo de encomenda).
  bool get awaitsPayment => status == OrderStatus.pendingPayment || hasBalanceDue;

  Money get balance => total - paid;

  @override
  List<Object?> get props => [id, status, total, paid, trackingCode];
}

/// Pagamento Pix gerado pelo servidor (Mercado Pago).
class PixPayment extends Equatable {
  const PixPayment({
    required this.id,
    required this.status,
    required this.amount,
    this.qrCode,
    this.qrCodeBase64,
    this.expiresAt,
  });

  final String id;
  final String status; // pending | approved | rejected | refunded | expired
  final Money amount;
  final String? qrCode; // copia-e-cola
  final String? qrCodeBase64;
  final DateTime? expiresAt;

  bool get isApproved => status == 'approved';

  @override
  List<Object?> get props => [id, status, qrCode];
}
