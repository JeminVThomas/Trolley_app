import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/order_service.dart';
import '../../state/app_state.dart';
import 'cart_service.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart'),
      ),
      body: cart.isLoading
          ? const Center(child: CircularProgressIndicator())
          : cart.items.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined,
                          size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('Your cart is empty'),
                      SizedBox(height: 8),
                      Text(
                        'Scan items with the trolley scanner',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: cart.items.length,
                  itemBuilder: (context, index) {
                    final item = cart.items[index];

                    return ListTile(
                      leading: item.imageUrl != null
                          ? Image.network(item.imageUrl!,
                              width: 50, height: 50, fit: BoxFit.cover)
                          : const Icon(Icons.shopping_bag, size: 40),
                      title: Text(item.name),
                      subtitle: Text(
                          'Rs ${item.price.toStringAsFixed(2)} x ${item.quantity}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () =>
                                cart.updateQuantity(item.id, item.quantity - 1),
                          ),
                          Text(
                            item.quantity.toString(),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () =>
                                cart.updateQuantity(item.id, item.quantity + 1),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            onPressed: () => cart.removeItem(item.id),
                          ),
                        ],
                      ),
                    );
                  },
                ),
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : BottomAppBar(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${cart.items.length} items',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        Text(
                          'Total: Rs ${cart.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    ElevatedButton(
                      onPressed: () => _showCheckoutDialog(context, cart),
                      child: const Text('Checkout'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  void _showCheckoutDialog(BuildContext context, CartService cart) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Checkout'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Items: ${cart.items.length}'),
              const SizedBox(height: 8),
              Text(
                'Total: Rs ${cart.total.toStringAsFixed(2)}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your order will be sent for verification.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            ElevatedButton(
              child: const Text('Proceed'),
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _createOrderAndNavigate(context, cart);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _createOrderAndNavigate(
      BuildContext context, CartService cart) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final trolley = appState.selectedTrolley;
    final storeId = appState.selectedStoreId;

    if (trolley == null || storeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: No trolley or store selected')),
      );
      return;
    }

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    // Create the order
    final orderService = OrderService();
    final orderId = await orderService.createOrder(
      trolleyId: trolley.id,
      trolleyName: trolley.name,
      storeId: storeId,
      items: cart.items,
      total: cart.total,
    );

    if (!context.mounted) return;

    // Close loading indicator
    Navigator.of(context).pop();

    if (orderId != null) {
      // Navigate to payment status screen
      context.go('/payment_status/$orderId');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Failed to create order. Please try again.')),
      );
    }
  }
}
