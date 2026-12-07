import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../../core/constants/firestore_paths.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../models/product_model.dart';

class ProductFirestoreDataSource {
  const ProductFirestoreDataSource(this._db, this._storage);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(FirestorePaths.products);

  Future<List<Product>> fetchActive({String? categoryId, required int limit}) async {
    Query<Map<String, dynamic>> q = _col.where('active', isEqualTo: true);
    if (categoryId != null) q = q.where('categoryId', isEqualTo: categoryId);
    final snap = await q.orderBy('createdAt', descending: true).limit(limit).get();
    return snap.docs.map(ProductModel.fromDoc).toList();
  }

  Future<Product?> fetchBySlug(String slug) async {
    final snap = await _col.where('active', isEqualTo: true).where('slug', isEqualTo: slug).limit(1).get();
    return snap.docs.isEmpty ? null : ProductModel.fromDoc(snap.docs.first);
  }

  Future<Product?> fetchById(String id) async {
    final doc = await _col.doc(id).get();
    return doc.exists ? ProductModel.fromDoc(doc) : null;
  }

  Future<List<Category>> fetchCategories() async {
    final snap = await _db
        .collection(FirestorePaths.categories)
        .where('active', isEqualTo: true)
        .orderBy('order')
        .get();
    return snap.docs.map((d) => Category(id: d.id, name: d['name'] as String)).toList();
  }

  Stream<List<Product>> watchAll() => _col
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(ProductModel.fromDoc).toList());

  Future<String> save(Product p, List<NewImage> newImages) async {
    final isNew = p.id.isEmpty;
    final ref = isNew ? _col.doc() : _col.doc(p.id);

    final dup = await _col.where('slug', isEqualTo: p.slug).limit(2).get();
    if (dup.docs.any((d) => d.id != ref.id)) {
      throw const ValidationFailure('Já existe um produto com esse nome (slug duplicado).');
    }

    final urls = [...p.images];
    for (final img in newImages) {
      final file = _storage
          .ref('products/${ref.id}/${DateTime.now().microsecondsSinceEpoch}_${img.name}');
      await file.putData(
        img.bytes is Uint8List ? img.bytes as Uint8List : Uint8List.fromList(img.bytes),
        SettableMetadata(contentType: img.contentType),
      );
      urls.add(await file.getDownloadURL());
    }

    final data = ProductModel.toMap(Product(
      id: ref.id, name: p.name, slug: p.slug, description: p.description, categoryId: p.categoryId,
      price: p.price, compareAt: p.compareAt, images: urls, trackStock: p.trackStock, stock: p.stock,
      customizable: p.customizable, featured: p.featured, active: p.active, leadTimeDays: p.leadTimeDays,
    ));
    if (isNew) data['createdAt'] = FieldValue.serverTimestamp();
    await ref.set(data, SetOptions(merge: true));
    return ref.id;
  }

  Future<void> setStock(String id, int stock) =>
      _col.doc(id).update({'stock': stock, 'updatedAt': FieldValue.serverTimestamp()});
}
