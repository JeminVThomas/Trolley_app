import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/cart_item.dart';
import '../../data/trolley_service.dart';

/// CartService that syncs with Firestore.
/// Listens to the cart collection for a specific trolley: trolleys/{trolleyId}/cart/
class CartService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _trolleyId;
  String? _storeId;
  List<CartItem> _items = [];
  bool _isLoading = false;

  List<CartItem> get items => _items;
  bool get isLoading => _isLoading;
  String? get trolleyId => _trolleyId;

  /// Set the store ID (needed for marking trolley available)
  void setStoreId(String storeId) {
    _storeId = storeId;
  }

  /// Set the trolley ID and start listening to its cart
  void setTrolley(String trolleyId) {
    if (_trolleyId == trolleyId) return;

    _trolleyId = trolleyId;
    _items = [];
    _isLoading = true;
    notifyListeners();

    _listenToCart();
  }

  /// Listen to the cart collection for the current trolley
  void _listenToCart() {
    if (_trolleyId == null) return;

    _firestore
        .collection('trolleys')
        .doc(_trolleyId)
        .collection('cart')
        .snapshots()
        .listen((snapshot) {
      _items = snapshot.docs
          .map((doc) => CartItem.fromMap(doc.id, doc.data()))
          .toList();
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Error listening to cart: $error');
      _isLoading = false;
      notifyListeners();
    });
  }

  /// Get a stream of cart items for a trolley
  Stream<List<CartItem>> getCartStream(String trolleyId) {
    return _firestore
        .collection('trolleys')
        .doc(trolleyId)
        .collection('cart')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CartItem.fromMap(doc.id, doc.data()))
            .toList());
  }

  /// Update quantity of an item in Firestore
  Future<void> updateQuantity(String productId, int newQuantity) async {
    if (_trolleyId == null) return;

    final cartItemRef = _firestore
        .collection('trolleys')
        .doc(_trolleyId)
        .collection('cart')
        .doc(productId);

    if (newQuantity <= 0) {
      await cartItemRef.delete();
    } else {
      await cartItemRef.update({'quantity': newQuantity});
    }
  }

  /// Remove an item from the cart in Firestore
  Future<void> removeItem(String productId) async {
    if (_trolleyId == null) return;

    await _firestore
        .collection('trolleys')
        .doc(_trolleyId)
        .collection('cart')
        .doc(productId)
        .delete();
  }

  /// Clear the entire cart in Firestore and mark trolley as available
  Future<void> clearCart() async {
    if (_trolleyId == null) return;

    final cartRef =
        _firestore.collection('trolleys').doc(_trolleyId).collection('cart');

    final snapshot = await cartRef.get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }

    // Mark trolley as available
    if (_storeId != null && _trolleyId != null) {
      await TrolleyService().markTrolleyAvailable(_storeId!, _trolleyId!);
    }
  }

  /// Calculate total price of all items
  double get total =>
      _items.fold(0.0, (total, item) => total + item.totalPrice);

  /// Reset the cart service (e.g., when changing trolley or logging out)
  Future<void> reset() async {
    // Mark current trolley as available before resetting
    if (_storeId != null && _trolleyId != null) {
      await TrolleyService().markTrolleyAvailable(_storeId!, _trolleyId!);
    }

    _trolleyId = null;
    _storeId = null;
    _items = [];
    _isLoading = false;
    notifyListeners();
  }
}
