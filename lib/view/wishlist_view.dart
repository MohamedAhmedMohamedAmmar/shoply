import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/models.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Wishlist tab: 2-column grid of the user's saved products.
class WishlistView extends StatefulWidget {
  const WishlistView({
    super.key,
    required this.onOpenProduct,
    this.reloadToken = 0,
    this.productLoader,
  });

  final ValueChanged<Product> onOpenProduct;

  /// Bumped by HomeView when the tab becomes active so the grid re-reads the
  /// Firestore wishlist (hearts may have been toggled elsewhere).
  final int reloadToken;
  final Future<List<Product>> Function()? productLoader;

  @override
  State<WishlistView> createState() => _WishlistViewState();
}

class _WishlistViewState extends State<WishlistView> {
  AppDependencies? _deps;
  Future<List<Product>>? _products;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null && widget.productLoader == null) {
      _deps = AppScope.of(context);
    }
    _products ??= _load();
  }

  @override
  void didUpdateWidget(WishlistView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) _reload();
  }

  Future<List<Product>> _load() async {
    final productLoader = widget.productLoader;
    if (productLoader != null) return productLoader();

    final deps = _deps!;
    final user = deps.auth.currentUser;
    if (user == null) throw StateError('Sign in to view your wishlist.');
    final ids = await deps.wishlists.ids(user.uid);
    final products = await Future.wait(ids.map(deps.products.getById));
    return products.whereType<Product>().toList();
  }

  void _reload() {
    setState(() {
      _products = _load();
    });
  }

  Future<void> _remove(Product product) async {
    final deps = _deps!;
    final user = deps.auth.currentUser;
    if (user == null) return;
    try {
      final ids = await deps.wishlists.ids(user.uid);
      ids.remove(product.id);
      await deps.wishlists.save(user.uid, ids);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} removed from wishlist.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FutureBuilder<List<Product>>(
        future: _products,
        builder: (context, snapshot) {
          final count = snapshot.data?.length ?? 0;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Wishlist',
                  style: TextStyle(
                    color: shoplyInk,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count saved ${count == 1 ? 'item' : 'items'}',
                  style: const TextStyle(color: shoplyMuted, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
      Expanded(
        child: FutureBuilder<List<Product>>(
          future: _products,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ShoplyMessage(
                icon: Icons.error_outline,
                title: 'Could not load wishlist',
                message: errorText(snapshot.error!),
                actionLabel: 'Retry',
                onAction: _reload,
              );
            }
            final products = snapshot.data ?? const <Product>[];
            if (products.isEmpty) {
              return const ShoplyMessage(
                icon: Icons.favorite_border,
                title: 'Your wishlist is empty',
                message: 'Tap the heart on a product to save it here.',
              );
            }
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.66,
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return _WishlistCard(
                  product: product,
                  onOpen: () => widget.onOpenProduct(product),
                  onRemove: () => _remove(product),
                );
              },
            );
          },
        ),
      ),
    ],
  );
}

class _WishlistCard extends StatelessWidget {
  const _WishlistCard({
    required this.product,
    required this.onOpen,
    required this.onRemove,
  });

  final Product product;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: shoplyBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ShoplyProductImage(
                    url: product.images.isEmpty ? null : product.images.first,
                  ),
                  if (product.discountPercent > 0)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: shoplyAccent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '-${product.discountPercent.round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: IconButton(
                        tooltip: 'Remove from wishlist',
                        onPressed: onRemove,
                        icon: const Icon(
                          Icons.favorite,
                          color: shoplyDanger,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: shoplyInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        color: Color(0xFFF5A623),
                        size: 13,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        product.ratingAvg.toStringAsFixed(1),
                        style: const TextStyle(
                          color: shoplyInk,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        ' (${product.ratingCount})',
                        style: const TextStyle(
                          color: shoplyMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        formatMoney(product.price),
                        style: const TextStyle(
                          color: shoplyInk,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (product.oldPrice != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          formatMoney(product.oldPrice!),
                          style: const TextStyle(
                            color: shoplyMuted,
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
