
import '../models/store.dart';

abstract class StoreRepository {
  Stream<List<Store>> watchSavedStores(
    String householdId,
  );

  Future<void> saveStore(
    String householdId,
    Store store,
  );

  Future<void> deleteStore(
    String householdId,
    String storeId,
  );
}
