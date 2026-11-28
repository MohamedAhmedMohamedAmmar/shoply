import 'package:firebase_auth/firebase_auth.dart';

import '../model/banner_model.dart';
import '../model/shop_notification.dart';
import '../model/shop_order.dart';
import 'local_store.dart';
import 'order_repository.dart';
import 'product_repository.dart';

class NotificationsRepository {
  NotificationsRepository({
    required this.localStore,
    ProductRepository? products,
    OrderRepository? orders,
    FirebaseAuth? auth,
  }) : _products = products ?? ProductRepository(),
       _orders = orders ?? OrderRepository(),
       _auth = auth ?? FirebaseAuth.instance;

  final LocalStore localStore;
  final ProductRepository _products;
  final OrderRepository _orders;
  final FirebaseAuth _auth;

  Future<List<ShopNotification>> list({bool unreadOnly = false}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];
    final results = await Future.wait([
      _products.banners(),
      _orders.myOrders().first,
      localStore.notificationsLastSeen(uid),
    ]);
    final banners = results[0] as List<BannerModel>;
    final orders = results[1] as List<ShopOrder>;
    final lastSeen = results[2] as DateTime?;
    final notices = <ShopNotification>[
      for (final banner in banners)
        ShopNotification(
          id: 'banner-${banner.id}',
          title: banner.title,
          body: banner.subtitle,
          at: DateTime.fromMillisecondsSinceEpoch(0),
          link: banner.link,
        ),
      for (final order in orders)
        for (final entry in order.statusHistory)
          ShopNotification(
            id: 'order-${order.id}-${entry.status}',
            title: 'Order ${order.number}: ${entry.status}',
            body: 'Your order status changed to ${entry.status}.',
            at: entry.at,
          ),
    ];
    notices.sort((a, b) => b.at.compareTo(a.at));
    final annotated = notices
        .map(
          (notice) => ShopNotification(
            id: notice.id,
            title: notice.title,
            body: notice.body,
            at: notice.at,
            link: notice.link,
            isRead: lastSeen != null && !notice.at.isAfter(lastSeen),
          ),
        )
        .toList();
    if (!unreadOnly) return annotated;
    return annotated.where((notice) => !notice.isRead).toList();
  }

  Future<void> markSeen() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) await localStore.markNotificationsSeen(uid);
  }
}
