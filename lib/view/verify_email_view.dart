import 'package:flutter/material.dart';

import '../repository/repositories.dart';
import 'shoply_components.dart';

const _authInk = Color(0xFF111827);
const _authMuted = Color(0xFF6B7280);
const _authPrimary = Color(0xFF4F46E5);
const _authBorder = Color(0xFFE5E7EB);

/// Blocks the app until the signed-in user verifies their email address.
/// Shown by AuthGate right after sign-up or when signing in with an
/// unverified account.
class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  bool _busy = false;
  String? _error;

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _resend() async {
    final user = widget.authRepository.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await user.sendEmailVerification();
      _snack('Verification email sent again.');
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkVerified() async {
    final user = widget.authRepository.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await user.reload();
      final refreshed = widget.authRepository.currentUser;
      if (refreshed != null && refreshed.emailVerified) {
        // Refreshing the token fires idTokenChanges, so AuthGate re-evaluates
        // and lets the verified user into the app.
        await refreshed.getIdToken(true);
        Navigator.pop(context);
        // _snack('Email verified. Welcome to Shoply!');
      } else {
        _snack('Email not verified yet. Check your inbox.');
      }
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.authRepository.signOut();
    } catch (error) {
      _snack(authErrorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.authRepository.currentUser?.email ?? 'your email';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ShoplyBackButton(
                      tooltip: 'Sign out and use another account',
                      onPressed: _signOut,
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
                        Icons.mark_email_read_outlined,
                        color: _authPrimary,
                        size: 56,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Verify your email',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _authInk,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'We sent a verification link to $email. '
                    'Open it to activate your account, then tap the button '
                    'below to continue.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _authMuted,
                      fontSize: 15,
                      height: 22 / 15,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ShoplyPrimaryButton(
                    label: 'I’ve Verified My Email',
                    isLoading: _busy,
                    onPressed: _checkVerified,
                    height: 54,
                    radius: 16,
                    backgroundColor: _authPrimary,
                  ),
                  const SizedBox(height: 16),
                  ShoplyPrimaryButton(
                    label: 'Resend Verification Email',
                    isLoading: _busy,
                    onPressed: _resend,
                    height: 54,
                    radius: 16,
                    backgroundColor: Colors.white,
                  ),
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
                  Text(
                    'Wrong address? Sign out and create a new account.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _authMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
