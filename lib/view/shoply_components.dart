import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const shoplyPrimary = Color(0xFF5146E5);
const shoplyInk = Color(0xFF182033);
const shoplyMuted = Color(0xFF7C8598);
const shoplyCanvas = Color(0xFFF8F8FC);
const shoplyBorder = Color(0xFFE7E9F0);

InputDecoration shoplyInputDecoration({
  required String label,
  required IconData icon,
  Widget? suffixIcon,
}) => InputDecoration(
  labelText: label,
  prefixIcon: Icon(icon, size: 19, color: shoplyMuted),
  suffixIcon: suffixIcon,
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: const BorderSide(color: shoplyBorder),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: const BorderSide(color: shoplyBorder),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: const BorderSide(color: shoplyPrimary, width: 1.5),
  ),
);

class ShoplyPrimaryButton extends StatelessWidget {
  const ShoplyPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 50,
    child: FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: shoplyPrimary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: isLoading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    ),
  );
}

String authErrorMessage(Object error) {
  if (error is! FirebaseAuthException) return error.toString();
  return switch (error.code) {
    'operation-not-allowed' => 'Email/password sign-in is not enabled.',
    'invalid-credential' ||
    'user-not-found' ||
    'wrong-password' => 'The email or password is incorrect.',
    'email-already-in-use' => 'An account already uses this email.',
    'weak-password' => 'Choose a stronger password (at least 6 characters).',
    'invalid-email' => 'Enter a valid email address.',
    'user-disabled' => 'This account has been disabled.',
    _ => error.message ?? 'Authentication failed (${error.code}).',
  };
}
