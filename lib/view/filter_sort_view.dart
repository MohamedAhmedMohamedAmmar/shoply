import 'package:flutter/material.dart';

import '../repository/product_filters.dart';
import '../repository/product_sort.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

/// Opens the Filter & Sort bottom sheet. Returns the new filters when the
/// customer taps "Apply Filters", or null when the sheet is dismissed.
///
/// [categories] maps category id -> display name, e.g.
/// `{'electronics': 'Electronics', 'fashion': 'Fashion'}`.
Future<ProductFilters?> showFilterSortSheet(
  BuildContext context, {
  required ProductFilters current,
  Map<String, String> categories = const {},
}) => showModalBottomSheet<ProductFilters>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => FilterSortView(current: current, categories: categories),
);

class FilterSortView extends StatefulWidget {
  const FilterSortView({
    super.key,
    required this.current,
    this.categories = const {},
  });

  final ProductFilters current;
  final Map<String, String> categories;

  @override
  State<FilterSortView> createState() => _FilterSortViewState();
}

class _FilterSortViewState extends State<FilterSortView> {
  static const _minPrice = 20.0;
  static const _maxPrice = 500.0;

  static const _sortOptions = <(ProductSort, String)>[
    (ProductSort.mostReviewed, 'Popular'),
    (ProductSort.newest, 'Newest'),
    (ProductSort.priceLow, 'Price low to high'),
    (ProductSort.priceHigh, 'Price high to low'),
  ];

  static const _ratingOptions = <(double?, String)>[
    (4.0, '4★ & up'),
    (3.0, '3★ & up'),
    (null, 'All'),
  ];

  late ProductSort _sort;
  late RangeValues _range;
  double? _minRating;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    final current = widget.current;
    _sort = current.sort;
    _range = RangeValues(
      (current.minPrice ?? _minPrice).clamp(_minPrice, _maxPrice).toDouble(),
      (current.maxPrice ?? _maxPrice).clamp(_minPrice, _maxPrice).toDouble(),
    );
    _minRating = current.minRating;
    _categoryId = current.categoryId;
  }

  void _reset() {
    setState(() {
      _sort = const ProductFilters().sort;
      _range = const RangeValues(_minPrice, _maxPrice);
      _minRating = null;
      _categoryId = null;
    });
  }

  void _apply() {
    final current = widget.current;
    Navigator.of(context).pop(
      ProductFilters(
        categoryId: _categoryId,
        color: current.color,
        minPrice: _range.start <= _minPrice ? null : _range.start,
        maxPrice: _range.end >= _maxPrice ? null : _range.end,
        minRating: _minRating,
        sort: _sort,
        search: current.search,
        pageSize: current.pageSize,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: shoplyBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filter & Sort',
                      style: TextStyle(
                        color: shoplyInk,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(onPressed: _reset, child: const Text('Reset')),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle('Sort by'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (value, label) in _sortOptions)
                          _choice(
                            label,
                            _sort == value,
                            () => setState(() {
                              _sort = value;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(child: _SectionTitle('Price range')),
                        Text(
                          '\$${_range.start.round()} – \$${_range.end.round()}',
                          style: const TextStyle(
                            color: shoplyPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    RangeSlider(
                      values: _range,
                      min: _minPrice,
                      max: _maxPrice,
                      divisions: 48,
                      activeColor: shoplyPrimary,
                      labels: RangeLabels(
                        '\$${_range.start.round()}',
                        '\$${_range.end.round()}',
                      ),
                      onChanged: (value) => setState(() {
                        _range = value;
                      }),
                    ),
                    const SizedBox(height: 14),
                    const _SectionTitle('Rating'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (value, label) in _ratingOptions)
                          _choice(
                            label,
                            _minRating == value,
                            () => setState(() {
                              _minRating = value;
                            }),
                          ),
                      ],
                    ),
                    if (widget.categories.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      const _SectionTitle('Category'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in widget.categories.entries)
                            _choice(
                              entry.value,
                              _categoryId == entry.key,
                              () => setState(() {
                                _categoryId = _categoryId == entry.key
                                    ? null
                                    : entry.key;
                              }),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: ShoplyPrimaryButton(
                label: 'Apply Filters',
                onPressed: _apply,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) =>
      ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? shoplyPrimary : shoplyInk,
        ),
        selectedColor: shoplyPrimarySoft,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? shoplyPrimary : shoplyBorder),
        shape: const StadiumBorder(),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        color: shoplyInk,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
