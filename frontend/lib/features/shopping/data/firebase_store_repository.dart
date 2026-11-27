
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/store.dart';
import 'store_repository.dart';

class FirebaseStoreRepository implements StoreRepository {
  final FirebaseFirestore _firestore;

  FirebaseStoreRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  // Reference to the household's stores collection
  CollectionReference<Map<String, dynamic>> _stores(
    String householdId,
  ) {
    return _firestore
        .collection('households')
        .doc(householdId)
        .collection('stores');
  }

  // Listen for saved stores in real time
  @override
  Stream<List<Store>> watchSavedStores(
    String householdId,
  ) {
    return _stores(householdId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Store.fromMap(
          doc.data(),
          doc.id,
        );
      }).toList();
    });
  }

  // Save a store to the household
  @override
  Future<void> saveStore(
    String householdId,
    Store store,
  ) async {
    await _stores(householdId)
        .doc(store.placeId)
        .set({
      ...store.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Delete a saved store
  @override
  Future<void> deleteStore(
    String householdId,
    String storeId,
  ) async {
    await _stores(householdId)
        .doc(storeId)
        .delete();
  }
}
