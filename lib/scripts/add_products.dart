import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'dart:developer' as developer;

import '../data/product.dart';
import '../firebase_options.dart';

Future<void> main() async {
  // Required for script execution
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final firestore = FirebaseFirestore.instance;
  final products = [
    Product(
        id: 'APPLE001', // This is now the barcode
        name: 'Apple',
        price: 1.0,
        sectionCode: 'fruits'),
    Product(
        id: 'BANANA001', // This is now the barcode
        name: 'Banana',
        price: 0.5,
        sectionCode: 'fruits'),
    Product(
        id: 'ORANGE001', // This is now the barcode
        name: 'Orange',
        price: 0.75,
        sectionCode: 'fruits'),
  ];

  for (final product in products) {
    await firestore.collection('products').doc(product.id).set(product.toMap());
  }

  developer.log('Products added to Firestore', name: 'add_products_script');
}
