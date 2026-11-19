import '../models/bulletin_message.dart';
import '../models/bulletin_activity.dart';

abstract class BulletinBoardRepository {
  // Messages

  Stream<List<BulletinMessage>> watchMessages(
    String householdId,
  );

  Future<void> sendMessage({
    required String householdId,
    required String text,
    required String authorId,
    required String authorName,
  });

  // Activities

  Stream<List<BulletinActivity>> watchActivities(
    String householdId,
  );

  Future<void> createActivity({
    required String householdId,
    required String title,
    required String description,
    required String createdBy,
    required String creatorName,
  });
}