import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_service.dart';
import '../../data/store_service.dart';
import '../../data/trolley.dart';
import '../../data/trolley_service.dart';

class AdminHomeScreen extends StatefulWidget {
  final String storeId;

  const AdminHomeScreen({super.key, required this.storeId});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  String _storeName = 'Loading...';

  @override
  void initState() {
    super.initState();
    _fetchStoreName();
  }

  Future<void> _fetchStoreName() async {
    final store = await StoreService().getStoreById(widget.storeId);
    if (mounted) {
      setState(() {
        _storeName = store?.name ?? 'Unknown Store';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(_storeName),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              authService.signOut();
              context.go('/admin/login');
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Column(
        children: [
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 2,
            padding: const EdgeInsets.all(16.0),
            mainAxisSpacing: 16.0,
            crossAxisSpacing: 16.0,
            children: [
              _buildDashboardCard(
                context,
                icon: Icons.shopping_basket,
                label: 'Manage Products',
                onTap: () => context.go('/admin/home/products',
                    extra: {'storeId': widget.storeId}),
              ),
              _buildDashboardCard(
                context,
                icon: Icons.payment,
                label: 'Verify Payments',
                onTap: () => context.go('/admin/home/payments',
                    extra: {'storeId': widget.storeId}),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Live Trolley Status',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: StreamProvider<List<Trolley>>.value(
              value: TrolleyService().getTrolleysStream(widget.storeId),
              initialData: const [],
              child: const TrolleyStatusGrid(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCard(BuildContext context,
      {required IconData icon,
      required String label,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Card(
        elevation: 4.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50.0),
            const SizedBox(height: 10.0),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class TrolleyStatusGrid extends StatelessWidget {
  const TrolleyStatusGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final trolleys = Provider.of<List<Trolley>>(context);

    if (trolleys.isEmpty) {
      return const Center(
        child: Text('No trolleys found for this store.'),
      );
    }

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8.0,
        mainAxisSpacing: 8.0,
      ),
      itemCount: trolleys.length,
      itemBuilder: (context, index) {
        final trolley = trolleys[index];
        return Card(
          color: trolley.isAvailable ? Colors.green[100] : Colors.orange[100],
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shopping_cart,
                color: trolley.isAvailable ? Colors.green : Colors.orange,
              ),
              const SizedBox(height: 8.0),
              Text(trolley.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(trolley.isAvailable ? 'Available' : 'In Use'),
            ],
          ),
        );
      },
    );
  }
}
