# Shoply API Reference

Shoply has **no REST/HTTP API**. The "endpoints" are the public methods of the
repository classes in [`lib/repository/`](../lib/repository/).
Every method below talks directly to Firebase Authentication, Cloud Firestore,
or `shared_preferences`. Product image data is saved in Firestore; Firebase
Cloud Storage is not used.

All methods are exercised end-to-end by
[`lib/api_test.dart`](../lib/api_test.dart) (69 cases, run against the emulators).

- **Money** is always rounded to 2 decimals with `money(value)`.
- **Timestamps** are Firestore `Timestamp`s on the wire and `DateTime` in Dart.
- **Auth** state comes from `FirebaseAuth.instance.currentUser`.
- `uid` parameters are always the Firebase Auth UID.

## Conventions

| Symbol | Meaning |
| --- | --- |
| `Future<T>` | Asynchronous call; await it. |
| `Stream<T>` | Live query; emits again whenever the underlying data changes. |
| `required` | Named parameter that must be supplied. |
| `StateError` | Business-rule rejection (invalid state, missing data, wrong owner). |
| `ArgumentError` | Caller supplied a malformed value. |
| `FirebaseException` / `FirebaseAuthException` | Rejected by Firebase or the security rules (`permission-denied`, `user-not-found`, …). |

## Firestore collections

| Collection | Purpose | Read | Write |
| --- | --- | --- | --- |
| `products/{id}` | Catalog | public | admin |
| `products/{id}/reviews/{uid}` | Product reviews | public | owner (create), admin (delete) |
| `categories/{id}` | Taxonomy | public | admin |
| `banners/{id}` | Home banners | public | admin |
| `config/app` | Checkout settings | public | admin |
| `coupons/{CODE}` | Coupons | signed-in (`get`), admin (`list`) | admin |
| `coupons/{CODE}/redemptions/{uid}` | Coupon usage | owner + admin | owner (create) |
| `orders/{uid}_{key}` | Orders | owner + admin | owner (create/cancel), admin (transition) |
| `wishlists/{uid}` | Customer wishlist IDs | owner (`get`) | owner (create/update) |
| `savedAddresses/{uid}` | Customer saved addresses | owner (`get`) | owner (create/update) |
| `counters/{id}` | Order numbers | denied | denied |

Admin-only methods require the `admin: true` custom claim on the ID token.
Create the emulator admin with `node tools/create_admin.js`.
Wishlist and address documents cannot be listed or deleted. Existing local
wishlist/address values are not automatically migrated.

---

## `AuthRepository`

Wraps `FirebaseAuth`.

### Constructor

```dart
AuthRepository({FirebaseAuth? auth})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `auth` | `FirebaseAuth?` | no | `FirebaseAuth.instance` | Inject a different instance for tests. |

### Getters

| Getter | Type | Description |
| --- | --- | --- |
| `currentUser` | `User?` | The signed-in user, or `null`. |
| `authStateChanges` | `Stream<User?>` | Emits on sign-in / sign-out / token refresh. |

### `normalizeLogin`

```dart
static String normalizeLogin(String input)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `input` | `String` | yes | Username or email. |

Trims the input. If it contains `@` it is returned unchanged; otherwise it is
suffixed with `@shoply.com`. So `admin` → `admin@shoply.com`.

**Returns:** the normalized email.

### `signIn`

```dart
Future<UserCredential> signIn(String usernameOrEmail, String password)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `usernameOrEmail` | `String` | yes | Username or email; normalized via `normalizeLogin`. |
| `password` | `String` | yes | Account password. |

Forces a fresh ID token after sign-in so custom claims (`admin`) are current.

**Returns:** `UserCredential`.
**Throws:** `FirebaseAuthException` (`user-not-found`, `wrong-password`,
`invalid-email`, `invalid-credential`, …).

### `signUp`

```dart
Future<UserCredential> signUp({
  required String email,
  required String password,
  required String displayName,
})
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `email` | `String` | yes | New account email (trimmed). |
| `password` | `String` | yes | New password (Firebase minimum 6 chars). |
| `displayName` | `String` | yes | Profile name (trimmed). |

