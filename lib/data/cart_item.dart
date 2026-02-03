/// Model for cart items stored in Firestore.
/// Path: trolleys/{trolleyId}/cart/{productId}
class CartItem {
  final String id; // Same as the product ID (barcode)
  final String name;
  final double price;
  final int quantity;
  final String? imageUrl;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    required this.quantity,
    this.imageUrl,
  });

  factory CartItem.fromMap(String id, Map<String, dynamic> data) {
    return CartItem(
      id: id,
      name: data['name'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      quantity: data['quantity'] ?? 1,
      imageUrl: data['imageUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'quantity': quantity,
      'imageUrl': imageUrl,
    };
  }

  /// Calculate total price for this item
  double get totalPrice => price * quantity;

  @override
  String toString() =>
      'CartItem(id: $id, name: $name, price: $price, quantity: $quantity)';
}
