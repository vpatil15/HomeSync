import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'bulletin_board_repository.dart';
import '../models/bulletin_message.dart';
import '../models/bulletin_activity.dart';

class FirebaseBulletinBoardRepository
    implements BulletinBoardRepository {
  final FirebaseFirestore _firestore;

  FirebaseBulletinBoardRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  // Household message collection
  CollectionReference<Map<String, dynamic>> _messages(
    String householdId,
  ) {
    return _firestore
        .collection('households')
        .doc(householdId)
        .collection('bulletinMessages');
  }

  // Photos attached to messages, one per message (same id as the message)
  CollectionReference<Map<String, dynamic>> _photos(
    String householdId,
  ) {
    return _firestore
        .collection('households')
        .doc(householdId)
        .collection('bulletinPhotos');
  }

  // Household activity collection
  CollectionReference<Map<String, dynamic>> _activities(
    String householdId,
  ) {
    return _firestore
        .collection('households')
        .doc(householdId)
        .collection('activities');
  }

  @override
Stream<List<BulletinMessage>> watchMessages(
  String householdId,
) {
  print('========== BULLETIN DEBUG ==========');
  print('Household ID: $householdId');

  return _messages(householdId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) {
    print('Bulletin documents: ${snapshot.docs.length}');

    return snapshot.docs
        .map((doc) => BulletinMessage.fromFirestore(doc))
        .toList();
  });
}

  // Send a message to Firestore
  @override
  Future<void> sendMessage({
    required String householdId,
    required String text,
    required String authorId,
    required String authorName,
    Uint8List? photo,
  }) async {
    final message = _messages(householdId).doc();

    // The message and its photo are saved together, so nobody sees a
    // message whose photo is missing.
    final batch = _firestore.batch()
      ..set(message, {
        'text': text,
        'authorId': authorId,
        'authorName': authorName,
        'hasPhoto': photo != null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    if (photo != null) {
      batch.set(_photos(householdId).doc(message.id), {'image': Blob(photo)});
    }
    await batch.commit();
  }

  @override
  Stream<Uint8List?> watchMessagePhoto(
    String householdId,
    String messageId,
  ) {
    return _photos(householdId).doc(messageId).snapshots().map((doc) {
      final image = doc.data()?['image'];
      return image is Blob ? image.bytes : null;
    });
  }

  // Watch activities in real time
  @override
  Stream<List<BulletinActivity>> watchActivities(
    String householdId,
  ) {
    return _activities(householdId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BulletinActivity.fromFirestore(doc))
          .toList();
    });
  }

  // Create an activity in Firestore
  @override
  Future<void> createActivity({
    required String householdId,
    required String title,
    required String description,
    required String createdBy,
    required String creatorName,
  }) async {
    await _activities(householdId).add({
      'title': title,
      'description': description,
      'createdBy': createdBy,
      'creatorName': creatorName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}