import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../App_dependencies.dart';
import '../model/models.dart';
import '../repository/product_cursor.dart';
import '../repository/product_filters.dart';
import '../repository/product_sort.dart';
import 'filter_sort_view.dart';
import 'product_card.dart';
import 'product_detail_page.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Product catalog used by Home and Explore search results.
class StorefrontPage extends StatefulWidget {
  const StorefrontPage({
    super.key,
    required this.onOpenCart,
    this.onOpenSearch,
    this.onOpenAddresses,
    this.onOpenNotifications,
    this.initialSearch = '',
    this.reloadToken = 0,
  });

  final VoidCallback onOpenCart;
  final VoidCallback? onOpenSearch;
  final Future<void> Function()? onOpenAddresses;
  final Future<void> Function()? onOpenNotifications;
  final String initialSearch;
  final int reloadToken;

  @override
  State<StorefrontPage> createState() => _StorefrontPageState();
}

class _StorefrontPageState extends State<StorefrontPage> {
  AppDependencies? _deps;
  late ProductFilters _filters = ProductFilters(
    search: widget.initialSearch,
    sort: widget.initialSearch.isEmpty
        ? ProductSort.mostReviewed
        : ProductSort.newest,
  );
  final List<Product> _products = [];
  List<Category> _categories = const [];
  Set<String> _wishlistIds = {};
  ProductCursor? _cursor;
  Future<List<SavedAddress>>? _addresses;
  bool _hasMore = false;
  bool _loading = false;
  bool _refreshing = false;
  bool _hasUnreadNotifications = false;
  String? _error;
  String? _categoryError;
  String? _wishlistError;

  /// Goes up on every fresh load, so a slow old answer is ignored.
  int _request = 0;

  bool get _isHome => widget.initialSearch.trim().isEmpty;

  @override
  void didUpdateWidget(StorefrontPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) {
      _loadCategories();
      _load(reset: true, preserveProducts: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deps == null) {
      _deps = AppScope.of(context);
      _addresses = _loadAddresses();
      _loadCategories();
      _loadWishlist();
      _loadUnreadNotifications();
      _load(reset: true);
    }
  }

  Future<List<SavedAddress>> _loadAddresses() async {
    final user = _deps!.auth.currentUser;
    if (user == null) throw StateError('Sign in to view your address.');
    return _deps!.savedAddresses.list(user.uid);
  }

  Future<void> _loadWishlist() async {
    final user = _deps!.auth.currentUser;
    if (user == null) {
      setState(() => _wishlistError = 'Sign in to view your wishlist.');
      return;
    }
    try {
      final ids = await _deps!.wishlists.ids(user.uid);
      if (mounted) setState(() => _wishlistIds = ids.toSet());
    } catch (error) {
      if (mounted) setState(() => _wishlistError = errorText(error));
    }
  }

