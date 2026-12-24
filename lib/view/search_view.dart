// import 'package:flutter/material.dart';

// import '../repository/repositories.dart';
// import 'shoply_components.dart';

// class SearchView extends StatefulWidget {
//   const SearchView({
//     super.key,
//     required this.authRepository,
//     required this.onBack,
//     required this.onSearch,
//   });

//   final AuthRepository authRepository;
//   final VoidCallback onBack;
//   final ValueChanged<String> onSearch;

//   @override
//   State<SearchView> createState() => _SearchViewState();
// }

// class _SearchViewState extends State<SearchView> {
//   static const _trending = [
//     'Sneakers',
//     'Smartphone',
//     'Backpack',
//     'Sunglasses',
//     'Perfume',
//     'Smart watch',
//     'Headphones',
//   ];

//   final _controller = TextEditingController();
//   final _localStore = LocalStore();
//   late Future<List<String>> _recentSearches;
//   String? _error;

//   @override
//   void initState() {
//     super.initState();
//     _recentSearches = _loadRecentSearches();
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   Future<List<String>> _loadRecentSearches() {
//     final user = widget.authRepository.currentUser;
//     if (user == null) {
//       return Future.error(StateError('Sign in to view recent searches.'));
//     }
//     return _localStore.recentSearches(user.uid);
//   }

//   void _reload() => setState(() {
//     _error = null;
//     _recentSearches = _loadRecentSearches();
//   });

//   Future<void> _search(String query) async {
//     final value = query.trim();
//     if (value.isEmpty) return;
//     final user = widget.authRepository.currentUser;
//     if (user == null) {
//       setState(() => _error = 'Sign in to search the catalog.');
//       return;
//     }
//     try {
//       await _localStore.addRecentSearch(user.uid, value);
//       if (!mounted) return;
//       _controller.text = value;
//       _reload();
//       widget.onSearch(value);
//     } catch (error) {
//       if (mounted) setState(() => _error = '$error');
//     }
//   }

//   Future<void> _remove(String query) async {
//     final user = widget.authRepository.currentUser;
//     if (user == null) return;
//     try {
//       await _localStore.removeRecentSearch(user.uid, query);
//       if (mounted) _reload();
//     } catch (error) {
//       if (mounted) setState(() => _error = '$error');
//     }
//   }

//   Future<void> _clearAll() async {
//     final user = widget.authRepository.currentUser;
//     if (user == null) return;
//     try {
//       await _localStore.clearRecentSearches(user.uid);
//       if (mounted) _reload();
//     } catch (error) {
//       if (mounted) setState(() => _error = '$error');
//     }
//   }

//   @override
//   Widget build(BuildContext context) => ColoredBox(
//     color: Colors.white,
//     child: Column(
//       children: [
//         Padding(
//           padding: const EdgeInsets.fromLTRB(10, 8, 16, 12),
//           child: Row(
//             children: [
//               IconButton(
//                 tooltip: 'Back to home',
//                 onPressed: widget.onBack,
//                 icon: const Icon(Icons.arrow_back),
//               ),
//               Expanded(
//                 child: TextField(
//                   controller: _controller,
//                   textInputAction: TextInputAction.search,
//                   onSubmitted: _search,
//                   decoration: shoplyInputDecoration(
//                     label: 'Search products',
//                     icon: Icons.search,
//                     suffixIcon: IconButton(
//                       tooltip: 'Clear search',
//                       onPressed: _controller.clear,
//                       icon: const Icon(Icons.close, size: 18),
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         if (_error != null)
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Text(
//               _error!,
//               style: TextStyle(color: Theme.of(context).colorScheme.error),
//             ),
//           ),
//         Expanded(
//           child: ListView(
//             padding: const EdgeInsets.fromLTRB(18, 3, 18, 22),
//             children: [
//               Row(
//                 children: [
//                   const Expanded(
//                     child: Text(
//                       'Recent searches',
//                       style: TextStyle(
//                         color: shoplyInk,
//                         fontSize: 13,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                   ),
//                   TextButton(
//                     onPressed: _clearAll,
//                     child: const Text(
//                       'Clear all',
//                       style: TextStyle(fontSize: 11),
//                     ),
//                   ),
//                 ],
//               ),
//               FutureBuilder<List<String>>(
//                 future: _recentSearches,
//                 builder: (context, snapshot) {
//                   if (snapshot.hasError) {
//                     return _SearchMessage(
//                       message: 'Could not load recent searches.',
//                       onRetry: _reload,
//                     );
//                   }
//                   if (!snapshot.hasData) {
//                     return const Padding(
//                       padding: EdgeInsets.all(14),
//                       child: Center(
//                         child: SizedBox.square(
//                           dimension: 20,
//                           child: CircularProgressIndicator(strokeWidth: 2),
//                         ),
//                       ),
//                     );
//                   }
//                   if (snapshot.data!.isEmpty) {
//                     return const Padding(
//                       padding: EdgeInsets.only(bottom: 12),
//                       child: Text(
//                         'Your recent searches will appear here.',
//                         style: TextStyle(color: shoplyMuted, fontSize: 11),
//                       ),
//                     );
//                   }
//                   return Column(
//                     children: [
//                       for (final query in snapshot.data!)
//                         ListTile(
//                           contentPadding: EdgeInsets.zero,
//                           dense: true,
//                           leading: const Icon(
//                             Icons.history,
//                             color: shoplyMuted,
//                             size: 17,
//                           ),
//                           title: Text(
//                             query,
//                             style: const TextStyle(fontSize: 12),
//                           ),
//                           onTap: () => _search(query),
//                           trailing: IconButton(
//                             tooltip: 'Remove $query',
//                             visualDensity: VisualDensity.compact,
//                             onPressed: () => _remove(query),
//                             icon: const Icon(Icons.close, size: 16),
//                           ),
//                         ),
//                     ],
//                   );
//                 },
//               ),
//               const SizedBox(height: 18),
//               const Row(
//                 children: [
//                   Icon(Icons.trending_up, color: Color(0xFFFF8A45), size: 17),
//                   SizedBox(width: 6),
//                   Text(
//                     'Trending now',
//                     style: TextStyle(
//                       color: shoplyInk,
//                       fontSize: 13,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 10),
//               Wrap(
//                 spacing: 8,
//                 runSpacing: 8,
//                 children: [
//                   for (final query in _trending)
//                     ActionChip(
//                       label: Text(query),
//                       onPressed: () => _search(query),
//                       labelStyle: const TextStyle(fontSize: 11),
//                       side: const BorderSide(color: shoplyBorder),
//                       backgroundColor: Colors.white,
//                       shape: const StadiumBorder(),
//                     ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ],
//     ),
//   );
// }

// class _SearchMessage extends StatelessWidget {
//   const _SearchMessage({required this.message, required this.onRetry});

//   final String message;
//   final VoidCallback onRetry;

//   @override
//   Widget build(BuildContext context) => Row(
//     children: [
//       Expanded(
//         child: Text(
//           message,
//           style: TextStyle(color: Theme.of(context).colorScheme.error),
//         ),
//       ),
//       TextButton(onPressed: onRetry, child: const Text('Retry')),
//     ],
//   );
// }

import 'package:flutter/material.dart';
import '../app_theme.dart';
import 'shoply_components.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.onSearch,
    this.onBack,
    this.recentSearches = const [],
    this.onRemoveRecent,
    this.onClearRecent,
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
  final ValueChanged<String>? onRemoveRecent;
  final VoidCallback? onClearRecent;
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
    return Theme(
      data: AppTheme.light(),
      child: Scaffold(
        backgroundColor: shoplyCanvas,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: shoplyInk,
          elevation: 0,
          scrolledUnderElevation: 0,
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
              style: const TextStyle(color: shoplyInk, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search products...',
                hintStyle: const TextStyle(color: shoplyMuted, fontSize: 15),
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
                  borderSide: const BorderSide(
                    color: shoplyPrimary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            if (widget.recentSearches.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(child: _sectionTitle('Recent Searches')),
                  if (widget.onClearRecent != null)
                    TextButton(
                      onPressed: widget.onClearRecent,
                      child: const Text(
                        'Clear all',
                        style: TextStyle(color: shoplyPrimary, fontSize: 12),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ...widget.recentSearches.map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history, color: shoplyMuted),
                  title: Text(item, style: const TextStyle(color: shoplyInk)),
                  trailing: widget.onRemoveRecent == null
                      ? const Icon(
                          Icons.north_west,
                          size: 17,
                          color: shoplyMuted,
                        )
                      : IconButton(
                          tooltip: 'Remove $item',
                          onPressed: () => widget.onRemoveRecent!(item),
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: shoplyMuted,
                          ),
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
                  labelStyle: const TextStyle(
                    color: shoplyInk,
                    fontWeight: FontWeight.w500,
                  ),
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
