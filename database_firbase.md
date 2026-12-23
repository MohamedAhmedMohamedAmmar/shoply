# Shoply database reference

The current Firebase schema and access model are documented in
[`docs/SCHEMA.md`](docs/SCHEMA.md) and
[`docs/DATA_ACCESS.md`](docs/DATA_ACCESS.md). The source of truth for
application behavior, security rules, and the emulator test matrix is
[`docs/COPILOT_FIREBASE.md`](docs/COPILOT_FIREBASE.md).

Shoply uses Firebase Authentication for identity and does not store user
profiles in Firestore. Wishlist IDs and saved addresses are stored in
owner-only `wishlists/{uid}` and `savedAddresses/{uid}` documents. Cart, phone,
search, onboarding, and notification state remain device-local.
