import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/error/guard.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/money.dart';
import '../domain/customization.dart';

class CustomizationRepositoryImpl implements CustomizationRepository {
  const CustomizationRepositoryImpl(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(FirestorePaths.customizationOptions);

  @override
  Stream<List<CustomizationOption>> watch({bool onlyActive = true}) {
    Query<Map<String, dynamic>> q = _col;
    if (onlyActive) q = q.where('active', isEqualTo: true);
    return q.snapshots().map((s) {
      final list = s.docs.map(_fromDoc).toList()..sort((a, b) => a.order.compareTo(b.order));
      return list;
    });
  }

  @override
  Future<Result<void>> save(CustomizationOption o) => guard(() async {
        final ref = o.id.isEmpty ? _col.doc() : _col.doc(o.id);
        await ref.set({
          'type': o.type.wire,
          'name': o.name,
          'hex': o.hex,
          'priceDeltaCents': o.priceDelta.cents,
          'active': o.active,
          'order': o.order,
        }, SetOptions(merge: true));
      });

  @override
  Future<Result<void>> setActive(String id, bool active) => guard(() => _col.doc(id).update({'active': active}));

  CustomizationOption _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return CustomizationOption(
      id: d.id,
      type: OptionType.fromWire(m['type'] as String?),
      name: m['name'] as String,
      hex: m['hex'] as String?,
      priceDelta: Money((m['priceDeltaCents'] as int?) ?? 0),
      active: (m['active'] as bool?) ?? true,
      order: (m['order'] as int?) ?? 0,
    );
  }
}
