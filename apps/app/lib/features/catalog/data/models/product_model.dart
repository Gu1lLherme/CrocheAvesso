import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/money.dart';
import '../../domain/entities/product.dart';

/// DTO Firestore ⇄ entidade. Único lugar que conhece os nomes dos campos.
abstract final class ProductModel {
  static Product fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final compareAt = d['compareAtCents'] as int?;
    return Product(
      id: doc.id,
      name: d['name'] as String,
      slug: d['slug'] as String,
      description: (d['description'] as String?) ?? '',
      categoryId: (d['categoryId'] as String?) ?? '',
      price: Money(d['priceCents'] as int),
      compareAt: compareAt == null ? null : Money(compareAt),
      images: List<String>.from(d['images'] as List? ?? const []),
      trackStock: (d['trackStock'] as bool?) ?? true,
      stock: (d['stock'] as int?) ?? 0,
      customizable: (d['customizable'] as bool?) ?? false,
      featured: (d['featured'] as bool?) ?? false,
    );
  }
}
