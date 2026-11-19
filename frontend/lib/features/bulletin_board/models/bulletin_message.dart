import 'package:cloud_firestore/cloud_firestore.dart';

class BulletinMessage {
  final String id;
  final String text;
  final String authorId;
  final String authorName;
  final DateTime? createdAt;

  const BulletinMessage({
    required this.id,
    required this.text,
    required this.authorId,
    required this.authorName,
    this.createdAt,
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
    );
  }
}