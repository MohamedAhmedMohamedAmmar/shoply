import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../features_test/admin/admin_dashboard.dart';
import '../model/shop_order.dart';
import 'addresses_view.dart';
import 'edit_profile_view.dart';
import 'my_orders_view.dart';
import 'notifications_view.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Profile tab: identity header, Orders/Wishlist/Delivered stats and the
/// account menu. No loyalty points and no profile photo, per spec.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  AppDependencies? _deps;
  Future<List<String>>? _wishlistIds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _deps ??= AppScope.of(context);
    final user = _deps!.auth.currentUser;
    if (user != null && _wishlistIds == null) {
      _wishlistIds = _deps!.wishlists.ids(user.uid);
    }
  }

  void _refresh() => setState(() {
    final user = _deps?.auth.currentUser;
    _wishlistIds = user == null ? null : _deps!.wishlists.ids(user.uid);
  });

  Future<void> _openEditProfile() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const EditProfileView()),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _confirmLogout() async {
    final deps = _deps!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Log out?'),
        content: const Text(
          'You will need to sign in again to continue.',
          style: TextStyle(color: shoplyMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out', style: TextStyle(color: shoplyDanger)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      // No setState afterwards: AuthGate tears this tree down on sign-out.
      await deps.auth.signOut();
    } catch (error) {
      if (mounted) _snack(errorText(error));
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final deps = _deps;
    if (deps == null) return const SizedBox.shrink();
    final user = deps.auth.currentUser;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      children: [
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: shoplyPrimarySoft,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  profileInitials(user.displayName, user.email),
                  style: const TextStyle(
                    color: shoplyPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (user.displayName ?? '').isEmpty
                        ? user.email ?? 'Shoply customer'
                        : user.displayName!,
                    style: const TextStyle(
                      color: shoplyInk,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.email ?? '—',
                    style: const TextStyle(color: shoplyMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _StatsCard(deps: deps, wishlistIds: _wishlistIds),
        const SizedBox(height: 16),
        Container(
          decoration: shoplyCardDecoration(),
          child: Column(
            children: [
              _MenuRow(
                icon: Icons.receipt_long_outlined,
                label: 'My Orders',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const MyOrdersView()),
                ),
              ),
              _divider(),
              _MenuRow(
                icon: Icons.person_outline,
                label: 'Edit Profile',
                onTap: _openEditProfile,
              ),
              _divider(),
              _MenuRow(
                icon: Icons.location_on_outlined,
                label: 'Addresses',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AddressesView(),
                  ),
                ),
              ),
              _divider(),
              _MenuRow(
                icon: Icons.notifications_outlined,
                label: 'Notifications',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        NotificationsView(repository: deps.notifications),
                  ),
                ),
              ),
              if (widget.isAdmin) ...[
                _divider(),
                _MenuRow(
                  icon: Icons.admin_panel_settings_outlined,
                  label: 'Admin tools',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdminDashboard(),
                    ),
                  ),
                ),
              ],
              _divider(),
              _MenuRow(
                icon: Icons.logout,
                label: 'Log out',
                danger: true,
                onTap: _confirmLogout,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider() =>
      const Divider(height: 1, thickness: 1, color: shoplyBorder, indent: 14);
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.deps, this.wishlistIds});

  final AppDependencies deps;
  final Future<List<String>>? wishlistIds;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: shoplyCardDecoration(),
    child: Row(
      children: [
        Expanded(
          child: StreamBuilder<List<ShopOrder>>(
            stream: deps.orders.myOrders(),
            builder: (context, snapshot) {
              final orders = snapshot.data;
              final delivered = orders
                  ?.where((order) => order.status == 'delivered')
                  .length;
              return Row(
                children: [
                  Expanded(
                    child: _StatTile(count: orders?.length, label: 'Orders'),
                  ),
                  _statDivider(),
                  Expanded(
                    child: _StatTile(count: delivered, label: 'Delivered'),
                  ),
                ],
              );
            },
          ),
        ),
        _statDivider(),
        Expanded(
          child: FutureBuilder<List<String>>(
            future: wishlistIds,
            builder: (context, snapshot) =>
                _StatTile(count: snapshot.data?.length, label: 'Wishlist'),
          ),
        ),
      ],
    ),
  );

  Widget _statDivider() => Container(width: 1, height: 32, color: shoplyBorder);
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.count, required this.label});

  final int? count;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        count == null ? '–' : '$count',
        style: const TextStyle(
          color: shoplyPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(color: shoplyMuted, fontSize: 11)),
    ],
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: danger
                  ? shoplyDanger.withValues(alpha: 0.10)
                  : shoplyPrimarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: danger ? shoplyDanger : shoplyPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: danger ? shoplyDanger : shoplyInk,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(Icons.chevron_right, color: shoplyMuted, size: 20),
        ],
      ),
    ),
  );
}
