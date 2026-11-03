import 'dart:typed_data';

import '../models/bill.dart';
import '../models/expense.dart';
import '../models/payment.dart';

/// Saves and loads a household's money data:
///   households/{id}/expenses/{expenseId}
///   households/{id}/bills/{billId}
///   households/{id}/payments/{paymentId}
///   households/{id}/receipts/{expenseId}   (the photo, stored separately so
///                                           the expense list stays small)
abstract class FinanceRepository {
  Stream<List<Expense>> watchExpenses(String householdId);
  Stream<List<Bill>> watchBills(String householdId);
  Stream<List<Payment>> watchPayments(String householdId);

  /// Saves a new expense, with its receipt photo if there is one, and
  /// returns its id.
  Future<String> addExpense(
    String householdId,
    Expense expense, {
    Uint8List? receiptJpeg,
  });

  Future<void> updateExpense(String householdId, Expense expense);

  /// Deletes the expense and its receipt photo.
  Future<void> deleteExpense(String householdId, String expenseId);

  /// The receipt photo for an expense, or null if there is none.
  Stream<Uint8List?> watchReceipt(String householdId, String expenseId);

  Future<void> saveReceipt(
      String householdId, String expenseId, Uint8List jpeg);

  Future<void> deleteReceipt(String householdId, String expenseId);

  Future<String> addBill(String householdId, Bill bill);

  Future<void> updateBill(String householdId, Bill bill);

  Future<void> deleteBill(String householdId, String billId);

  /// Saves the paid bill and its new expense in the same write, so they
  /// cannot get out of step.
  Future<void> payBill(String householdId, Bill updatedBill, Expense expense);

  Future<void> addPayment(String householdId, Payment payment);

  Future<void> deletePayment(String householdId, String paymentId);
}
