import '../model/product.dart';
import 'product_cursor.dart';

class ProductPage {
  const ProductPage({
    required this.products,
    required this.cursor,
    required this.hasMore,
  });

  final List<Product> products;
  final ProductCursor? cursor;
  final bool hasMore;
}
