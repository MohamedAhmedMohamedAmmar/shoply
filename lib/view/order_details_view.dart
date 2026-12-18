import 'package:flutter/material.dart';

import '../model/cart_item.dart';
import '../model/order_history_entry.dart';
import '../model/shop_order.dart';
import 'order_status.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Order details + tracking. Receives the order snapshot and the cancel
/// callback from the caller (MyOrdersView / Profile) so the view itself has
/// no Firebase dependencies and stays widget-testable.
class OrderDetailsView extends StatefulWidget {
  const OrderDetailsView({
    super.key,
    required this.order,
    required this.onCancel,
    this.onBack,
  });

  final ShopOrder order;
  final Future<void> Function() onCancel;
  final VoidCallback? onBack;

  @override
  State<OrderDetailsView> createState() => _OrderDetailsViewState();
}

class _OrderDetailsViewState extends State<OrderDetailsView> {
  late ShopOrder _order = widget.order;
  bool _cancelling = false;

  bool get _showEstimatedDelivery =>
      const ['placed', 'packed', 'shipped'].contains(_order.status) &&
      _order.estimatedFrom != null &&
      _order.estimatedTo != null;

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Cancel order?'),
        content: Text(
          'Order ${_order.number} will be cancelled. '
          'This cannot be undone.',
          style: const TextStyle(color: shoplyMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep order'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel order', style: TextStyle(color: shoplyDanger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _cancelling = true);
    try {
      await widget.onCancel();
      final at = DateTime.now();
      setState(() {
        _order = ShopOrder(
          id: _order.id,
          userId: _order.userId,
          number: _order.number,
          items: _order.items,
          productIds: _order.productIds,
          address: _order.address,
          payment: _order.payment,
          subtotal: _order.subtotal,
          shipping: _order.shipping,
          discount: _order.discount,
          total: _order.total,
          status: 'cancelled',
          statusHistory: [
            ..._order.statusHistory,
            OrderHistoryEntry(status: 'cancelled', at: at),
          ],
          createdAt: _order.createdAt,
          estimatedFrom: _order.estimatedFrom,
          estimatedTo: _order.estimatedTo,
          couponCode: _order.couponCode,
        );
      });
      if (mounted) _snack('Order cancelled.');
    } catch (error) {
      if (mounted) _snack(errorText(error));
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );

  @override
  Widget build(BuildContext context) => ShoplyScreen(
    title: 'Order Details',
    onBack: widget.onBack,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      children: [
        _StatusCard(order: _order),
        const SizedBox(height: 12),
        _TrackingCard(order: _order, showEstimated: _showEstimatedDelivery),
        const SizedBox(height: 12),
        _ItemsCard(items: _order.items),
        const SizedBox(height: 12),
        _DeliveryPaymentCard(order: _order),
        const SizedBox(height: 12),
        _SummaryCard(order: _order),
        if (canCancelOrder(_order)) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _cancelling ? null : _cancel,
            style: OutlinedButton.styleFrom(
              foregroundColor: shoplyDanger,
              side: const BorderSide(color: shoplyDanger),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              minimumSize: const Size.fromHeight(48),
            ),
            child: _cancelling
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: shoplyDanger,
                    ),
                  )
                : const Text(
                    'Cancel order',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ],
    ),
  );
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.order});

  final ShopOrder order;

  @override
  Widget build(BuildContext context) => _Card(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Order #${order.number}',
                style: const TextStyle(
                  color: shoplyInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Placed on ${formatDate(order.createdAt ?? DateTime.now())}',
                style: const TextStyle(color: shoplyMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        OrderStatusChip(status: order.status),
      ],
    ),
  );
}

class _TrackingCard extends StatelessWidget {
  const _TrackingCard({required this.order, required this.showEstimated});

  final ShopOrder order;
  final bool showEstimated;

