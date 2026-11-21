import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/bill.dart';
import '../models/expense.dart';
import '../models/payment.dart';
import 'finance_repository.dart';

class FirestoreFinanceRepository implements FinanceRepository {
  FirestoreFinanceRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _household(String householdId) =>
      _db.collection('households').doc(householdId);

  CollectionReference<Map<String, dynamic>> _expenses(String householdId) =>
      _household(householdId).collection('expenses');

  CollectionReference<Map<String, dynamic>> _bills(String householdId) =>
      _household(householdId).collection('bills');

  CollectionReference<Map<String, dynamic>> _payments(String householdId) =>
      _household(householdId).collection('payments');

  CollectionReference<Map<String, dynamic>> _receipts(String householdId) =>
      _household(householdId).collection('receipts');

  // ---------- Expenses ----------

  @override
  Stream<List<Expense>> watchExpenses(String householdId) {
    return _expenses(householdId).snapshots().map((snapshot) => snapshot.docs
        .map((doc) => _expenseFromDoc(doc.id, doc.data()))
        .toList());
  }

  @override
  Future<String> addExpense(
    String householdId,
    Expense expense, {
    List<Uint8List> receipts = const [],
  }) async {
    final doc = _expenses(householdId).doc();
    final photos = [for (final _ in receipts) _receipts(householdId).doc()];
    final batch = _db.batch()
      ..set(doc, {
        ..._expenseToMap(
            expense.copyWith(receiptIds: [for (final p in photos) p.id])),
        'createdAt': FieldValue.serverTimestamp(),
      });
    for (var i = 0; i < photos.length; i++) {
      batch.set(photos[i], _receiptToMap(receipts[i]));
    }
    await batch.commit();
    return doc.id;
  }

  @override
  Future<void> updateExpense(String householdId, Expense expense) {
    // Receipt photos are added and removed on their own (see below), so an
    // edit never overwrites a photo someone else just added.
    return _expenses(householdId)
        .doc(expense.id)
        .update(_expenseToMap(expense)..remove('receiptIds'));
  }

  @override
  Future<void> deleteExpense(String householdId, Expense expense) {
    final batch = _db.batch()..delete(_expenses(householdId).doc(expense.id));
    for (final receiptId in expense.receiptIds) {
      batch.delete(_receipts(householdId).doc(receiptId));
    }
    return batch.commit();
  }

  // ---------- Receipts ----------

  @override
  Stream<Uint8List?> watchReceipt(String householdId, String receiptId) {
    return _receipts(householdId).doc(receiptId).snapshots().map((doc) {
      final image = doc.data()?['image'];
      return image is Blob ? image.bytes : null;
    });
  }

  @override
  Future<void> addReceipts(
      String householdId, Expense expense, List<Uint8List> photos) {
    final docs = [for (final _ in photos) _receipts(householdId).doc()];
    final batch = _db.batch();
    for (var i = 0; i < docs.length; i++) {
      batch.set(docs[i], _receiptToMap(photos[i]));
    }
    // The current ids are included so an older expense, saved before
    // receiptIds existed, keeps its one photo.
    batch.update(_expenses(householdId).doc(expense.id), {
      'receiptIds': FieldValue.arrayUnion(
          [...expense.receiptIds, for (final d in docs) d.id]),
    });
    return batch.commit();
  }

  @override
  Future<void> deleteReceipt(
      String householdId, String expenseId, String receiptId) {
    return (_db.batch()
          ..delete(_receipts(householdId).doc(receiptId))
          ..update(_expenses(householdId).doc(expenseId), {
            'receiptIds': FieldValue.arrayRemove([receiptId]),
          }))
        .commit();
  }

  // ---------- Bills ----------

