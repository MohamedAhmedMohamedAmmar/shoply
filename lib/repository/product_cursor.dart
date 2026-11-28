import 'package:cloud_firestore/cloud_firestore.dart';

class ProductCursor {
  const ProductCursor(this.snapshot);

  final DocumentSnapshot<Map<String, dynamic>> snapshot;
}
