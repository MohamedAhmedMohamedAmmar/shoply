# Shoply — repository instructions for Copilot

Project: Flutter e-commerce app "Shoply". Backend uses Firebase Authentication
and Cloud Firestore only. Product images are Base64 data URIs stored in
`products/{productId}.images`; do not use Firebase Cloud Storage. The source of truth for schema, rules, and behavior is
`docs/COPILOT_FIREBASE.md`; read it before changing data code or security rules.

## Hard constraints

- No Cloud Functions and no Firestore `users` collection.
- Do not add Firebase Cloud Storage SDKs, rules, emulator services, or tests.
  Product images are compressed Base64 data URIs in Firestore, limited to
  95 KiB each and 128 KiB total per product.
- No user profile images or card payments; checkout is cash on delivery only.
- Never copy credentials to Firestore or commit service-account keys or `.env`
  files.
- Admin access comes only from the Firebase custom claim `admin: true`, never a
  Firestore field. Admin login accepts a username by appending `@shoply.com`
  when the input contains no `@`.
- Clients cannot set order status (except a customer's `placed` to `cancelled`
  transition), inventory, product ratings outside the review transaction, or
  coupon data.
- Never use public write rules. Default deny.
- Create orders with one Firestore WriteBatch. The order ID is
  `{uid}_{idempotencyKey}`; if a coupon is used, create
  `coupons/{code}/redemptions/{uid}` in the same batch. Set `createdAt` to
  `FieldValue.serverTimestamp()`.
- Create reviews in a Firestore transaction: create
  `products/{productId}/reviews/{uid}` and update `ratingSum`, `ratingCount`,
  and `ratingAvg` together.
- Wishlist IDs and saved addresses are stored in owner-only Firestore documents
  at `wishlists/{uid}` and `savedAddresses/{uid}`. Existing local entries are
  not migrated automatically.
- Cart, recent searches, phone, onboarding state, and notification last-seen
  state remain local, keyed by Firebase Auth UID.

## Code style

- Prefer feature-oriented folders: `lib/core`, `lib/model` (one class per
  file), `lib/repository` (one class per file), and `lib/features/<feature>`.
- UI code uses repositories rather than calling Firebase directly.
- Keep the state-management approach already used in the repository; do not
  add a framework without a demonstrated need.
- Models provide Firestore conversion methods, are null-safe, and handle
  `Timestamp` values. Round monetary values to two decimals.
- Every list screen handles loading, empty, error, and retry states.
- After changing Firestore rules, run the rules tests in `tests/` against the
  emulator before recommending deployment.
