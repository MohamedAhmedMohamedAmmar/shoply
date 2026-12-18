import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Edit Profile screen: name is stored on the Firebase Auth user, phone is
/// stored device-locally (per Firestore rules there is no users collection).
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  AppDependencies? _deps;
  bool _prefilled = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    final deps = AppScope.of(context);
    _deps = deps;
    _prefilled = true;
    final user = deps.auth.currentUser;
    _nameController.text = user?.displayName ?? '';
    final uid = user?.uid;
    if (uid != null) {
      deps.localStore.phone(uid).then((phone) {
        if (!mounted) return;
        setState(() => _phoneController.text = phone);
      });
    }
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final deps = _deps;
    if (deps == null) return;
    setState(() => _saving = true);
    try {
      await deps.auth.updateDisplayName(_nameController.text);
      final user = deps.auth.currentUser;
      if (user != null) {
        await deps.localStore.savePhone(
          user.uid,
          _phoneController.text.trim(),
        );
      }
      if (!mounted) return;
      _snack('Profile updated.');
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) _snack(errorText(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.length < 6) return 'Enter a valid phone number.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = _deps?.auth.currentUser;
    return ShoplyScreen(
      title: 'Edit Profile',
      onBack: widget.onBack,
      bottom: ShoplyPrimaryButton(
        label: 'Save Changes',
        isLoading: _saving,
        onPressed: _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: shoplyPrimary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    profileInitials(
                      _nameController.text.isEmpty
                          ? user?.displayName
                          : _nameController.text,
                      user?.email,
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nameController,
              decoration: shoplyInputDecoration(
                label: 'Name',
                icon: Icons.person_outline,
              ),
              maxLength: 60,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Enter your name.' : null,
            ),
            const SizedBox(height: 16),
            const Text(
              'Email',
              style: TextStyle(
                color: shoplyInk,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: shoplyBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mail_outline, color: shoplyMuted, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      user?.email ?? '—',
                      style: const TextStyle(color: shoplyInk, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: shoplyInputDecoration(
                label: 'Phone',
                icon: Icons.phone_outlined,
              ),
              validator: _validatePhone,
            ),
            const SizedBox(height: 8),
            const Text(
              'Phone is stored only on this device.',
              style: TextStyle(color: shoplyMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}