import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/shop_order.dart';
import 'order_details_view.dart';
import 'order_status.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// My Orders list with a client-side status filter (chips never re-query
/// Firestore, so no extra composite index is required).
class MyOrdersView extends StatefulWidget {
  const MyOrdersView({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<MyOrdersView> createState() => _MyOrdersViewState();
}

class _MyOrdersViewState extends State<MyOrdersView> {
  AppDependencies? _deps;
  String? _filter;
  Stream<List<ShopOrder>>? _orders;

  static const _filters = <(String?, String)>[
    (null, 'All'),
    ('placed', 'Placed'),
    ('shipped', 'On the way'),
    ('delivered', 'Delivered'),
    ('cancelled', 'Cancelled'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _deps ??= AppScope.of(context);
    _orders ??= _deps!.orders.myOrders();
  }

  @override
  Widget build(BuildContext context) {
    final deps = _deps ??= AppScope.of(context);
    return ShoplyScreen(
      title: 'My Orders',
      onBack: widget.onBack,
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: [
                for (final (value, label) in _filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _filter == value,
                      onSelected: (selected) =>
                          setState(() => _filter = selected ? value : _filter),
                      selectedColor: shoplyPrimarySoft,
                      side: const BorderSide(color: shoplyBorder),
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: _filter == value ? shoplyPrimary : shoplyInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ShopOrder>>(
              stream: _orders,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ShoplyMessage(
                    icon: Icons.error_outline,
                    title: 'Could not load orders',
                    message: errorText(snapshot.error!),
                    actionLabel: 'Retry',
                    onAction: () =>
                        setState(() => _orders = _deps!.orders.myOrders()),
                  );
                }
                final orders = (snapshot.data ?? const <ShopOrder>[])
                    .where((order) => _filter == null || order.status == _filter)
                    .toList();
                if (orders.isEmpty) {
                  return const ShoplyMessage(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message: 'Orders you place will show up here.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _OrderRow(
                      order: order,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OrderDetailsView(
                            order: order,
                            onCancel: () => deps.orders.cancelOrder(order.id),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order, required this.onTap});

  final ShopOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: shoplyBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: shoplyPrimarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: shoplyPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.number,
                      style: const TextStyle(
                        color: shoplyInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatDate(order.createdAt ?? DateTime.now()),
                      style: const TextStyle(
                        color: shoplyMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(order.total),
                    style: const TextStyle(
                      color: shoplyInk,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  OrderStatusChip(status: order.status),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}