Creates the account, sets the display name, reloads the user and refreshes the
token.

**Returns:** `UserCredential`.
**Throws:** `FirebaseAuthException` (`email-already-in-use`, `weak-password`,
`invalid-email`).

### `updateDisplayName`

```dart
Future<void> updateDisplayName(String displayName)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `displayName` | `String` | yes | New profile name (trimmed). |

**Throws:** `StateError` when no user is signed in.

### `sendPasswordReset`

```dart
Future<void> sendPasswordReset(String email)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `email` | `String` | yes | Email or username; normalized. |

**Throws:** `FirebaseAuthException` (`user-not-found`, `invalid-email`).

### `isAdmin`

```dart
Future<bool> isAdmin({bool forceRefresh = false})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `forceRefresh` | `bool` | no | `false` | Fetch a fresh token instead of the cached one. |

**Returns:** `true` only when the token claim `admin == true`. Returns `false`
when signed out.

### `signOut`

```dart
Future<void> signOut()
```

Signs the current user out.

---

## `LocalStore`

Device-local, per-UID preferences backed by `shared_preferences`. Keys are
`shoply.{uid}.{name}`. Cart, searches, phone, onboarding, and notification
read-state remain here. The `wishlist` and `addresses` methods are retained for
legacy local data but active wishlist/address screens use their Firestore
repositories instead. Nothing here hits the network, so there is no admin check.

### Constructor

```dart
LocalStore({SharedPreferences? preferences})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `preferences` | `SharedPreferences?` | no | lazily obtained | Inject a mock for tests. |

### Wishlist

```dart
Future<List<String>> wishlist(String uid)
Future<void> saveWishlist(String uid, List<String> ids)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `uid` | `String` | yes | Owner UID. |
| `ids` | `List<String>` | yes | Product IDs; de-duplicated on save. |

`wishlist` returns a **growable** list (safe for callers to `add`/`remove`).

### Cart

```dart
Future<List<CartItem>> cart(String uid)
Future<void> saveCart(String uid, List<CartItem> items)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `uid` | `String` | yes | Owner UID. |
| `items` | `List<CartItem>` | yes | Stored as a JSON snapshot. |

Corrupt or malformed JSON returns an empty list instead of throwing.

### Addresses

```dart
Future<List<SavedAddress>> addresses(String uid)
Future<void> saveAddresses(String uid, List<SavedAddress> addresses)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `uid` | `String` | yes | Owner UID. |
| `addresses` | `List<SavedAddress>` | yes | Saved delivery addresses. |

### Recent searches

```dart
Future<List<String>> recentSearches(String uid)
Future<void> addRecentSearch(String uid, String query)
Future<void> removeRecentSearch(String uid, String query)
Future<void> clearRecentSearches(String uid)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `uid` | `String` | yes | Owner UID. |
| `query` | `String` | yes | Trimmed; empty is ignored by `addRecentSearch`; matched case-insensitively by `removeRecentSearch`. |

`addRecentSearch` de-duplicates case-insensitively, puts the newest entry first,
and keeps at most 10 entries. `removeRecentSearch` removes every case-insensitive
match. `clearRecentSearches` deletes the stored list for that UID.
`recentSearches` returns a growable list.

### Phone

```dart
Future<String> phone(String uid)
Future<void> savePhone(String uid, String phone)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `uid` | `String` | yes | Owner UID. |
| `phone` | `String` | yes | Stored verbatim. |

`phone` returns `''` when nothing is stored.

### Onboarding

```dart
Future<bool> onboardingComplete(String uid)
Future<void> setOnboardingComplete(String uid, bool value)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `uid` | `String` | yes | Owner UID. |
| `value` | `bool` | yes | Completion flag. |

Defaults to `false` when unset.

