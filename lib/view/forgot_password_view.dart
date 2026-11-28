import 'package:flutter/material.dart';

import '../repository/repositories.dart';
import 'shoply_components.dart';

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
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Back to sign in',
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: shoplyBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 23),
                  Align(
                    child: Container(
                      width: 76,
                      height: 76,
                      margin: const EdgeInsets.only(bottom: 21),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF0F0FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_outline,
                        color: shoplyPrimary,
                        size: 34,
                      ),
                    ),
                  ),
                  const Text(
                    'Forgot password?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: shoplyInk,
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter your email and we’ll send you a link to reset your '
                    'password.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: shoplyMuted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    decoration: shoplyInputDecoration(
                      label: 'Email address',
                      icon: Icons.mail_outline,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter your email address.'
                        : null,
                    onFieldSubmitted: (_) => _sendResetLink(),
                  ),
                  if (_sent) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'If an account matches that address, a reset link has '
                      'been sent.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF23834A), fontSize: 12),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 13),
                  ShoplyPrimaryButton(
                    label: _sent ? 'Send Another Link' : 'Send Reset Link',
                    isLoading: _busy,
                    onPressed: _sendResetLink,
                  ),
                  const SizedBox(height: 18),
                  TextButton.icon(
                    onPressed: _busy ? null : widget.onBack,
                    icon: const Icon(Icons.arrow_back, size: 15),
                    label: const Text('Back to Sign In'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
