import 'package:avesso_croche/features/custom_orders/domain/entities/custom_request_status.dart';
import 'package:avesso_croche/features/orders/domain/entities/order_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderStatus', () {
    test('fluxo feliz', () {
      expect(OrderStatus.pendingPayment.canTransitionTo(OrderStatus.paid), isTrue);
      expect(OrderStatus.paid.canTransitionTo(OrderStatus.preparing), isTrue);
      expect(OrderStatus.shipped.canTransitionTo(OrderStatus.delivered), isTrue);
    });
    test('bloqueia saltos e estados finais', () {
      expect(OrderStatus.pendingPayment.canTransitionTo(OrderStatus.shipped), isFalse);
      expect(OrderStatus.cancelled.canTransitionTo(OrderStatus.paid), isFalse);
      expect(OrderStatus.paid.customerCanCancel, isFalse);
    });
  });

  test('encomenda: orçamento só após análise', () {
    expect(CustomRequestStatus.newRequest.canTransitionTo(CustomRequestStatus.quoted), isFalse);
    expect(CustomRequestStatus.inReview.canTransitionTo(CustomRequestStatus.quoted), isTrue);
  });
}