### Notifications read-state

```dart
Future<DateTime?> notificationsLastSeen(String uid)
Future<void> markNotificationsSeen(String uid, [DateTime? at])
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `uid` | `String` | yes | — | Owner UID. |
| `at` | `DateTime?` | no | `DateTime.now()` | Timestamp to store. |

Stored as epoch milliseconds. `notificationsLastSeen` returns `null` when unset.

---

## `WishlistRepository`

Reads and writes the signed-in customer's wishlist at `wishlists/{uid}`.
Security rules allow only that UID to read or write its document.

```dart
WishlistRepository({FirebaseFirestore? firestore})
Future<List<String>> ids(String uid)
Future<void> save(String uid, List<String> ids)
```

`save` de-duplicates IDs and writes `updatedAt` with
`FieldValue.serverTimestamp()`. The document is limited to 500 product IDs.
Existing local IDs are not imported automatically.

---

## `SavedAddressRepository`

Reads and writes the signed-in customer's ordered address list at
`savedAddresses/{uid}`. Security rules allow only that UID to read or write its
document.

```dart
SavedAddressRepository({FirebaseFirestore? firestore})
Future<List<SavedAddress>> list(String uid)
Future<void> save(String uid, List<SavedAddress> addresses)
```

`save` writes address snapshots and `updatedAt` with
`FieldValue.serverTimestamp()`. The document is limited to 20 addresses.
Existing local addresses are not imported automatically.

---

## `ProductRepository`

Catalog, configuration, banners, coupons and product images.

### Constructor

```dart
ProductRepository({FirebaseFirestore? firestore})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `firestore` | `FirebaseFirestore?` | no | `FirebaseFirestore.instance` | Inject for tests. |

### `list`

```dart
Future<ProductPage> list({
  ProductFilters filters = const ProductFilters(),
  ProductCursor? after,
})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `filters` | `ProductFilters` | no | `const ProductFilters()` | Query/filter/sort/page settings. |
| `after` | `ProductCursor?` | no | `null` | Cursor from the previous page (`page.cursor`). |

`filters.pageSize` **must** be `10`, `20` or `50`, otherwise `ArgumentError`.
Price and rating filters are applied client-side after the Firestore query.
Search uses a `nameLower` prefix range. `includeInactive: true` includes
disabled products (admin use).

**Returns:** `ProductPage { products, cursor, hasMore }`.
**Throws:** `ArgumentError` for an unsupported `pageSize`.

#### `ProductFilters`

```dart
const ProductFilters({
  String? categoryId,
  String? color,
  double? minPrice,
  double? maxPrice,
  double? minRating,
  ProductSort sort = ProductSort.newest,
  String search = '',
  int pageSize = 10,
  bool includeInactive = false,
})
```

| Field | Type | Default | Description |
| --- | --- | --- | --- |
| `categoryId` | `String?` | `null` | Exact `categoryId` match. |
| `color` | `String?` | `null` | Hex color present in `colors` (array-contains). |
| `minPrice` | `double?` | `null` | Inclusive lower price bound. |
| `maxPrice` | `double?` | `null` | Inclusive upper price bound. |
| `minRating` | `double?` | `null` | Inclusive minimum `ratingAvg`. |
| `sort` | `ProductSort` | `newest` | See enum below. |
| `search` | `String` | `''` | Prefix search on `nameLower`. |
| `pageSize` | `int` | `10` | `10`, `20` or `50` only. |
| `includeInactive` | `bool` | `false` | Include `isActive == false`. |

`ProductSort`: `newest` (`createdAt` ↓), `priceLow` (`price` ↑),
`priceHigh` (`price` ↓), `topRated` (`ratingAvg` ↓), `mostReviewed`
(`ratingCount` ↓). `copyWith(...)` returns a modified copy.

#### `ProductPage` / `ProductCursor`

| Type | Fields |
| --- | --- |
| `ProductPage` | `List<Product> products`, `ProductCursor? cursor`, `bool hasMore` |
| `ProductCursor` | `DocumentSnapshot<Map<String, dynamic>> snapshot` |

Pass `page.cursor` as `after:` to fetch the next page.

### `getById`

```dart
Future<Product?> getById(String id)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `String` | yes | Product document ID. |

