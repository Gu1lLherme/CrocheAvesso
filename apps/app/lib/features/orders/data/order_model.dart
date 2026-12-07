import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../../core/utils/money.dart';
import '../domain/entities/order.dart';
import '../domain/entities/order_status.dart';

abstract final class OrderModel {
  static Order fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final address = d['shipping']?['address'] as Map<String, dynamic>?;
    return Order(
      id: doc.id,
      number: (d['number'] as int?) ?? 0,
      userId: d['userId'] as String,
      status: OrderStatus.fromWire(d['status'] as String?),
      type: (d['type'] as String?) ?? 'stock',
      items: [
        for (final i in (d['items'] as List? ?? const []).cast<Map<String, dynamic>>())
          OrderItem(
            name: i['name'] as String,
            unit: Money(i['unitCents'] as int),
            qty: i['qty'] as int,
            imageUrl: i['imageUrl'] as String?,
          ),
      ],
      subtotal: Money((d['subtotalCents'] as int?) ?? 0),
      shipping: Money((d['shippingCents'] as int?) ?? 0),
      total: Money((d['totalCents'] as int?) ?? 0),
      paid: Money((d['paidCents'] as int?) ?? 0),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      shippingMethod: (d['shipping']?['method'] as String?) ?? 'delivery',
      trackingCode: d['shipping']?['trackingCode'] as String?,
      payerName: d['payerSnapshot']?['name'] as String?,
      customRequestId: d['customRequestId'] as String?,
      addressSummary: address == null
          ? null
          : '${address['street']}, ${address['number']} · ${address['district']}, ${address['city']}/${address['state']}',
    );
  }

  static PixPayment paymentFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final pix = d['pix'] as Map<String, dynamic>?;
    return PixPayment(
      id: doc.id,
      status: (d['status'] as String?) ?? 'pending',
      amount: Money((d['amountCents'] as int?) ?? 0),
      qrCode: pix?['qrCode'] as String?,
      qrCodeBase64: pix?['qrCodeBase64'] as String?,
      expiresAt: (pix?['expiresAt'] as Timestamp?)?.toDate(),
    );
  }
}
