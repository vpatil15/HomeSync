/// A record that one person paid another back ("settle up"). No real money
/// moves through the app; this only keeps the balances correct.
class Payment {
  const Payment({
    this.id = '',
    required this.fromId,
    required this.toId,
    required this.amountCents,
    required this.date,
    required this.recordedById,
  });

  /// Empty until the payment has been saved.
  final String id;

  /// Member ids (emails): [fromId] paid [toId].
  final String fromId;
  final String toId;
  final int amountCents;
  final DateTime date;

  /// Who added this record (one of the two people).
  final String recordedById;

  Payment copyWith({String? id}) {
    return Payment(
      id: id ?? this.id,
      fromId: fromId,
      toId: toId,
      amountCents: amountCents,
      date: date,
      recordedById: recordedById,
    );
  }
}
