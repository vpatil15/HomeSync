import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chore.dart';
import 'chore_repository.dart';

class FirestoreChoreRepository implements ChoreRepository {
  FirestoreChoreRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _chores(String householdId) =>
      _db.collection('households').doc(householdId).collection('chores');

  @override
  Stream<List<Chore>> watchChores(String householdId) {
    return _chores(householdId).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => _fromDoc(doc.id, doc.data())).toList());
  }

  @override
  Future<String> addChore(String householdId, Chore chore) async {
    final doc = await _chores(householdId).add({
      ..._toMap(chore),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  @override
  Future<void> updateChore(String householdId, Chore chore) {
    return _chores(householdId).doc(chore.id).update(_toMap(chore));
  }

  @override
  Future<void> approveChore(
    String householdId,
    Chore approved, {
    Chore? nextOccurrence,
  }) {
    final batch = _db.batch()
      ..update(_chores(householdId).doc(approved.id), _toMap(approved));
    if (nextOccurrence != null) {
      batch.set(_chores(householdId).doc(), {
        ..._toMap(nextOccurrence),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  @override
  Future<void> deleteChore(String householdId, String choreId) {
    return _chores(householdId).doc(choreId).delete();
  }

  static Map<String, dynamic> _toMap(Chore chore) {
    return {
      'title': chore.title,
      'notes': chore.notes,
      'dueDate': Timestamp.fromDate(chore.dueDate),
      'repeat': chore.repeat.name,
      'difficulty': chore.difficulty.name,
      'collaboratorIds': chore.collaboratorIds,
      'approverId': chore.approverId,
      'status': chore.status.name,
      'markedDoneById': chore.markedDoneById,
      'approvedAt': chore.approvedAt == null
          ? null
          : Timestamp.fromDate(chore.approvedAt!),
    };
  }

  static Chore _fromDoc(String id, Map<String, dynamic> data) {
    return Chore(
      id: id,
      title: data['title'] as String? ?? '',
      notes: data['notes'] as String? ?? '',
      dueDate: (data['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      repeat:
          ChoreRepeat.values.asNameMap()[data['repeat']] ?? ChoreRepeat.never,
      difficulty: ChoreDifficulty.values.asNameMap()[data['difficulty']] ??
          ChoreDifficulty.easy,
      collaboratorIds:
          List<String>.from(data['collaboratorIds'] as List? ?? []),
      approverId: data['approverId'] as String? ?? '',
      status:
          ChoreStatus.values.asNameMap()[data['status']] ?? ChoreStatus.open,
      markedDoneById: data['markedDoneById'] as String?,
      approvedAt: (data['approvedAt'] as Timestamp?)?.toDate(),
    );
  }
}
