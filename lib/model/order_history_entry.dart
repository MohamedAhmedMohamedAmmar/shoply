import 'package:cloud_firestore/cloud_firestore.dart';

import 'date_from_value.dart';

class OrderHistoryEntry {
  const OrderHistoryEntry({required this.status, required this.at});

  final String status;
  final DateTime at;

  Map<String, Object?> toMap() => {
    'status': status,
    'at': Timestamp.fromDate(at),
  };

  factory OrderHistoryEntry.fromMap(Map<String, dynamic> data) =>
      OrderHistoryEntry(
        status: data['status'] as String? ?? '',
        at: dateFromValue(data['at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      );
}
