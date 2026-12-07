import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firestore_paths.dart';
import '../../domain/entities/product.dart';
import '../models/product_model.dart';

class ProductFirestoreDataSource {
  const ProductFirestoreDataSource(this._db);
  final FirebaseFirestore _db;

  Future<List<Product>> fetchActive({String? categoryId, required int limit}) async {
    Query<Map<String, dynamic>> q = _db
        .collection(FirestorePaths.products)
        .where('active', isEqualTo: true);
    if (categoryId != null) q = q.where('categoryId', isEqualTo: categoryId);
    final snap = await q.orderBy('createdAt', descending: true).limit(limit).get();
    return snap.docs.map(ProductModel.fromDoc).toList();
  }

  Future<Product?> fetchBySlug(String slug) async {
    final snap = await _db
        .collection(FirestorePaths.products)
        .where('active', isEqualTo: true)
        .where('slug', isEqualTo: slug)
        .limit(1)
        .get();
    return snap.docs.isEmpty ? null : ProductModel.fromDoc(snap.docs.first);
  }
}
