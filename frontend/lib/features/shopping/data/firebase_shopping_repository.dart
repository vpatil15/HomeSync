
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shopping_item.dart';
import 'shopping_repository.dart';

class FirebaseShoppingRepository implements ShoppingRepository {
  final FirebaseFirestore _firestore;

  FirebaseShoppingRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _shoppingItems(
    String householdId,
  ) {
    return _firestore
        .collection('households')
        .doc(householdId)
        .collection('shoppingItems');
  }

  
  @override
Stream<List<ShoppingItem>> watchShoppingItems(
  String householdId,
) {
  print('========== SHOPPING DEBUG ==========');
  print('Household ID: $householdId');
  print('Collection: households/$householdId/shoppingItems');

  return _shoppingItems(householdId)
      .orderBy('createdAt')
      .snapshots()
      .map((snapshot) {
    print('Shopping documents: ${snapshot.docs.length}');

    return snapshot.docs
        .map((doc) => ShoppingItem.fromFirestore(doc))
        .toList();
  });
}


  @override
Future<void> addShoppingItem({
  required String householdId,
  required String name,
  required String subtitle,
  required double price,
  required int iconCodePoint,
  required String addedBy,
}) async {
  print('SHOPPING REPO: Starting Firestore write');

  try {
    final collection = _shoppingItems(householdId);

    print('SHOPPING REPO: Collection reference created');

    final docRef = collection.doc();

    print('SHOPPING REPO: Document reference created: ${docRef.id}');

    print('SHOPPING REPO: Waiting for Firestore response');
    await docRef.set({
      'name': name,
      'subtitle': subtitle,
      'price': price,
      'cartCount': 0,
      'iconCodePoint': iconCodePoint,
      'addedBy': addedBy,
      'createdAt': FieldValue.serverTimestamp(),
    }).timeout(const Duration(seconds:15));

    print('SHOPPING REPO: Write returned successfully');
    print('SHOPPING REPO: Firestore write completed');

  } catch (error, stackTrace) {
    print('SHOPPING REPO ERROR: $error');
    print(stackTrace);
    rethrow;
  }
}

  @override
  Future<void> updateShoppingItem({
    required String householdId,
    required String itemId,
    required String name,
    required String subtitle,
    required double price,
    required int iconCodePoint,
  }) async {
    await _shoppingItems(householdId).doc(itemId).update({
      'name': name,
      'subtitle': subtitle,
      'price': price,
      'iconCodePoint': iconCodePoint,
    });
  }

  @override
  Future<void> updateCartCount({
    required String householdId,
    required String itemId,
    required int cartCount,
  }) async {
    await _shoppingItems(householdId).doc(itemId).update({
      'cartCount': cartCount < 0 ? 0 : cartCount,
    });
  }

  @override
  Future<void> deleteShoppingItem({
    required String householdId,
    required String itemId,
  }) async {
    await _shoppingItems(householdId).doc(itemId).delete();
  }
}
