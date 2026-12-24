import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../repository/repositories.dart';
import 'shoply_components.dart';

const _authInk = Color(0xFF111827);
const _authMuted = Color(0xFF6B7280);
const _authPrimary = Color(0xFF4F46E5);
const _authBorder = Color(0xFFE5E7EB);

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({
    super.key,
    required this.authRepository,
    required this.onBack,
  });

  final AuthRepository authRepository;
  final VoidCallback onBack;

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _sent = false;
    });
    try {
      await widget.authRepository.sendPasswordReset(_emailController.text);
      if (mounted) setState(() => _sent = true);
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
                    onPressed: widget.onBack,
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEEF0FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline,
                      color: _authPrimary,
                      size: 56,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Forgot password?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _authInk,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter your email and we’ll send you a link to reset your '
                  'password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _authMuted,
                    fontSize: 15,
                    height: 22 / 15,
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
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
                  onFieldSubmitted: (_) => _sendResetLink(),
                ),
                if (_sent) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'If an account matches that address, a reset link has '
                    'been sent.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF23834A), fontSize: 13),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                ShoplyPrimaryButton(
                  label: _sent ? 'Send Another Link' : 'Send Reset Link',
                  isLoading: _busy,
                  onPressed: _sendResetLink,
                  height: 54,
                  radius: 16,
                  backgroundColor: _authPrimary,
                ),
                const SizedBox(height: 18),
                TextButton.icon(
                  onPressed: _busy ? null : widget.onBack,
                  icon: SvgPicture.asset('assets/figma/cart/back.svg'),
                  label: const Text(
                    'Back to Sign In',
                    style: TextStyle(
                      color: _authPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

InputDecoration _authInputDecoration({
  required String hint,
  required String icon,
}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
  prefixIcon: Padding(
    padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
    child: SvgPicture.asset(icon),
  ),
  prefixIconConstraints: const BoxConstraints(minWidth: 20, minHeight: 20),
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
