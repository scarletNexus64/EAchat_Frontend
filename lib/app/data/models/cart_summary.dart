import 'cart_item.dart';

class CartSummary {
  final int totalItems;
  final int totalQuantity;
  final double totalPrice;
  final List<CartItem> items;

  CartSummary({
    required this.totalItems,
    required this.totalQuantity,
    required this.totalPrice,
    required this.items,
  });

  factory CartSummary.fromJson(Map<String, dynamic> json) {
    return CartSummary(
      totalItems: json['total_items'] ?? 0,
      totalQuantity: json['total_quantity'] ?? 0,
      totalPrice: double.tryParse(json['total_price']?.toString() ?? '0') ?? 0.0,
      items: (json['items'] as List<dynamic>?)
          ?.map((item) => CartItem.fromJson(item))
          .toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_items': totalItems,
      'total_quantity': totalQuantity,
      'total_price': totalPrice.toString(),
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}