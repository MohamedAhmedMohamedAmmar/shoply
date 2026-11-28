import 'package:cloud_firestore/cloud_firestore.dart';

class BannerModel {
  const BannerModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.link,
    required this.active,
    this.image,
  });

  final String id;
  final String title;
  final String subtitle;
  final String link;
  final bool active;
  final String? image;

  factory BannerModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return BannerModel(
      id: snapshot.id,
      title: data['title'] as String? ?? '',
      subtitle: data['subtitle'] as String? ?? '',
      link: data['link'] as String? ?? '',
      active: data['active'] as bool? ?? false,
      image: data['image'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'title': title,
    'subtitle': subtitle,
    'link': link,
    'active': active,
    if (image != null) 'image': image,
  };
}
