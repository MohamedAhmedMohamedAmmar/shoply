import 'package:flutter/material.dart';

const kPrimary = Color(0xFF4F46E5);
const kBg = Color(0xFFF7F7FB);
const kText = Color(0xFF111827);
const kMuted = Color(0xFF9CA3AF);
const kTint = Color(0xFFEEF0FF);
const kBorder = Color(0xFFE5E7EB);
const kBold = TextStyle(fontWeight: FontWeight.w700, color: kText);
const kLink = TextStyle(color: kPrimary, fontSize: 12, fontWeight: FontWeight.w600);

PreferredSizeWidget shopBar(String title, {List<Widget>? actions}) =>
    AppBar(title: Text(title), actions: actions);

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, required this.onTap, this.outlined = false});
  final String label;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const size = Size.fromHeight(50);
    return outlined
        ? OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
                minimumSize: size, shape: shape, side: const BorderSide(color: kPrimary)),
            child: Text(label))
        : FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(minimumSize: size, shape: shape),
            child: Text(label));
  }
}