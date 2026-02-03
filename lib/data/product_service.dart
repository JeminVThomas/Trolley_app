import 'package:cloud_firestore/cloud_firestore.dart';
import 'product.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<Product>> getProductsStream(String storeId) {
    return _firestore
        .collection('stores')
        .doc(storeId)
        .collection('products')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Product.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Fetches a product directly by its ID (which is the barcode)
  Future<Product?> getProductById(String storeId, String productId) async {
    final doc = await _firestore
        .collection('stores')
        .doc(storeId)
        .collection('products')
        .doc(productId)
        .get();

    if (doc.exists && doc.data() != null) {
      return Product.fromMap(doc.data()!, doc.id);
    }

    return null;
  }

  /// Adds a product using the admin-provided ID as the document ID
  Future<void> addProduct(String storeId, Product product) {
    return _firestore
        .collection('stores')
        .doc(storeId)
        .collection('products')
        .doc(product.id) // Use admin-provided ID as document ID
        .set(product.toMap());
  }

  Future<void> updateProduct(String storeId, Product product) {
    return _firestore
        .collection('stores')
        .doc(storeId)
        .collection('products')
        .doc(product.id)
        .update(product.toMap());
  }

  Future<void> deleteProduct(String storeId, String productId) {
    return _firestore
        .collection('stores')
        .doc(storeId)
        .collection('products')
        .doc(productId)
        .delete();
  }
}
