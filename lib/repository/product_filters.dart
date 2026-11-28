import 'product_sort.dart';

class ProductFilters {
  const ProductFilters({
    this.categoryId,
    this.color,
    this.minPrice,
    this.maxPrice,
    this.minRating,
    this.sort = ProductSort.newest,
    this.search = '',
    this.pageSize = 10,
    this.includeInactive = false,
  });

  final String? categoryId;
  final String? color;
  final double? minPrice;
  final double? maxPrice;
  final double? minRating;
  final ProductSort sort;
  final String search;
  final int pageSize;
  final bool includeInactive;

  ProductFilters copyWith({
    String? categoryId,
    String? color,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    ProductSort? sort,
    String? search,
    int? pageSize,
  }) => ProductFilters(
    categoryId: categoryId ?? this.categoryId,
    color: color ?? this.color,
    minPrice: minPrice ?? this.minPrice,
    maxPrice: maxPrice ?? this.maxPrice,
    minRating: minRating ?? this.minRating,
    sort: sort ?? this.sort,
    search: search ?? this.search,
    pageSize: pageSize ?? this.pageSize,
    includeInactive: includeInactive,
  );
}
