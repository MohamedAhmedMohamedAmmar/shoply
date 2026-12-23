import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'repository/admin_data_repository.dart';
import 'repository/auth_repository.dart';
import 'repository/coupon_repository.dart';
import 'repository/local_store.dart';
import 'repository/notifications_repository.dart';
import 'repository/order_repository.dart';
import 'repository/product_repository.dart';
import 'repository/review_repository.dart';
import 'repository/saved_address_repository.dart';
import 'repository/wishlist_repository.dart';

/// One place that creates every repository, sharing the SAME Firestore/Auth
/// instances and wiring the repositories that depend on each other
/// (OrderRepository -> ProductRepository + CouponRepository, etc).
class AppDependencies {
  AppDependencies._({
    required this.auth,
    required this.localStore,
    required this.products,
    required this.coupons,
    required this.orders,
    required this.reviews,
    required this.notifications,
    required this.adminData,
    required this.savedAddresses,
    required this.wishlists,
  });

  final AuthRepository auth;
  final LocalStore localStore;
  final ProductRepository products;
  final CouponRepository coupons;
  final OrderRepository orders;
  final ReviewRepository reviews;
  final NotificationsRepository notifications;
  final AdminDataRepository adminData;
  final SavedAddressRepository savedAddresses;
  final WishlistRepository wishlists;

  /// Pass fakes/emulator instances in tests; defaults to the real Firebase.
  factory AppDependencies.create({
    required SharedPreferences preferences,
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  }) {
    final db = firestore ?? FirebaseFirestore.instance;
    final fa = firebaseAuth ?? FirebaseAuth.instance;

    final localStore = LocalStore(preferences: preferences);
    final products = ProductRepository(firestore: db);
    final coupons = CouponRepository(firestore: db, auth: fa);
    final orders = OrderRepository(
      firestore: db,
      auth: fa,
      products: products,
      coupons: coupons,
    );

    return AppDependencies._(
      auth: AuthRepository(auth: fa),
      localStore: localStore,
      products: products,
      coupons: coupons,
      orders: orders,
      reviews: ReviewRepository(firestore: db, auth: fa),
      notifications: NotificationsRepository(
        localStore: localStore,
        products: products,
        orders: orders,
        auth: fa,
      ),
      adminData: AdminDataRepository(firestore: db),
      savedAddresses: SavedAddressRepository(firestore: db),
      wishlists: WishlistRepository(firestore: db),
    );
  }
}

/// Access anywhere below MaterialApp:  `AppScope.of(context).products`
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.deps, required super.child});

  final AppDependencies deps;

  static AppDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found. Wrap your app in AppScope.');
    return scope!.deps;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => deps != oldWidget.deps;
}
