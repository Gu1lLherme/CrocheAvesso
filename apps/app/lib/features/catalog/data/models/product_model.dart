import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/utils/text.dart';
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
      active: (d['active'] as bool?) ?? true,
      leadTimeDays: (d['leadTimeDays'] as int?) ?? 0,
    );
  }

  static Map<String, dynamic> toMap(Product p) => {
        'name': p.name,
        'slug': p.slug,
        'description': p.description,
        'categoryId': p.categoryId,
        'priceCents': p.price.cents,
        'compareAtCents': p.compareAt?.cents,
        'images': p.images,
        'trackStock': p.trackStock,
        'stock': p.stock,
        'customizable': p.customizable,
        'featured': p.featured,
        'active': p.active,
        'leadTimeDays': p.leadTimeDays,
        'searchTokens': searchTokens(p.name),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
