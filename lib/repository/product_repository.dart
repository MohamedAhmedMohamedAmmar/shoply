import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/app_config.dart';
import '../model/banner_model.dart';
import '../model/category.dart';
import '../model/coupon.dart';
import '../model/product.dart';
import '../model/review.dart';
import 'product_cursor.dart';
import 'product_filters.dart';
import 'product_page.dart';
import 'product_sort.dart';

class ProductRepository {
  ProductRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  AppConfig? _config;

  /// Largest single image, before Base64 expansion, accepted by
  /// [encodeProductImage].
  static const int maxProductImageBytes = 95 * 1024;

  /// Largest combined Base64 image payload stored on one product document.
  static const int maxProductImagesBytes = 128 * 1024;

  static const Set<String> _imageContentTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('products');

  Future<ProductPage> list({
    ProductFilters filters = const ProductFilters(),
    ProductCursor? after,
  }) async {
    if (![10, 20, 50].contains(filters.pageSize)) {
      throw ArgumentError.value(filters.pageSize, 'pageSize');
    }
    Query<Map<String, dynamic>> query = _products;
    if (!filters.includeInactive) {
      query = query.where('isActive', isEqualTo: true);
    }
    if (filters.categoryId != null) {
      query = query.where('categoryId', isEqualTo: filters.categoryId);
    }
    if (filters.color != null) {
      query = query.where('colors', arrayContains: filters.color);
    }
    final search = filters.search.trim().toLowerCase();
    if (search.isNotEmpty) {
      query = query
          .where('nameLower', isGreaterThanOrEqualTo: search)
          .where('nameLower', isLessThanOrEqualTo: '$search\uf8ff')
          .orderBy('nameLower');
    } else {
      final (field, descending) = switch (filters.sort) {
        ProductSort.newest => ('createdAt', true),
        ProductSort.priceLow => ('price', false),
        ProductSort.priceHigh => ('price', true),
        ProductSort.topRated => ('ratingAvg', true),
        ProductSort.mostReviewed => ('ratingCount', true),
      };
      query = query.orderBy(field, descending: descending);
    }
    final matches =
        <
          ({Product product, DocumentSnapshot<Map<String, dynamic>> snapshot})
        >[];
    var scanCursor = after?.snapshot;
    var exhausted = false;
    while (matches.length <= filters.pageSize && !exhausted) {
      var pageQuery = query.limit(filters.pageSize);
      if (scanCursor != null) {
        pageQuery = pageQuery.startAfterDocument(scanCursor);
      }
      final result = await pageQuery.get();
      if (result.docs.isEmpty) {
        exhausted = true;
        break;
      }
      for (final document in result.docs) {
        scanCursor = document;
        final product = Product.fromFirestore(document);
        if ((filters.minPrice == null || product.price >= filters.minPrice!) &&
            (filters.maxPrice == null || product.price <= filters.maxPrice!) &&
            (filters.minRating == null ||
                product.ratingAvg >= filters.minRating!)) {
          matches.add((product: product, snapshot: document));
          if (matches.length > filters.pageSize) break;
        }
      }
      if (result.docs.length < filters.pageSize) exhausted = true;
    }
    final hasMore = matches.length > filters.pageSize;
    final returned = matches.take(filters.pageSize).toList();
    return ProductPage(
      products: returned.map((match) => match.product).toList(),
      cursor: returned.isEmpty ? null : ProductCursor(returned.last.snapshot),
      hasMore: hasMore,
    );
  }

  Future<Product?> getById(String id) async {
    final snapshot = await _products.doc(id).get();
    return snapshot.exists ? Product.fromFirestore(snapshot) : null;
  }

  Future<List<Category>> categories() async {
    final snapshot = await _firestore
        .collection('categories')
        .orderBy('order')
        .get();
    return snapshot.docs.map(Category.fromFirestore).toList();
  }

  Future<List<BannerModel>> banners({bool activeOnly = true}) async {
    Query<Map<String, dynamic>> query = _firestore.collection('banners');
    if (activeOnly) query = query.where('active', isEqualTo: true);
    final snapshot = await query.get();
    return snapshot.docs.map(BannerModel.fromFirestore).toList();
  }

