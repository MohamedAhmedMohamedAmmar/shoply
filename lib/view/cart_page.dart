import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shoply/view/checkout_view.dart';
import 'package:shoply/view/order_success_view.dart';

import '../App_dependencies.dart';
import '../app_theme.dart';
import '../model/models.dart';
import 'my_orders_view.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

const _cartCanvas = Color(0xFFF7F7FB);
const _cartInk = Color(0xFF111827);
const _cartMuted = Color(0xFF6B7280);
const _cartPrimary = Color(0xFF4F46E5);
const _cartBorder = Color(0xFFE5E7EB);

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

  Future<void> _clearCart() async {
    final user = _deps!.auth.currentUser;
    if (user == null) return;
    try {
      await _deps!.localStore.saveCart(user.uid, const <CartItem>[]);
      if (!mounted) return;
      setState(() {
        _items = [];
        _coupon = null;
        _couponController.clear();
      });
    } catch (error) {
      _snack(errorText(error));
    }
  }

  Widget _headerButton({
    required String asset,
    required String label,
    required VoidCallback onPressed,
  }) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _cartBorder),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox.square(
          dimension: 40,
          child: Center(child: SvgPicture.asset(asset, width: 20, height: 20)),
        ),
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    child: SizedBox(
      height: 40,
      child: Row(
        children: [
          _headerButton(
            asset: 'assets/figma/cart/back.svg',
            label: 'Continue shopping',
            onPressed: widget.onContinueShopping,
          ),
          const Expanded(
            child: Center(
              child: Text(
                'My Cart',
                style: TextStyle(
                  color: _cartInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (_items.isNotEmpty)
            _headerButton(
              asset: 'assets/figma/cart/trash.svg',
              label: 'Clear cart',
              onPressed: _clearCart,
            )
          else
            const SizedBox.square(dimension: 40),
        ],
      ),
    ),
  );

  Widget _quantityButton({
    required String asset,
    required String label,
    required VoidCallback onPressed,
    required bool primary,
  }) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: primary ? _cartPrimary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: primary ? _cartPrimary : _cartBorder),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox.square(
          dimension: 28,
          child: Center(child: SvgPicture.asset(asset, width: 14, height: 14)),
        ),
      ),
    ),
  );

  Widget _itemCard(int index) {
    final item = _items[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: 84,
              child: ColoredBox(
                color: const Color(0xFFE0E7FF),
                child: ShoplyProductImage(url: item.image),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _cartInk,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.color != null)
                  Text(
                    item.color!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _cartMuted, fontSize: 12),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      formatMoney(item.price),
                      style: const TextStyle(
                        color: _cartInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    _quantityButton(
                      asset: 'assets/figma/cart/minus.svg',
                      label: 'Decrease quantity',
                      onPressed: () => _setQty(index, item.qty - 1),
                      primary: false,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${item.qty}',
                      style: const TextStyle(
                        color: _cartInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _quantityButton(
                      asset: 'assets/figma/cart/plus.svg',
                      label: 'Increase quantity',
                      onPressed: () => _increase(index),
                      primary: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _couponCard() {
    final applied = _coupon != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _cartBorder),
      ),
      child: Row(
        children: [
          SvgPicture.asset('assets/figma/cart/tag.svg', width: 20, height: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _couponController,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: _cartInk, fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Coupon code',
                hintStyle: TextStyle(color: _cartMuted, fontSize: 15),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  vertical: 5,
                  horizontal: 8,
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: _applyCoupon,
            style: TextButton.styleFrom(
              backgroundColor: applied
                  ? const Color(0xFFEEF0FF)
                  : Colors.transparent,
              foregroundColor: _cartPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              applied ? 'Applied' : 'Apply',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryLine(
    String label,
    String value, {
    Color valueColor = _cartInk,
  }) => Row(
    children: [
      Text(label, style: const TextStyle(color: _cartMuted, fontSize: 14)),
      const Spacer(),
      Text(
        value,
        style: TextStyle(
          color: valueColor,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );

  Widget _summaryCard() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        _summaryLine('Subtotal', formatMoney(_subtotal)),
        const SizedBox(height: 12),
        _summaryLine(
          'Shipping',
          _shipping == 0 ? 'Free' : formatMoney(_shipping),
          valueColor: _shipping == 0 ? const Color(0xFF16A34A) : _cartInk,
        ),
        if (_discount > 0) ...[
          const SizedBox(height: 12),
          _summaryLine(
            'Discount (${_coupon!.code})',
            '-${formatMoney(_discount)}',
            valueColor: const Color(0xFFEF4444),
          ),
        ],
        const SizedBox(height: 12),
        const Divider(height: 1, color: _cartBorder),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text(
              'Total',
              style: TextStyle(
                color: _cartInk,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              formatMoney(_total),
              style: const TextStyle(
                color: _cartInk,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _checkoutButton() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: _total > _config.maxCodTotal
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (checkoutContext) => CheckoutView(
                        subtotal: _subtotal,
                        initialCoupon: _coupon,
                        shipping: _shipping,
                        onPlaceOrder:
                            ({
                              required address,
                              required paymentMethod,
                              couponCode,
                            }) async {
                              final user = _deps!.auth.currentUser;
                              if (user == null) {
                                throw StateError(
                                  'Sign in before placing an order.',
                                );
                              }
                              final orderId = await _deps!.orders.createOrder(
                                items: _items,
                                address: address,
                                couponCode: couponCode,
                              );
                              await _deps!.localStore.saveCart(
                                user.uid,
                                const <CartItem>[],
                              );
                              if (mounted) {
                                setState(() {
                                  _items = [];
                                  _coupon = null;
                                  _couponController.clear();
                                });
                              }
                              String displayNumber = orderId;
                              try {
                                final createdOrder = await _deps!.orders
                                    .orderById(orderId);
                                if (createdOrder != null) {
                                  displayNumber = createdOrder.number;
                                }
                              } catch (_) {
                                // Order is already saved; fall back to orderId.
                              }
                              if (!checkoutContext.mounted) return;
                              await Navigator.of(
                                checkoutContext,
                              ).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (successContext) => Theme(
                                    data: AppTheme.light(),
                                    child: OrderSuccessView(
                                      orderNumber: displayNumber,
                                      onContinueShopping: () {
                                        Navigator.of(successContext).pop();
                                        widget.onContinueShopping();
                                      },
                                      onViewOrders: () =>
                                          Navigator.of(
                                            successContext,
                                          ).pushReplacement(
                                            MaterialPageRoute<void>(
                                              builder: (_) => Theme(
                                                data: AppTheme.light(),
                                                child: const MyOrdersView(),
                                              ),
                                            ),
                                          ),
                                    ),
                                  ),
                                ),
                              );
                            },
                      ),
                    ),
                  ),
            style: FilledButton.styleFrom(
              backgroundColor: _cartPrimary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFD1D5DB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'Checkout',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        if (_total > _config.maxCodTotal)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Cash on delivery limit is ${formatMoney(_config.maxCodTotal)}.',
              style: const TextStyle(color: shoplyDanger, fontSize: 12),
            ),
          ),
      ],
    ),
  );

  Widget _emptyCart() => Padding(
    padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 150,
          height: 150,
          decoration: const BoxDecoration(
            color: Color(0xFFEEF0FF),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: SvgPicture.asset(
              'assets/figma/cart/empty_bag.svg',
              width: 68,
              height: 68,
            ),
          ),
        ),
        const SizedBox(height: 32),
        const Text(
          'Your cart is empty',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _cartInk,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Looks like you haven’t added anything yet. Explore our products and find something you love.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _cartMuted, fontSize: 15, height: 22 / 15),
        ),
        const SizedBox(height: 40),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: widget.onContinueShopping,
            style: FilledButton.styleFrom(
              backgroundColor: _cartPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'Start Shopping',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _cartCanvas,
    child: Column(
      children: [
        _header(),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                  child: ShoplyMessage(
                    icon: Icons.error_outline,
                    title: 'Could not load cart',
                    message: _error,
                    actionLabel: 'Retry',
                    onAction: _load,
                  ),
                )
              : _items.isEmpty
              ? _emptyCart()
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                        children: [
                          for (var i = 0; i < _items.length; i++) _itemCard(i),
                          _couponCard(),
                          _summaryCard(),
                        ],
                      ),
                    ),
                    _checkoutButton(),
                  ],
                ),
        ),
      ],
    ),
  );
}
