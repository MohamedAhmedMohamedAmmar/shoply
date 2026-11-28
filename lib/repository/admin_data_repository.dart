import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_data_cursor.dart';
import 'admin_data_page.dart';
import 'admin_data_record.dart';
import 'duplicate_admin_document_exception.dart';

class AdminDataRepository {
  AdminDataRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<AdminDataPage> loadPage(
    String collectionPath, {
    required int pageSize,
    AdminDataCursor? after,
  }) async {
    final query = _firestore
        .collection(collectionPath)
        .orderBy(FieldPath.documentId)
        .limit(pageSize);
    final page =
        await (after == null ? query : query.startAfterDocument(after.snapshot))
            .get();
    return AdminDataPage(
      records: page.docs
          .map(
            (document) =>
                AdminDataRecord(id: document.id, data: document.data()),
          )
          .toList(),
      cursor: page.docs.isEmpty ? null : AdminDataCursor(page.docs.last),
      hasMore: page.docs.length == pageSize,
    );
  }

  Future<void> addDocument(
    String collectionPath,
    String documentId,
    Map<String, dynamic> data,
  ) async {
    final collection = _firestore.collection(collectionPath);
    if (documentId.trim().isEmpty) {
      await collection.add(data);
      return;
    }
    final reference = collection.doc(documentId.trim());
    // Check before opening a transaction so callers always receive the typed
    // duplicate error instead of an SDK transaction rollback error.
    final existing = await reference.get();
    if (existing.exists) throw const DuplicateAdminDocumentException();
    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(reference);
      if (current.exists) throw const DuplicateAdminDocumentException();
      transaction.set(reference, data);
    });
  }

  static Object? fromJsonValue(Object? value) {
    if (value is Map) {
      if (value.length == 1 && value['__serverTimestamp'] == true) {
        return FieldValue.serverTimestamp();
      }
      if (value.length == 1 && value['__timestamp'] is String) {
        final date = DateTime.tryParse(value['__timestamp'] as String);
        if (date == null) {
          throw const FormatException('Invalid __timestamp value.');
        }
        return Timestamp.fromDate(date);
      }
      return value.map(
        (key, nestedValue) =>
            MapEntry(key.toString(), fromJsonValue(nestedValue)),
      );
    }
    if (value is List) return value.map(fromJsonValue).toList();
    return value;
  }

  static Object? toJsonValue(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is GeoPoint) {
      return {'latitude': value.latitude, 'longitude': value.longitude};
    }
    if (value is DocumentReference) return value.path;
    if (value is Map) {
      return value.map(
        (key, nestedValue) =>
            MapEntry(key.toString(), toJsonValue(nestedValue)),
      );
    }
    if (value is Iterable) return value.map(toJsonValue).toList();
    return value;
  }
}
