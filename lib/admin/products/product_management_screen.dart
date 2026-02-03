import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/product.dart';
import '../../data/product_service.dart';

class ProductManagementScreen extends StatelessWidget {
  final String storeId;

  const ProductManagementScreen({super.key, required this.storeId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Products'),
      ),
      body: StreamProvider<List<Product>>.value(
        value: ProductService().getProductsStream(storeId),
        initialData: const [],
        child: ProductList(storeId: storeId),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showProductDialog(context, storeId: storeId);
        },
        tooltip: 'Add Product',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ProductList extends StatelessWidget {
  final String storeId;
  const ProductList({super.key, required this.storeId});

  @override
  Widget build(BuildContext context) {
    final products = Provider.of<List<Product>>(context);

    if (products.isEmpty) {
      return const Center(
        child: Text('No products found. Add one to get started!'),
      );
    }

    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ListTile(
          title: Text(product.name),
          subtitle: Text('Price: Rs ${product.price.toStringAsFixed(2)}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  _showProductDialog(context,
                      product: product, storeId: storeId);
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () {
                  _showDeleteConfirmation(context, product, storeId);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

void _showProductDialog(BuildContext context,
    {Product? product, required String storeId}) {
  final productIdController = TextEditingController(text: product?.id);
  final nameController = TextEditingController(text: product?.name);
  final priceController =
      TextEditingController(text: product?.price.toString());
  final sectionCodeController =
      TextEditingController(text: product?.sectionCode);

  final isEditing = product != null;

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(isEditing ? 'Edit Product' : 'Add Product'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: productIdController,
                decoration: const InputDecoration(
                  labelText: 'Product ID (Barcode)',
                  helperText: 'Enter the barcode number that users will scan',
                ),
                enabled: !isEditing, // Can't change ID when editing
              ),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Product Name'),
              ),
              TextField(
                controller: priceController,
                decoration: const InputDecoration(labelText: 'Price'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: sectionCodeController,
                decoration: const InputDecoration(labelText: 'Section Code'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final productId = productIdController.text.trim();
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text) ?? 0.0;
              final sectionCode = sectionCodeController.text.trim();

              if (productId.isNotEmpty &&
                  name.isNotEmpty &&
                  sectionCode.isNotEmpty) {
                if (!isEditing) {
                  // Add new product with admin-provided ID
                  ProductService().addProduct(
                    storeId,
                    Product(
                      id: productId, // Admin enters this (barcode)
                      name: name,
                      price: price,
                      sectionCode: sectionCode,
                    ),
                  );
                } else {
                  // Update existing product
                  ProductService().updateProduct(
                    storeId,
                    product.copyWith(
                      name: name,
                      price: price,
                      sectionCode: sectionCode,
                    ),
                  );
                }
                Navigator.of(context).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      );
    },
  );
}

void _showDeleteConfirmation(
    BuildContext context, Product product, String storeId) {
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Are you sure you want to delete \'${product.name}\'?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              ProductService().deleteProduct(storeId, product.id);
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
}
