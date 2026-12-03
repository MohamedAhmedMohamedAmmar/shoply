import 'package:flutter/material.dart';

import 'shoply_components.dart';

const shoplyPrimarySoft = Color(0xFFEDEBFD);
const shoplyDanger = Color(0xFFE5484D);
const shoplySuccess = Color(0xFF2E9E6B);

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatMoney(num value) => '\$${value.toStringAsFixed(2)}';

String formatDate(DateTime date) =>
    '${_months[date.month - 1]} ${date.day}, ${date.year}';

String formatTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

/// Turns a thrown error into text that is fine to show to the customer.
String errorText(Object error) {
  if (error is StateError) return error.message;
  if (error is ArgumentError) return '${error.message}';
  return error.toString();
}

BoxDecoration shoplyCardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: shoplyBorder),
);

/// Shared page frame for the sub screens: white app bar with a back button,
/// centered title, optional action icons and an optional pinned bottom bar.
class ShoplyScreen extends StatelessWidget {
  const ShoplyScreen({
    super.key,
    required this.title,
    required this.child,
    this.onBack,
    this.actions,
    this.bottom,
  });

  final String title;
  final Widget child;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: shoplyCanvas,
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: shoplyInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: IconButton(
        tooltip: 'Back',
        onPressed:
            onBack ??
            () {
              Navigator.of(context).maybePop();
            },
        icon: const Icon(Icons.arrow_back),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: shoplyInk,
        ),
      ),
      actions: actions,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: shoplyBorder),
      ),
    ),
    body: child,
    bottomNavigationBar: bottom == null
        ? null
        : SafeArea(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
              child: bottom,
            ),
          ),
  );
}

/// Centered icon + title + hint (+ optional button). Used for empty and
/// error states.
class ShoplyMessage extends StatelessWidget {
  const ShoplyMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              color: shoplyPrimarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: shoplyPrimary, size: 38),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: shoplyInk,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: shoplyMuted, fontSize: 13),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: 220,
              child: ShoplyPrimaryButton(
                label: actionLabel!,
                onPressed: onAction,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
