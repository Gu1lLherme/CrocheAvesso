import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:cloud_functions/cloud_functions.dart' hide Result;

import '../../../core/constants/firestore_paths.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/guard.dart';
import '../../../core/error/result.dart';
import '../../checkout/domain/checkout_request.dart';
import '../domain/entities/order.dart';
import '../domain/entities/order_status.dart';
import '../domain/repositories/order_repository.dart';
import 'order_model.dart';

class OrderRepositoryImpl implements OrderRepository {
  const OrderRepositoryImpl(this._db, this._fn);
  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  CollectionReference<Map<String, dynamic>> get _orders => _db.collection(FirestorePaths.orders);

  @override
  Stream<List<Order>> watchMine(String uid) => _orders
      .where('userId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(OrderModel.fromDoc).toList());

  @override
  Stream<Order?> watch(String orderId) =>
      _orders.doc(orderId).snapshots().map((d) => d.exists ? OrderModel.fromDoc(d) : null);

  @override
  Stream<PixPayment?> watchPixPayment({required String orderId, required String uid}) => _db
      .collection(FirestorePaths.payments)
      .where('orderId', isEqualTo: orderId)
      .where('userId', isEqualTo: uid)
      .snapshots()
      .map((s) {
        if (s.docs.isEmpty) return null;
        // Mais recente primeiro (pedido de encomenda tem sinal e saldo).
        final docs = [...s.docs]..sort((a, b) {
            final ta = (a.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 1 << 52;
            final tb = (b.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 1 << 52;
            return tb.compareTo(ta);
          });
        return OrderModel.paymentFromDoc(docs.first);
      });

  @override
  Future<Result<String>> createOrder(CheckoutRequest request) => guard(() async {
        final res = await _fn.httpsCallable('createOrder').call<Map<Object?, Object?>>(request.toMap());
        final id = res.data['orderId'] as String?;
        if (id == null) throw const UnexpectedFailure('Resposta inesperada do servidor.');
        return id;
      });

  @override
  Future<Result<void>> createPixPayment(String orderId) =>
      guard(() => _fn.httpsCallable('createPayment').call<void>({'orderId': orderId, 'method': 'pix'}));

  @override
  Future<Result<void>> cancel(String orderId) =>
      guard(() => _fn.httpsCallable('cancelOrder').call<void>({'orderId': orderId}));

  @override
  Stream<List<Order>> watchAll({OrderStatus? status}) {
    Query<Map<String, dynamic>> q = _orders;
    if (status != null) q = q.where('status', isEqualTo: status.wire);
    return q
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map(OrderModel.fromDoc).toList());
  }

  @override
  Future<Result<void>> updateStatus(String orderId, OrderStatus status, {String? trackingCode}) =>
      guard(() => _fn.httpsCallable('updateOrderStatus').call<void>({
            'orderId': orderId,
            'status': status.wire,
            if (trackingCode != null && trackingCode.isNotEmpty) 'trackingCode': trackingCode,
          }));
}
