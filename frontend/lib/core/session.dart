import 'dart:async';

import 'package:flutter/foundation.dart';

import '../features/chores/models/chore.dart';
import '../features/expenses/logic/finance_rules.dart';
import '../features/expenses/models/bill.dart';
import '../features/expenses/models/expense.dart';
import '../features/expenses/models/payment.dart';
import '../features/household/models/household.dart';
import '../features/household/models/household_member.dart';
import '../features/profile/models/user_profile.dart';
import 'app_services.dart';

enum SessionStatus {
  /// Still finding out who is logged in, or loading their data.
  loading,
  signedOut,

  /// Logged in, but not part of a household yet.
  needsHousehold,
  ready,
}

/// Everything the screens need about the logged-in person: their profile,
/// household, members, chores and money. It listens to the backend, so every screen
/// updates live when anyone in the household changes something.
class Session extends ChangeNotifier {
  Session(this._services) {
    _authSubscription =
        _services.auth.authStateChanges().listen(_onAuthChanged);
  }

  final AppServices _services;

  StreamSubscription<String?>? _authSubscription;
  StreamSubscription<UserProfile?>? _profileSubscription;
  final List<StreamSubscription<Object?>> _householdSubscriptions = [];

  bool _authKnown = false;
  String? _uid;
  UserProfile? _profile;
  Household? _household;
  List<HouseholdMember> _members = const [];
  List<Chore> _chores = const [];
  List<Expense> _expenses = const [];
  List<Bill> _bills = const [];
  List<Payment> _payments = const [];
  List<PendingInvite> _invites = const [];

  UserProfile? get profile => _profile;
  Household? get household => _household;
  String? get userId => _uid;
  List<HouseholdMember> get members => _members;
  List<PendingInvite> get invites => _invites;

  SessionStatus get status {
    if (!_authKnown) return SessionStatus.loading;
    if (_uid == null) return SessionStatus.signedOut;
    final profile = _profile;
    if (profile == null) return SessionStatus.loading;
    if (profile.householdId == null) return SessionStatus.needsHousehold;
    if (_household == null) return SessionStatus.loading;
    return SessionStatus.ready;
  }

  /// The logged-in person's member id, as used in chores.
  String get currentMemberId => _profile?.email ?? '';

  bool get isOwner => _household != null && _household!.ownerId == _uid;

  /// Unfinished chores first (soonest due first), then completed ones.
  List<Chore> get chores {
    final sorted = [..._chores];
    sorted.sort((a, b) {
      final aDone = a.status == ChoreStatus.completed;
      final bDone = b.status == ChoreStatus.completed;
      if (aDone != bDone) return aDone ? 1 : -1;
      return a.dueDate.compareTo(b.dueDate);
    });
    return sorted;
  }

  Chore? choreById(String id) {
    for (final chore in _chores) {
      if (chore.id == id) return chore;
    }
    return null;
  }

  /// Newest first.
  List<Expense> get expenses =>
      [..._expenses]..sort((a, b) => b.date.compareTo(a.date));

  /// Unpaid bills first (soonest due first), then paid one-time bills.
  List<Bill> get bills {
    final sorted = [..._bills];
    sorted.sort((a, b) {
      if (a.isPaid != b.isPaid) return a.isPaid ? 1 : -1;
      return a.dueDate.compareTo(b.dueDate);
    });
    return sorted;
  }

  /// Newest first.
  List<Payment> get payments =>
      [..._payments]..sort((a, b) => b.date.compareTo(a.date));

  /// How much each person owes me (negative: I owe them).
  Map<String, int> get balances =>
      FinanceRules.balancesWith(currentMemberId, _expenses, _payments);

  Expense? expenseById(String id) {
    for (final expense in _expenses) {
      if (expense.id == id) return expense;
    }
    return null;
  }

  Bill? billById(String id) {
    for (final bill in _bills) {
      if (bill.id == id) return bill;
    }
    return null;
  }

  HouseholdMember? memberById(String id) {
    for (final member in _members) {
      if (member.id == id) return member;
    }
    return null;
  }

  /// Display name for a member, with "(you)" added for the current user.
  String memberName(String id) {
    if (id == currentMemberId && _profile != null) {
      return '${_profile!.firstName} (you)';
    }
    return memberById(id)?.name ?? 'Former member';
  }

  void _onAuthChanged(String? uid) {
    _cancelProfile();
    _cancelHousehold();
    _authKnown = true;
    _uid = uid;
    _profile = null;
    if (uid != null) {
      _profileSubscription =
          _services.users.watchProfile(uid).listen(_onProfileChanged);
    }
    notifyListeners();
  }

  void _onProfileChanged(UserProfile? profile) {
    final householdChanged =
        _profile == null || profile?.householdId != _profile!.householdId;
    _profile = profile;
    if (profile != null && householdChanged) {
      _watchHousehold(profile);
    }
    notifyListeners();
  }

  void _watchHousehold(UserProfile profile) {
    _cancelHousehold();
    final householdId = profile.householdId;
    // Invitations are shown even to people who already have a household,
    // so they can switch to the one they were invited to.
    _householdSubscriptions
        .add(_services.households.watchInvitesFor(profile.email).listen(
              _update((invites) => _invites = [
                    for (final invite in invites)
                      if (invite.householdId != householdId) invite,
                  ]),
              onError: (Object e) => debugPrint('Could not load invites: $e'),
            ));
    if (householdId == null) return;
    _householdSubscriptions.addAll([
      _services.households.watchHousehold(householdId).listen(
        (household) {
          if (household == null) return _forgetHousehold();
          _household = household;
          notifyListeners();
        },
        onError: (_) => _forgetHousehold(),
      ),
      _services.households.watchMembers(householdId).listen(
            _update((members) => _members = members),
            // The backend refuses access once someone is removed.
            onError: (_) => _forgetHousehold(),
          ),
      _services.chores.watchChores(householdId).listen(
            _update((chores) => _chores = chores),
            onError: (_) => _forgetHousehold(),
          ),
      _services.finances.watchExpenses(householdId).listen(
            _update((expenses) => _expenses = expenses),
            onError: (Object e) => debugPrint('Could not load expenses: $e'),
          ),
      _services.finances.watchBills(householdId).listen(
            _update((bills) => _bills = bills),
            onError: (Object e) => debugPrint('Could not load bills: $e'),
          ),
      _services.finances.watchPayments(householdId).listen(
            _update((payments) => _payments = payments),
            onError: (Object e) => debugPrint('Could not load payments: $e'),
          ),
    ]);
  }

  /// Returns a listener that stores a value and refreshes the screens.
  void Function(T) _update<T>(void Function(T) store) {
    return (value) {
      store(value);
      notifyListeners();
    };
  }

  /// The household is gone or this person was removed from it.
  void _forgetHousehold() {
    final uid = _uid;
    if (uid != null && _profile?.householdId != null) {
      _services.users.clearHousehold(uid);
    }
  }

  void _cancelProfile() {
    _profileSubscription?.cancel();
    _profileSubscription = null;
  }

  void _cancelHousehold() {
    for (final subscription in _householdSubscriptions) {
      subscription.cancel();
    }
    _householdSubscriptions.clear();
    _household = null;
    _members = const [];
    _chores = const [];
    _expenses = const [];
    _bills = const [];
    _payments = const [];
    _invites = const [];
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _cancelProfile();
    _cancelHousehold();
    super.dispose();
  }
}
