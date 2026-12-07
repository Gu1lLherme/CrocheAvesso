import '../../../../core/error/result.dart';
import '../../../checkout/domain/checkout_request.dart';
import '../entities/order.dart';
import '../entities/order_status.dart';

abstract interface class OrderRepository {
  // Cliente
  Stream<List<Order>> watchMine(String uid);
  Stream<Order?> watch(String orderId);
  Stream<PixPayment?> watchPixPayment({required String orderId, required String uid});
  Future<Result<String>> createOrder(CheckoutRequest request);
  Future<Result<void>> createPixPayment(String orderId);
  Future<Result<void>> cancel(String orderId);

  // Backoffice
  Stream<List<Order>> watchAll({OrderStatus? status});
  Future<Result<void>> updateStatus(String orderId, OrderStatus status, {String? trackingCode});
}
