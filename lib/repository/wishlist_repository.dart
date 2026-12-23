import 'package:cloud_firestore/cloud_firestore.dart';

class WishlistRepository {
  WishlistRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<List<String>> ids(String uid) async {
    final snapshot = await _firestore.collection('wishlists').doc(uid).get();
    if (!snapshot.exists) return const [];

    final rawIds = snapshot.data()?['productIds'];
    if (rawIds is! List) {
      throw const FormatException('Wishlist document has invalid productIds.');
    }

    final ids = <String>[];
    for (final id in rawIds) {
      if (id is! String || id.isEmpty) {
        throw const FormatException(
          'Wishlist document has invalid productIds.',
        );
      }
      ids.add(id);
    }
    return ids;
  }

  Future<void> save(String uid, List<String> ids) async =>
      _firestore.collection('wishlists').doc(uid).set({
        'productIds': ids.toSet().toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
