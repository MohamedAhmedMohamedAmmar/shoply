import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../model/models.dart';
import '../repository/repositories.dart';
import '../features_test/shop/shop_ui.dart' show NotificationsPage;
import 'addresses_view.dart';
import 'cart_page.dart';
import 'product_detail_page.dart';
import 'profile_view.dart';
import 'search_view.dart';
import 'shoply_components.dart';
import 'storefront_page.dart';
import 'wishlist_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    required this.authRepository,
    required this.isAdmin,
  });

  final AuthRepository authRepository;
  final bool isAdmin;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _tab = 0;
  int _wishlistToken = 0;
  int _cartToken = 0;

  void _selectTab(int tab) => setState(() {
    _tab = tab;
    // Re-read the remote wishlist whenever its tab becomes active.
    if (tab == 2) _wishlistToken++;
    if (tab == 3) _cartToken++;
  });

  Future<void> _openProduct(Product product) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailPage(product: product),
      ),
    );
  }

  Future<void> _openSearchResults(String query) async {
    final value = query.trim();
    if (value.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (resultContext) => Theme(
          data: AppTheme.light(),
          child: Scaffold(
            appBar: AppBar(title: Text('Results for "$value"')),
            body: StorefrontPage(
              initialSearch: value,
              onOpenCart: () {
                Navigator.of(resultContext).pop();
                _selectTab(3);
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAddresses() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            Theme(data: AppTheme.light(), child: const AddressesView()),
      ),
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            Theme(data: AppTheme.light(), child: const NotificationsPage()),
      ),
    );
  }

  Widget _navIcon(int index, IconData icon) =>
      Icon(icon, color: _tab == index ? shoplyPrimary : shoplyMuted);

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light(),
    child: Scaffold(
      backgroundColor: shoplyCanvas,
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            StorefrontPage(
              onOpenCart: () => _selectTab(3),
              onOpenSearch: () => _selectTab(1),
              onOpenAddresses: _openAddresses,
              onOpenNotifications: _openNotifications,
            ),
            SearchView(
              authRepository: widget.authRepository,
              onBack: () => _selectTab(0),
              onSearch: _openSearchResults,
            ),
            WishlistView(
              onOpenProduct: _openProduct,
              reloadToken: _wishlistToken,
            ),
            CartPage(
              onContinueShopping: () => _selectTab(0),
              reloadToken: _cartToken,
            ),
            ProfileView(isAdmin: widget.isAdmin),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          height: 70,
          backgroundColor: Colors.white,
          indicatorColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              color: states.contains(WidgetState.selected)
                  ? shoplyPrimary
                  : shoplyMuted,
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _selectTab,
          destinations: [
            NavigationDestination(
              icon: _navIcon(0, Icons.home_outlined),
              selectedIcon: _navIcon(0, Icons.home_outlined),
              label: 'Home',
            ),
            NavigationDestination(
              icon: _navIcon(1, Icons.search),
              selectedIcon: _navIcon(1, Icons.search),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: _navIcon(2, Icons.favorite_border),
              selectedIcon: _navIcon(2, Icons.favorite_border),
              label: 'Wishlist',
            ),
            NavigationDestination(
              icon: _navIcon(3, Icons.shopping_bag_outlined),
              selectedIcon: _navIcon(3, Icons.shopping_bag_outlined),
              label: 'Cart',
            ),
            NavigationDestination(
              icon: _navIcon(4, Icons.person_outline),
              selectedIcon: _navIcon(4, Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    ),
  );
}
