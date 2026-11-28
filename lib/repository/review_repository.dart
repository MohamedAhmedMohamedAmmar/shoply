import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/review.dart';

class ReviewRepository {
  ReviewRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<void> submitReview({
    required String productId,
    required String orderId,
    required int rating,
    required String text,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in before reviewing.');
    if (rating < 1 || rating > 5 || text.length > 500) {
      throw ArgumentError(
        'Rating must be 1–5 and review text at most 500 chars.',
      );
    }
    final productRef = _firestore.collection('products').doc(productId);
    final orderRef = _firestore.collection('orders').doc(orderId);
    final reviewRef = productRef.collection('reviews').doc(user.uid);
    // Pre-flight so the common rejections are deterministic StateErrors rather
    // than transaction rollback errors reported by the SDK.
    final preflightOrder = await orderRef.get();
    final preflightReview = await reviewRef.get();
    if (!preflightOrder.exists ||
        preflightOrder.data()?['userId'] != user.uid ||
        preflightOrder.data()?['status'] != 'delivered' ||
        !(preflightOrder.data()?['productIds'] as List? ?? const []).contains(
          productId,
        )) {
      throw StateError(
        'Review requires your delivered order containing this item.',
      );
    }
    if (preflightReview.exists) {
      throw StateError('You already reviewed this product.');
    }
    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderRef);
      final productSnapshot = await transaction.get(productRef);
      final reviewSnapshot = await transaction.get(reviewRef);
      if (!orderSnapshot.exists ||
          orderSnapshot.data()?['userId'] != user.uid ||
          orderSnapshot.data()?['status'] != 'delivered' ||
          !(orderSnapshot.data()?['productIds'] as List? ?? const []).contains(
            productId,
          )) {
        throw StateError(
          'Review requires your delivered order containing this item.',
        );
      }
      if (reviewSnapshot.exists) {
        throw StateError('You already reviewed this product.');
      }
      final data = productSnapshot.data() ?? const <String, dynamic>{};
      final count = (data['ratingCount'] as num?)?.toInt() ?? 0;
      final average = (data['ratingAvg'] as num?)?.toDouble() ?? 0;
      final sum = (data['ratingSum'] as num?)?.toDouble() ?? average * count;
      final nextSum = sum + rating;
      final nextCount = count + 1;
      transaction.set(
        reviewRef,
        Review(
          userId: user.uid,
          userName: user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : (user.email ?? 'Shoply customer'),
          rating: rating,
          text: text.trim(),
          orderId: orderId,
          createdAt: null,
        ).toMap(),
      );
      transaction.update(productRef, {
        'ratingSum': nextSum,
        'ratingCount': nextCount,
        'ratingAvg': nextSum / nextCount,
      });
    });
  }
}
