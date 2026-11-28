import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/cart_item.dart';
import '../model/saved_address.dart';

class LocalStore {
  LocalStore({SharedPreferences? preferences}) : _preferences = preferences;

  SharedPreferences? _preferences;

  Future<SharedPreferences> get _prefs async =>
      _preferences ??= await SharedPreferences.getInstance();

  String _key(String uid, String name) => 'shoply.$uid.$name';

  Future<List<String>> wishlist(String uid) async => List<String>.from(
    (await _prefs).getStringList(_key(uid, 'wishlist')) ?? const [],
  );

  Future<void> saveWishlist(String uid, List<String> ids) async =>
      (await _prefs).setStringList(_key(uid, 'wishlist'), ids.toSet().toList());

  Future<List<CartItem>> cart(String uid) async {
    final raw = (await _prefs).getString(_key(uid, 'cart'));
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((item) => CartItem.fromMap(Map<String, dynamic>.from(item)))
          .toList();
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  Future<void> saveCart(String uid, List<CartItem> items) async =>
      (await _prefs).setString(
        _key(uid, 'cart'),
        jsonEncode(items.map((item) => item.toMap()).toList()),
      );

  Future<List<SavedAddress>> addresses(String uid) async {
    final raw = (await _prefs).getString(_key(uid, 'addresses'));
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((item) => SavedAddress.fromMap(Map<String, dynamic>.from(item)))
          .toList();
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  Future<void> saveAddresses(String uid, List<SavedAddress> addresses) async =>
      (await _prefs).setString(
        _key(uid, 'addresses'),
        jsonEncode(addresses.map((item) => item.toMap()).toList()),
      );

  Future<List<String>> recentSearches(String uid) async => List<String>.from(
    (await _prefs).getStringList(_key(uid, 'recentSearches')) ?? const [],
  );

  Future<void> addRecentSearch(String uid, String query) async {
    final value = query.trim();
    if (value.isEmpty) return;
    final entries = await recentSearches(uid);
    entries.removeWhere((entry) => entry.toLowerCase() == value.toLowerCase());
    entries.insert(0, value);
    await (await _prefs).setStringList(
      _key(uid, 'recentSearches'),
      entries.take(10).toList(),
    );
  }

  Future<void> removeRecentSearch(String uid, String query) async {
    final value = query.trim().toLowerCase();
    final entries = await recentSearches(uid);
    entries.removeWhere((entry) => entry.toLowerCase() == value);
    await (await _prefs).setStringList(_key(uid, 'recentSearches'), entries);
  }

  Future<void> clearRecentSearches(String uid) async =>
      (await _prefs).remove(_key(uid, 'recentSearches'));

  Future<String> phone(String uid) async =>
      (await _prefs).getString(_key(uid, 'phone')) ?? '';

  Future<void> savePhone(String uid, String phone) async =>
      (await _prefs).setString(_key(uid, 'phone'), phone);

  Future<bool> onboardingComplete(String uid) async =>
      (await _prefs).getBool(_key(uid, 'onboarding')) ?? false;

  Future<void> setOnboardingComplete(String uid, bool value) async =>
      (await _prefs).setBool(_key(uid, 'onboarding'), value);

  Future<DateTime?> notificationsLastSeen(String uid) async {
    final epoch = (await _prefs).getInt(_key(uid, 'notificationsLastSeen'));
    return epoch == null ? null : DateTime.fromMillisecondsSinceEpoch(epoch);
  }

  Future<void> markNotificationsSeen(String uid, [DateTime? at]) async =>
      (await _prefs).setInt(
        _key(uid, 'notificationsLastSeen'),
        (at ?? DateTime.now()).millisecondsSinceEpoch,
      );
}
