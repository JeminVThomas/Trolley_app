import 'package:cloud_firestore/cloud_firestore.dart';

import 'cart_item.dart';

/// Order status enum
enum OrderStatus {
  pendingVerification, // Waiting for admin to verify
  awaitingPayment, // Verified, waiting for customer to pay
  completed, // Payment completed
  cancelled, // Order cancelled
}

/// Extension to convert OrderStatus to/from string for Firestore
extension OrderStatusExtension on OrderStatus {
  String get value {
    switch (this) {
      case OrderStatus.pendingVerification:
        return 'pending_verification';
      case OrderStatus.awaitingPayment:
        return 'awaiting_payment';
      case OrderStatus.completed:
        return 'completed';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  static OrderStatus fromString(String status) {
    switch (status) {
      case 'pending_verification':
        return OrderStatus.pendingVerification;
      case 'awaiting_payment':
        return OrderStatus.awaitingPayment;
      case 'completed':
        return OrderStatus.completed;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pendingVerification;
    }
  }
}

/// Order model representing a checkout order
class Order {
  final String id;
  final String trolleyId;
  final String trolleyName;
  final String storeId;
  final List<CartItem> items;
  final double total;
  final OrderStatus status;
  final String? paymentMethod;
  final DateTime createdAt;

  Order({
    required this.id,
    required this.trolleyId,
    required this.trolleyName,
    required this.storeId,
    required this.items,
    required this.total,
    required this.status,
    this.paymentMethod,
    required this.createdAt,
  });

  /// Create Order from Firestore document
  factory Order.fromMap(String id, Map<String, dynamic> data) {
    final itemsList = (data['items'] as List<dynamic>?)
            ?.map((item) => CartItem.fromMap(
                item['id'] ?? '', Map<String, dynamic>.from(item)))
            .toList() ??
        [];

    return Order(
      id: id,
      trolleyId: data['trolleyId'] ?? '',
      trolleyName: data['trolleyName'] ?? '',
      storeId: data['storeId'] ?? '',
      items: itemsList,
      total: (data['total'] ?? 0).toDouble(),
      status: OrderStatusExtension.fromString(data['status'] ?? ''),
      paymentMethod: data['paymentMethod'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert Order to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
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
      'status': status.value,
      'paymentMethod': paymentMethod,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with updated fields
  Order copyWith({
    OrderStatus? status,
    String? paymentMethod,
  }) {
    return Order(
      id: id,
      trolleyId: trolleyId,
      trolleyName: trolleyName,
      storeId: storeId,
      items: items,
      total: total,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt,
    );
  }
}
