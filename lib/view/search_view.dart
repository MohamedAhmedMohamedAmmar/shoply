import 'package:flutter/material.dart';

import '../repository/repositories.dart';
import 'shoply_components.dart';

class SearchView extends StatefulWidget {
  const SearchView({
    super.key,
    required this.authRepository,
    required this.onBack,
    required this.onSearch,
  });

  final AuthRepository authRepository;
  final VoidCallback onBack;
  final ValueChanged<String> onSearch;

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  static const _trending = [
    'Sneakers',
    'Smartphone',
    'Backpack',
    'Sunglasses',
    'Perfume',
    'Smart watch',
    'Headphones',
  ];

  final _controller = TextEditingController();
  final _localStore = LocalStore();
  late Future<List<String>> _recentSearches;
  String? _error;

  @override
  void initState() {
    super.initState();
    _recentSearches = _loadRecentSearches();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<String>> _loadRecentSearches() {
    final user = widget.authRepository.currentUser;
    if (user == null) {
      return Future.error(StateError('Sign in to view recent searches.'));
    }
    return _localStore.recentSearches(user.uid);
  }

  void _reload() => setState(() {
    _error = null;
    _recentSearches = _loadRecentSearches();
  });

  Future<void> _search(String query) async {
    final value = query.trim();
    if (value.isEmpty) return;
    final user = widget.authRepository.currentUser;
    if (user == null) {
      setState(() => _error = 'Sign in to search the catalog.');
      return;
    }
    try {
      await _localStore.addRecentSearch(user.uid, value);
      if (!mounted) return;
      _controller.text = value;
      _reload();
      widget.onSearch(value);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  Future<void> _remove(String query) async {
    final user = widget.authRepository.currentUser;
    if (user == null) return;
    try {
      await _localStore.removeRecentSearch(user.uid, query);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  Future<void> _clearAll() async {
    final user = widget.authRepository.currentUser;
    if (user == null) return;
    try {
      await _localStore.clearRecentSearches(user.uid);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 16, 12),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Back to home',
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _search,
                  decoration: shoplyInputDecoration(
                    label: 'Search products',
                    icon: Icons.search,
                    suffixIcon: IconButton(
                      tooltip: 'Clear search',
                      onPressed: _controller.clear,
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 3, 18, 22),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recent searches',
                      style: TextStyle(
                        color: shoplyInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _clearAll,
                    child: const Text(
                      'Clear all',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
              FutureBuilder<List<String>>(
                future: _recentSearches,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _SearchMessage(
                      message: 'Could not load recent searches.',
                      onRetry: _reload,
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(14),
                      child: Center(
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  if (snapshot.data!.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Your recent searches will appear here.',
                        style: TextStyle(color: shoplyMuted, fontSize: 11),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final query in snapshot.data!)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(
                            Icons.history,
                            color: shoplyMuted,
                            size: 17,
                          ),
                          title: Text(
                            query,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: () => _search(query),
                          trailing: IconButton(
                            tooltip: 'Remove $query',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _remove(query),
                            icon: const Icon(Icons.close, size: 16),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              const Row(
                children: [
                  Icon(Icons.trending_up, color: Color(0xFFFF8A45), size: 17),
                  SizedBox(width: 6),
                  Text(
                    'Trending now',
                    style: TextStyle(
                      color: shoplyInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final query in _trending)
                    ActionChip(
                      label: Text(query),
                      onPressed: () => _search(query),
                      labelStyle: const TextStyle(fontSize: 11),
                      side: const BorderSide(color: shoplyBorder),
                      backgroundColor: Colors.white,
                      shape: const StadiumBorder(),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SearchMessage extends StatelessWidget {
  const _SearchMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
      TextButton(onPressed: onRetry, child: const Text('Retry')),
    ],
  );
}
