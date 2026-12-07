import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/error/guard.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/money.dart';
import '../domain/checkout_request.dart';

class ShippingConfigRepository {
  const ShippingConfigRepository(this._db);
  final FirebaseFirestore _db;

  /// Lê `settings/public`. Sem o documento, só retirada fica disponível.
  Future<Result<ShippingConfig>> load() => guard(() async {
        final doc = await _db.collection(FirestorePaths.settings).doc('public').get();
        final d = doc.data();
        if (d == null) return const ShippingConfig();
        final free = d['freeShippingOverCents'] as int?;
        return ShippingConfig(
          pickupEnabled: (d['pickup']?['enabled'] as bool?) ?? true,
          pickupAddress: d['pickup']?['address'] as String?,
          freeOver: free == null ? null : Money(free),
          rates: [
            for (final r in (d['shippingRates'] as List? ?? const []).cast<Map<String, dynamic>>())
              (
                label: r['label'] as String,
                ufs: List<String>.from(r['regionUF'] as List? ?? const []),
                price: Money(r['priceCents'] as int),
                days: (r['estimatedDays'] as int?) ?? 0,
              ),
          ],
        );
      });
}