  @override
  Widget build(BuildContext context) {
    final history = order.statusHistory.isEmpty
        ? [
            OrderHistoryEntry(
              status: order.status,
              at: order.createdAt ?? DateTime.now(),
            ),
          ]
        : order.statusHistory;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tracking',
            style: TextStyle(
              color: shoplyInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < history.length; i++)
            _TimelineRow(
              entry: history[i],
              isLast: i == history.length - 1,
            ),
          if (showEstimated) ...[
            const Divider(height: 24, color: shoplyBorder),
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  color: shoplyPrimary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimated delivery',
                        style: TextStyle(color: shoplyMuted, fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatDateRange(order.estimatedFrom!, order.estimatedTo!),
                        style: const TextStyle(
                          color: shoplyInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.isLast});

  final OrderHistoryEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: isLast ? shoplyPrimary : shoplyBorder,
              shape: BoxShape.circle,
            ),
          ),
          if (!isLast)
            Container(width: 2, height: 26, color: shoplyBorder),
        ],
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                orderStatusLabel(entry.status),
                style: const TextStyle(
                  color: shoplyInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${formatDate(entry.at)} • ${formatTime(entry.at)}',
                style: const TextStyle(color: shoplyMuted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.items});

  final List<CartItem> items;

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Items (${items.length})',
          style: const TextStyle(
            color: shoplyInk,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 18, color: shoplyBorder),
          Row(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ShoplyProductImage(url: items[i].image),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      items[i].name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: shoplyInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (items[i].color != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Color: ${items[i].color}',
                        style: const TextStyle(
                          color: shoplyMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(items[i].price * items[i].qty),
                    style: const TextStyle(
                      color: shoplyInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Qty ${items[i].qty}',
                    style: const TextStyle(color: shoplyMuted, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _DeliveryPaymentCard extends StatelessWidget {
  const _DeliveryPaymentCard({required this.order});

  final ShopOrder order;

  String get _paymentMethodLabel => switch (order.payment['method']) {
    'cod' => 'Cash on delivery',
    final value when value is String && value.isNotEmpty => value,
    _ => 'Cash on delivery',
  };

  @override
  Widget build(BuildContext context) {
    final address = order.address;
    final paid = order.payment['status'] == 'paid';
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Delivery address',
            style: TextStyle(
              color: shoplyMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            address.fullName,
            style: const TextStyle(
              color: shoplyInk,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          if (address.label.isNotEmpty)
            Text(
              address.label,
              style: const TextStyle(color: shoplyMuted, fontSize: 12),
            ),
          Text(
            address.street,
            style: const TextStyle(color: shoplyInk, fontSize: 13),
          ),
          Text(
            '${address.city}, ${address.postalCode}',
            style: const TextStyle(color: shoplyInk, fontSize: 13),
          ),
          if (address.phone.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              address.phone,
              style: const TextStyle(color: shoplyMuted, fontSize: 12),
            ),
          ],
          const Divider(height: 20, color: shoplyBorder),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment',
                      style: TextStyle(color: shoplyMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _paymentMethodLabel,
                      style: const TextStyle(
                        color: shoplyInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                paid ? 'Paid' : 'Pending',
                style: TextStyle(
                  color: paid ? shoplySuccess : shoplyMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.order});

  final ShopOrder order;

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      children: [
        _SummaryRow(label: 'Subtotal', value: formatMoney(order.subtotal)),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(child: Text('Shipping', style: _summaryLabel)),
            Text(
              order.shipping <= 0 ? 'Free' : formatMoney(order.shipping),
              style: TextStyle(
                color: order.shipping <= 0 ? shoplySuccess : shoplyInk,
                fontSize: 13,
                fontWeight: order.shipping <= 0 ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
        if (order.discount > 0) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(child: Text('Discount', style: _summaryLabel)),
              Text(
                '-${formatMoney(order.discount)}',
                style: const TextStyle(
                  color: shoplyDanger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (order.couponCode != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Coupon applied',
                    style: TextStyle(color: shoplyMuted, fontSize: 11),
                  ),
                ),
                Text(
                  order.couponCode!,
                  style: const TextStyle(color: shoplyMuted, fontSize: 11),
                ),
              ],
            ),
          ],
        ],
        const Divider(height: 20, color: shoplyBorder),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Total',
                style: TextStyle(
                  color: shoplyInk,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              formatMoney(order.total),
              style: const TextStyle(
                color: shoplyPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: _summaryLabel)),
      Text(
        value,
        style: const TextStyle(
          color: shoplyInk,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

const _summaryLabel = TextStyle(color: shoplyMuted, fontSize: 13);

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: shoplyCardDecoration(),
    child: child,
  );
}