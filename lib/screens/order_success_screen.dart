import 'package:flutter/material.dart';
import '../theme.dart';

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key});

  Widget _row(String label, String value, [Color color = kText]) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(color: kMuted, fontSize: 13)),
          Text(value,
              style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 80, 20, 20), children: [
            const Center(
              child: CircleAvatar(
                  radius: 56,
                  backgroundColor: Color(0xFFDCFCE7),
                  child: CircleAvatar(
                      radius: 40,
                      backgroundColor: Color(0xFF16A34A),
                      child: Icon(Icons.check, color: Colors.white, size: 40))),
            ),
            const SizedBox(height: 32),
            Text('Order placed!',
                textAlign: TextAlign.center, style: kBold.copyWith(fontSize: 24)),
            const SizedBox(height: 12),
            const Text(
                'Thank you for shopping with Shoply. Your order has been confirmed and will arrive soon.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kMuted, height: 1.5)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14)),
              child: Column(children: [
                _row('Order number', '#SH-20481'),
                _row('Estimated delivery', 'Oct 24 – Oct 26'),
                _row('Payment', 'Cash on delivery'),
                _row('Amount to pay', '\$168.30', kPrimary),
              ]),
            ),
            const SizedBox(height: 32),
            PrimaryButton('Track Order', onTap: () {
              // TODO: open your Order Details screen
            }),
            const SizedBox(height: 12),
            PrimaryButton('Continue Shopping',
                outlined: true,
                onTap: () => Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false)),
          ]),
        ),
      );
}