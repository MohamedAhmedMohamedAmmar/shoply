# Shoply database reference

The current Firebase schema and access model are documented in
[`docs/SCHEMA.md`](docs/SCHEMA.md) and
[`docs/DATA_ACCESS.md`](docs/DATA_ACCESS.md). The source of truth for
application behavior, security rules, and the emulator test matrix is
[`docs/COPILOT_FIREBASE.md`](docs/COPILOT_FIREBASE.md).

Shoply uses Firebase Authentication for identity; it does not store user
profiles or customer-local cart, wishlist, address, phone, search, onboarding,
or notification state in Firestore.
