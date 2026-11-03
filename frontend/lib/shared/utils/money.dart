/// Money is stored as whole cents (an int), so amounts always add up exactly.
/// $12.50 is stored as 1250.

/// 1250 -> "$12.50", -300 -> "-$3.00".
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final value = cents.abs();
  final dollars = (value ~/ 100).toString();
  final rest = (value % 100).toString().padLeft(2, '0');
  // Add thousands separators: 1234567 -> 1,234,567.
  final grouped = dollars.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '$sign\$$grouped.$rest';
}

/// "12.5" -> 1250, "$1,200" -> 120000. Returns null if it is not a valid
/// amount with at most two decimal places.
int? parseCents(String text) {
  final cleaned = text.trim().replaceAll(r'$', '').replaceAll(',', '');
  final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(cleaned);
  if (match == null) return null;
  final dollars = int.parse(match.group(1)!);
  final centsText = (match.group(2) ?? '').padRight(2, '0');
  return dollars * 100 + int.parse(centsText);
}

/// "1250" cents -> "12.50", for putting an amount back into a text field.
String centsToInput(int cents) =>
    '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

/// Form validator for a required amount greater than zero.
String? validateAmount(String? value) {
  if (value == null || value.trim().isEmpty) return 'Please enter an amount';
  final cents = parseCents(value);
  if (cents == null) return 'Enter an amount like 12.50';
  if (cents <= 0) return 'Amount must be more than \$0';
  if (cents > 100000000) return 'That amount is too large';
  return null;
}
