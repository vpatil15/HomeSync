import 'package:cloud_firestore/cloud_firestore.dart';

class BulletinActivity {
  final String id;
  final String title;
  final String description;
  final String createdBy;
  final String creatorName;
  final DateTime? createdAt;

  const BulletinActivity({
    required this.id,
    required this.title,
    required this.description,
    required this.createdBy,
    required this.creatorName,
    this.createdAt,
  });

  factory BulletinActivity.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    final timestamp = data['createdAt'];

    return BulletinActivity(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      createdBy: data['createdBy'] as String? ?? '',
      creatorName: data['creatorName'] as String? ?? 'Unknown',
      createdAt: timestamp is Timestamp
          ? timestamp.toDate()
          : null,
    );
  }
}