import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/saved_address.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Add Address / edit an existing one. Pops with `true` once saved.
///
/// The saved address list is ordered: index 0 is the default address, so
/// "Set as default address" just moves the address to the front.
class AddAddressView extends StatefulWidget {
  const AddAddressView({super.key, this.existing, this.editIndex, this.onBack});

  final SavedAddress? existing;
  final int? editIndex;
  final VoidCallback? onBack;

  @override
  State<AddAddressView> createState() => _AddAddressViewState();
}

class _AddAddressViewState extends State<AddAddressView> {
  static const _labels = ['Home', 'Work', 'Other'];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _postal = TextEditingController();

  AppDependencies? _deps;
  String _label = 'Home';
  bool _isDefault = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _name.text = existing.fullName;
      _phone.text = existing.phone;
      _street.text = existing.street;
      _city.text = existing.city;
      _postal.text = existing.postalCode;
      _label = _labels.contains(existing.label) ? existing.label : 'Other';
      _isDefault = widget.editIndex == 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null) {
      _deps = AppScope.of(context);
      if (widget.existing == null) _prefill();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    _city.dispose();
    _postal.dispose();
    super.dispose();
  }

  /// New address: start from the name on the account and the saved phone.
  Future<void> _prefill() async {
    final user = _deps!.auth.currentUser;
    final uid = user?.uid;
    if (uid == null) return;
    final phone = await _deps!.localStore.phone(uid);
    if (!mounted) return;
    if (_name.text.isEmpty) _name.text = user?.displayName ?? '';
    if (_phone.text.isEmpty) _phone.text = phone;
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String? _validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter the full name.';
    if (trimmed.length < 2) return 'Name must be at least 2 characters.';
    if (trimmed.length > 60) return 'Name must be at most 60 characters.';
    return null;
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter a phone number.';
    if (!RegExp(r'^\+?[0-9\s\-()]+$').hasMatch(trimmed)) {
      return 'Enter a valid phone number.';
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (trimmed.length < 6 || digits.length < 6) {
      return 'Phone number must be at least 6 digits.';
    }
    if (trimmed.length > 20 || digits.length > 15) {
      return 'Phone number is too long.';
    }
    return null;
  }

  String? _validateStreet(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter the address.';
    if (trimmed.length < 3) return 'Address must be at least 3 characters.';
    if (trimmed.length > 120) return 'Address must be at most 120 characters.';
    return null;
  }

  String? _validateCity(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter the city.';
    if (trimmed.length < 2) return 'City must be at least 2 characters.';
    if (trimmed.length > 60) return 'City must be at most 60 characters.';
    return null;
  }

  String? _validatePostal(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!RegExp(r'^[0-9]+$').hasMatch(trimmed)) {
      return 'Postal code must contain digits only.';
    }
    if (trimmed.length < 3 || trimmed.length > 12) {
      return 'Enter 3–12 digits.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final deps = _deps;
    final uid = deps?.auth.currentUser?.uid;
    if (deps == null || uid == null) {
      _snack('Sign in to save an address.');
      return;
    }
    setState(() {
      _saving = true;
    });
    try {
      final list = [...await deps.savedAddresses.list(uid)];
      final address = SavedAddress(
        label: _label,
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        street: _street.text.trim(),
        city: _city.text.trim(),
        postalCode: _postal.text.trim(),
      );
      final index = widget.editIndex;
      final isEdit = index != null && index >= 0 && index < list.length;
      if (isEdit) {
        list[index] = address;
      } else {
        list.add(address);
      }
      final position = isEdit ? index : list.length - 1;
      if (_isDefault && position != 0) {
        list.removeAt(position);
        list.insert(0, address);
      }
      await deps.savedAddresses.save(uid, list);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      _snack(errorText(error));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ShoplyScreen(
    title: widget.existing == null ? 'Add Address' : 'Edit Address',
    onBack: widget.onBack,
    bottom: ShoplyPrimaryButton(
      label: 'Save Address',
      isLoading: _saving,
      onPressed: _save,
    ),
    child: Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Container(
            height: 130,
            decoration: BoxDecoration(
              color: const Color(0xFFE9EBF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: shoplyBorder),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.location_on, color: shoplyPrimary, size: 34),
                SizedBox(height: 6),
                Text(
                  'Pin your location on the map',
                  style: TextStyle(
                    color: shoplyMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _name,
            maxLength: 60,
            textInputAction: TextInputAction.next,
            decoration: shoplyInputDecoration(
              label: 'Full name',
              icon: Icons.person_outline,
            ).copyWith(counterText: ''),
            validator: _validateName,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            maxLength: 20,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: shoplyInputDecoration(
              label: 'Phone number',
              icon: Icons.phone_outlined,
            ).copyWith(counterText: ''),
            validator: _validatePhone,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _street,
            maxLength: 120,
            textInputAction: TextInputAction.next,
            decoration: shoplyInputDecoration(
              label: 'Address line',
              icon: Icons.location_on_outlined,
            ).copyWith(counterText: ''),
            validator: _validateStreet,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _city,
                  maxLength: 60,
                  textInputAction: TextInputAction.next,
                  decoration: shoplyInputDecoration(
                    label: 'City',
                    icon: Icons.location_city_outlined,
                  ).copyWith(counterText: ''),
                  validator: _validateCity,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _postal,
                  maxLength: 12,
                  keyboardType: TextInputType.number,
                  decoration: shoplyInputDecoration(
                    label: 'Postal code',
                    icon: Icons.markunread_mailbox_outlined,
                  ).copyWith(counterText: ''),
                  validator: _validatePostal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Label',
            style: TextStyle(
              color: shoplyInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final label in _labels)
                ChoiceChip(
                  label: Text(label),
                  selected: _label == label,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    _label = label;
                  }),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _label == label ? shoplyPrimary : shoplyInk,
                  ),
                  selectedColor: shoplyPrimarySoft,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: _label == label ? shoplyPrimary : shoplyBorder,
                  ),
                  shape: const StadiumBorder(),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: shoplyCardDecoration(),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: shoplyPrimary,
              title: const Text(
                'Set as default address',
                style: TextStyle(
                  color: shoplyInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: _isDefault,
              onChanged: (value) => setState(() {
                _isDefault = value;
              }),
            ),
          ),
        ],
      ),
    ),
  );
}
