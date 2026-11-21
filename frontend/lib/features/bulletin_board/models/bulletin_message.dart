import 'package:cloud_firestore/cloud_firestore.dart';

class BulletinMessage {
  final String id;
  final String text;
  final String authorId;
  final String authorName;
  final DateTime? createdAt;

  /// True when a photo is attached. The photo itself is stored separately
  /// (bulletinPhotos/{messageId}) so the message list stays small.
  final bool hasPhoto;

  const BulletinMessage({
    required this.id,
    required this.text,
    required this.authorId,
    required this.authorName,
    this.createdAt,
    this.hasPhoto = false,
  });

  factory BulletinMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    final timestamp = data['createdAt'];

    return BulletinMessage(
      id: doc.id,
      text: data['text'] as String? ?? '',
      authorId: data['authorId'] as String? ?? '',
      authorName: data['authorName'] as String? ?? 'Unknown',
      createdAt: timestamp is Timestamp
          ? timestamp.toDate()
          : null,
      hasPhoto: data['hasPhoto'] as bool? ?? false,
    );
  }
}