**Returns:** the product, or `null` if it does not exist.

### `categories`

```dart
Future<List<Category>> categories()
```

No parameters. Returns categories ordered by the `order` field.

### `banners`

```dart
Future<List<BannerModel>> banners({bool activeOnly = true})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `activeOnly` | `bool` | no | `true` | Only `active == true` banners. |

### `appConfig`

```dart
Future<AppConfig> appConfig({bool forceRefresh = false})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `forceRefresh` | `bool` | no | `false` | Bypass the in-memory cache. |

Reads `config/app`. Missing fields fall back to `AppConfig` defaults.

### `saveConfig`

```dart
Future<void> saveConfig(AppConfig config)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `config` | `AppConfig` | yes | Full checkout configuration. |

Writes `config/app` and updates the cache.
**Throws:** `ArgumentError` when `config.isValid` is `false`.
**Rules:** admin only.

#### `AppConfig`

```dart
const AppConfig({
  double shippingThreshold = 50,
  double shippingFee = 5,
  double maxCodTotal = 2000,
  String currency = 'USD',
  int deliveryDaysMin = 3,
  int deliveryDaysMax = 5,
  String supportPhone = '',
  String supportEmail = '',
  String termsUrl = '',
  String privacyUrl = '',
})
```

`isValid` requires finite non-negative shipping values, a positive
`maxCodTotal`, a 1–5 character currency, and `1 <= deliveryDaysMin <=
deliveryDaysMax <= 365`.

### `saveProduct`

```dart
Future<void> saveProduct(Product product, {bool create = false})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `product` | `Product` | yes | — | Full product snapshot; `product.id` is the document ID. |
| `create` | `bool` | no | `false` | `true` inserts (no merge) and stamps `createdAt` when null; `false` merges into the existing document. |

**Rules:** admin only.

#### `Product`

```dart
const Product({
  required String id,
  required String name,
  required String nameLower,
  required String description,
  required double price,
  required String categoryId,
  required List<String> images,
  required List<String> colors,
  required int stock,
  required double ratingSum,
  required int ratingCount,
  required double ratingAvg,
  required bool isActive,
  double? oldPrice,
  double discountPercent = 0,
  List<String> keywords = const [],
  DateTime? createdAt,
})
```

`toFirestore()` trims `name`/`description`, derives `nameLower`, and rounds
`price`/`oldPrice` to 2 decimals. `Product.fromFirestore(snapshot)` is the
inverse.

### `disableProduct`

```dart
Future<void> disableProduct(String id)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `String` | yes | Product ID to set `isActive: false`. |

**Rules:** admin only.

### `encodeProductImage`

```dart
static String encodeProductImage({
  required Uint8List bytes,
  required String contentType,
})
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `bytes` | `Uint8List` | yes | Image data up to 95 KiB. |
| `contentType` | `String` | yes | Must be `image/jpeg`, `image/png`, or `image/webp`. |

**Returns:** a `data:image/<type>;base64,...` string for `products/{productId}.images`.
This method does not upload or write to Firebase. `saveProduct` validates that
all Base64 image data URIs for a product total no more than 128 KiB before
writing the product document. Existing HTTP(S) image URLs are kept for
backwards compatibility.
**Throws:** `ArgumentError` for unsupported image types, empty/oversized image
bytes, malformed Base64 data, or an aggregate above the document budget.

### `reviews`

```dart
Future<List<Review>> reviews(String productId)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `productId` | `String` | yes | Product whose reviews are read. |

Public read.

### `recalculateRatings`

```dart
Future<void> recalculateRatings(String productId)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `productId` | `String` | yes | Product whose `ratingSum`, `ratingCount`, `ratingAvg` are rebuilt from its reviews. |

