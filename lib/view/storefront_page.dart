import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/models.dart';
import '../repository/product_cursor.dart';
import '../repository/product_filters.dart';
import 'filter_sort_view.dart';
import 'product_card.dart';
import 'product_detail_page.dart';
import 'shoply_screen.dart';

/// Product grid. Used by the Home tab and, with [initialSearch], by the
/// Explore search results.
class StorefrontPage extends StatefulWidget {
  const StorefrontPage({
    super.key,
    required this.onOpenCart,
    this.initialSearch = '',
  });

  final VoidCallback onOpenCart;
  final String initialSearch;

  @override
  State<StorefrontPage> createState() => _StorefrontPageState();
}

class _StorefrontPageState extends State<StorefrontPage> {
  AppDependencies? _deps;
  late ProductFilters _filters = ProductFilters(search: widget.initialSearch);
  final List<Product> _products = [];
  List<Category> _categories = const [];
  ProductCursor? _cursor;
  bool _hasMore = false;
  bool _loading = false;
  String? _error;

  /// Goes up on every fresh load, so a slow old answer is ignored.
  int _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null) {
      _deps = AppScope.of(context);
      _loadCategories();
      _load(reset: true);
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _deps!.products.categories();
      if (mounted) setState(() => _categories = categories);
    } catch (_) {
      // Chips are optional: the product grid still works without them.
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading && !reset) return;
    final request = reset ? ++_request : _request;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _products.clear();
        _cursor = null;
        _hasMore = false;
      }
    });
    try {
      final page = await _deps!.products.list(
        filters: _filters,
        after: _cursor,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _products.addAll(page.products);
        _cursor = page.cursor;
        _hasMore = page.hasMore;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = errorText(error);
        _loading = false;
      });
    }
  }

  void _selectCategory(String? id) {
    // Built by hand because copyWith cannot set a field back to null.
    _filters = ProductFilters(
      categoryId: id,
      color: _filters.color,
      minPrice: _filters.minPrice,
      maxPrice: _filters.maxPrice,
      minRating: _filters.minRating,
      sort: _filters.sort,
      search: _filters.search,
    );
    _load(reset: true);
  }

  Future<void> _openFilters() async {
    final result = await showFilterSortSheet(
      context,
      current: _filters,
      categories: {for (final c in _categories) c.id: c.name},
    );
    if (result == null || !mounted) return;
    _filters = result;
    _load(reset: true);
  }

  void _openProduct(Product product) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ProductDetailPage(product: product),
    ),
  );

  Widget _chip(String label, String? id) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: _filters.categoryId == id,
      onSelected: (_) => _selectCategory(id),
    ),
  );

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () => _load(reset: true),
    child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _chip('All', null),
                        for (final c in _categories) _chip(c.name, c.id),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Filter and sort',
                  onPressed: _openFilters,
                  icon: const Icon(Icons.tune),
                ),
                IconButton(
                  tooltip: 'Cart',
                  onPressed: widget.onOpenCart,
                  icon: const Icon(Icons.shopping_bag_outlined),
                ),
              ],
            ),
          ),
        ),
        if (_products.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? ShoplyMessage(
                    icon: Icons.error_outline,
                    title: 'Could not load products',
                    message: _error,
                    actionLabel: 'Retry',
                    onAction: () => _load(reset: true),
                  )
                : const ShoplyMessage(
                    icon: Icons.search_off,
                    title: 'No products found',
                  ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: _products.length,
              itemBuilder: (context, i) => ProductCard(
                product: _products[i],
                onTap: () => _openProduct(_products[i]),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _hasMore
                  ? OutlinedButton(
                      onPressed: _load,
                      child: Text(_error == null ? 'Load more' : 'Retry'),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ],
    ),
  );
}
