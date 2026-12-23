import 'package:flutter/material.dart';

import '../model/product.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// One product tile in a grid.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.isWishlisted = false,
    this.onWishlistToggle,
  });

  final Product product;
  final VoidCallback onTap;
  final bool isWishlisted;
  final VoidCallback? onWishlistToggle;

  @override
  Widget build(BuildContext context) {
    final oldPrice = product.oldPrice;
    final discount = product.discountPercent > 0
        ? product.discountPercent.round()
        : oldPrice != null && oldPrice > product.price
        ? ((oldPrice - product.price) / oldPrice * 100).round()
        : 0;
    final imageColor = product.id.hashCode.isEven
        ? const Color(0xFFE0E7FF)
        : const Color(0xFFFFEDD5);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 157,
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: imageColor,
                          child: ShoplyProductImage(
                            url: product.images.isEmpty
                                ? null
                                : product.images.first,
                          ),
                        ),
                        if (discount > 0)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: shoplyAccent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                child: Text(
                                  '-$discount%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onWishlistToggle,
                              child: SizedBox.square(
                                dimension: 32,
                                child: Icon(
                                  isWishlisted
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 18,
                                  color: isWishlisted
                                      ? shoplyDanger
                                      : shoplyMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.star, color: shoplyAccent, size: 14),
              const SizedBox(width: 4),
              Text(
                product.ratingAvg.toStringAsFixed(1),
                style: const TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '(${product.ratingCount})',
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Text(
                formatMoney(product.price),
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (oldPrice != null && oldPrice > product.price) ...[
                const SizedBox(width: 6),
                Text(
                  formatMoney(oldPrice),
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 12,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
