import 'package:cloud_firestore/cloud_firestore.dart';

import 'date_from_value.dart';
import 'money.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.nameLower,
    required this.description,
    required this.price,
    required this.categoryId,
    required this.images,
    required this.colors,
    required this.stock,
    required this.ratingSum,
    required this.ratingCount,
    required this.ratingAvg,
    required this.isActive,
    this.oldPrice,
    this.discountPercent = 0,
    this.keywords = const [],
    this.createdAt,
  });

  final String id;
  final String name;
  final String nameLower;
  final String description;
  final double price;
  final double? oldPrice;
  final double discountPercent;
  final String categoryId;
  final List<String> images;
  final List<String> colors;
  final int stock;
  final double ratingSum;
  final int ratingCount;
  final double ratingAvg;
  final bool isActive;
  final List<String> keywords;
  final DateTime? createdAt;

  factory Product.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final ratingCount = (data['ratingCount'] as num?)?.toInt() ?? 0;
    final ratingAvg = (data['ratingAvg'] as num?)?.toDouble() ?? 0;
    final rawImages = List<String>.from(data['images'] as List? ?? const [])
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList();
    final fallbackImage =
        (data['image'] as String? ?? data['imageUrl'] as String? ?? '').trim();
    final images = rawImages.isNotEmpty
        ? rawImages
        : (fallbackImage.isNotEmpty ? [fallbackImage] : const <String>[]);
    return Product(
      id: snapshot.id,
      name: data['name'] as String? ?? '',
      nameLower:
          data['nameLower'] as String? ??
          (data['name'] as String? ?? '').toLowerCase(),
      description: data['description'] as String? ?? '',
      price: money((data['price'] as num?)?.toDouble() ?? 0),
      oldPrice: (data['oldPrice'] as num?)?.toDouble(),
      discountPercent: (data['discountPercent'] as num?)?.toDouble() ?? 0,
      categoryId: data['categoryId'] as String? ?? '',
      images: images,
      colors: List<String>.from(data['colors'] as List? ?? const []),
      stock: (data['stock'] as num?)?.toInt() ?? 0,
      ratingSum:
          (data['ratingSum'] as num?)?.toDouble() ?? ratingAvg * ratingCount,
      ratingCount: ratingCount,
      ratingAvg: ratingAvg,
      isActive: data['isActive'] as bool? ?? false,
      keywords: List<String>.from(data['keywords'] as List? ?? const []),
      createdAt: dateFromValue(data['createdAt']),
    );
  }

  Map<String, Object?> toFirestore() => {
    'name': name.trim(),
    'nameLower': name.trim().toLowerCase(),
    'description': description.trim(),
    'price': money(price),
    if (oldPrice != null) 'oldPrice': money(oldPrice!),
    'discountPercent': discountPercent,
    'categoryId': categoryId,
    'images': images,
    'colors': colors,
    'stock': stock,
    'ratingSum': ratingSum,
    'ratingCount': ratingCount,
    'ratingAvg': ratingAvg,
    'isActive': isActive,
    'keywords': keywords,
    if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
  };
}
