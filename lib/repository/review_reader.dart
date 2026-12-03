import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/date_from_value.dart';
import '../model/review.dart';

/// Read side of `products/{productId}/reviews/{uid}`.
///
/// Writing a review stays in ReviewRepository.submitReview (it needs the
/// transaction that also updates the product rating aggregate).
class ReviewReader {
  ReviewReader({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<Review>> watch(String productId) => _firestore
      .collection('products')
      .doc(productId)
      .collection('reviews')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs) _fromMap(doc.id, doc.data()),
        ],
      );

  Review _fromMap(String id, Map<String, dynamic> data) => Review(
    userId: data['userId'] as String? ?? id,
    userName: data['userName'] as String? ?? 'Shoply customer',
    rating: (data['rating'] as num?)?.toInt() ?? 0,
    text: data['text'] as String? ?? '',
    orderId: data['orderId'] as String? ?? '',
    createdAt: dateFromValue(data['createdAt']),
  );
}
