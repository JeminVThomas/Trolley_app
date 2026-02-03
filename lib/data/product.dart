import 'dart:convert';

/// Product model where the id field serves as both the document ID and barcode.
/// The admin enters this ID when creating a product, and users scan it to look up the product.
class Product {
  final String id; // This is the barcode/product ID entered by admin
  final String name;
  final double price;
  final String sectionCode;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.sectionCode,
  });

  Product copyWith({
    String? id,
    String? name,
    double? price,
    String? sectionCode,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      sectionCode: sectionCode ?? this.sectionCode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'sectionCode': sectionCode,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map, String id) {
    return Product(
      id: id,
      name: map['name'] ?? '',
      price: map['price']?.toDouble() ?? 0.0,
      sectionCode: map['sectionCode'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory Product.fromJson(String source, String id) =>
      Product.fromMap(json.decode(source), id);

  @override
  String toString() =>
      'Product(id: $id, name: $name, price: $price, sectionCode: $sectionCode)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Product &&
        other.id == id &&
        other.name == name &&
        other.price == price &&
        other.sectionCode == sectionCode;
  }

  @override
  int get hashCode =>
      id.hashCode ^ name.hashCode ^ price.hashCode ^ sectionCode.hashCode;
}
