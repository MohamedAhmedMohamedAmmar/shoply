import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../app_theme.dart';
import '../model/models.dart';
import 'add_address_view.dart';
import 'addresses_view.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({
    super.key,
    required this.subtotal,
    required this.shipping,
    this.initialCoupon,
    required this.onPlaceOrder,
    this.onBack,
  });

  final double subtotal;
  final double shipping;
  final Coupon? initialCoupon;
  final Future<void> Function({
    required SavedAddress address,
    required String paymentMethod,
    String? couponCode,
  })
  onPlaceOrder;
  final VoidCallback? onBack;

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  AppDependencies? _deps;
  List<SavedAddress> _addresses = const [];
  int _selectedAddressIndex = 0;
  bool _loadingAddresses = true;
  String? _addressError;

  final _couponController = TextEditingController();
  Coupon? _coupon;
  bool _applyingCoupon = false;
  String? _couponError;

  bool _placingOrder = false;

  double get _discount {
    final coupon = _coupon;
    if (coupon == null || widget.subtotal < coupon.minSubtotal) return 0;
    return coupon.discountFor(widget.subtotal);
  }

  double get _total => money(widget.subtotal - _discount + widget.shipping);

  SavedAddress? get _selectedAddress =>
      _addresses.isEmpty || _selectedAddressIndex >= _addresses.length
      ? null
      : _addresses[_selectedAddressIndex];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCoupon;
    if (initial != null) {
      _coupon = initial;
      _couponController.text = initial.code;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null) {
      _deps = AppScope.of(context);
      _loadAddresses();
    }
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _loadAddresses() async {
    setState(() {
      _loadingAddresses = true;
      _addressError = null;
    });
    try {
      final user = _deps!.auth.currentUser;
      if (user == null) {
        throw StateError('Sign in to load your saved addresses.');
      }
      final list = await _deps!.savedAddresses.list(user.uid);
      if (!mounted) return;
      setState(() {
        _addresses = list;
        _selectedAddressIndex = _selectedAddressIndex < list.length
            ? _selectedAddressIndex
            : 0;
        _loadingAddresses = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _addressError = errorText(error);
        _loadingAddresses = false;
      });
    }
  }

  Future<void> _manageAddresses() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            Theme(data: AppTheme.light(), child: const AddressesView()),
      ),
    );
    if (mounted) await _loadAddresses();
  }

  Future<void> _addAddress() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            Theme(data: AppTheme.light(), child: const AddAddressView()),
      ),
    );
    if (saved == true && mounted) await _loadAddresses();
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) {
      setState(() {
        _couponError = 'Enter a coupon code.';
        _coupon = null;
      });
      return;
    }
    setState(() {
      _applyingCoupon = true;
      _couponError = null;
    });
    try {
      final coupon = await _deps!.coupons.validate(code, widget.subtotal);
      if (!mounted) return;
      setState(() {
        _coupon = coupon;
        _couponController.text = coupon.code;
        _couponError = null;
      });
      _snack('Coupon ${coupon.code} applied.');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _coupon = null;
        _couponError = errorText(error);
      });
    } finally {
      if (mounted) setState(() => _applyingCoupon = false);
    }
  }

  void _removeCoupon() {
    setState(() {
      _coupon = null;
      _couponError = null;
      _couponController.clear();
    });
  }

  Future<void> _placeOrder() async {
    final address = _selectedAddress;
    if (address == null) {
      _snack('Please select or add a delivery address.');
      return;
    }
    setState(() => _placingOrder = true);
    try {
      await widget.onPlaceOrder(
        address: SavedAddress(
          label: address.label.trim().isEmpty ? 'Home' : address.label.trim(),
          fullName: address.fullName.trim(),
          phone: address.phone.trim(),
          street: address.street.trim(),
          city: address.city.trim(),
          postalCode: address.postalCode.trim(),
        ),
        paymentMethod: 'Cash on Delivery',
        couponCode: _coupon?.code,
      );
    } catch (error) {
      _snack(errorText(error));
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final canPlaceOrder = !_placingOrder && _selectedAddress != null;
    return Theme(
      data: AppTheme.light(),
      child: ShoplyScreen(
        title: 'Checkout',
        onBack: widget.onBack,
        bottom: ShoplyPrimaryButton(
          label: _placingOrder
              ? 'Placing Order...'
              : 'Place Order • ${formatMoney(_total)}',
          isLoading: _placingOrder,
          onPressed: canPlaceOrder ? _placeOrder : null,
        ),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                Expanded(
                  child: _heading(
                    'Delivery Address',
                    Icons.location_on_outlined,
                  ),
                ),
                TextButton(
                  onPressed: _addresses.isEmpty
                      ? _addAddress
                      : _manageAddresses,
                  child: Text(_addresses.isEmpty ? 'Add' : 'Manage'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _addressSection(),
            const SizedBox(height: 18),
            _heading('Coupon Code', Icons.confirmation_number_outlined),
            const SizedBox(height: 10),
            _couponSection(),
            const SizedBox(height: 18),
            _heading('Payment Method', Icons.payment_outlined),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: shoplyPrimary),
              ),
              child: const Row(
                children: [
                  Icon(Icons.money_outlined, color: shoplyPrimary),
                  SizedBox(width: 12),
                  Text(
                    'Cash on Delivery',
                    style: TextStyle(
                      color: shoplyInk,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Spacer(),
                  Icon(Icons.check_circle, color: shoplyPrimary),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _heading('Order Summary', Icons.receipt_long_outlined),
            const SizedBox(height: 14),
            _summaryRow('Subtotal', formatMoney(widget.subtotal)),
            if (_discount > 0)
              _summaryRow(
                'Discount (${_coupon!.code})',
                '-${formatMoney(_discount)}',
                valueColor: shoplyDanger,
              ),
            _summaryRow(
              'Shipping',
              widget.shipping == 0 ? 'Free' : formatMoney(widget.shipping),
              valueColor: widget.shipping == 0 ? shoplySuccess : shoplyInk,
            ),
            const Divider(height: 25),
            _summaryRow(
              'Total',
              formatMoney(_total),
              bold: true,
              valueColor: shoplyPrimary,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _addressSection() {
    if (_loadingAddresses) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: shoplyCardDecoration(),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_addressError != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: shoplyCardDecoration(),
        child: Column(
          children: [
            Text(
              'Could not load addresses: $_addressError',
              style: const TextStyle(color: shoplyDanger, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: _loadAddresses, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_addresses.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: shoplyCardDecoration(),
        child: Column(
          children: [
            const Icon(
              Icons.location_off_outlined,
              color: shoplyMuted,
              size: 32,
            ),
            const SizedBox(height: 8),
            const Text(
              'No saved addresses found',
              style: TextStyle(
                color: shoplyInk,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Add a delivery address to place your order.',
              style: TextStyle(color: shoplyMuted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 180,
              child: ShoplyPrimaryButton(
                label: 'Add Address',
                onPressed: _addAddress,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < _addresses.length; i++)
          _addressTile(_addresses[i], index: i),
      ],
    );
  }

  Widget _addressTile(SavedAddress address, {required int index}) {
    final selected = index == _selectedAddressIndex;
    final line = [
      address.street,
      address.city,
      address.postalCode,
    ].where((part) => part.trim().isNotEmpty).join(', ');
    final icon = switch (address.label.toLowerCase()) {
      'home' => Icons.home_outlined,
      'work' => Icons.work_outline,
      _ => Icons.location_on_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => setState(() => _selectedAddressIndex = index),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: selected ? shoplyPrimary : shoplyBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: shoplyPrimarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: shoplyPrimary, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              address.label.isEmpty ? 'Address' : address.label,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: shoplyInk,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (index == 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: shoplyPrimarySoft,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Default',
                                style: TextStyle(
                                  color: shoplyPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        address.fullName,
                        style: const TextStyle(color: shoplyInk, fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        line,
                        style: const TextStyle(
                          color: shoplyMuted,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                      if (address.phone.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          address.phone,
                          style: const TextStyle(
                            color: shoplyMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? shoplyPrimary : shoplyMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _couponSection() {
    final applied = _coupon != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: _couponError != null
                  ? shoplyDanger
                  : applied
                  ? shoplyPrimary
                  : shoplyBorder,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.local_offer_outlined, color: shoplyMuted, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _couponController,
                  enabled: !_applyingCoupon,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(color: shoplyInk, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Enter coupon code',
                    hintStyle: TextStyle(color: shoplyMuted, fontSize: 14),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                  onSubmitted: (_) => _applyCoupon(),
                ),
              ),
              if (applied)
                TextButton(
                  onPressed: _removeCoupon,
                  style: TextButton.styleFrom(foregroundColor: shoplyDanger),
                  child: const Text('Remove'),
                )
              else
                TextButton(
                  onPressed: _applyingCoupon ? null : _applyCoupon,
                  style: TextButton.styleFrom(
                    foregroundColor: shoplyPrimary,
                  ),
                  child: _applyingCoupon
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Apply',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
            ],
          ),
        ),
        if (_couponError != null) ...[
          const SizedBox(height: 6),
          Text(
            _couponError!,
            style: const TextStyle(color: shoplyDanger, fontSize: 12),
          ),
        ] else if (applied) ...[
          const SizedBox(height: 6),
          Text(
            'Coupon ${_coupon!.code} applied — you save ${formatMoney(_discount)}.',
            style: const TextStyle(color: shoplySuccess, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _heading(String title, IconData icon) => Row(
    children: [
      Icon(icon, color: shoplyPrimary),
      const SizedBox(width: 9),
      Text(
        title,
        style: const TextStyle(
          color: shoplyInk,
          fontWeight: FontWeight.bold,
          fontSize: 17,
        ),
      ),
    ],
  );

  Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
    Color valueColor = shoplyInk,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: bold ? shoplyInk : shoplyMuted,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: bold ? FontWeight.bold : FontWeight.w500,
            fontSize: bold ? 17 : 14,
          ),
        ),
      ],
    ),
  );
}
