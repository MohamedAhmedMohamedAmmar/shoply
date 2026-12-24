import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../repository/repositories.dart';
import 'shoply_components.dart';

const _useFirebaseEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');

const _authInk = Color(0xFF111827);
const _authMuted = Color(0xFF6B7280);
const _authHint = Color(0xFF9CA3AF);
const _authPrimary = Color(0xFF4F46E5);
const _authBorder = Color(0xFFE5E7EB);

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
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    'Welcome back',
                    style: TextStyle(
                      color: _authInk,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sign in to continue shopping',
                    style: TextStyle(color: _authMuted, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                ],
              ),

              Center(
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: _authInputDecoration(
                          hint: 'you@example.com',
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
                        autofillHints: const [AutofillHints.password],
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
                            ? 'Password must be at least 6 characters.'
                            : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _busy ? null : widget.onForgotPassword,
                          child: const Text(
                            'Forgot password?',
                            style: TextStyle(
                              color: _authPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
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
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16 * 3),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShoplyPrimaryButton(
                    label: 'Sign In',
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
                        'Don’t have an account?',
                        style: TextStyle(color: _authMuted, fontSize: 14),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        onPressed: _busy ? null : widget.onCreateAccount,
                        child: const Text(
                          'Sign Up',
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
            ],
          ),
        ),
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
  hintStyle: const TextStyle(color: _authHint, fontSize: 15),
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