**Rules:** admin only.

### `saveBanner`

```dart
Future<void> saveBanner(String id, BannerModel banner)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `String` | yes | Banner document ID. |
| `banner` | `BannerModel` | yes | Banner payload. |

**Rules:** admin only.

#### `BannerModel`

```dart
const BannerModel({
  required String id,
  required String title,
  required String subtitle,
  required String link,
  required bool active,
  String? image,
})
```

### `saveCoupon`

```dart
Future<void> saveCoupon(Coupon coupon)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `coupon` | `Coupon` | yes | Document ID is `coupon.code`. |

**Rules:** admin only.

#### `Coupon`

```dart
const Coupon({
  required String code,
  required String type,        // 'percent' or 'fixed'
  required double value,
  required double minSubtotal,
  required DateTime? expiresAt,
  required bool active,
  int usageLimit = 0,
  int usedCount = 0,
})
```

`discountFor(subtotal)` returns the 2-decimal discount: `subtotal * value / 100`
for `percent`, otherwise `min(value, subtotal)`.

### `adminCoupons`

```dart
Future<List<Coupon>> adminCoupons()
```

No parameters. Returns every coupon.
**Rules:** admin only.

### `redemptionCount`

```dart
Future<int> redemptionCount(String code)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `code` | `String` | yes | Coupon code. |

Counts documents in `coupons/{code}/redemptions`.
**Rules:** admin only.

---

## `CouponRepository`

### Constructor

```dart
CouponRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
```

| Parameter | Type | Required | Default |
| --- | --- | --- | --- |
| `firestore` | `FirebaseFirestore?` | no | `FirebaseFirestore.instance` |
| `auth` | `FirebaseAuth?` | no | `FirebaseAuth.instance` |

### `validate`

```dart
Future<Coupon> validate(String code, double subtotal)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `code` | `String` | yes | Coupon code; trimmed and upper-cased. |
| `subtotal` | `double` | yes | Order subtotal used for the minimum check. |

**Returns:** the valid `Coupon`.
**Throws:** `StateError` for each rejection:

| Condition | Message |
| --- | --- |
| signed out | `Sign in before using a coupon.` |
| missing document | `Coupon code was not found.` |
| `active == false` | `This coupon is not active.` |
| bad type/value | `Coupon configuration is invalid.` |
| expired / no expiry | `This coupon has expired.` |
| `subtotal < minSubtotal` | `Order does not meet the coupon minimum.` |
| redemption doc exists | `This coupon was already used.` |

---

## `OrderRepository`

### Constructor

```dart
OrderRepository({
  FirebaseFirestore? firestore,
  FirebaseAuth? auth,
  ProductRepository? products,
  CouponRepository? coupons,
})
```

| Parameter | Type | Required | Default |
| --- | --- | --- | --- |
| `firestore` | `FirebaseFirestore?` | no | `FirebaseFirestore.instance` |
| `auth` | `FirebaseAuth?` | no | `FirebaseAuth.instance` |
| `products` | `ProductRepository?` | no | built from `firestore` |
| `coupons` | `CouponRepository?` | no | built from `firestore` + `auth` |

### `statuses`

```dart
static const List<String> statuses = [
  'placed', 'packed', 'shipped', 'delivered', 'cancelled',
];
```

Allowed transitions: `placed → packed | cancelled`, `packed → shipped |
cancelled`, `shipped → delivered`. Terminal: `delivered`, `cancelled`.

### `createOrder`

