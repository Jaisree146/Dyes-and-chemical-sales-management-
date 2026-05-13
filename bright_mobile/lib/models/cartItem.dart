import 'package:bright_mobile/models/product.dart';

class CartItem {
  final Product product;
  final int quantity;

  CartItem({required this.product, required this.quantity});

  double get subTotal => product.price * quantity;
}
