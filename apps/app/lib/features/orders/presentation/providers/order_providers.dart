import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/order_repository_impl.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/repositories/order_repository.dart';

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepositoryImpl(ref.watch(firestoreProvider), ref.watch(functionsProvider)),
);

final myOrdersProvider = StreamProvider.autoDispose<List<Order>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(orderRepositoryProvider).watchMine(uid);
});

final orderProvider = StreamProvider.autoDispose.family<Order?, String>(
  (ref, id) => ref.watch(orderRepositoryProvider).watch(id),
);

final pixPaymentProvider = StreamProvider.autoDispose.family<PixPayment?, String>((ref, orderId) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(orderRepositoryProvider).watchPixPayment(orderId: orderId, uid: uid);
});

/// Filtro de status do painel (null = todos).
class OrderStatusFilter extends Notifier<OrderStatus?> {
  @override
  OrderStatus? build() => null;
  void set(OrderStatus? s) => state = s;
}

final orderStatusFilterProvider = NotifierProvider<OrderStatusFilter, OrderStatus?>(OrderStatusFilter.new);

final adminOrdersProvider = StreamProvider.autoDispose<List<Order>>((ref) {
  final status = ref.watch(orderStatusFilterProvider);
  return ref.watch(orderRepositoryProvider).watchAll(status: status);
});
