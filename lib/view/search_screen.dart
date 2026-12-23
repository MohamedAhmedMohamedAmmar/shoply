import 'package:flutter/material.dart';
import 'shoply_components.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.onSearch,
    this.onBack,
    this.recentSearches = const [],
    this.trendingSearches = const [
      'Sneakers',
      'Smartphone',
      'Backpack',
      'Sunglasses',
      'Smart watch',
      'Headphones',
    ],
  });

  final ValueChanged<String> onSearch;
  final VoidCallback? onBack;
  final List<String> recentSearches;
  final List<String> trendingSearches;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit([String? value]) {
    final query = (value ?? _controller.text).trim();
    if (query.isEmpty) return;
    _controller.text = query;
    widget.onSearch(query);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: shoplyCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: widget.onBack ?? () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back, color: shoplyInk),
        ),
        title: const Text(
          'Search',
          style: TextStyle(
            color: shoplyInk,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: _submit,
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search, color: shoplyMuted),
              suffixIcon: IconButton(
                onPressed: () => _controller.clear(),
                icon: const Icon(Icons.close, color: shoplyMuted),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: shoplyBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: shoplyBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: shoplyPrimary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 28),
          if (widget.recentSearches.isNotEmpty) ...[
            _sectionTitle('Recent Searches'),
            const SizedBox(height: 12),
            ...widget.recentSearches.map(
              (item) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, color: shoplyMuted),
                title: Text(item),
                trailing: const Icon(
                  Icons.north_west,
                  size: 17,
                  color: shoplyMuted,
                ),
                onTap: () => _submit(item),
              ),
            ),
            const SizedBox(height: 20),
          ],
          _sectionTitle('Trending Searches'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: widget.trendingSearches.map((item) {
              return ActionChip(
                avatar: const Icon(
                  Icons.trending_up,
                  size: 16,
                  color: shoplyPrimary,
                ),
                label: Text(item),
                backgroundColor: Colors.white,
                side: const BorderSide(color: shoplyBorder),
                onPressed: () => _submit(item),
              );
            }).toList(),
          ),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFEDEBFD),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.local_offer_outlined,
                  color: shoplyPrimary,
                  size: 32,
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Find what you love. Discover products and great deals on Shoply.',
                    style: TextStyle(
                      color: shoplyInk,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: const TextStyle(
      color: shoplyInk,
      fontSize: 17,
      fontWeight: FontWeight.bold,
    ),
  );
}
