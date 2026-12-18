import 'package:flutter/material.dart';

import '../model/shop_order.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Customer-facing label for a raw order status string.
String orderStatusLabel(String status) => switch (status) {
  'placed' => 'Placed',
  'packed' => 'Packed',
  'shipped' => 'On the way',
  'delivered' => 'Delivered',
  'cancelled' => 'Cancelled',
  _ => status.isEmpty ? 'Unknown' : '${status[0].toUpperCase()}${status.substring(1)}',
};

/// Customers may cancel only while the order is still `placed`. The
/// authoritative guard lives in [OrderRepository.cancelOrder] and the
/// Firestore rules; this is the presentational gate for the UI.
bool canCancelOrder(ShopOrder order) => order.status == 'placed';

/// Foreground color for a status chip per status.
Color orderStatusColor(String status) => switch (status) {
  'placed' => shoplyPrimary,
  'packed' => const Color(0xFFB7791F),
  'shipped' => const Color(0xFF2D7FF9),
  'delivered' => shoplySuccess,
  'cancelled' => shoplyDanger,
  _ => shoplyMuted,
};

/// Small colored pill showing a human-readable order status.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = orderStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        orderStatusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 'Mar 5, 2026 – Mar 9, 2026' style range used for estimated delivery.
String formatDateRange(DateTime from, DateTime to) =>
    '${formatDate(from)} – ${formatDate(to)}';