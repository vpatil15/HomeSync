
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/store.dart';

class GooglePlacesService {
  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'us-central1');

  Future<List<Store>> searchNearbyStores({
    required double latitude,
    required double longitude,
    double radius = 5000,
  }) async {
    try {
      // Wait for Firebase to finish restoring the initial auth state.
      final user = FirebaseAuth.instance.currentUser ??
    await FirebaseAuth.instance.authStateChanges().first;

debugPrint('========== STORE SEARCH AUTH DEBUG ==========');
debugPrint('Firebase project: ${FirebaseAuth.instance.app.options.projectId}');
debugPrint('Firebase user UID: ${user?.uid ?? "NULL"}');

if (user == null) {
  throw Exception('No signed-in Firebase user found.');
}

final token = await user.getIdToken();

debugPrint('Firebase ID token available: ${token != null}');
debugPrint('=============================================');

      final callable =
          _functions.httpsCallable('searchNearbyStores');

      final result = await callable.call({
        'latitude': latitude,
        'longitude': longitude,
        'radius': radius,
      });

      final response =
          Map<String, dynamic>.from(result.data as Map);

      final storesData =
          response['stores'] as List<dynamic>? ?? [];

      return storesData.map((storeData) {
        final storeMap =
            Map<String, dynamic>.from(storeData as Map);

        return Store.fromMap(
          storeMap,
          storeMap['id'] as String? ?? '',
        );
      }).toList();
    } on FirebaseFunctionsException catch (e) {
      throw Exception(
        'Store search failed: ${e.message ?? e.code}',
      );
    } catch (e) {
      throw Exception('Could not load nearby stores: $e');
    }
  }
}
