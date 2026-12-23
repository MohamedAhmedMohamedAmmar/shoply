# Shoply data-access map

The Flutter UI calls repositories in `lib/repository/`. No client
code accesses a Firestore `users` collection; identity comes from Firebase
Auth. “Admin” below means an ID token carrying the custom claim
`admin: true`. Unmatched Firestore paths are denied by default. Product image
data is stored in Firestore; the app does not use Firebase Cloud Storage.

## Repository methods and Firebase paths

| Repository / method | Firestore path or local data | Access granted by |
|---|---|---|
| `AuthRepository.signIn`, `signUp`, `sendPasswordReset`, `signOut`, `isAdmin` | Firebase Authentication only | Firebase Auth email/password; admin claim is assigned by trusted Admin SDK tooling |
| `LocalStore.*` (cart, searches, phone, onboarding, notification timestamp) | SharedPreferences only; keys `shoply.<uid>.*` | Device-local storage; no Firestore rule |
| `WishlistRepository.ids`, `WishlistRepository.save` | `wishlists/{uid}` | Owner-only `get`, create, and update; list and delete denied |
| `SavedAddressRepository.list`, `SavedAddressRepository.save` | `savedAddresses/{uid}` | Owner-only `get`, create, and update; list and delete denied |
| `ProductRepository.list` | `products` query | `match /products/{pid}: allow read: if true`; Firestore filters active products, category, color, and name prefix; price/rating filters are applied during cursor scanning |
| `ProductRepository.getById` | `products/{productId}` | Public product read |
| `ProductRepository.categories` | `categories` query | `match /categories/{id}: allow read: if true` |
| `ProductRepository.banners` | `banners` query | `match /banners/{id}: allow read: if true` |
| `ProductRepository.appConfig` | `config/app` | `match /config/{doc}: allow read: if true` |
| `ProductRepository.saveProduct` | `products/{productId}` | Admin may create; admin updates are permitted by the product rule |
| `ProductRepository.disableProduct` | `products/{productId}` | Admin product update |
| `ProductRepository.encodeProductImage` | Local image bytes to a Base64 data URI | No network request; validates image type and per-image size |
| `ProductRepository.saveProduct` | `products/{productId}` including `images[]` Base64 data | Admin product write rule; enforces a combined 128 KiB Base64 data-URI budget |
| `ProductRepository.reviews` | `products/{productId}/reviews` query | Public review read |
| `ProductRepository.recalculateRatings` | `products/{productId}` and its `reviews` | Admin may read reviews and update product aggregates |
| `ProductRepository.saveBanner` | `banners/{bannerId}` | Admin banner write |
| `ProductRepository.saveConfig` | `config/app` | Admin config write |
| `ProductRepository.saveCoupon`, `adminCoupons` | `coupons/{CODE}` and collection query | Admin coupon create/update/list |
| `ProductRepository.redemptionCount` | `coupons/{CODE}/redemptions` query | Admin redemption read |
| `CouponRepository.validate` | `coupons/{CODE}` then `coupons/{CODE}/redemptions/{uid}` | Signed-in `get` of a coupon; owner or admin may read a redemption |
| `OrderRepository.createOrder` | `orders/{uid}_{idempotencyKey}`; optional `coupons/{CODE}/redemptions/{uid}` | Authenticated owner order-create rule validates order fields, totals, COD, and coupon redemption in the same WriteBatch |
| `OrderRepository.myOrders` | `orders` query filtered by `userId == auth.uid` | Owner order read rule |
| `OrderRepository.allOrders` | `orders` query, optionally filtered by status | Admin order read rule |
| `OrderRepository.orderById` | `orders/{orderId}` | Owner or admin order read rule |
| `OrderRepository.cancelOrder` | `orders/{orderId}` | Owner may change only `placed → cancelled` and append status history |
| `OrderRepository.verifyCurrentSubtotal` | `products/{productId}` reads for order items | Public product read; admin screen uses this before packing |
| `OrderRepository.adminTransition` | `orders/{orderId}` and products in the order when packing/restoring stock | Admin may perform allowed order status transitions and write products; stock and order transition share a Firestore transaction |
| `ReviewRepository.submitReview` | `orders/{orderId}`, `products/{productId}`, and `products/{productId}/reviews/{uid}` | Owner reads own order; product/reviews are public; create-only review and aggregate update must pass together in one transaction |
| `NotificationsRepository.list` | Owner orders plus active `banners` | Owner order read and public banner read; notifications are derived only |
| `NotificationsRepository.markSeen` | SharedPreferences only | Device-local storage |
| `AdminDataBrowser` | Selected public catalog/admin collections | Individual Firestore rules; it does not add client-side authorization to the rules |

## Sensitive write boundaries

- Customers cannot change product price, inventory, ratings, coupons, banners,
  configuration, or order status other than cancelling their own placed order.
- Coupon creation and usage validation never list coupons on the customer path.
- Order stock changes are admin-managed; packing checks current snapshot totals
  and stock before committing order status and stock changes together in a
  transaction.
- Reviews are create-only and are tied to the same user's delivered order and
  product; rating aggregates are changed in the same transaction.
- There are no Firestore user profile, cart, notification, or counter documents.
- Wishlist IDs and saved addresses are stored in the dedicated UID-scoped
  documents above, never under a `users` collection. Existing local entries
  are retained on-device and are not automatically migrated.

For exact fields and rule semantics see [`SCHEMA.md`](SCHEMA.md) and
[`COPILOT_FIREBASE.md`](COPILOT_FIREBASE.md). For every repository method with
its full parameter list, return value, and thrown errors, see
[`API_REFERENCE.md`](API_REFERENCE.md).
