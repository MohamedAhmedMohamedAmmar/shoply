import 'package:flutter/material.dart';

import '../model/models.dart';
import '../App_dependencies.dart';
import '../repository/repositories.dart';
import '../features_test/shop/shop_ui.dart';
import 'profile_view.dart';
import 'search_view.dart';
import 'notifications_view.dart';
import 'shoply_components.dart';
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
    // Re-read the device-local wishlist whenever its tab becomes active.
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
        builder: (resultContext) => Scaffold(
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
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsView(
          repository: AppScope.of(context).notifications,
          onBack: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: shoplyCanvas,
    body: SafeArea(
      child: IndexedStack(
        index: _tab,
        children: [
          Column(
            children: [
              _HomeLocationHeader(onNotifications: _openNotifications),
              Expanded(child: StorefrontPage(onOpenCart: () => _selectTab(3))),
            ],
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
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: _selectTab,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
        NavigationDestination(
          icon: Icon(Icons.favorite_border),
          selectedIcon: Icon(Icons.favorite),
          label: 'Wishlist',
        ),
        NavigationDestination(
          icon: Icon(Icons.shopping_bag_outlined),
          selectedIcon: Icon(Icons.shopping_bag),
          label: 'Cart',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    ),
  );
}

class _HomeLocationHeader extends StatelessWidget {
  const _HomeLocationHeader({required this.onNotifications});

  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(17, 7, 14, 3),
    child: Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Deliver to',
                style: TextStyle(color: shoplyMuted, fontSize: 11),
              ),
              SizedBox(height: 3),
              Row(
                children: [
                  Icon(Icons.location_on, color: shoplyPrimary, size: 15),
                  SizedBox(width: 3),
                  Text(
                    'Cairo, Egypt',
                    style: TextStyle(
                      color: shoplyInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: onNotifications,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: shoplyBorder),
          ),
          icon: const Icon(Icons.notifications_none, size: 20),
        ),
      ],
    ),
  );
}
