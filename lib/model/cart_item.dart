import 'money.dart';

class CartItem {
  const CartItem({
    required this.productId,
    required this.name,
    required this.image,
    required this.price,
    required this.qty,
    this.color,
  });

  final String productId;
  final String name;
  final String image;
  final double price;
  final int qty;
  final String? color;

  CartItem copyWith({int? qty}) => CartItem(
    productId: productId,
    name: name,
    image: image,
    price: price,
    qty: qty ?? this.qty,
    color: color,
  );

  Map<String, Object?> toMap({bool includeEmbeddedImage = true}) => {
    'productId': productId,
    'name': name,
    'image': includeEmbeddedImage || !image.startsWith('data:') ? image : '',
    'price': money(price),
    'qty': qty,
    if (color != null) 'color': color,
  };

  factory CartItem.fromMap(Map<String, dynamic> data) => CartItem(
    productId: data['productId'] as String? ?? '',
    name: data['name'] as String? ?? '',
    image: data['image'] as String? ?? '',
    price: (data['price'] as num?)?.toDouble() ?? 0,
    qty: (data['qty'] as num?)?.toInt() ?? 1,
    color: data['color'] as String?,
  );
}
