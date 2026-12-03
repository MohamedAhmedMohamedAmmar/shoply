import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/saved_address.dart';
import 'add_address_view.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// My Addresses. Addresses live on the device (LocalStore, keyed by the Auth
/// UID). The first address in the list is the default one.
class AddressesView extends StatefulWidget {
  const AddressesView({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<AddressesView> createState() => _AddressesViewState();
}

class _AddressesViewState extends State<AddressesView> {
  AppDependencies? _deps;
  Future<List<SavedAddress>>? _addresses;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null) {
      _deps = AppScope.of(context);
      _addresses = _load();
    }
  }

  String? get _uid => _deps?.auth.currentUser?.uid;

  Future<List<SavedAddress>> _load() async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to view your addresses.');
    return _deps!.localStore.addresses(uid);
  }

  void _reload() {
    setState(() {
      _addresses = _load();
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openEditor({SavedAddress? address, int? index}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddAddressView(existing: address, editIndex: index),
      ),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _delete(List<SavedAddress> all, int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Delete address?'),
        content: Text('Remove "${all[index].label}" from your addresses?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: shoplyDanger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final uid = _uid;
    if (uid == null) return;
    try {
      final next = [...all]..removeAt(index);
      await _deps!.localStore.saveAddresses(uid, next);
      if (mounted) _reload();
    } catch (error) {
      _snack(errorText(error));
    }
  }

  @override
  Widget build(BuildContext context) => ShoplyScreen(
    title: 'My Addresses',
    onBack: widget.onBack,
    actions: [
      IconButton(
        tooltip: 'Add address',
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
      ),
    ],
    bottom: ShoplyPrimaryButton(
      label: 'Add Address',
      onPressed: () => _openEditor(),
    ),
    child: FutureBuilder<List<SavedAddress>>(
      future: _addresses,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ShoplyMessage(
            icon: Icons.error_outline,
            title: 'Could not load addresses',
            message: errorText(snapshot.error!),
            actionLabel: 'Retry',
            onAction: _reload,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = snapshot.data!;
        if (all.isEmpty) {
          return const ShoplyMessage(
            icon: Icons.location_off_outlined,
            title: 'No saved addresses',
            message: 'Add an address to speed up checkout.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          itemCount: all.length,
          itemBuilder: (context, index) => _AddressCard(
            address: all[index],
            isDefault: index == 0,
            onEdit: () => _openEditor(address: all[index], index: index),
            onDelete: () => _delete(all, index),
          ),
        );
      },
    ),
  );
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.isDefault,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedAddress address;
  final bool isDefault;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData get _icon => switch (address.label.toLowerCase()) {
    'home' => Icons.home_outlined,
    'work' => Icons.work_outline,
    _ => Icons.location_on_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final line = [
      address.street,
      address.city,
      address.postalCode,
    ].where((part) => part.trim().isNotEmpty).join(', ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      decoration: shoplyCardDecoration().copyWith(
        border: Border.all(
          color: isDefault ? shoplyPrimary : shoplyBorder,
          width: isDefault ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: shoplyPrimarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_icon, color: shoplyPrimary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        address.label.isEmpty ? 'Address' : address.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: shoplyInk,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: shoplyPrimarySoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Default',
                          style: TextStyle(
                            color: shoplyPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  address.fullName,
                  style: const TextStyle(color: shoplyInk, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  line,
                  style: const TextStyle(
                    color: shoplyMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  address.phone,
                  style: const TextStyle(color: shoplyMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: 'Edit address',
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                tooltip: 'Delete address',
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 19,
                  color: shoplyDanger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
