import 'package:flutter/material.dart';
import '../theme.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _recent = ['Wireless headphones', 'Smart watch', 'Cotton t-shirt'];
  static const _trending = [
    'Sneakers', 'Smartphone', 'Backpack', 'Sunglasses', 'Perfume', 'Smart watch', 'Headphones'
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  OutlineInputBorder _border() => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kPrimary));

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextField(
              controller: _controller,
              autofocus: true,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search for products',
                prefixIcon: const Icon(Icons.search, color: kPrimary),
                suffixIcon: IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.cancel, color: kMuted, size: 18),
                    onPressed: _controller.clear),
                enabledBorder: _border(),
                focusedBorder: _border(),
              ),
            ),
          ),
        ),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Recent searches', style: kBold),
            TextButton(
                onPressed: () => setState(_recent.clear),
                child: const Text('Clear all', style: kLink)),
          ]),
          for (final item in _recent)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.access_time, color: kMuted, size: 18),
              title: Text(item, style: const TextStyle(fontSize: 13)),
              trailing: IconButton(
                  icon: const Icon(Icons.close, color: kMuted, size: 16),
                  onPressed: () => setState(() => _recent.remove(item))),
              onTap: () => _controller.text = item,
            ),
          const SizedBox(height: 12),
          const Row(children: [
            Icon(Icons.trending_up, color: Colors.orange, size: 18),
            SizedBox(width: 6),
            Text('Trending now', style: kBold),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final tag in _trending)
              ActionChip(
                  label: Text(tag, style: const TextStyle(fontSize: 12)),
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(side: BorderSide(color: kBorder)),
                  onPressed: () => _controller.text = tag),
          ]),
        ]),
      );
}