  @override
  Stream<List<Bill>> watchBills(String householdId) {
    return _bills(householdId).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => _billFromDoc(doc.id, doc.data())).toList());
  }

  @override
  Future<String> addBill(String householdId, Bill bill) async {
    final doc = await _bills(householdId).add({
      ..._billToMap(bill),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  @override
  Future<void> updateBill(String householdId, Bill bill) {
    return _bills(householdId).doc(bill.id).update(_billToMap(bill));
  }

  @override
  Future<void> deleteBill(String householdId, String billId) {
    return _bills(householdId).doc(billId).delete();
  }

  @override
  Future<void> payBill(String householdId, Bill updatedBill, Expense expense) {
    return (_db.batch()
          ..update(
              _bills(householdId).doc(updatedBill.id), _billToMap(updatedBill))
          ..set(_expenses(householdId).doc(), {
            ..._expenseToMap(expense),
            'createdAt': FieldValue.serverTimestamp(),
          }))
        .commit();
  }

  // ---------- Payments ----------

  @override
  Stream<List<Payment>> watchPayments(String householdId) {
    return _payments(householdId).snapshots().map((snapshot) => snapshot.docs
        .map((doc) => _paymentFromDoc(doc.id, doc.data()))
        .toList());
  }

  @override
  Future<void> addPayment(String householdId, Payment payment) {
    return _payments(householdId).add({
      ..._paymentToMap(payment),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deletePayment(String householdId, String paymentId) {
    return _payments(householdId).doc(paymentId).delete();
  }

  // ---------- Converting to and from Firestore ----------

  static Map<String, dynamic> _receiptToMap(Uint8List jpeg) => {
        'image': Blob(jpeg),
        'uploadedAt': FieldValue.serverTimestamp(),
      };

  static Map<String, dynamic> _expenseToMap(Expense expense) {
    return {
      'title': expense.title,
      'amountCents': expense.amountCents,
      'paidById': expense.paidById,
      'shares': expense.shares,
      'splitType': expense.splitType.name,
      'category': expense.category.name,
      'date': Timestamp.fromDate(expense.date),
      'notes': expense.notes,
      'receiptIds': expense.receiptIds,
      'billId': expense.billId,
    };
  }

  static Expense _expenseFromDoc(String id, Map<String, dynamic> data) {
    final shares = data['shares'] as Map? ?? const {};
    return Expense(
      id: id,
      title: data['title'] as String? ?? '',
      amountCents: (data['amountCents'] as num?)?.toInt() ?? 0,
      paidById: data['paidById'] as String? ?? '',
      shares: {
        for (final entry in shares.entries)
          entry.key as String: (entry.value as num).toInt(),
      },
      splitType:
          SplitType.values.asNameMap()[data['splitType']] ?? SplitType.equal,
      category: ExpenseCategory.values.asNameMap()[data['category']] ??
          ExpenseCategory.other,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      notes: data['notes'] as String? ?? '',
      receiptIds: _receiptIdsFrom(id, data),
      billId: data['billId'] as String?,
    );
  }

  /// Expenses saved before several photos were allowed have hasReceipt
  /// instead, with the photo stored under the expense's own id.
  static List<String> _receiptIdsFrom(String id, Map<String, dynamic> data) {
    final ids = data['receiptIds'];
    if (ids is List) return ids.cast<String>();
    return data['hasReceipt'] == true ? [id] : const [];
  }

  static Map<String, dynamic> _billToMap(Bill bill) {
    return {
      'name': bill.name,
      'amountCents': bill.amountCents,
      'dueDate': Timestamp.fromDate(bill.dueDate),
      'repeat': bill.repeat.name,
      'category': bill.category.name,
      'splitBetweenIds': bill.splitBetweenIds,
      'notes': bill.notes,
      'isPaid': bill.isPaid,
      'lastPaidAt':
          bill.lastPaidAt == null ? null : Timestamp.fromDate(bill.lastPaidAt!),
    };
  }

  static Bill _billFromDoc(String id, Map<String, dynamic> data) {
    return Bill(
      id: id,
      name: data['name'] as String? ?? '',
      amountCents: (data['amountCents'] as num?)?.toInt() ?? 0,
      dueDate: (data['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      repeat: BillRepeat.values.asNameMap()[data['repeat']] ?? BillRepeat.never,
      category: ExpenseCategory.values.asNameMap()[data['category']] ??
          ExpenseCategory.other,
      splitBetweenIds:
          List<String>.from(data['splitBetweenIds'] as List? ?? []),
      notes: data['notes'] as String? ?? '',
      isPaid: data['isPaid'] as bool? ?? false,
      lastPaidAt: (data['lastPaidAt'] as Timestamp?)?.toDate(),
    );
  }

  static Map<String, dynamic> _paymentToMap(Payment payment) {
    return {
      'fromId': payment.fromId,
      'toId': payment.toId,
      'amountCents': payment.amountCents,
      'date': Timestamp.fromDate(payment.date),
      'recordedById': payment.recordedById,
    };
  }

  static Payment _paymentFromDoc(String id, Map<String, dynamic> data) {
    return Payment(
      id: id,
      fromId: data['fromId'] as String? ?? '',
      toId: data['toId'] as String? ?? '',
      amountCents: (data['amountCents'] as num?)?.toInt() ?? 0,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      recordedById: data['recordedById'] as String? ?? '',
    );
  }
}
