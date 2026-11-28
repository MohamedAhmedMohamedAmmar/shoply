class ShopNotification {
  const ShopNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    this.link,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime at;
  final String? link;
  final bool isRead;
}
