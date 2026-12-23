import 'package:flutter/material.dart';
import 'shoply_components.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({
    super.key,
    required this.subtotal,
    required this.shipping,
    this.discount = 0,
    required this.onPlaceOrder,
    this.onBack,
  });

  final double subtotal;
  final double shipping;
  final double discount;
  final Future<void> Function({
    required String fullName,
    required String phone,
    required String street,
    required String city,
    required String postalCode,
    required String paymentMethod,
  })
  onPlaceOrder;
  final VoidCallback? onBack;

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _postal = TextEditingController();

  bool _placingOrder = false;

  double get _total => widget.subtotal - widget.discount + widget.shipping;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    _city.dispose();
    _postal.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _placingOrder = true);
    try {
      await widget.onPlaceOrder(
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        street: _street.text.trim(),
        city: _city.text.trim(),
        postalCode: _postal.text.trim(),
        paymentMethod: 'Cash on Delivery',
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        validator: _required,
        decoration: shoplyInputDecoration(
          label: label,
          icon: Icons.edit_outlined,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: shoplyCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: widget.onBack ?? () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back, color: shoplyInk),
        ),
        title: const Text(
          'Checkout',
          style: TextStyle(
            color: shoplyInk,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _heading('Delivery Address', Icons.location_on_outlined),
            const SizedBox(height: 15),
            _field('Full Name', _name),
            _field('Phone Number', _phone, keyboard: TextInputType.phone),
            _field('Street Address', _street),
            Row(
              children: [
                Expanded(child: _field('City', _city)),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                    'Postal Code',
                    _postal,
                    keyboard: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
            _summaryRow('Subtotal', widget.subtotal),
            if (widget.discount > 0) _summaryRow('Discount', -widget.discount),
            _summaryRow('Shipping', widget.shipping),
            const Divider(height: 25),
            _summaryRow('Total', _total, bold: true),
            const SizedBox(height: 110),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          color: Colors.white,
          child: ShoplyPrimaryButton(
            label: _placingOrder
                ? 'Placing Order...'
                : 'Place Order • \$${_total.toStringAsFixed(2)}',
            isLoading: _placingOrder,
            onPressed: _placingOrder ? null : _placeOrder,
          ),
        ),
      ),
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

  Widget _summaryRow(String label, double value, {bool bold = false}) =>
      Padding(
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
              '\$${value.toStringAsFixed(2)}',
              style: TextStyle(
                color: bold ? shoplyPrimary : shoplyInk,
                fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                fontSize: bold ? 17 : 14,
              ),
            ),
          ],
        ),
      );
}
