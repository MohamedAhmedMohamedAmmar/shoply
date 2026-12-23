import 'package:flutter/material.dart';
import '../theme.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  Widget _title(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(text, style: kBold));

  Widget _option(IconData icon, String title, String subtitle) => Container(
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: kPrimary),
            borderRadius: BorderRadius.circular(14)),
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            leading: Container(
                padding: const EdgeInsets.all(9),
                decoration:
                    BoxDecoration(color: kTint, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: kPrimary, size: 20)),
            title: Text(title, style: kBold.copyWith(fontSize: 14)),
            subtitle: Text(subtitle, style: const TextStyle(color: kMuted, fontSize: 12)),
            trailing: const Icon(Icons.radio_button_checked, color: kPrimary),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: shopBar('Checkout'),
        body: ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _title('Shipping address'),
            const Text('Change', style: kLink),
          ]),
          _option(Icons.location_on_outlined, 'Home', '12 Nile Street, Cairo, Egypt'),
          _title('Delivery'),
          _option(Icons.local_shipping_outlined, 'Standard delivery', '3-5 business days · Free'),
          _title('Payment method'),
          _option(Icons.payments_outlined, 'Cash on delivery', 'Pay when you receive'),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total', style: TextStyle(color: kMuted)),
                Text('\$168.30', style: kBold.copyWith(fontSize: 20)),
              ]),
              const SizedBox(height: 12),
              PrimaryButton('Place Order',
                  onTap: () => Navigator.pushReplacementNamed(context, '/success')),
            ]),
          ),
        ),
      );
}