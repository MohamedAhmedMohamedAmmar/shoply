import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/models.dart';
import 'cart_page.dart';
import 'reviews_view.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  AppDependencies? _deps;
  String? _color;
  int _qty = 1;
  bool _wished = false;
  bool _adding = false;

  Product get _product => widget.product;

  @override
  void initState() {
    super.initState();
    if (_product.colors.isNotEmpty) _color = _product.colors.first;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null) {
      _deps = AppScope.of(context);
      _loadWishlist();
    }
  }

  Future<void> _loadWishlist() async {
    final user = _deps!.auth.currentUser;
    if (user == null) return;
    try {
      final ids = await _deps!.wishlists.ids(user.uid);
      if (mounted) setState(() => _wished = ids.contains(_product.id));
    } catch (error) {
      _snack(errorText(error));
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleWishlist() async {
    final user = _deps!.auth.currentUser;
    if (user == null) return _snack('Sign in to use the wishlist.');
    try {
      final ids = await _deps!.wishlists.ids(user.uid);
      final add = !ids.contains(_product.id);
      if (add) {
        ids.add(_product.id);
      } else {
        ids.remove(_product.id);
      }
      await _deps!.wishlists.save(user.uid, ids);
      if (mounted) setState(() => _wished = add);
    } catch (error) {
      _snack(errorText(error));
    }
  }

  Future<void> _addToCart() async {
    final user = _deps!.auth.currentUser;
    if (user == null) return _snack('Sign in to use the cart.');
    setState(() => _adding = true);
    try {
      final items = [...await _deps!.localStore.cart(user.uid)];
      // The same product in another color is a separate cart line.
      final index = items.indexWhere(
        (i) => i.productId == _product.id && i.color == _color,
      );
      final alreadyInCart = items
          .where((i) => i.productId == _product.id)
          .fold<int>(0, (sum, i) => sum + i.qty);
      if (alreadyInCart + _qty > _product.stock) {
        return _snack('Only ${_product.stock} in stock.');
      }
      if (index >= 0) {
        items[index] = items[index].copyWith(qty: items[index].qty + _qty);
      } else {
        items.add(
          CartItem(
            productId: _product.id,
            name: _product.name,
            image: _product.images.isEmpty ? '' : _product.images.first,
            price: _product.price,
            qty: _qty,
            color: _color,
          ),
        );
      }
      await _deps!.localStore.saveCart(user.uid, items);
      _snack('Added to cart.');
    } catch (error) {
      _snack(errorText(error));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  void _openCart() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (cartContext) => Scaffold(
        backgroundColor: shoplyCanvas,
        appBar: AppBar(),
        body: CartPage(
          onContinueShopping: () => Navigator.of(cartContext).pop(),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final soldOut = _product.stock <= 0;
    return ShoplyScreen(
      title: 'Product details',
      actions: [
        IconButton(
          tooltip: 'Wishlist',
          onPressed: _toggleWishlist,
          icon: Icon(
            _wished ? Icons.favorite : Icons.favorite_border,
            color: _wished ? shoplyDanger : shoplyInk,
          ),
        ),
        IconButton(
          tooltip: 'Cart',
          onPressed: _openCart,
          icon: const Icon(Icons.shopping_bag_outlined),
        ),
      ],
      bottom: ShoplyPrimaryButton(
        label: soldOut ? 'Out of stock' : 'Add to Cart',
        isLoading: _adding,
        onPressed: soldOut ? null : _addToCart,
      ),
      child: ListView(
        children: [
          SizedBox(
            height: 320,
            child: _product.images.isEmpty
                ? const ShoplyProductImage()
                : PageView(
                    children: [
                      for (final image in _product.images)
                        ShoplyProductImage(url: image, fit: BoxFit.contain),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _product.name,
                  style: const TextStyle(
                    color: shoplyInk,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      formatMoney(_product.price),
                      style: const TextStyle(
                        color: shoplyPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_product.oldPrice != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        formatMoney(_product.oldPrice!),
                        style: const TextStyle(
                          color: shoplyMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReviewsView(productId: _product.id),
                    ),
                  ),
                  icon: const Icon(Icons.star, color: shoplyAccent),
                  label: Text(
                    '${_product.ratingAvg.toStringAsFixed(1)} '
                    '(${_product.ratingCount} reviews)',
                  ),
                ),
                if (_product.colors.isNotEmpty) ...[
                  const Text('Color', style: TextStyle(color: shoplyInk)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final color in _product.colors)
                        ChoiceChip(
                          label: Text(color),
                          selected: _color == color,
                          onSelected: (_) => setState(() => _color = color),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    const Text('Quantity', style: TextStyle(color: shoplyInk)),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Less',
                      onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$_qty', style: const TextStyle(color: shoplyInk)),
                    IconButton(
                      tooltip: 'More',
                      onPressed: _qty < _product.stock
                          ? () => setState(() => _qty++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _product.description,
                  style: const TextStyle(color: shoplyMuted, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