  Future<AppConfig> appConfig({bool forceRefresh = false}) async {
    if (!forceRefresh && _config != null) return _config!;
    final snapshot = await _firestore.collection('config').doc('app').get();
    return _config = AppConfig.fromMap(snapshot.data() ?? const {});
  }

  Future<void> saveConfig(AppConfig config) async {
    if (!config.isValid) throw ArgumentError('App configuration is invalid.');
    await _firestore.collection('config').doc('app').set(config.toMap());
    _config = config;
  }

  Future<void> saveProduct(Product product, {bool create = false}) async {
    validateProductImages(product.images);
    final ref = _products.doc(product.id);
    final data = product.toFirestore();
    if (create && product.createdAt == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    await ref.set(data, SetOptions(merge: !create));
  }

  Future<void> disableProduct(String id) =>
      _products.doc(id).update({'isActive': false});

  /// Converts local image bytes into a Base64 data URI for
  /// `products/{productId}.images`. Does not upload or write to Firebase.
  static String encodeProductImage({
    required Uint8List bytes,
    required String contentType,
  }) {
    if (!_imageContentTypes.contains(contentType)) {
      throw ArgumentError.value(contentType, 'contentType');
    }
    if (bytes.isEmpty) {
      throw ArgumentError('Image data is empty.');
    }
    if (bytes.length > maxProductImageBytes) {
      throw ArgumentError(
        'Image must be at most ${maxProductImageBytes ~/ 1024} KiB.',
      );
    }
    return 'data:$contentType;base64,${base64Encode(bytes)}';
  }

  /// Rejects malformed Base64 image data and products whose combined embedded
  /// images exceed [maxProductImagesBytes]. HTTP(S) URLs are ignored.
  static void validateProductImages(Iterable<String> images) {
    var total = 0;
    for (final image in images) {
      if (!image.startsWith('data:')) continue;
      final separator = image.indexOf(',');
      if (separator < 0) {
        throw ArgumentError('Image data URI is malformed.');
      }
      try {
        base64Decode(image.substring(separator + 1));
      } on FormatException {
        throw ArgumentError('Image data URI contains invalid Base64.');
      }
      total += image.length;
      if (total > maxProductImagesBytes) {
        throw ArgumentError(
          'Embedded product images exceed '
          '${maxProductImagesBytes ~/ 1024} KiB.',
        );
      }
    }
  }

  Future<List<Review>> reviews(String productId) async {
    final snapshot = await _products.doc(productId).collection('reviews').get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final createdAt = data['createdAt'];
      return Review(
        userId: data['userId'] as String? ?? doc.id,
        userName: data['userName'] as String? ?? '',
        rating: (data['rating'] as num?)?.toInt() ?? 0,
        text: data['text'] as String? ?? '',
        orderId: data['orderId'] as String? ?? '',
        createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      );
    }).toList();
  }

  Future<void> recalculateRatings(String productId) async {
    final productRef = _products.doc(productId);
    final reviewsSnapshot = await productRef.collection('reviews').get();
    final sum = reviewsSnapshot.docs.fold<double>(
      0,
      (previous, doc) =>
          previous + ((doc.data()['rating'] as num?)?.toDouble() ?? 0),
    );
    final count = reviewsSnapshot.docs.length;
    await productRef.update({
      'ratingSum': sum,
      'ratingCount': count,
      'ratingAvg': count == 0 ? 0 : sum / count,
    });
  }

  Future<void> saveBanner(String id, BannerModel banner) =>
      _firestore.collection('banners').doc(id).set(banner.toMap());

  Future<void> saveCoupon(Coupon coupon) =>
      _firestore.collection('coupons').doc(coupon.code).set(coupon.toMap());

  Future<List<Coupon>> adminCoupons() async {
    final snapshot = await _firestore.collection('coupons').get();
    return snapshot.docs.map(Coupon.fromFirestore).toList();
  }

  Future<int> redemptionCount(String code) async {
    final result = await _firestore
        .collection('coupons')
        .doc(code)
        .collection('redemptions')
        .get();
    return result.docs.length;
  }
}
