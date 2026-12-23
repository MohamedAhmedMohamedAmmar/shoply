import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../repository/repositories.dart';
import 'shoply_components.dart';

const _authInk = Color(0xFF111827);
const _authMuted = Color(0xFF6B7280);
const _authPrimary = Color(0xFF4F46E5);
const _authBorder = Color(0xFFE5E7EB);

class SignUpView extends StatefulWidget {
  const SignUpView({
    super.key,
    required this.authRepository,
    required this.onSignIn,
  });

  final AuthRepository authRepository;
  final VoidCallback onSignIn;

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _localStore = LocalStore();
  bool _acceptedTerms = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      setState(() => _error = 'Please agree to the Terms & Privacy Policy.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.authRepository.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _nameController.text,
      );
      final uid = widget.authRepository.currentUser?.uid;
      if (uid != null) await _localStore.setOnboardingComplete(uid, true);
      // AuthGate notices the signed-in (but unverified) user and shows the
      // verification screen; nothing else to do here.
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: ShoplyBackButton(
                    tooltip: 'Back to sign in',
                    onPressed: widget.onSignIn,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Create account',
                  style: TextStyle(
                    color: _authInk,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Join Shoply and start shopping today',
                  style: TextStyle(
                    color: _authMuted,
                    fontSize: 15,
                    height: 22 / 15,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: _authInputDecoration(
                    hint: 'Full name',
                    icon: 'assets/figma/auth/user.svg',
                  ),
                  style: const TextStyle(color: _authInk, fontSize: 15),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your name.'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: _authInputDecoration(
                    hint: 'Email address',
                    icon: 'assets/figma/auth/mail.svg',
                  ),
                  style: const TextStyle(color: _authInk, fontSize: 15),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'Enter your email address.';
                    if (!RegExp(
                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                    ).hasMatch(email)) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: _authInputDecoration(
                    hint: 'Password',
                    icon: 'assets/figma/auth/lock.svg',
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'Show password'
                          : 'Hide password',
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                        color: _authMuted,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: _authInk, fontSize: 15),
                  validator: (value) => value == null || value.length < 6
                      ? 'Choose a password with at least 6 characters.'
                      : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 10),
                _termsRow(),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                ShoplyPrimaryButton(
                  label: 'Create Account',
                  isLoading: _busy,
                  onPressed: _submit,
                  height: 54,
                  radius: 16,
                  backgroundColor: _authPrimary,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account?',
                      style: TextStyle(color: _authMuted, fontSize: 14),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _busy ? null : widget.onSignIn,
                      child: const Text(
                        'Sign In',
                        style: TextStyle(
                          color: _authPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _termsRow() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      children: [
        _termsCheckbox(),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'I agree to the Terms & Privacy Policy',
            style: const TextStyle(color: _authMuted, fontSize: 13),
          ),
        ),
      ],
    ),
  );

  Widget _termsCheckbox() => Semantics(
    button: true,
    label: 'Accept the Terms & Privacy Policy',
    child: GestureDetector(
      onTap: _busy
          ? null
          : () => setState(() => _acceptedTerms = !_acceptedTerms),
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: _acceptedTerms ? _authPrimary : Colors.white,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: _acceptedTerms ? _authPrimary : _authBorder,
          ),
        ),
        child: _acceptedTerms
            ? Center(child: SvgPicture.asset('assets/figma/auth/check.svg'))
            : null,
      ),
    ),
  );
}

InputDecoration _authInputDecoration({
  required String hint,
  required String icon,
  Widget? suffixIcon,
}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
  prefixIcon: Padding(
    padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
    child: SvgPicture.asset(icon),
  ),
  prefixIconConstraints: const BoxConstraints(minWidth: 20, minHeight: 20),
  suffixIcon: suffixIcon,
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: _authBorder),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: _authBorder),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: _authPrimary, width: 1.5),
  ),
);
