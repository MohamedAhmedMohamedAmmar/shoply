import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/saved_address.dart';

class SavedAddressRepository {
  SavedAddressRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<List<SavedAddress>> list(String uid) async {
    final snapshot = await _firestore
        .collection('savedAddresses')
        .doc(uid)
        .get();
    if (!snapshot.exists) return const [];

    final rawAddresses = snapshot.data()?['addresses'];
    if (rawAddresses is! List) {
      throw const FormatException(
        'Saved addresses document has invalid addresses.',
      );
    }

    return rawAddresses.map((rawAddress) {
      if (rawAddress is! Map) {
        throw const FormatException(
          'Saved addresses document has invalid addresses.',
        );
      }
      return SavedAddress.fromMap(Map<String, dynamic>.from(rawAddress));
    }).toList();
  }

  Future<void> save(String uid, List<SavedAddress> addresses) async =>
      _firestore.collection('savedAddresses').doc(uid).set({
        'addresses': addresses.map((address) => address.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
