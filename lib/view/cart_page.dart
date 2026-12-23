import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/models.dart';
import 'shoply_components.dart';
import 'checkout_view.dart';
import 'order_success_view.dart';
import 'shoply_screen.dart';

class CartPage extends StatefulWidget {
  const CartPage({
    super.key,
    required this.onContinueShopping,
    this.reloadToken = 0,
  });

  final VoidCallback onContinueShopping;

  /// HomeView changes this when the Cart tab is opened, so we read again.
  final int reloadToken;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  AppDependencies? _deps;
  List<CartItem> _items = [];
  AppConfig _config = const AppConfig();
  Coupon? _coupon;
  final _couponController = TextEditingController();
  bool _loading = true;
  String? _error;

  double get _subtotal =>
      money(_items.fold<double>(0, (sum, i) => sum + i.price * i.qty));

  double get _discount {
    final coupon = _coupon;
    if (coupon == null || _subtotal < coupon.minSubtotal) return 0;
    return coupon.discountFor(_subtotal);
  }

  double get _shipping =>
      _subtotal >= _config.shippingThreshold ? 0 : _config.shippingFee;

  double get _total => money(_subtotal - _discount + _shipping);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null) {
      _deps = AppScope.of(context);
      _load();
    }
  }

  @override
  void didUpdateWidget(CartPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) _load();
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = _deps!.auth.currentUser;
      if (user == null) throw StateError('Sign in to view your cart.');
      final saved = await _deps!.localStore.cart(user.uid);
      final config = await _deps!.products.appConfig();
      // Saved prices can be old, so take the current ones from the database.
      final items = await Future.wait(
        saved.map((item) async {
          final product = await _deps!.products.getById(item.productId);
          if (product == null || !product.isActive) return null;
          return CartItem(
            productId: item.productId,
            name: product.name,
            image: item.image,
            price: product.price,
            qty: item.qty,
            color: item.color,
          );
        }),
      );
      if (!mounted) return;
      setState(() {
        _items = items.whereType<CartItem>().toList();
        _config = config;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = errorText(error);
        _loading = false;
      });
    }
  }

  /// A quantity of 0 removes the line.
  Future<void> _setQty(int index, int qty) async {
    final user = _deps!.auth.currentUser;
    if (user == null) return;
    setState(() {
      final items = [..._items];
      if (qty <= 0) {
        items.removeAt(index);
      } else {
        items[index] = items[index].copyWith(qty: qty);
      }
      _items = items;
    });
    await _deps!.localStore.saveCart(user.uid, _items);
  }

  Future<void> _increase(int index) async {
    final id = _items[index].productId;
    final product = await _deps!.products.getById(id);
    if (!mounted || index >= _items.length || _items[index].productId != id) {
      return;
    }
    final inCart = _items
        .where((i) => i.productId == id)
        .fold<int>(0, (sum, i) => sum + i.qty);
    if (product == null || inCart >= product.stock) {
      return _snack('No more in stock.');
    }
    await _setQty(index, _items[index].qty + 1);
  }

  Future<void> _openCheckout() async {
    final user = _deps!.auth.currentUser;
    if (user == null) {
      _snack('Please sign in before checkout.');
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CheckoutView(
          subtotal: _subtotal,
          discount: _discount,
          shipping: _shipping,
          onPlaceOrder:
              ({
                required String fullName,
                required String phone,
                required String street,
                required String city,
                required String postalCode,
                required String paymentMethod,
              }) async {
                final address = SavedAddress(
                  label: 'Home',
                  fullName: fullName,
                  phone: phone,
                  street: street,
                  city: city,
                  postalCode: postalCode,
                );

                final orderId = await _deps!.orders.createOrder(
                  items: List<CartItem>.from(_items),
                  address: address,
                  couponCode: _coupon?.code,
                );

                final order = await _deps!.orders.orderById(orderId);
                await _deps!.localStore.saveCart(user.uid, []);

                if (!mounted) return;
                setState(() {
                  _items = [];
                  _coupon = null;
                  _couponController.clear();
                });

                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => OrderSuccessView(
                      orderNumber: order?.number ?? orderId,
                      onContinueShopping: () {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                        widget.onContinueShopping();
                      },
                    ),
                  ),
                );
              },
        ),
      ),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) return;
    try {
      final coupon = await _deps!.coupons.validate(code, _subtotal);
      if (!mounted) return;
      setState(() => _coupon = coupon);
      _snack('Coupon applied.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _coupon = null);
      _snack(errorText(error));
    }
  }

  Widget _line(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      color: bold ? shoplyInk : shoplyMuted,
      fontSize: bold ? 17 : 13,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _itemCard(int index) {
    final item = _items[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: shoplyCardDecoration(),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 70,
            child: ShoplyProductImage(url: item.image),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: shoplyInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.color != null)
                  Text(item.color!, style: const TextStyle(color: shoplyMuted)),
                Text(
                  formatMoney(item.price),
                  style: const TextStyle(color: shoplyPrimary),
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Less',
                      onPressed: () => _setQty(index, item.qty - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${item.qty}',
                      style: const TextStyle(color: shoplyInk),
                    ),
                    IconButton(
                      tooltip: 'More',
                      onPressed: () => _increase(index),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: () => _setQty(index, 0),
            icon: const Icon(Icons.delete_outline, color: shoplyDanger),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ShoplyMessage(
        icon: Icons.error_outline,
        title: 'Could not load cart',
        message: _error,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }
    if (_items.isEmpty) {
      return ShoplyMessage(
        icon: Icons.shopping_bag_outlined,
        title: 'Your cart is empty',
        actionLabel: 'Continue shopping',
        onAction: widget.onContinueShopping,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < _items.length; i++) _itemCard(i),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _couponController,
                decoration: shoplyInputDecoration(
                  label: 'Coupon code',
                  icon: Icons.local_offer_outlined,
                ),
              ),
            ),
            TextButton(onPressed: _applyCoupon, child: const Text('Apply')),
          ],
        ),
        const SizedBox(height: 12),
        _line('Subtotal', formatMoney(_subtotal)),
        if (_discount > 0) _line('Discount', '-${formatMoney(_discount)}'),
        _line('Shipping', _shipping == 0 ? 'Free' : formatMoney(_shipping)),
        _line('Total', formatMoney(_total), bold: true),
        const SizedBox(height: 12),
        ShoplyPrimaryButton(
          label: 'Checkout',
          onPressed: _total > _config.maxCodTotal ? null : _openCheckout,
        ),
        if (_total > _config.maxCodTotal)
          Text(
            'Cash on delivery limit is ${formatMoney(_config.maxCodTotal)}.',
            style: const TextStyle(color: shoplyDanger),
          ),
      ],
    );
  }
}
