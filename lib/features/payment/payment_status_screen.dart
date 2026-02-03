import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/order.dart';
import '../../data/order_service.dart';
import '../../data/trolley_service.dart';
import '../../state/app_state.dart';
import '../cart/cart_service.dart';

/// Screen showing order status and payment options
class PaymentStatusScreen extends StatefulWidget {
  final String orderId;

  const PaymentStatusScreen({super.key, required this.orderId});

  @override
  State<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}

class _PaymentStatusScreenState extends State<PaymentStatusScreen> {
  final OrderService _orderService = OrderService();
  bool _isProcessingPayment = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Status'),
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<Order?>(
        stream: _orderService.getOrderStream(widget.orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Order not found'));
          }

          final order = snapshot.data!;

          return _buildOrderStatus(context, order);
        },
      ),
    );
  }

  Widget _buildOrderStatus(BuildContext context, Order order) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Order summary card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.shopping_cart,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        order.trolleyName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                  ...order.items.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text('${item.name} x${item.quantity}'),
                            ),
                            Text('Rs ${item.totalPrice.toStringAsFixed(2)}'),
                          ],
                        ),
                      )),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Rs ${order.total.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Status indicator
          _buildStatusIndicator(order.status),

          const SizedBox(height: 24),

          // Content based on status
          if (order.status == OrderStatus.pendingVerification)
            _buildWaitingForVerification(),
          if (order.status == OrderStatus.awaitingPayment)
            _buildPaymentOptions(context, order),
          if (order.status == OrderStatus.completed)
            _buildPaymentComplete(context, order),
          if (order.status == OrderStatus.cancelled)
            _buildOrderCancelled(context),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(OrderStatus status) {
    IconData icon;
    String text;
    Color color;

    switch (status) {
      case OrderStatus.pendingVerification:
        icon = Icons.hourglass_empty;
        text = 'Waiting for verification...';
        color = Colors.orange;
        break;
      case OrderStatus.awaitingPayment:
        icon = Icons.payment;
        text = 'Verified! Select payment method';
        color = Colors.blue;
        break;
      case OrderStatus.completed:
        icon = Icons.check_circle;
        text = 'Payment Complete';
        color = Colors.green;
        break;
      case OrderStatus.cancelled:
        icon = Icons.cancel;
        text = 'Order Cancelled';
        color = Colors.red;
        break;
    }

    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 12),
            Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingForVerification() {
    return Column(
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        const Text(
          'Please wait while the store verifies your order...',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: _cancelOrder,
          child: const Text('Cancel Order'),
        ),
      ],
    );
  }

  Widget _buildPaymentOptions(BuildContext context, Order order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Select Payment Method',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),

        // Google Pay / UPI option
        _PaymentOptionCard(
          icon: Icons.phone_android,
          title: 'Google Pay / UPI',
          subtitle: 'Pay using UPI apps',
          isLoading: _isProcessingPayment,
          onTap: () => _processPayment(context, order, 'Google Pay / UPI'),
        ),

        const SizedBox(height: 12),

        // Cash at counter option
        _PaymentOptionCard(
          icon: Icons.store,
          title: 'Cash at Counter',
          subtitle: 'Pay cash at the checkout counter',
          isLoading: _isProcessingPayment,
          onTap: () => _processPayment(context, order, 'Cash at Counter'),
        ),

        const SizedBox(height: 12),

        // Card payment option
        _PaymentOptionCard(
          icon: Icons.credit_card,
          title: 'Card Payment',
          subtitle: 'Pay using debit/credit card at counter',
          isLoading: _isProcessingPayment,
          onTap: () => _processPayment(context, order, 'Card Payment'),
        ),

        const SizedBox(height: 24),

        OutlinedButton(
          onPressed: _isProcessingPayment ? null : _cancelOrder,
          child: const Text('Cancel Order'),
        ),
      ],
    );
  }

  Widget _buildPaymentComplete(BuildContext context, Order order) {
    return Column(
      children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 80),
        const SizedBox(height: 16),
        const Text(
          'Thank you for your purchase!',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Paid via ${order.paymentMethod ?? "Unknown"}',
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: () => _finishShopping(context),
          child: const Text('Finish Shopping'),
        ),
      ],
    );
  }

  Widget _buildOrderCancelled(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.cancel, color: Colors.red, size: 80),
        const SizedBox(height: 16),
        const Text(
          'Order Cancelled',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: () => context.go('/home'),
          child: const Text('Back to Home'),
        ),
      ],
    );
  }

  Future<void> _processPayment(
      BuildContext context, Order order, String paymentMethod) async {
    setState(() => _isProcessingPayment = true);

    final success =
        await _orderService.completePayment(order.id, paymentMethod);

    if (!mounted) return;

    if (success) {
      // Clear the cart after successful payment
      final cartService = Provider.of<CartService>(context, listen: false);
      await cartService.clearCart();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment failed. Please try again.')),
        );
      }
    }

    if (mounted) {
      setState(() => _isProcessingPayment = false);
    }
  }

  Future<void> _cancelOrder() async {
    await _orderService.cancelOrder(widget.orderId);
  }

  Future<void> _finishShopping(BuildContext context) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final cartService = Provider.of<CartService>(context, listen: false);
    final storeId = appState.selectedStoreId;
    final trolleyId = appState.selectedTrolley?.id;

    // Mark trolley as available
    if (storeId != null && trolleyId != null) {
      await TrolleyService().markTrolleyAvailable(storeId, trolleyId);
    }

    // Reset cart and navigate home
    await cartService.reset();

    if (mounted) {
      context.go('/home');
    }
  }
}

/// Payment option card widget
class _PaymentOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isLoading;
  final VoidCallback onTap;

  const _PaymentOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon,
                    color: Theme.of(context).colorScheme.primary, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
