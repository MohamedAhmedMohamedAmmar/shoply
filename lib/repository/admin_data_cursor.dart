import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDataCursor {
  const AdminDataCursor(this.snapshot);

  final DocumentSnapshot<Map<String, dynamic>> snapshot;
}
