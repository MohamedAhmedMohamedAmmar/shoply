# Shoply Firebase schema

The backend is Firebase Authentication and Cloud Firestore only. Product
images are stored as Base64 data URIs in Firestore; non-Firebase external image
URLs are also supported for seed placeholders.
There are no Cloud Functions, REST endpoints, Firestore `users` collection, or
active `counters` collection. Firebase Auth is the only user identity store.
Wishlist IDs and saved addresses use owner-only UID-scoped Firestore documents.
Cart and other device preferences remain local and are keyed by the Auth UID.

## Firestore collections

### `products/{productId}`

Public product catalog. Product reads are public; product creation, deletion,
and non-rating updates require the `admin: true` custom claim.

| Field | Type | Purpose |
|---|---|---|
| `name` | string | Display name |
| `nameLower` | string | Lowercase name used for prefix search |
| `keywords` | string[] | Lowercase words and prefixes of at least two characters |
| `description` | string | Product description |
| `price` | number | Current unit price, rounded to two decimals |
| `oldPrice` | number, optional | Previous price |
| `discountPercent` | number | Display discount derived from old and current price |
| `categoryId` | string | ID in `categories` |
| `images` | string[] | `data:image/<type>;base64,...` strings or non-Firebase external HTTP(S) image URLs |
| `colors` | string[] | Hex color values |
| `stock` | integer | Admin-managed available units |
| `ratingSum` | number | Sum of review ratings |
| `ratingCount` | integer | Number of reviews |
| `ratingAvg` | number | `ratingSum / ratingCount`, or zero when there are no reviews |
| `isActive` | boolean | Whether the storefront lists the product |
| `createdAt` | Timestamp | Creation time |

### `products/{productId}/reviews/{uid}`

Reviews are public, create-only by the matching signed-in UID, and must refer to
that user's delivered order containing the product. Review creation and the
product rating aggregate update happen in one Firestore transaction.

Fields: `userId` (string), `userName` (string from Auth display name),
`rating` (integer 1–5), `text` (string, at most 500 characters), `orderId`
(string), and `createdAt` (server Timestamp). Admins may delete a review; users
cannot edit one.

### `categories/{categoryId}`

Public catalog taxonomy: `name` (string), `icon` (string), and `order`
(integer). Writes require the admin claim.

### `banners/{bannerId}`

Public storefront promotions: `title` (string), `subtitle` (string), `link`
(string formatted as `category:<id>` or `product:<id>`), and `active` (boolean).
Writes require the admin claim.

### `config/app`

Public checkout and support settings: `shippingThreshold` (number),
`shippingFee` (number), `maxCodTotal` (number), `currency` (string),
`deliveryDaysMin` (integer), `deliveryDaysMax` (integer), `supportPhone`
(string), `supportEmail` (string), `termsUrl` (string), and `privacyUrl`
(string). Writes require the admin claim. The Flutter repository caches this
document for the session.

### `config/trending`

Public search suggestions: `terms` (string[]). Writes require the admin claim.

### `wishlists/{uid}`

Private wishlist document for the matching Firebase Auth UID. Only the owner
may get, create, or update it; list and delete are denied. Existing local
wishlist IDs are not automatically migrated.

| Field | Type | Purpose |
|---|---|---|
| `productIds` | string[] | Saved product IDs; at most 500 |
| `updatedAt` | Timestamp | `FieldValue.serverTimestamp()` |

### `savedAddresses/{uid}`

Private ordered address list for the matching Firebase Auth UID. Only the
owner may get, create, or update it; list and delete are denied. Existing local
addresses are not automatically migrated.

| Field | Type | Purpose |
|---|---|---|
| `addresses` | map[] | Ordered snapshots with `label`, `fullName`, `phone`, `street`, `city`, and `postalCode`; at most 20 |
| `updatedAt` | Timestamp | `FieldValue.serverTimestamp()` |

### `coupons/{CODE}`

Customers may fetch a coupon document by exact code but cannot list or change
coupons. Fields: `type` (`percent` or `fixed`), `value` (number),
`minSubtotal` (number), `expiresAt` (Timestamp), `active` (boolean),
`usageLimit` (integer, informational), and `usedCount` (integer,
admin-maintained/informational).