```dart
Future<String> createOrder({
  required List<CartItem> items,
  required SavedAddress address,
  String? couponCode,
  String? idempotencyKey,
})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `items` | `List<CartItem>` | yes | — | 1–30 line items. |
| `address` | `SavedAddress` | yes | — | Validated delivery address. |
| `couponCode` | `String?` | no | `null` | Validated via `CouponRepository.validate`. |
| `idempotencyKey` | `String?` | no | random 32-char key | Must match `^[A-Za-z0-9-]{8,64}$`. |

Flow: validate items/address → load `config/app` → compute `subtotal`,
`shipping` (free at/above `shippingThreshold`, else `shippingFee`), `discount`,
`total` → write the order **and** the coupon redemption in one batch.

Order ID is `{uid}_{idempotencyKey}`, so retrying with the same key is safe.
Initial state: `status: placed`, `payment: {method: cod, status: pending}`,
`number: SH-XXXXXXXX`, `createdAt: serverTimestamp`, plus estimated delivery
dates from the config.

**Returns:** the new order ID.
**Throws:** `StateError` for signed-out, 1–30 item count, invalid item
quantity/price, invalid address, invalid shop config, or a total outside
`(0, maxCodTotal]`. `ArgumentError` for a malformed `idempotencyKey`.
`StateError` from coupon validation.
**Rules:** signed-in owner creates the order and redemption.

#### `CartItem`

```dart
const CartItem({
  required String productId,
  required String name,
  required String image,
  required double price,
  required int qty,
  String? color,
})
```

#### `SavedAddress`

```dart
const SavedAddress({
  required String label,      // 1–30 chars
  required String fullName,   // 2–60 chars
  required String phone,      // 6–20 chars
  required String street,     // 3–120 chars
  required String city,       // 2–60 chars
  required String postalCode, // <= 12 chars
})
```

### `myOrders`

```dart
Stream<List<ShopOrder>> myOrders({String? status})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `status` | `String?` | no | `null` | Filter to one status. |

Emits the signed-in user's orders, newest first. Returns an empty stream when
signed out.

### `allOrders`

```dart
Stream<List<ShopOrder>> allOrders({String? status})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `status` | `String?` | no | `null` | Filter to one status. |

Emits every order, newest first. **Rules:** admin only; customers get
`permission-denied`.

### `orderById`

```dart
Future<ShopOrder?> orderById(String id)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `String` | yes | Order document ID. |

**Returns:** the order, or `null`.
**Rules:** owner or admin.

### `cancelOrder`

```dart
Future<void> cancelOrder(String id)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `String` | yes | Order to cancel. |

Appends a `cancelled` history entry.
**Throws:** `StateError` when missing, not owned by the caller, or not `placed`.
**Rules:** owner.

### `verifyCurrentSubtotal`

```dart
Future<double> verifyCurrentSubtotal(ShopOrder order)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `order` | `ShopOrder` | yes | Order whose items are re-priced. |

Re-reads each product and returns `sum(current price × qty)`, or `double.nan`
if any product no longer exists.

### `adminTransition`

```dart
Future<void> adminTransition(String orderId, String nextStatus)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `orderId` | `String` | yes | Order to advance. |
| `nextStatus` | `String` | yes | One of `statuses`. |

Runs a pre-flight check, then a Firestore transaction that:

- rejects an invalid transition;
- on `→ packed`, verifies `productIds` match the item snapshots, re-prices the
  items and rejects if current prices differ from the order subtotal, then
  **decrements** stock;
- on `packed → cancelled`, **restores** stock;
- appends the status history entry;
- sets `payment.status` to `paid` on `delivered`, otherwise `pending`.

**Throws:** `StateError` for missing order, invalid transition, product ID
mismatch, price drift, insufficient stock, or a deleted product.
**Rules:** admin only.

### `productIdsMatchItems`

```dart
@visibleForTesting
static bool productIdsMatchItems(List<CartItem> items, List<String> productIds)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `items` | `List<CartItem>` | yes | Item snapshots. |
| `productIds` | `List<String>` | yes | Stored product ID list. |

Returns `true` when the two lists have the same length and identical IDs in the
same order.

### `ShopOrder`

Read-only projection returned by the order methods:

