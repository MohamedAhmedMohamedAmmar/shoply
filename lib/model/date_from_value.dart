import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? dateFromValue(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
