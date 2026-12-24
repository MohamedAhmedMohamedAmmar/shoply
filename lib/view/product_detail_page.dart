import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../App_dependencies.dart';
import '../app_theme.dart';
import '../model/models.dart';
import 'reviews_view.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

const _detailCanvas = Color(0xFFE0E7FF);
const _detailInk = Color(0xFF111827);
const _detailMuted = Color(0xFF6B7280);
const _detailPrimary = Color(0xFF4F46E5);
const _detailBorder = Color(0xFFE5E7EB);
const _detailAccent = Color(0xFFF97316);
const _detailSuccess = Color(0xFF16A34A);
const _detailDanger = Color(0xFFEF4444);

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
  int _imageIndex = 0;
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
    } catch (error) {
      _snack(errorText(error));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  void _openReviews() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Theme(
        data: AppTheme.light(),
        child: ReviewsView(productId: _product.id),
      ),
    ),
  );

  int get _discount {
    final oldPrice = _product.oldPrice;
    if (_product.discountPercent > 0) return _product.discountPercent.round();
    if (oldPrice != null && oldPrice > _product.price) {
      return ((oldPrice - _product.price) / oldPrice * 100).round();
    }
    return 0;
  }

  Color? _tryParseColor(String value) {
    final hex = value.trim();
    if (hex.length == 7 && hex.startsWith('#')) {
      final parsed = int.tryParse(hex.substring(1), radix: 16);
      if (parsed != null) return Color(0xFF000000 | parsed);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final soldOut = _product.stock <= 0;
    return Theme(
      data: AppTheme.light(),
      child: Scaffold(
        backgroundColor: _detailCanvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _appBar(),
              _hero(),
              Expanded(child: _sheet(soldOut)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _appBar() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    child: Row(
      children: [
        ShoplyBackButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const Expanded(
          child: Center(
            child: Text(
              'Details',
              style: TextStyle(
                color: _detailInk,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        _heartButton(),
      ],
    ),
  );

  Widget _heartButton() => Semantics(
    button: true,
    label: _wished ? 'Remove from wishlist' : 'Add to wishlist',
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _detailBorder),
      ),
      child: InkWell(
        onTap: _toggleWishlist,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child: Icon(
              _wished ? Icons.favorite : Icons.favorite_border,
              color: _wished ? _detailDanger : _detailInk,
              size: 20,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _hero() => SizedBox(
    height: 340,
    width: double.infinity,
    child: _product.images.isEmpty
        ? const ShoplyProductImage(fit: BoxFit.contain)
        : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                itemCount: _product.images.length,
                onPageChanged: (index) => setState(() => _imageIndex = index),
                itemBuilder: (_, index) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: ColoredBox(
                      color: Colors.white,
                      child: ShoplyProductImage(
                        url: _product.images[index],
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              if (_product.images.length > 1)
                Positioned(
                  bottom: 24,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _product.images.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _imageIndex == i ? 18 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _imageIndex == i
                                ? _detailPrimary
                                : Colors.white.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
  );

  Widget _sheet(bool soldOut) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    child: Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        _product.name,
                        style: const TextStyle(
                          color: _detailInk,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_discount > 0) ...[
                      const SizedBox(width: 10),
                      _discountBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                _ratingRow(soldOut),
                const SizedBox(height: 14),
                Text(
                  _product.description,
                  style: const TextStyle(
                    color: _detailMuted,
                    fontSize: 14,
                    height: 22 / 14,
                  ),
                ),
                if (_product.colors.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _colorSection(),
                ],
                const SizedBox(height: 14),
                _quantityRow(soldOut),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: _buyBar(soldOut),
          ),
        ),
      ],
    ),
  );

  Widget _discountBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: _detailAccent,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      '-$_discount%',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _ratingRow(bool soldOut) => InkWell(
    onTap: _openReviews,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SvgPicture.asset('assets/figma/product/star.svg'),
          const SizedBox(width: 6),
          Text(
            _product.ratingAvg.toStringAsFixed(1),
            style: const TextStyle(
              color: _detailInk,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '(${_product.ratingCount} reviews)',
            style: const TextStyle(color: _detailMuted, fontSize: 14),
          ),
          const SizedBox(width: 8),
          Text(
            soldOut ? '•  Out of stock' : '•  In stock',
            style: TextStyle(
              color: soldOut ? _detailDanger : _detailSuccess,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _colorSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Color',
        style: TextStyle(
          color: _detailInk,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [for (final color in _product.colors) _colorSwatch(color)],
      ),
    ],
  );

  Widget _colorSwatch(String color) {
    final selected = _color == color;
    final fill = _tryParseColor(color);
    return Semantics(
      button: true,
      label: 'Color $color',
      child: GestureDetector(
        onTap: () => setState(() => _color = color),
        child: Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? _detailPrimary : _detailBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: fill == null
              ? Center(
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        color,
                        style: const TextStyle(
                          color: _detailMuted,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _quantityRow(bool soldOut) => Row(
    children: [
      const Text(
        'Quantity',
        style: TextStyle(
          color: _detailInk,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      const Spacer(),
      _quantityButton(
        asset: 'assets/figma/cart/minus.svg',
        label: 'Decrease quantity',
        onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
        primary: false,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          '$_qty',
          style: const TextStyle(
            color: _detailInk,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      _quantityButton(
        asset: 'assets/figma/cart/plus.svg',
        label: 'Increase quantity',
        onPressed: !soldOut && _qty < _product.stock
            ? () => setState(() => _qty++)
            : null,
        primary: true,
      ),
    ],
  );

  Widget _quantityButton({
    required String asset,
    required String label,
    required VoidCallback? onPressed,
    required bool primary,
  }) {
    final disabled = onPressed == null;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: disabled
            ? const Color(0xFFF3F4F6)
            : primary
            ? _detailPrimary
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: !disabled && primary ? _detailPrimary : _detailBorder,
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox.square(
            dimension: 28,
            child: Center(
              child: SvgPicture.asset(
                asset,
                width: 14,
                height: 14,
                colorFilter: disabled && primary
                    ? const ColorFilter.mode(Color(0xFF9CA3AF), BlendMode.srcIn)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buyBar(bool soldOut) => Row(
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Total price',
            style: TextStyle(color: _detailMuted, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                formatMoney(_product.price * _qty),
                style: const TextStyle(
                  color: _detailInk,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_product.oldPrice != null) ...[
                const SizedBox(width: 6),
                Text(
                  formatMoney(_product.oldPrice!),
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 14,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      const SizedBox(width: 20),
      Expanded(
        child: ShoplyPrimaryButton(
          label: soldOut ? 'Out of stock' : 'Add to Cart',
          isLoading: _adding,
          onPressed: soldOut ? null : _addToCart,
          height: 54,
          radius: 16,
          backgroundColor: _detailPrimary,
        ),
      ),
    ],
  );
}