`id`, `userId`, `number`, `items` (`List<CartItem>`), `productIds`
(`List<String>`), `address` (`SavedAddress`), `payment`
(`Map<String, dynamic>`), `subtotal`, `shipping`, `discount`, `total`,
`status`, `statusHistory` (`List<OrderHistoryEntry>`), `createdAt`,
`estimatedFrom`, `estimatedTo`, `couponCode`.

---

## `ReviewRepository`

### Constructor

```dart
ReviewRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
```

| Parameter | Type | Required | Default |
| --- | --- | --- | --- |
| `firestore` | `FirebaseFirestore?` | no | `FirebaseFirestore.instance` |
| `auth` | `FirebaseAuth?` | no | `FirebaseAuth.instance` |

### `submitReview`

```dart
Future<void> submitReview({
  required String productId,
  required String orderId,
  required int rating,
  required String text,
})
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `productId` | `String` | yes | Reviewed product. |
| `orderId` | `String` | yes | The caller's **delivered** order containing the product. |
| `rating` | `int` | yes | `1`–`5`. |
| `text` | `String` | yes | Trimmed; at most 500 chars. |

Writes `products/{productId}/reviews/{uid}` and bumps `ratingSum`,
`ratingCount`, `ratingAvg` in one transaction.

**Throws:** `StateError` when signed out, the order is not the caller's
delivered order containing the product, or the product was already reviewed.
`ArgumentError` for a rating outside 1–5 or text longer than 500 chars.
**Rules:** owner creates the review; customers cannot update or delete it.

#### `Review`

```dart
const Review({
  required String userId,
  required String userName,
  required int rating,
  required String text,
  required String orderId,
  required DateTime? createdAt,
})
```

`toMap()` always writes `createdAt` as `FieldValue.serverTimestamp()`.

---

## `NotificationsRepository`

Derived, device-local notifications built from active banners and the user's
order history. Read-state is stored in `LocalStore`.

### Constructor

```dart
NotificationsRepository({
  required LocalStore localStore,
  ProductRepository? products,
  OrderRepository? orders,
  FirebaseAuth? auth,
})
```

| Parameter | Type | Required | Default |
| --- | --- | --- | --- |
| `localStore` | `LocalStore` | yes | — |
| `products` | `ProductRepository?` | no | `ProductRepository()` |
| `orders` | `OrderRepository?` | no | `OrderRepository()` |
| `auth` | `FirebaseAuth?` | no | `FirebaseAuth.instance` |

### `list`

```dart
Future<List<ShopNotification>> list({bool unreadOnly = false})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `unreadOnly` | `bool` | no | `false` | Return only notifications after `notificationsLastSeen`. |

Emits one notification per active banner (`banner-{id}`) and one per order
status-history entry (`order-{orderId}-{status}`), newest first. Returns `[]`
when signed out.

#### `ShopNotification`

`id`, `title`, `body`, `at` (`DateTime`), `link` (`String?`), `isRead`
(`bool`).

### `markSeen`

```dart
Future<void> markSeen()
```

No parameters. Stores `now` as the user's last-seen timestamp; subsequent
`list(unreadOnly: true)` calls return only newer notifications.

---

## `AdminDataRepository`

Raw document browser used by the admin dashboard.

### Constructor

```dart
AdminDataRepository({FirebaseFirestore? firestore})
```

| Parameter | Type | Required | Default |
| --- | --- | --- | --- |
| `firestore` | `FirebaseFirestore?` | no | `FirebaseFirestore.instance` |

### `loadPage`

```dart
Future<AdminDataPage> loadPage(
  String collectionPath, {
  required int pageSize,
  AdminDataCursor? after,
})
```

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `collectionPath` | `String` | yes | — | Collection name, e.g. `categories`. |
| `pageSize` | `int` | yes | — | Maximum documents per page. |
| `after` | `AdminDataCursor?` | no | `null` | Cursor from the previous page. |

Orders by document ID and returns
`AdminDataPage { records, cursor, hasMore }` where each `AdminDataRecord` has
`id` and `data`.
**Rules:** admin only.

### `addDocument`

