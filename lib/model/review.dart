import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  const Review({
    required this.userId,
    required this.userName,
    required this.rating,
    required this.text,
    required this.orderId,
    required this.createdAt,
  });

  final String userId;
  final String userName;
  final int rating;
  final String text;
  final String orderId;
  final DateTime? createdAt;

  Map<String, Object?> toMap() => {
    'userId': userId,
    'userName': userName,
    'rating': rating,
    'text': text,
    'orderId': orderId,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
