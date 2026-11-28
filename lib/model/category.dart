import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  const Category({
    required this.id,
    required this.name,
    this.icon,
    this.order = 0,
  });

  final String id;
  final String name;
  final String? icon;
  final int order;

  factory Category.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return Category(
      id: snapshot.id,
      name: data['name'] as String? ?? snapshot.id,
      icon: data['icon'] as String?,
      order: (data['order'] as num?)?.toInt() ?? 0,
    );
  }
}
