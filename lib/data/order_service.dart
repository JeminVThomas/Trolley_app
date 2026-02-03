import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import 'order.dart';
import 'cart_item.dart';

/// Service for managing orders in Firestore
class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a new order from cart items
  Future<String?> createOrder({
    required String trolleyId,
    required String trolleyName,
    required String storeId,
    required List<CartItem> items,
    required double total,
  }) async {
    try {
      final orderData = {
        'trolleyId': trolleyId,
        'trolleyName': trolleyName,
        'storeId': storeId,
        'items': items
            .map((item) => {
                  'id': item.id,
                  'name': item.name,
                  'price': item.price,
                  'quantity': item.quantity,
                  'imageUrl': item.imageUrl,
                })
            .toList(),
        'total': total,
        'status': OrderStatus.pendingVerification.value,
        'paymentMethod': null,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('orders').add(orderData);
      developer.log(
        'Order created: ${docRef.id}',
        name: 'com.example.myapp.order_service',
      );
      return docRef.id;
    } catch (e, s) {
      developer.log(
        'Error creating order',
        name: 'com.example.myapp.order_service',
        error: e,
        stackTrace: s,
      );
      return null;
    }
  }

  /// Get a stream of orders for a specific store (for admin)
  Stream<List<Order>> getOrdersStream(String storeId) {
    return _firestore
        .collection('orders')
        .where('storeId', isEqualTo: storeId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Order.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  /// Get a stream of a single order (for customer to track status)
  Stream<Order?> getOrderStream(String orderId) {
    return _firestore
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        return Order.fromMap(snapshot.id, snapshot.data()!);
      }
      return null;
    });
  }

  /// Admin verifies the order - changes status to awaiting_payment
  Future<bool> verifyOrder(String orderId) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': OrderStatus.awaitingPayment.value,
      });
      developer.log(
        'Order verified: $orderId',
        name: 'com.example.myapp.order_service',
      );
      return true;
    } catch (e, s) {
      developer.log(
        'Error verifying order',
        name: 'com.example.myapp.order_service',
        error: e,
        stackTrace: s,
      );
      return false;
    }
  }

  /// Customer completes payment
  Future<bool> completePayment(String orderId, String paymentMethod) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': OrderStatus.completed.value,
        'paymentMethod': paymentMethod,
      });
      developer.log(
        'Payment completed: $orderId via $paymentMethod',
        name: 'com.example.myapp.order_service',
      );
      return true;
    } catch (e, s) {
      developer.log(
        'Error completing payment',
        name: 'com.example.myapp.order_service',
        error: e,
        stackTrace: s,
      );
      return false;
    }
  }

  /// Cancel an order
  Future<bool> cancelOrder(String orderId) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': OrderStatus.cancelled.value,
      });
      developer.log(
        'Order cancelled: $orderId',
        name: 'com.example.myapp.order_service',
      );
      return true;
    } catch (e, s) {
      developer.log(
        'Error cancelling order',
        name: 'com.example.myapp.order_service',
        error: e,
        stackTrace: s,
      );
      return false;
    }
  }
}