```dart
Future<void> addDocument(
  String collectionPath,
  String documentId,
  Map<String, dynamic> data,
)
```

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `collectionPath` | `String` | yes | Target collection. |
| `documentId` | `String` | yes | Explicit ID (trimmed). Empty → auto-generated ID via `add`. |
| `data` | `Map<String, dynamic>` | yes | Document fields. |

Uses a transaction for explicit IDs.
**Throws:** `DuplicateAdminDocumentException` when the ID already exists.
**Rules:** admin only.

### `toJsonValue` / `fromJsonValue`

```dart
static Object? toJsonValue(Object? value)
static Object? fromJsonValue(Object? value)
```

Recursively convert Firestore values for the JSON editor:

| Firestore value | JSON representation |
| --- | --- |
| `Timestamp` | ISO-8601 string |
| `GeoPoint` | `{ "latitude": num, "longitude": num }` |
| `DocumentReference` | path string |
| `Map` / `Iterable` | converted recursively |

`fromJsonValue` also understands two markers:

| Marker | Produces |
| --- | --- |
| `{ "__timestamp": "<ISO-8601>" }` | `Timestamp` |
| `{ "__serverTimestamp": true }` | `FieldValue.serverTimestamp()` |

An invalid `__timestamp` throws `FormatException`.

---

## Supporting models

### `Category`

```dart
const Category({
  required String id,
  required String name,
  String? icon,
  int order = 0,
})
```

Returned by `ProductRepository.categories()`, ordered by `order`.

### `OrderHistoryEntry`

```dart
const OrderHistoryEntry({required String status, required DateTime at})
```

One entry in `ShopOrder.statusHistory`.

### Admin data page types

| Type | Fields |
| --- | --- |
| `AdminDataRecord` | `String id`, `Map<String, dynamic> data` |
| `AdminDataCursor` | `DocumentSnapshot<Map<String, dynamic>> snapshot` |
| `AdminDataPage` | `List<AdminDataRecord> records`, `AdminDataCursor? cursor`, `bool hasMore` |

### `DuplicateAdminDocumentException`

```dart
const DuplicateAdminDocumentException()
```

Thrown by `AdminDataRepository.addDocument` when the explicit document ID
already exists.

---

## Helpers

### `money`

```dart
double money(num value)
```

Rounds to 2 decimals: `(value * 100).roundToDouble() / 100`.

### `generatedOrderKey`

```dart
@visibleForTesting
String generatedOrderKey()
```

Returns a random 32-character idempotency key matching
`^[A-Za-z0-9-]{8,64}$`.

---

## Error summary

| Error | Typical cause |
| --- | --- |
| `StateError` | Signed out, wrong owner, invalid status transition, missing/expired coupon, price drift, insufficient stock, invalid review order. |
| `ArgumentError` | Unsupported `pageSize`, unsupported image type, image > 95 KiB, Base64 image data > 128 KiB per product, bad `idempotencyKey`, invalid config, rating out of range, review text > 500 chars. |
| `DuplicateAdminDocumentException` | `addDocument` with an existing document ID. |
| `FormatException` | `fromJsonValue` with an invalid `__timestamp`. |
| `FirebaseAuthException` | Wrong credentials, duplicate email, weak password, unknown reset email. |
| `FirebaseException` (`permission-denied`) | Customer/admin rule violation, anonymous access to protected data, forbidden order delete. |

## Running the coverage suite

```bash
# Recommended: emulators, no production data touched
flutter emulators --launch <emulator-id>
firebase emulators:start --project demo-shoply --only auth,firestore
node tools/create_admin.js   # with FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099
flutter run -t lib/api_test.dart \
  --dart-define=USE_FIREBASE_EMULATORS=true \
  --dart-define=API_TEST_AUTORUN=true
```

`lib/api_test.dart` prints `PASS` / `FAIL` / `SKIP` per endpoint and shows a live
dashboard. Against the emulators it reports **69 / 69 passing**.