### `coupons/{CODE}/redemptions/{uid}`

One redemption per authenticated customer and coupon. Created in the same
WriteBatch as the associated order. Fields: `userId` (string), `orderId`
(string), `createdAt` (server Timestamp). A redemption cannot be edited or
deleted by a customer. Admins can read redemptions.

### `orders/{uid}_{idempotencyKey}`

Customers can create a COD order with a single Firestore WriteBatch and can
read their own orders. Admins can read all orders and perform valid lifecycle
transitions. No client can delete an order.

| Field | Type | Purpose |
|---|---|---|
| `userId` | string | Firebase Auth UID |
| `number` | string | `SH-` plus eight uppercase alphanumeric characters |
| `items` | map[] | Purchase snapshots: `productId`, `name`, `image`, `price`, `qty`, optional `color` |
| `productIds` | string[] | Product IDs in the same order as `items` |
| `address` | map | Snapshot: `label`, `fullName`, `phone`, `street`, `city`, `postalCode` |
| `payment` | map | Always `{method: "cod", status: "pending"}` on creation; paid only on delivery |
| `subtotal`, `shipping`, `discount`, `total` | number | Two-decimal checkout amounts |
| `couponCode` | string, optional | Coupon associated with this order |
| `status` | string | `placed`, `packed`, `shipped`, `delivered`, or `cancelled` |
| `statusHistory` | map[] | `{status, at}` entries; `at` is a client Timestamp |
| `createdAt` | Timestamp | `FieldValue.serverTimestamp()` |
| `estimatedFrom`, `estimatedTo` | Timestamp | Delivery estimate from app configuration |

Allowed transitions are `placed → packed → shipped → delivered`; cancellation is
allowed from `placed` or `packed`. Customers may only cancel their own `placed`
order. Packing decrements product stock in the same Firestore transaction as
the admin status update; cancelling a packed order restores it in that
transaction. Before packing, the admin also checks that `productIds` matches
the product IDs in the order's item snapshots.

Checkout calculations:

```text
subtotal = Σ item.price × item.qty
shipping = subtotal >= config.shippingThreshold ? 0 : config.shippingFee
discount = percent ? subtotal × coupon.value / 100 : min(coupon.value, subtotal)
total = subtotal + shipping − discount
```

Rules compare totals with a 0.005 tolerance and enforce the configured COD
maximum. The admin screen compares order snapshots with current product prices
before packing.

New image uploads are compressed by the admin picker and limited to 95 KiB
each, with a combined Base64 data-URI budget of 128 KiB per product. This
preserves room under Firestore's 1 MiB document limit and avoids duplicating
embedded image bytes into order snapshots. Because product queries include
image fields, keep images small: a catalog page downloads each returned image
with its product document.

## Device-local data

Local keys are prefixed with `shoply.<uid>.` and remain on the device:

| Key suffix | Stored value |
|---|---|
| `cart` | Product snapshot items and quantities |
| `recentSearches` | Recent query strings |
| `phone` | Profile phone |
| `onboarding` | Onboarding completion flag |
| `notificationsLastSeen` | Local last-seen timestamp for derived notifications |

Legacy local `wishlist` and `addresses` keys are left untouched on existing
devices, but the active app reads and writes those features through Firestore.

Notifications are derived from order status history and active banners; there
are no notification documents, push tokens, or server functions.

## Security and known limits

- Admin authorization uses only the Firebase Auth custom claim `admin: true`.
- Rules default-deny all paths not explicitly matched, including `/users` and
  `/counters`.
- Rules cannot loop through order items to compare each snapshot price with the
  product's live price; the admin packing check is the mitigation.
- Rules cannot verify that an order's `productIds` matches its item snapshots;
  the admin refuses to pack mismatched orders.
- Stock is decremented at packing, so an order may be placed while stock is
  still available and later fail packing if inventory was consumed elsewhere.
- Coupon limits are per-user redemptions; global usage limits are informational.
- Status history timestamps are client-generated because server timestamps are
  not supported inside array elements.
- Before deploying these rules to an existing project, migrate product rating
  aggregates and ensure each order's `productIds` matches its item snapshots.
- Local preferences do not sync between devices.
- Notifications are in-app only; no push delivery is configured.
