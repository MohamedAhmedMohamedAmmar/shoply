import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    this.height = 50,
    this.radius = 12,
    this.backgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double height;
  final double radius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor ?? shoplyPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: backgroundColor?.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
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

/// Figma app-bar action: 40x40 white rounded square with a chevron/back icon.
class ShoplyBackButton extends StatelessWidget {
  const ShoplyBackButton({super.key, this.tooltip, this.onPressed});

  final String? tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: shoplyBorder),
      ),
      child: InkWell(
        onTap: onPressed,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Center(child: SvgPicture.asset('assets/figma/cart/back.svg')),
        ),
      ),
    ),
  );
}

String? validateShoplyEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email address.';
  final valid = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  ).hasMatch(email);
  if (!valid || email.contains('..') || email.startsWith('.')) {
    return 'Enter a valid email address.';
  }
  return null;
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

/// Renders a product image from a full HTTP(S) URL, falling back to a
/// neutral placeholder icon when missing or broken.
class ShoplyProductImage extends StatelessWidget {
  const ShoplyProductImage({super.key, this.url, this.fit = BoxFit.cover});

  final String? url;
  final BoxFit fit;

  bool _isSvgUrl(Uri uri) {
    final path = uri.path.toLowerCase();
    if (path.endsWith('.svg')) return true;
    // placehold.co serves image/svg+xml by default unless a raster extension is used.
    if (uri.host.toLowerCase() == 'placehold.co' &&
        !RegExp(r'\.(png|jpe?g|webp|gif)$').hasMatch(path)) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final source = url?.trim();
    if (source == null || source.isEmpty) {
      return _placeholder(context, Icons.image_outlined);
    }
    final uri = Uri.tryParse(source);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return _placeholder(context, Icons.broken_image_outlined);
    }
    if (_isSvgUrl(uri)) {
      return SvgPicture.network(
        source,
        fit: fit,
        placeholderBuilder: (_) => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Center(
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorBuilder: (_, _, _) =>
            _placeholder(context, Icons.broken_image_outlined),
      );
    }
    return Image.network(
      source,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Center(
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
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
    if (words.length > 1) {
      return '$first${words[1].characters.first.toUpperCase()}';
    }
    return first;
  }
  final mail = (email ?? '').trim();
  if (mail.isNotEmpty) return mail.characters.first.toUpperCase();
  return '?';
}
