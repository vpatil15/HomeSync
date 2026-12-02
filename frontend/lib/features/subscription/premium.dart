import 'package:flutter/material.dart';

/// HomeSync Premium: what it costs and what it unlocks.
///
/// Payments are future work. For now Premium is turned on or off with a
/// switch on the Subscription screen in Settings.
const premiumMonthlyPrice = r'$4.99';
const premiumYearlyPrice = r'$39.99';
const premiumPriceLabel = r'$4.99 USD / month';
const premiumYearlyLabel = r'$39.99 USD / year';

/// How much cheaper the yearly plan is than 12 months ($59.88).
const premiumYearlySavings = 'Save 33%';

/// The parts of the app that need Premium.
enum PremiumFeature {
  finances(
    'Finances',
    Icons.account_balance_wallet_outlined,
    'Shared expenses, bills, receipts, balances and settling up',
  ),
  calendar(
    'Task Calendar',
    Icons.calendar_month_outlined,
    'A month view of everyone\'s tasks and due dates',
  ),
  shopping(
    'Shopping List',
    Icons.shopping_bag_outlined,
    'A shared grocery list, cart and nearby stores on a map',
  );

  const PremiumFeature(this.label, this.icon, this.description);

  final String label;
  final IconData icon;
  final String description;
}

/// What everyone gets for free.
const freeFeatures = [
  (Icons.chat_bubble_outline, 'Bulletin Board', 'Household chat and activities'),
  (Icons.checklist_outlined, 'Chores', 'Tasks, approvals and repeating chores'),
  (Icons.home_outlined, 'Households', 'Create households and invite roommates'),
  (Icons.notifications_none, 'Reminders', 'Chore and bill reminders'),
];
