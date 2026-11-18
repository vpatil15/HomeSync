
import '../models/shopping_item.dart';



abstract class ShoppingRepository {
  // Watch household shopping items in real time.
  Stream<List<ShoppingItem>> watchShoppingItems(
    String householdId,
  );

  // Add a new shopping item.
  Future<void> addShoppingItem({
    required String householdId,
    required String name,
    required String subtitle,
    required double price,
    required int iconCodePoint,
    required String addedBy,
  });

  // Update an existing shopping item.
  Future<void> updateShoppingItem({
    required String householdId,
    required String itemId,
    required String name,
    required String subtitle,
    required double price,
    required int iconCodePoint,
  });

  // Update the quantity of an item in the cart.
  Future<void> updateCartCount({
    required String householdId,
    required String itemId,
    required int cartCount,
  });

  // Delete a shopping item.
  Future<void> deleteShoppingItem({
    required String householdId,
    required String itemId,
  });
}
