import 'package:flutter/material.dart';
import 'shoply_components.dart';

class OrderSuccessView extends StatelessWidget {
  const OrderSuccessView({
    super.key,
    this.orderNumber,
    required this.onContinueShopping,
    this.onViewOrders,
  });

  final String? orderNumber;
  final VoidCallback onContinueShopping;
  final VoidCallback? onViewOrders;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: shoplyCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 120,
                width: 120,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F7EF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF2E9E6B),
                  size: 76,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Order Successful!',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: shoplyInk,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Thank you for shopping with Shoply. '
                'Your order has been placed successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(color: shoplyMuted, height: 1.6),
              ),
              if (orderNumber != null) ...[
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: shoplyBorder),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'ORDER NUMBER',
                        style: TextStyle(color: shoplyMuted, fontSize: 11),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        orderNumber!,
                        style: const TextStyle(
                          color: shoplyPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 36),
              ShoplyPrimaryButton(
                label: 'Continue Shopping',
                onPressed: onContinueShopping,
              ),
              if (onViewOrders != null) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: onViewOrders,
                  child: const Text(
                    'View My Orders',
                    style: TextStyle(color: shoplyPrimary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
