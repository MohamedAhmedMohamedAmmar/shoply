import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const shoplyPrimary = Color(0xFF5146E5);
const shoplyInk = Color(0xFF182033);
const shoplyMuted = Color(0xFF7C8598);
const shoplyCanvas = Color(0xFFF8F8FC);
const shoplyBorder = Color(0xFFE7E9F0);
const shoplyAccent = Color(0xFFF97316);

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

/// Renders a product image stored either as a Base64 data URI or an HTTP(S)
/// URL, falling back to a neutral placeholder icon when missing or broken.
class ShoplyProductImage extends StatelessWidget {
  const ShoplyProductImage({super.key, this.url, this.fit = BoxFit.cover});

  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final source = url;
    if (source == null || source.isEmpty) {
      return _placeholder(context, Icons.image_outlined);
    }
    if (source.startsWith('data:image/')) {
      final comma = source.indexOf(',');
      if (comma < 0) return _placeholder(context, Icons.broken_image_outlined);
      try {
        return Image.memory(
          base64Decode(source.substring(comma + 1)),
          fit: fit,
          errorBuilder: (_, _, _) =>
              _placeholder(context, Icons.broken_image_outlined),
        );
      } on FormatException {
        return _placeholder(context, Icons.broken_image_outlined);
      }
    }
    return Image.network(
      source,
      fit: fit,
      errorBuilder: (_, _, _) =>
          _placeholder(context, Icons.broken_image_outlined),
    );
  }

  Widget _placeholder(BuildContext context, IconData icon) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Center(child: Icon(icon, size: 42)),
  );
}

/// Letter-avatar initials: first letters of the first two words of [name],
/// or the leading character of [email] when the name is empty.
String profileInitials(String? name, String? email) {
  final words = (name ?? '').trim().split(RegExp(r'\s+'))
    ..removeWhere((word) => word.isEmpty);
  if (words.isNotEmpty) {
    final first = words.first.characters.first.toUpperCase();
    if (words.length > 1) return '$first${words[1].characters.first.toUpperCase()}';
    return first;
  }
  final mail = (email ?? '').trim();
  if (mail.isNotEmpty) return mail.characters.first.toUpperCase();
  return '?';
}
