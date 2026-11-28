import 'package:cloud_firestore/cloud_firestore.dart';

import 'date_from_value.dart';
import 'money.dart';

class Coupon {
  const Coupon({
    required this.code,
    required this.type,
    required this.value,
    required this.minSubtotal,
    required this.expiresAt,
    required this.active,
    this.usageLimit = 0,
    this.usedCount = 0,
  });

  final String code;
  final String type;
  final double value;
  final double minSubtotal;
  final DateTime? expiresAt;
  final bool active;
  final int usageLimit;
  final int usedCount;

  factory Coupon.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return Coupon(
      code: snapshot.id,
      type: data['type'] as String? ?? '',
      value: (data['value'] as num?)?.toDouble() ?? 0,
      minSubtotal: (data['minSubtotal'] as num?)?.toDouble() ?? 0,
      expiresAt: dateFromValue(data['expiresAt']),
      active: data['active'] as bool? ?? false,
      usageLimit: (data['usageLimit'] as num?)?.toInt() ?? 0,
      usedCount: (data['usedCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() => {
    'type': type,
    'value': value,
    'minSubtotal': minSubtotal,
    if (expiresAt != null) 'expiresAt': Timestamp.fromDate(expiresAt!),
    'active': active,
    'usageLimit': usageLimit,
    'usedCount': usedCount,
  };

  double discountFor(double subtotal) => money(
    type == 'percent'
        ? subtotal * value / 100
        : (value < subtotal ? value : subtotal),
  );
}
