import 'dart:typed_data';

import '../models/bill.dart';
import '../models/expense.dart';
import '../models/payment.dart';

/// Saves and loads a household's money data:
///   households/{id}/expenses/{expenseId}
///   households/{id}/bills/{billId}
///   households/{id}/payments/{paymentId}
///   households/{id}/receipts/{receiptId}   (one document per receipt photo,
///                                           stored separately so the expense
///                                           list stays small)
abstract class FinanceRepository {
  Stream<List<Expense>> watchExpenses(String householdId);
  Stream<List<Bill>> watchBills(String householdId);
  Stream<List<Payment>> watchPayments(String householdId);

  /// Saves a new expense, with its receipt photos if there are any, and
  /// returns its id.
  Future<String> addExpense(
    String householdId,
    Expense expense, {
    List<Uint8List> receipts = const [],
  });

  Future<void> updateExpense(String householdId, Expense expense);

  /// Deletes the expense and all its receipt photos.
  Future<void> deleteExpense(String householdId, Expense expense);

  /// One receipt photo, or null if it was deleted.
  Stream<Uint8List?> watchReceipt(String householdId, String receiptId);

  /// Adds more receipt photos to a saved expense.
  Future<void> addReceipts(
      String householdId, Expense expense, List<Uint8List> photos);

  Future<void> deleteReceipt(
      String householdId, String expenseId, String receiptId);

  Future<String> addBill(String householdId, Bill bill);

  Future<void> updateBill(String householdId, Bill bill);

  Future<void> deleteBill(String householdId, String billId);

  /// Saves the paid bill and its new expense in the same write, so they
  /// cannot get out of step.
  Future<void> payBill(String householdId, Bill updatedBill, Expense expense);

  Future<void> addPayment(String householdId, Payment payment);

  Future<void> deletePayment(String householdId, String paymentId);
}
