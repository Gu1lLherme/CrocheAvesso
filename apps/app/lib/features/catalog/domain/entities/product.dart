import 'package:equatable/equatable.dart';

import '../../../../core/utils/money.dart';

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.categoryId,
    required this.price,
    required this.images,
    required this.trackStock,
    required this.stock,
    required this.customizable,
    required this.featured,
    this.active = true,
    this.leadTimeDays = 0,
    this.compareAt,
  });

  final String id;
  final String name;
  final String slug;
  final String description;
  final String categoryId;
  final Money price;
  final Money? compareAt;
  final List<String> images;
  final bool trackStock;
  final int stock;
  final bool customizable;
  final bool featured;
  final bool active;
  final int leadTimeDays;

  String? get cover => images.isEmpty ? null : images.first;
  bool get isAvailable => !trackStock || stock > 0;
  bool get isOnSale => compareAt != null && compareAt! > price;

  @override
  List<Object?> get props => [id, name, slug, price, compareAt, stock, trackStock, active, images];
}

class Category extends Equatable {
  const Category({required this.id, required this.name});
  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
