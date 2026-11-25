import '../models/chore.dart';

/// Saves and loads a household's chores
/// (Firestore: households/{id}/chores/{choreId}).
abstract class ChoreRepository {
  Stream<List<Chore>> watchChores(String householdId);

  /// Saves a new chore and returns its id.
  Future<String> addChore(String householdId, Chore chore);

  Future<void> updateChore(String householdId, Chore chore);

  /// Saves an approved chore and, for repeating chores, adds the next copy
  /// in the same write so they cannot get out of step.
  Future<void> approveChore(
    String householdId,
    Chore approved, {
    Chore? nextOccurrence,
  });

  /// Removes a completed task from the list.
  Future<void> deleteChore(String householdId, String choreId);
}
