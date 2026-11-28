import 'package:flutter/material.dart';

import '../repository/repositories.dart';
import 'shoply_components.dart';

const _useFirebaseEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');

class LoginView extends StatefulWidget {
  const LoginView({
    super.key,
    required this.authRepository,
    required this.onBack,
    required this.onCreateAccount,
    required this.onForgotPassword,
  });

  final AuthRepository authRepository;
  final VoidCallback onBack;
  final VoidCallback onCreateAccount;
  final VoidCallback onForgotPassword;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController(
    text: _useFirebaseEmulators ? 'admin123' : '',
  );
  final _localStore = LocalStore();
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.authRepository.signIn(
        _emailController.text,
        _passwordController.text,
      );
      final uid = widget.authRepository.currentUser?.uid;
      if (uid != null) await _localStore.setOnboardingComplete(uid, true);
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
                      tooltip: 'Back to onboarding',
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: shoplyBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  const Text(
                    'Welcome back',
                    style: TextStyle(
                      color: shoplyInk,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Sign in to continue shopping',
                    style: TextStyle(color: shoplyMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 26),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    decoration: shoplyInputDecoration(
                      label: 'Email address or username',
                      icon: Icons.mail_outline,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter your email or username.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _hidePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    decoration: shoplyInputDecoration(
                      label: 'Password',
                      icon: Icons.lock_outline,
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
                          color: shoplyMuted,
                        ),
                      ),
                    ),
                    validator: (value) => value == null || value.length < 6
                        ? 'Password must be at least 6 characters.'
                        : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _busy ? null : widget.onForgotPassword,
                      child: const Text('Forgot password?'),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  ShoplyPrimaryButton(
                    label: 'Sign In',
                    isLoading: _busy,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Admin accounts can use their username; Shoply adds '
                    '@shoply.com automatically.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: shoplyMuted,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Don’t have an account? ',
                        style: TextStyle(color: shoplyMuted, fontSize: 12),
                      ),
                      TextButton(
                        onPressed: _busy ? null : widget.onCreateAccount,
                        child: const Text('Sign Up'),
                      ),
                    ],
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
