import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/coupon.dart';

class CouponRepository {
  CouponRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<Coupon> validate(String code, double subtotal) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in before using a coupon.');
    final normalized = code.trim().toUpperCase();
    final snapshot = await _firestore
        .collection('coupons')
        .doc(normalized)
        .get();
    if (!snapshot.exists) throw StateError('Coupon code was not found.');
    final coupon = Coupon.fromFirestore(snapshot);
    if (!coupon.active) throw StateError('This coupon is not active.');
    if (!['percent', 'fixed'].contains(coupon.type) ||
        coupon.value <= 0 ||
        (coupon.type == 'percent' && coupon.value > 100)) {
      throw StateError('Coupon configuration is invalid.');
    }
    if (coupon.expiresAt == null ||
        !coupon.expiresAt!.isAfter(DateTime.now())) {
      throw StateError('This coupon has expired.');
    }
    if (subtotal < coupon.minSubtotal) {
      throw StateError('Order does not meet the coupon minimum.');
    }
    final redemption = await _firestore
        .collection('coupons')
        .doc(normalized)
        .collection('redemptions')
        .doc(uid)
        .get();
    if (redemption.exists) throw StateError('This coupon was already used.');
    return coupon;
  }
}