  Future<void> _loadUnreadNotifications() async {
    final user = _deps?.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => _hasUnreadNotifications = false);
      return;
    }
    try {
      final unread = await _deps!.notifications.list(unreadOnly: true);
      if (mounted) setState(() => _hasUnreadNotifications = unread.isNotEmpty);
    } catch (_) {
      if (mounted) setState(() => _hasUnreadNotifications = false);
    }
  }

  Future<void> _loadCategories() async {
    setState(() {
      _categoryError = null;
    });
    try {
      final categories = await _deps!.products.categories();
      if (mounted) {
        setState(() {
          _categories = categories;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _categoryError = errorText(error);
        });
      }
    }
  }

  Future<void> _load({
    bool reset = false,
    bool preserveProducts = false,
  }) async {
    if (_loading && !reset) return;
    final request = reset ? ++_request : _request;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        if (!preserveProducts) _products.clear();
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
        if (reset) _products.clear();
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

  Future<void> _refresh() async {
    setState(() {
      _refreshing = true;
    });
    try {
      await Future.wait([
        _load(reset: true, preserveProducts: true),
        _loadCategories(),
        _loadWishlist(),
        _loadUnreadNotifications(),
        _reloadAddresses(),
      ]);
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
        });
      }
    }
  }

  Future<void> _reloadAddresses() async {
    final addresses = _loadAddresses();
    setState(() {
      _addresses = addresses;
    });
    await addresses;
  }

  void _selectCategory(String? id) {
    _filters = ProductFilters(
      categoryId: id,
      color: _filters.color,
      minPrice: _filters.minPrice,
      maxPrice: _filters.maxPrice,
      minRating: _filters.minRating,
      sort: _filters.sort,
      search: _filters.search,
      pageSize: _filters.pageSize,
    );
    _load(reset: true);
  }

  Future<void> _openFilters() async {
    final result = await showFilterSortSheet(
      context,
      current: _filters,
      categories: {
        for (final category in _categories) category.id: category.name,
      },
    );
    if (result == null || !mounted) return;
    _filters = result;
    _load(reset: true);
  }

  Future<void> _showAllProducts() async {
    if (_filters.pageSize == 50) return;
    _filters = ProductFilters(
      categoryId: _filters.categoryId,
      color: _filters.color,
      minPrice: _filters.minPrice,
      maxPrice: _filters.maxPrice,
      minRating: _filters.minRating,
      sort: _filters.sort,
      search: _filters.search,
      pageSize: 50,
    );
    await _load(reset: true);
  }

  Future<void> _toggleWishlist(Product product) async {
    final user = _deps!.auth.currentUser;
    if (user == null) {
      _showMessage('Sign in to save products to your wishlist.');
      return;
    }
    final next = {..._wishlistIds};
    final wasSaved = next.remove(product.id);
    if (!wasSaved) next.add(product.id);
    try {
      await _deps!.wishlists.save(user.uid, next.toList());
      if (mounted) setState(() => _wishlistIds = next);
    } catch (error) {
      _showMessage(errorText(error));
    }
  }

  void _openProduct(Product product) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ProductDetailPage(product: product),
    ),
  );

  Future<void> _openAddresses() async {
    await widget.onOpenAddresses?.call();
    if (mounted) await _reloadAddresses();
  }

  Future<void> _openNotifications() async {
    await widget.onOpenNotifications?.call();
    if (mounted) await _loadUnreadNotifications();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _addressHeader() => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: widget.onOpenAddresses == null ? null : _openAddresses,
    child: FutureBuilder<List<SavedAddress>>(
      future: _addresses,
      builder: (context, snapshot) {
        final label = snapshot.hasError
            ? 'Address unavailable'
            : !snapshot.hasData
            ? 'Loading address…'
            : snapshot.data!.isEmpty
            ? 'Add delivery address'
            : snapshot.data!.first.city.trim().isEmpty
            ? snapshot.data!.first.label
            : snapshot.data!.first.city;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Deliver to',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  SizedBox.square(
                    dimension: 16,
                    child: SvgPicture.asset('assets/figma/pin.svg'),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (widget.onOpenAddresses != null)
                    const Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: shoplyMuted,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _homeHeader() => Row(
    children: [
      Expanded(child: _addressHeader()),
      IconButton(
        tooltip: 'Notifications',
        onPressed: widget.onOpenNotifications == null
            ? null
            : _openNotifications,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        icon: SizedBox.square(
          dimension: 44,
          child: Stack(
            children: [
              SvgPicture.asset('assets/figma/notifications.svg'),
              if (_hasUnreadNotifications)
                Positioned(
                  right: 9.75,
                  top: 10.75,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _searchRow() => Row(
    children: [
      Expanded(
        child: Material(
          color: const Color(0xFFF1F2F6),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onOpenSearch,
            child: SizedBox(
              height: 50,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 20,
                      child: SvgPicture.asset('assets/figma/search.svg'),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Search for products',
                      style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Material(
        color: const Color(0xFF4F46E5),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _openFilters,
          child: SizedBox.square(
            dimension: 50,
            child: Center(
              child: SizedBox.square(
                dimension: 20,
                child: SvgPicture.asset('assets/figma/filter.svg'),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _categoryChip(String label, String? id) => ChoiceChip(
    label: Text(label),
    selected: _filters.categoryId == id,
    onSelected: (_) => _selectCategory(id),
    labelStyle: TextStyle(
      color: _filters.categoryId == id ? Colors.white : const Color(0xFF111827),
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    backgroundColor: Colors.white,
    selectedColor: const Color(0xFF4F46E5),
    side: BorderSide(
      color: _filters.categoryId == id
          ? const Color(0xFF4F46E5)
          : const Color(0xFFE5E7EB),
    ),
    shape: const StadiumBorder(),
    showCheckmark: false,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
  );

  Widget _categoryRow() {
    if (_categoryError != null) {
      return _LoadError(
        message: 'Could not load categories: $_categoryError',
        onRetry: _loadCategories,
      );
    }
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _categoryChip('All', null),
          for (final category in _categories)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _categoryChip(category.name, category.id),
            ),
        ],
      ),
    );
  }

  Widget _searchResultsCategoryRow() => Row(
    children: [
      Expanded(
        child: SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _categoryChip('All', null),
              for (final category in _categories)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _categoryChip(category.name, category.id),
                ),
            ],
          ),
        ),
      ),
      IconButton(
        tooltip: 'Filter and sort',
        onPressed: _openFilters,
        icon: const Icon(Icons.tune),
      ),
    ],
  );

  Widget _sectionHeading() => Row(
    children: [
      const Expanded(
        child: Text(
          'Popular Products',
          style: TextStyle(
            color: Color(0xFF111827),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      TextButton(
        onPressed: _filters.pageSize == 50 ? null : _showAllProducts,
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF4F46E5),
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Text('See all'),
      ),
    ],
  );

  Widget _emptyProducts() {
    if (_loading) {
      if (_refreshing) return const SizedBox.shrink();
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ShoplyMessage(
        icon: Icons.error_outline,
        title: 'Could not load products',
        message: _error,
        actionLabel: 'Retry',
        onAction: () => _load(reset: true),
      );
    }
    return const ShoplyMessage(
      icon: Icons.search_off,
      title: 'No products found',
    );
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (_isHome)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: _homeHeader(),
            ),
          ),
        if (_isHome)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: _searchRow(),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, _isHome ? 16 : 8, 24, 0),
            child: _isHome ? _categoryRow() : _searchResultsCategoryRow(),
          ),
        ),
        if (_wishlistError != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text(
                'Wishlist unavailable: $_wishlistError',
                style: const TextStyle(color: shoplyDanger, fontSize: 12),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: _sectionHeading(),
          ),
        ),
        if (_error != null && _products.isNotEmpty && !_hasMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: _LoadError(
                message: 'Could not refresh products: $_error',
                onRetry: () => _load(reset: true, preserveProducts: true),
              ),
            ),
          ),
        if (_products.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _emptyProducts(),
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final product = _products[index];
                return ProductCard(
                  product: product,
                  onTap: () => _openProduct(product),
                  isWishlisted: _wishlistIds.contains(product.id),
                  onWishlistToggle: () => _toggleWishlist(product),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _hasMore
                  ? OutlinedButton(
                      onPressed: _loading ? null : _load,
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

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          message,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: shoplyDanger, fontSize: 12),
        ),
      ),
      TextButton(onPressed: onRetry, child: const Text('Retry')),
    ],
  );
}
