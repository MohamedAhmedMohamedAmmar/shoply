import 'package:cloud_firestore/cloud_firestore.dart';

import 'cart_item.dart';
import 'date_from_value.dart';
import 'order_history_entry.dart';
import 'saved_address.dart';

class ShopOrder {
  const ShopOrder({
    required this.id,
    required this.userId,
    required this.number,
    required this.items,
    required this.productIds,
    required this.address,
    required this.payment,
    required this.subtotal,
    required this.shipping,
    required this.discount,
    required this.total,
    required this.status,
    required this.statusHistory,
    required this.createdAt,
    required this.estimatedFrom,
    required this.estimatedTo,
    this.couponCode,
  });

  final String id;
  final String userId;
  final String number;
  final List<CartItem> items;
  final List<String> productIds;
  final SavedAddress address;
  final Map<String, dynamic> payment;
  final double subtotal;
  final double shipping;
  final double discount;
  final double total;
  final String status;
  final List<OrderHistoryEntry> statusHistory;
  final DateTime? createdAt;
  final DateTime? estimatedFrom;
  final DateTime? estimatedTo;
  final String? couponCode;

  factory ShopOrder.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return ShopOrder(
      id: snapshot.id,
      userId: data['userId'] as String? ?? '',
      number: data['number'] as String? ?? snapshot.id,
      items: (data['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => CartItem.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
      productIds: List<String>.from(data['productIds'] as List? ?? const []),
      address: SavedAddress.fromMap(
        Map<String, dynamic>.from(data['address'] as Map? ?? const {}),
      ),
      payment: Map<String, dynamic>.from(data['payment'] as Map? ?? const {}),
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0,
      shipping: (data['shipping'] as num?)?.toDouble() ?? 0,
      discount: (data['discount'] as num?)?.toDouble() ?? 0,
      total: (data['total'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? 'placed',
      statusHistory: (data['statusHistory'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (entry) =>
                OrderHistoryEntry.fromMap(Map<String, dynamic>.from(entry)),
          )
          .toList(),
      createdAt: dateFromValue(data['createdAt']),
      estimatedFrom: dateFromValue(data['estimatedFrom']),
      estimatedTo: dateFromValue(data['estimatedTo']),
      couponCode: data['couponCode'] as String?,
    );
  }
}
