import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../data/trolley.dart';
import '../../data/trolley_service.dart';
import '../cart/cart_service.dart';

/// QR Scanner for scanning trolley QR codes.
/// Product scanning is handled by the Raspberry Pi barcode scanner on the trolley.
class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Trolley QR Code')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) async {
              if (_isProcessing) return;

              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final String? code = barcodes.first.rawValue;
                if (code != null) {
                  setState(() => _isProcessing = true);
                  await _handleTrolleyCode(context, code);
                }
              }
            },
          ),
          // Overlay with instructions
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
                  SizedBox(height: 8),
                  Text(
                    'Point camera at the trolley QR code',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handleTrolleyCode(
      BuildContext context, String trolleyId) async {
    try {
      // Create a trolley object from the scanned code
      // In a real app, you might want to verify this trolley exists in Firestore
      final trolley = Trolley(
        id: trolleyId,
        name: 'Trolley $trolleyId',
        isAvailable: true,
      );

      if (context.mounted) {
        final appState = Provider.of<AppState>(context, listen: false);
        final storeId = appState.selectedStoreId;

        // Set the trolley in app state
        appState.setTrolley(trolley);

        // Start listening to this trolley's cart
        final cartService = Provider.of<CartService>(context, listen: false);
        if (storeId != null) {
          cartService.setStoreId(storeId);
        }
        cartService.setTrolley(trolleyId);

        // Mark trolley as in use in Firestore
        if (storeId != null) {
          await TrolleyService().markTrolleyInUse(storeId, trolleyId);
        }

        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connected to ${trolley.name}')),
        );

        // Navigate back to home
        context.go('/home');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
        setState(() => _isProcessing = false);
      }
    }
  }
}
