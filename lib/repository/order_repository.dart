import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../model/cart_item.dart';
import '../model/coupon.dart';
import '../model/money.dart';
import '../model/saved_address.dart';
import '../model/shop_order.dart';
import 'coupon_repository.dart';
import 'product_repository.dart';

class OrderRepository {
  OrderRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    ProductRepository? products,
    CouponRepository? coupons,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _products = products ?? ProductRepository(firestore: firestore),
       _coupons = coupons ?? CouponRepository(firestore: firestore, auth: auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final ProductRepository _products;
  final CouponRepository _coupons;
  static const statuses = [
    'placed',
    'packed',
    'shipped',
    'delivered',
    'cancelled',
  ];

  @visibleForTesting
  static bool productIdsMatchItems(
    List<CartItem> items,
    List<String> productIds,
  ) {
    if (items.length != productIds.length) return false;
    for (var index = 0; index < items.length; index++) {
      if (items[index].productId != productIds[index]) return false;
    }
    return true;
  }

  String _randomToken(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  String _randomKey() {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-';
    final random = Random.secure();
    return List.generate(32, (_) => chars[random.nextInt(chars.length)]).join();
  }

  Future<String> createOrder({
    required List<CartItem> items,
    required SavedAddress address,
    String? couponCode,
    String? idempotencyKey,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in before placing an order.');
    if (items.isEmpty || items.length > 30) {
      throw StateError('An order must contain between 1 and 30 items.');
    }
    if (items.any(
      (item) =>
          item.productId.trim().isEmpty ||
          item.qty < 1 ||
          item.price <= 0 ||
          !item.price.isFinite,
    )) {
      throw StateError('Order items contain invalid quantities or prices.');
    }
    if (address.label.trim().isEmpty ||
        address.label.length > 30 ||
        address.fullName.trim().length < 2 ||
        address.fullName.length > 60 ||
        address.phone.trim().length < 6 ||
        address.phone.length > 20 ||
        address.street.trim().length < 3 ||
        address.street.length > 120 ||
        address.city.trim().length < 2 ||
        address.city.length > 60 ||
        address.postalCode.length > 12) {
      throw StateError('Delivery address does not meet the required format.');
    }
    final subtotal = money(
      items.fold<double>(
        0,
        (accumulator, item) => accumulator + item.price * item.qty,
      ),
    );
    final config = await _products.appConfig();
    if (!config.isValid) {
      throw StateError('Shop configuration is invalid. Contact support.');
    }
    final shipping = subtotal >= config.shippingThreshold
        ? 0.0
        : money(config.shippingFee);
    Coupon? coupon;
    if (couponCode != null && couponCode.trim().isNotEmpty) {
      coupon = await _coupons.validate(couponCode, subtotal);
    }
    final discount = coupon?.discountFor(subtotal) ?? 0.0;
    final total = money(subtotal + shipping - discount);
    if (total <= 0 || total > config.maxCodTotal) {
      throw StateError('Order total is outside the allowed COD amount.');
    }
    final key = idempotencyKey ?? _randomKey();
    if (!RegExp(r'^[A-Za-z0-9-]{8,64}$').hasMatch(key)) {
      throw ArgumentError.value(key, 'idempotencyKey');
    }
    final orderId = '${user.uid}_$key';
    final reference = _firestore.collection('orders').doc(orderId);
    final batch = _firestore.batch();
    final now = DateTime.now();
    final itemList = items.map((item) => item.toMap()).toList();
    batch.set(reference, {
      'userId': user.uid,
      'number': 'SH-${_randomToken(8)}',
      'items': itemList,
      'productIds': items.map((item) => item.productId).toList(),
      'address': address.toMap(),
      'payment': {'method': 'cod', 'status': 'pending'},
      'subtotal': subtotal,
      'shipping': shipping,
      'discount': discount,
      if (coupon != null) 'couponCode': coupon.code,
      'total': total,
      'status': 'placed',
      'statusHistory': [
        {'status': 'placed', 'at': Timestamp.fromDate(now)},
      ],
      'createdAt': FieldValue.serverTimestamp(),
      'estimatedFrom': Timestamp.fromDate(
        now.add(Duration(days: config.deliveryDaysMin)),
      ),
      'estimatedTo': Timestamp.fromDate(
        now.add(Duration(days: config.deliveryDaysMax)),
      ),
    });
    if (coupon != null) {
      batch.set(
        _firestore
            .collection('coupons')
            .doc(coupon.code)
            .collection('redemptions')
            .doc(user.uid),
        {
          'userId': user.uid,
          'orderId': orderId,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    }
    await batch.commit();
    return orderId;
  }

  Stream<List<ShopOrder>> myOrders({String? status}) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    Query<Map<String, dynamic>> query = _firestore
        .collection('orders')
        .where('userId', isEqualTo: uid);
    if (status != null) query = query.where('status', isEqualTo: status);
    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(ShopOrder.fromFirestore).toList());
  }

  Stream<List<ShopOrder>> allOrders({String? status}) {
    Query<Map<String, dynamic>> query = _firestore.collection('orders');
    if (status != null) query = query.where('status', isEqualTo: status);
    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(ShopOrder.fromFirestore).toList());
  }

  Future<ShopOrder?> orderById(String id) async {
    final snapshot = await _firestore.collection('orders').doc(id).get();
    return snapshot.exists ? ShopOrder.fromFirestore(snapshot) : null;
  }

  Future<void> cancelOrder(String id) async {
    final ref = _firestore.collection('orders').doc(id);
    final snapshot = await ref.get();
    if (!snapshot.exists) throw StateError('Order not found.');
    final order = ShopOrder.fromFirestore(snapshot);
    if (order.userId != _auth.currentUser?.uid || order.status != 'placed') {
      throw StateError('Only a placed order can be cancelled by its owner.');
    }
    final history = snapshot.data()!['statusHistory'] as List;
    await ref.update({
      'status': 'cancelled',
      'statusHistory': [
        ...history,
        {'status': 'cancelled', 'at': Timestamp.now()},
      ],
    });
  }

  Future<double> verifyCurrentSubtotal(ShopOrder order) async {
    var total = 0.0;
    for (final item in order.items) {
      final product = await _products.getById(item.productId);
      if (product == null) return double.nan;
      total += product.price * item.qty;
    }
    return money(total);
  }

  Future<void> adminTransition(String orderId, String nextStatus) async {
    final orderRef = _firestore.collection('orders').doc(orderId);
    // Pre-flight the deterministic business rules so callers get a meaningful
    // StateError instead of a transaction rollback error from the SDK.
    final preflight = await orderRef.get();
    if (!preflight.exists) throw StateError('Order not found.');
    final preflightOrder = ShopOrder.fromFirestore(preflight);
    final preflightAllowed = switch (preflightOrder.status) {
      'placed' => ['packed', 'cancelled'],
      'packed' => ['shipped', 'cancelled'],
      'shipped' => ['delivered'],
      _ => const <String>[],
    };
    if (!preflightAllowed.contains(nextStatus)) {
      throw StateError('Invalid order status transition.');
    }
    if (nextStatus == 'packed' &&
        !productIdsMatchItems(
          preflightOrder.items,
          preflightOrder.productIds,
        )) {
      throw StateError('Order product IDs do not match its item snapshots.');
    }
    if (nextStatus == 'packed') {
      var currentSubtotal = 0.0;
      for (final item in preflightOrder.items) {
        final productSnapshot = await _firestore
            .collection('products')
            .doc(item.productId)
            .get();
        if (!productSnapshot.exists) {
          throw StateError('Order product ${item.productId} no longer exists.');
        }
        currentSubtotal +=
            ((productSnapshot.data()?['price'] as num?)?.toDouble() ??
                double.nan) *
            item.qty;
      }
      if (!currentSubtotal.isFinite ||
          (money(currentSubtotal) - preflightOrder.subtotal).abs() >= 0.005) {
        throw StateError(
          'Current product prices do not match this order total.',
        );
      }
    }

    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderRef);
      if (!orderSnapshot.exists) throw StateError('Order not found.');
      final order = ShopOrder.fromFirestore(orderSnapshot);
      final allowed = switch (order.status) {
        'placed' => ['packed', 'cancelled'],
        'packed' => ['shipped', 'cancelled'],
        'shipped' => ['delivered'],
        _ => const <String>[],
      };
      if (!allowed.contains(nextStatus)) {
        throw StateError('Invalid order status transition.');
      }
      if (nextStatus == 'packed' &&
          !productIdsMatchItems(order.items, order.productIds)) {
        throw StateError('Order product IDs do not match its item snapshots.');
      }

      final shouldUpdateStock =
          nextStatus == 'packed' ||
          (order.status == 'packed' && nextStatus == 'cancelled');
      final quantities = <String, int>{};
      if (shouldUpdateStock) {
        for (final item in order.items) {
          if (item.qty < 1) {
            throw StateError(
              'Order has an invalid quantity for ${item.productId}.',
            );
          }
          quantities.update(
            item.productId,
            (value) => value + item.qty,
            ifAbsent: () => item.qty,
          );
        }
      }

      final productSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final productId in quantities.keys) {
        final productRef = _firestore.collection('products').doc(productId);
        final productSnapshot = await transaction.get(productRef);
        if (!productSnapshot.exists) {
          throw StateError('Order product $productId no longer exists.');
        }
        productSnapshots[productId] = productSnapshot;
      }

      final delta = nextStatus == 'packed' ? -1 : 1;
      if (nextStatus == 'packed') {
        var currentSubtotal = 0.0;
        for (final item in order.items) {
          final product = productSnapshots[item.productId]!.data()!;
          currentSubtotal +=
              ((product['price'] as num?)?.toDouble() ?? double.nan) * item.qty;
        }
        if (!currentSubtotal.isFinite ||
            (money(currentSubtotal) - order.subtotal).abs() >= 0.005) {
          throw StateError(
            'Current product prices do not match this order total.',
          );
        }
      }

      for (final entry in quantities.entries) {
        final snapshot = productSnapshots[entry.key]!;
        final productRef = snapshot.reference;
        final stock = (snapshot.data()!['stock'] as num?)?.toInt() ?? 0;
        if (delta < 0 && stock < entry.value) {
          throw StateError('Insufficient stock for ${entry.key}.');
        }
        transaction.update(productRef, {'stock': stock + delta * entry.value});
      }

      final rawHistory = orderSnapshot.data()!['statusHistory'] as List;
      transaction.update(orderRef, {
        'status': nextStatus,
        'statusHistory': [
          ...rawHistory,
          {'status': nextStatus, 'at': Timestamp.now()},
        ],
        'payment': {
          'method': 'cod',
          'status': nextStatus == 'delivered' ? 'paid' : 'pending',
        },
      });
    });
  }
}
