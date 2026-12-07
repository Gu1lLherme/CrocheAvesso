import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/error/guard.dart';
import '../../../core/error/result.dart';
import '../../custom_orders/domain/entities/custom_request_status.dart';
import '../../orders/domain/entities/order_status.dart';
import '../domain/dashboard_stats.dart';

class DashboardRepository {
  const DashboardRepository(this._db);
  final FirebaseFirestore _db;

  static const lowStockLimit = 3;

  Future<int> _count(Query<Map<String, dynamic>> q) async => (await q.count().get()).count ?? 0;

  Future<Result<DashboardStats>> load() => guard(() async {
        final orders = _db.collection(FirestorePaths.orders);
        final requests = _db.collection(FirestorePaths.customRequests);
        final products = _db.collection(FirestorePaths.products);
        final r = await Future.wait([
          _count(orders.where('status', isEqualTo: OrderStatus.paid.wire)),
          _count(orders.where('status', isEqualTo: OrderStatus.pendingPayment.wire)),
          _count(requests.where('status', isEqualTo: CustomRequestStatus.newRequest.wire)),
          _count(products.where('trackStock', isEqualTo: true).where('stock', isLessThanOrEqualTo: lowStockLimit)),
        ]);
        return DashboardStats(
          ordersToPrepare: r[0],
          ordersAwaitingPayment: r[1],
          requestsToQuote: r[2],
          lowStock: r[3],
        );
      });
}
