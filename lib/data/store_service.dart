import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'store.dart';

class StoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<Store>> getStores() async {
    try {
      final snapshot = await _firestore.collection('stores').get();
      return snapshot.docs
          .map((doc) => Store.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e, s) {
      developer.log(
        'Error getting stores',
        name: 'com.example.myapp.store_service',
        error: e,
        stackTrace: s,
      );
      return [];
    }
  }

  Future<Store?> getStoreById(String storeId) async {
    try {
      final doc = await _firestore.collection('stores').doc(storeId).get();
      if (doc.exists) {
        return Store.fromMap(doc.id, doc.data()!);
      }
      return null;
    } catch (e, s) {
      developer.log(
        'Error getting store by ID',
        name: 'com.example.myapp.store_service',
        error: e,
        stackTrace: s,
      );
      return null;
    }
  }
}
