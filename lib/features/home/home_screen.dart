import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_service.dart';
import '../../core/theme_provider.dart';
import '../../data/trolley.dart';
import '../../data/trolley_service.dart';
import '../../state/app_state.dart';
import '../cart/cart_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<List<Trolley>>? _trolleysFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = Provider.of<AppState>(context, listen: false).selectedStore;
    if (store != null) {
      _trolleysFuture = TrolleyService().getTrolleys(store.id);
    }
  }

  void _selectTrolley(Trolley trolley) async {
    final appState = Provider.of<AppState>(context, listen: false);

    // Set trolley in app state
    appState.setTrolley(trolley);

    // Start listening to this trolley's cart in CartService
    final cartService = Provider.of<CartService>(context, listen: false);
    final storeId = appState.selectedStoreId;
    if (storeId != null) {
      cartService.setStoreId(storeId);
    }
    cartService.setTrolley(trolley.id);

    // Mark trolley as in use in Firestore
    if (storeId != null) {
      await TrolleyService().markTrolleyInUse(storeId, trolley.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final appState = Provider.of<AppState>(context);
    final cartService = Provider.of<CartService>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(appState.selectedStore?.name ?? 'Home'),
        actions: [
          IconButton(
            icon: Icon(themeProvider.themeMode == ThemeMode.dark
                ? Icons.light_mode
                : Icons.dark_mode),
            onPressed: () => themeProvider.toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () => context.go('/cart'),
            tooltip: 'Cart',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => authService.signOut(),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: appState.selectedTrolley == null
          ? _buildTrolleySelection(context)
          : _buildLiveCart(context, cartService, appState),
    );
  }

  Widget _buildTrolleySelection(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan Trolley QR Code'),
            onPressed: () => context.go('/qr_scanner'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(8.0),
          child: Text('Or select from available trolleys:',
              style: TextStyle(fontSize: 16)),
        ),
        Expanded(
          child: FutureBuilder<List<Trolley>>(
            future: _trolleysFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Center(child: Text('Error loading trolleys'));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('No trolleys available'));
              }

              final trolleys = snapshot.data!;
              return ListView.builder(
                itemCount: trolleys.length,
                itemBuilder: (context, index) {
                  final trolley = trolleys[index];
                  return ListTile(
                    leading: const Icon(Icons.shopping_cart_outlined),
                    title: Text(trolley.name),
                    subtitle:
                        Text(trolley.isAvailable ? 'Available' : 'In Use'),
                    trailing: trolley.isAvailable
                        ? const Icon(Icons.chevron_right)
                        : const Icon(Icons.lock, color: Colors.grey),
                    onTap: trolley.isAvailable
                        ? () => _selectTrolley(trolley)
                        : null,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLiveCart(
      BuildContext context, CartService cartService, AppState appState) {
    return Column(
      children: [
        // Trolley info header
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Row(
            children: [
              const Icon(Icons.shopping_cart),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trolley: ${appState.selectedTrolley!.name}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Text(
                      'Scan items to add to cart',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () async {
                  await cartService
                      .reset(); // This also marks trolley as available
                  if (context.mounted) {
                    appState.setTrolley(
                        Trolley(id: '', name: '', isAvailable: false)); // Reset
                    setState(() {}); // Refresh to show trolley selection
                  }
                },
                child: const Text('Change'),
              ),
            ],
          ),
        ),

        // Live cart items
        Expanded(
          child: cartService.isLoading
              ? const Center(child: CircularProgressIndicator())
              : cartService.items.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.qr_code_scanner,
                              size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text('No items in cart yet'),
                          SizedBox(height: 8),
                          Text(
                            'Scan product barcodes to add items',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: cartService.items.length,
                      itemBuilder: (context, index) {
                        final item = cartService.items[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          child: ListTile(
                            leading: item.imageUrl != null
                                ? Image.network(item.imageUrl!,
                                    width: 50, height: 50, fit: BoxFit.cover)
                                : const CircleAvatar(
                                    child: Icon(Icons.shopping_bag)),
                            title: Text(item.name),
                            subtitle:
                                Text('Rs ${item.price.toStringAsFixed(2)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'x${item.quantity}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Rs ${item.totalPrice.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),

        // Total bar at bottom
        if (cartService.items.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${cartService.items.length} items'),
                    Text(
                      'Total: Rs ${cartService.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.payment),
                  label: const Text('Checkout'),
                  onPressed: () => context.go('/cart'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
