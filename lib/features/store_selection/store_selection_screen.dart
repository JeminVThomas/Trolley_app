import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../data/store.dart';
import '../../data/store_service.dart';
import '../../state/app_state.dart';

class StoreSelectionScreen extends StatefulWidget {
  const StoreSelectionScreen({super.key});

  @override
  State<StoreSelectionScreen> createState() => _StoreSelectionScreenState();
}

class _StoreSelectionScreenState extends State<StoreSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Store> _allStores = [];
  List<Store> _filteredStores = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStores();
    _searchController.addListener(_filterStores);
  }

  Future<void> _fetchStores() async {
    try {
      final stores = await StoreService().getStores();
      setState(() {
        _allStores = stores;
        _filteredStores = stores;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      // Handle error, maybe show a snackbar
    }
  }

  void _filterStores() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredStores = _allStores
          .where((store) => store.name.toLowerCase().contains(query))
          .toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select a Store'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/store-qr-scanner'),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Scan QR'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search Stores',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredStores.isEmpty
                    ? const Center(child: Text('No stores found'))
                    : ListView.builder(
                        itemCount: _filteredStores.length,
                        itemBuilder: (context, index) {
                          final store = _filteredStores[index];
                          return ListTile(
                            title: Text(store.name),
                            onTap: () {
                              Provider.of<AppState>(context, listen: false)
                                  .setStore(store);
                              context.go('/home');
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
