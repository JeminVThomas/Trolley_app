import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'trolley.dart';

class TrolleyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<Trolley>> getTrolleys(String storeId) async {
    try {
      final snapshot = await _firestore
          .collection('stores')
          .doc(storeId)
          .collection('trolleys')
          .where('isAvailable', isEqualTo: true)
          .get();
      return snapshot.docs
          .map((doc) => Trolley.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e, s) {
      developer.log(
        'Error getting trolleys',
        name: 'com.example.myapp.trolley_service',
        error: e,
        stackTrace: s,
      );
      return [];
    }
  }

  Stream<List<Trolley>> getTrolleysStream(String storeId) {
    return _firestore
        .collection('stores')
        .doc(storeId)
        .collection('trolleys')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Trolley.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  /// Mark a trolley as in use (not available)
  Future<void> markTrolleyInUse(String storeId, String trolleyId) async {
    try {
      await _firestore
          .collection('stores')
          .doc(storeId)
          .collection('trolleys')
          .doc(trolleyId)
          .update({'isAvailable': false});
      developer.log(
        'Trolley $trolleyId marked as in use',
        name: 'com.example.myapp.trolley_service',
      );
    } catch (e, s) {
      developer.log(
        'Error marking trolley as in use',
        name: 'com.example.myapp.trolley_service',
        error: e,
        stackTrace: s,
      );
    }
  }

  /// Mark a trolley as available
  Future<void> markTrolleyAvailable(String storeId, String trolleyId) async {
    try {
      await _firestore
          .collection('stores')
          .doc(storeId)
          .collection('trolleys')
          .doc(trolleyId)
          .update({'isAvailable': true});
      developer.log(
        'Trolley $trolleyId marked as available',
        name: 'com.example.myapp.trolley_service',
      );
    } catch (e, s) {
      developer.log(
        'Error marking trolley as available',
        name: 'com.example.myapp.trolley_service',
        error: e,
        stackTrace: s,
      );
    }
  }
}
