import 'dart:async';
import 'dart:typed_data';

import 'package:homesync/core/app_services.dart';
import 'package:homesync/features/bulletin_board/data/bulletin_board_repository.dart';
import 'package:homesync/features/bulletin_board/models/bulletin_activity.dart';
import 'package:homesync/features/bulletin_board/models/bulletin_message.dart';
import 'package:homesync/features/auth/data/auth_repository.dart';
import 'package:homesync/features/chores/data/chore_repository.dart';
import 'package:homesync/features/chores/models/chore.dart';
import 'package:homesync/features/expenses/data/finance_repository.dart';
import 'package:homesync/features/expenses/models/bill.dart';
import 'package:homesync/features/expenses/models/expense.dart';
import 'package:homesync/features/expenses/models/payment.dart';
import 'package:homesync/features/household/data/household_repository.dart';
import 'package:homesync/features/household/data/invite_email_service.dart';
import 'package:homesync/features/household/models/household.dart';
import 'package:homesync/features/household/models/household_member.dart';
import 'package:homesync/features/profile/data/user_repository.dart';
import 'package:homesync/features/profile/models/user_profile.dart';
import 'package:homesync/features/shopping/data/shopping_repository.dart';
import 'package:homesync/features/shopping/models/shopping_item.dart';
import 'package:homesync/features/notifications/data/push_service.dart';
import 'package:homesync/shared/utils/email.dart';

/// An in-memory stand-in for Firebase, so tests run fast and offline.
/// Every write calls [_changed], which refreshes all open streams, just like
/// Firestore's live updates.
class FakeBackend {
  final _changes = StreamController<void>.broadcast(sync: true);
  int _nextId = 1;

  final Map<String, ({String uid, String password})> accounts = {};
  String? currentUid;

  /// Acts like Firebase when the login is old: changing the password then
  /// needs the current password.
  bool requireRecentLogin = false;
  final Map<String, UserProfile> users = {};
  final Map<String, Household> households = {};
  final Map<String, Map<String, HouseholdMember>> members = {};
  final Map<String, Map<String, Chore>> chores = {};
  final Map<String, Map<String, Expense>> expenses = {};
  final Map<String, Map<String, Bill>> bills = {};
  final Map<String, Map<String, Payment>> payments = {};
  final Map<String, Map<String, Uint8List>> receipts = {};

  /// Invitations someone asked to email again.
  final List<String> resentInvites = [];

  /// Profile pictures, keyed by "householdId/uid".
  final Map<String, Uint8List> memberPhotos = {};

  /// Extra details stored with invitations: (householdName, invitedByName).
  final Map<String, (String, String)> inviteDetails = {};

  late final AppServices services = AppServices(
    auth: _FakeAuth(this),
    users: _FakeUsers(this),
    households: _FakeHouseholds(this),
    chores: _FakeChores(this),
    finances: _FakeFinances(this),
    shopping: _FakeShopping(),
    bulletinBoard: _FakeBulletinBoard(),
    inviteEmails: inviteEmails,
    push: push,
  );

  /// Pretend push notifications: records what would be sent.
  final FakePush push = FakePush();

  /// Pretend email sender. Tests can turn it on, or make it fail.
  final FakeInviteEmails inviteEmails = FakeInviteEmails();

  String newId(String prefix) => '$prefix${_nextId++}';

  void _changed() => _changes.add(null);

  /// A stream that emits [read]'s value now and after every change.
  Stream<T> _watch<T>(T Function() read) {
    late StreamController<T> controller;
    StreamSubscription<void>? subscription;
    controller = StreamController<T>(
      onListen: () {
        controller.add(read());
        subscription = _changes.stream.listen((_) => controller.add(read()));
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  // ---------- Helpers to set up test data ----------

  /// Creates an account with a profile and returns its uid.
  String addUser({
    required String firstName,
    String lastName = 'Tester',
    required String email,
    String password = 'secret1',
    bool premium = true,
  }) {
    final uid = newId('uid');
    accounts[normalizeEmail(email)] = (uid: uid, password: password);
    users[uid] = UserProfile(
      uid: uid,
      firstName: firstName,
      lastName: lastName,
      email: normalizeEmail(email),
      dateOfBirth: DateTime(2000, 1, 1),
      isPremium: premium,
    );
    return uid;
  }

  /// Creates a household owned by [ownerUid] and returns its id.
  String addHousehold(String ownerUid, {String name = 'Test Home'}) {
    final id = newId('house');
    final owner = users[ownerUid]!;
    households[id] = Household(id: id, name: name, ownerId: ownerUid);
    members[id] = {
      owner.email: HouseholdMember(
        email: owner.email,
        name: owner.fullName,
        status: MemberStatus.active,
        role: MemberRole.owner,
        uid: ownerUid,
      ),
    };
    chores[id] = {};
    expenses[id] = {};
    bills[id] = {};
    payments[id] = {};
    receipts[id] = {};
    users[ownerUid] = owner.copyWith(householdId: id);
    return id;
  }

  void addMember(
    String householdId, {
    required String name,
    required String email,
    MemberStatus status = MemberStatus.active,
  }) {
    members[householdId]![email] = HouseholdMember(
      email: email,
      name: name,
      status: status,
      role: MemberRole.member,
    );
    inviteDetails['$householdId/$email'] =
        (households[householdId]!.name, 'Someone');
  }

  void logIn(String uid) {
    currentUid = uid;
    _changed();
  }
}

class _FakeAuth implements AuthRepository {
  _FakeAuth(this._db);

  final FakeBackend _db;

  @override
  Stream<String?> authStateChanges() =>
      _db._watch(() => _db.currentUid).distinct();

  @override
  Future<String> signUp({
    required String email,
    required String password,
  }) async {
    final key = normalizeEmail(email);
    if (_db.accounts.containsKey(key)) {
      throw const AuthException('An account with this email already exists.');
    }
    final uid = _db.newId('uid');
    _db.accounts[key] = (uid: uid, password: password);
    _db.logIn(uid);
    return uid;
  }

  @override
  Future<void> logIn({required String email, required String password}) async {
    final account = _db.accounts[normalizeEmail(email)];
    if (account == null || account.password != password) {
      throw const AuthException('Incorrect email or password.');
    }
    _db.logIn(account.uid);
  }

  @override
  Future<void> logOut() async {
    _db.currentUid = null;
    _db._changed();
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> changePassword({
    required String newPassword,
    String? currentPassword,
  }) async {
    final entry = _db.accounts.entries
        .firstWhere((e) => e.value.uid == _db.currentUid);
    if (currentPassword != null) {
      if (currentPassword != entry.value.password) {
        throw const AuthException('Your current password is incorrect.');
      }
    } else if (_db.requireRecentLogin) {
      throw const RecentLoginRequired();
    }
    _db.accounts[entry.key] = (uid: entry.value.uid, password: newPassword);
  }
}

class _FakeUsers implements UserRepository {
  _FakeUsers(this._db);

  final FakeBackend _db;

  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _db._watch(() => _db.users[uid]);

  @override
  Future<void> createProfile(UserProfile profile) async {
    _db.users[profile.uid] = profile;
    _db._changed();
  }

  @override
  Future<void> updateProfile(UserProfile profile) async {
    final householdId = _db.users[profile.uid]?.householdId;
    _db.users[profile.uid] = householdId == null
        ? profile.copyWith(clearHousehold: true)
        : profile.copyWith(householdId: householdId);
    _db._changed();
  }

  @override
  Future<void> clearHousehold(String uid) async {
    _db.users[uid] = _db.users[uid]!.copyWith(clearHousehold: true);
    _db._changed();
  }

  @override
  Stream<Uint8List?> watchPhoto(String householdId, String uid) =>
      _db._watch(() => _db.memberPhotos['$householdId/$uid']);

  @override
  Future<void> savePhoto(String householdId, String uid, Uint8List jpeg) async {
    _db.memberPhotos['$householdId/$uid'] = jpeg;
    _db._changed();
  }

  @override
  Future<void> deletePhoto(String householdId, String uid) async {
    _db.memberPhotos.remove('$householdId/$uid');
    _db._changed();
  }
}

class _FakeHouseholds implements HouseholdRepository {
  _FakeHouseholds(this._db);

  final FakeBackend _db;

  @override
  Stream<Household?> watchHousehold(String householdId) =>
      _db._watch(() => _db.households[householdId]);

  @override
  Stream<List<HouseholdMember>> watchMembers(String householdId) =>
      _db._watch(() => _db.members[householdId]?.values.toList() ?? const []);

  @override
  Future<String> createHousehold({
    required String name,
    required UserProfile owner,
    String? leaveHouseholdId,
  }) async {
    if (leaveHouseholdId != null) {
      _db.members[leaveHouseholdId]!.remove(owner.email);
    }
    final id = _db.addHousehold(owner.uid, name: name);
    _db._changed();
    return id;
  }

  @override
  Future<void> deleteHousehold({
    required String householdId,
    required UserProfile owner,
  }) async {
    for (final table in [
      _db.members,
      _db.chores,
      _db.expenses,
      _db.bills,
      _db.payments,
      _db.receipts,
    ]) {
      table.remove(householdId);
    }
    _db.households.remove(householdId);
    _db.users[owner.uid] = _db.users[owner.uid]!.copyWith(clearHousehold: true);
    _db._changed();
  }

  @override
  Future<void> updateHousehold(Household household) async {
    _db.households[household.id] = household;
    _db._changed();
  }

  @override
  Future<void> inviteMember({
    required Household household,
    required String name,
    required String email,
    required UserProfile invitedBy,
  }) async {
    final id = normalizeEmail(email);
    if (_db.members[household.id]!.containsKey(id)) {
      throw const HouseholdException(
          'This person is already in the household or invited.');
    }
    _db.members[household.id]![id] = HouseholdMember(
      email: id,
      name: name.trim(),
      status: MemberStatus.invited,
      role: MemberRole.member,
    );
    _db.inviteDetails['${household.id}/$id'] =
        (household.name, invitedBy.fullName);
    _db._changed();
  }

  @override
  Future<void> setInviteEmailStatus({
    required String householdId,
    required String memberId,
    required InviteEmailStatus status,
  }) async {
    final m = _db.members[householdId]![memberId]!;
    _db.members[householdId]![memberId] = HouseholdMember(
      email: m.email,
      name: m.name,
      status: m.status,
      role: m.role,
      uid: m.uid,
      inviteEmail: status,
    );
    _db._changed();
  }

  @override
  Future<void> resendInvite({
    required String householdId,
    required String memberId,
  }) async {
    _db.resentInvites.add(memberId);
  }

  @override
  Future<void> removeMember({
    required String householdId,
    required String memberId,
  }) async {
    _db.members[householdId]!.remove(memberId);
    _db._changed();
  }

  @override
  Stream<List<PendingInvite>> watchInvitesFor(String email) {
    return _db._watch(() => [
          for (final entry in _db.members.entries)
            if (entry.value[email] case final member?)
              PendingInvite(
                householdId: entry.key,
                householdName: _db.inviteDetails['${entry.key}/$email']?.$1 ??
                    _db.households[entry.key]!.name,
                invitedByName:
                    _db.inviteDetails['${entry.key}/$email']?.$2 ?? 'Someone',
                alreadyJoined: member.status == MemberStatus.active,
              ),
        ]);
  }

  @override
  Future<void> acceptInvite({
    required String householdId,
    required UserProfile profile,
    String? leaveHouseholdId,
  }) async {
    if (leaveHouseholdId != null) {
      _db.members[leaveHouseholdId]!.remove(profile.email);
    }
    _db.members[householdId]![profile.email] = HouseholdMember(
      email: profile.email,
      name: profile.fullName,
      status: MemberStatus.active,
      role: MemberRole.member,
      uid: profile.uid,
    );
    _db.users[profile.uid] =
        _db.users[profile.uid]!.copyWith(householdId: householdId);
    _db._changed();
  }

  @override
  Future<void> rejoinHousehold({
    required String householdId,
    required UserProfile profile,
    String? leaveHouseholdId,
  }) async {
    if (leaveHouseholdId != null) {
      _db.members[leaveHouseholdId]!.remove(profile.email);
    }
    _db.users[profile.uid] =
        _db.users[profile.uid]!.copyWith(householdId: householdId);
    _db._changed();
  }

  @override
  Future<void> declineInvite({
    required String householdId,
    required String email,
  }) =>
      removeMember(householdId: householdId, memberId: email);

  @override
  Future<void> leaveHousehold({
    required String householdId,
    required UserProfile profile,
  }) async {
    _db.members[householdId]!.remove(profile.email);
    _db.users[profile.uid] =
        _db.users[profile.uid]!.copyWith(clearHousehold: true);
    _db._changed();
  }
}

class _FakeChores implements ChoreRepository {
  _FakeChores(this._db);

  final FakeBackend _db;

  @override
  Stream<List<Chore>> watchChores(String householdId) =>
      _db._watch(() => _db.chores[householdId]?.values.toList() ?? const []);

  @override
  Future<void> deleteChore(String householdId, String choreId) async {
    _db.chores[householdId]!.remove(choreId);
    _db._changed();
  }

  @override
  Future<String> addChore(String householdId, Chore chore) async {
    final id = _db.newId('chore');
    _db.chores[householdId]![id] = chore.copyWith(id: id);
    _db._changed();
    return id;
  }

  @override
  Future<void> updateChore(String householdId, Chore chore) async {
    _db.chores[householdId]![chore.id] = chore;
    _db._changed();
  }

  @override
  Future<void> approveChore(
    String householdId,
    Chore approved, {
    Chore? nextOccurrence,
  }) async {
    _db.chores[householdId]![approved.id] = approved;
    if (nextOccurrence != null) {
      final id = _db.newId('chore');
      _db.chores[householdId]![id] = nextOccurrence.copyWith(id: id);
    }
    _db._changed();
  }
}

class _FakeFinances implements FinanceRepository {
  _FakeFinances(this._db);

  final FakeBackend _db;

  @override
  Stream<List<Expense>> watchExpenses(String householdId) =>
      _db._watch(() => _db.expenses[householdId]?.values.toList() ?? const []);

  @override
  Stream<List<Bill>> watchBills(String householdId) =>
      _db._watch(() => _db.bills[householdId]?.values.toList() ?? const []);

  @override
  Stream<List<Payment>> watchPayments(String householdId) =>
      _db._watch(() => _db.payments[householdId]?.values.toList() ?? const []);

  @override
  Future<String> addExpense(
    String householdId,
    Expense expense, {
    List<Uint8List> receipts = const [],
  }) async {
    final id = _db.newId('expense');
    final receiptIds = <String>[];
    for (final photo in receipts) {
      final receiptId = _db.newId('receipt');
      _db.receipts[householdId]![receiptId] = photo;
      receiptIds.add(receiptId);
    }
    _db.expenses[householdId]![id] =
        expense.copyWith(id: id, receiptIds: receiptIds);
    _db._changed();
    return id;
  }

  @override
  Future<void> updateExpense(String householdId, Expense expense) async {
    // Like Firestore, editing an expense keeps its receipt photos.
    final saved = _db.expenses[householdId]![expense.id]!;
    _db.expenses[householdId]![expense.id] =
        expense.copyWith(receiptIds: saved.receiptIds);
    _db._changed();
  }

  @override
  Future<void> deleteExpense(String householdId, Expense expense) async {
    _db.expenses[householdId]!.remove(expense.id);
    for (final receiptId in expense.receiptIds) {
      _db.receipts[householdId]!.remove(receiptId);
    }
    _db._changed();
  }

  @override
  Stream<Uint8List?> watchReceipt(String householdId, String receiptId) =>
      _db._watch(() => _db.receipts[householdId]?[receiptId]);

  @override
  Future<void> addReceipts(
      String householdId, Expense expense, List<Uint8List> photos) async {
    final ids = <String>[];
    for (final photo in photos) {
      final id = _db.newId('receipt');
      _db.receipts[householdId]![id] = photo;
      ids.add(id);
    }
    final saved = _db.expenses[householdId]![expense.id]!;
    _db.expenses[householdId]![expense.id] =
        saved.copyWith(receiptIds: [...saved.receiptIds, ...ids]);
    _db._changed();
  }

  @override
  Future<void> deleteReceipt(
      String householdId, String expenseId, String receiptId) async {
    _db.receipts[householdId]!.remove(receiptId);
    final saved = _db.expenses[householdId]![expenseId]!;
    _db.expenses[householdId]![expenseId] = saved.copyWith(
        receiptIds: saved.receiptIds.where((id) => id != receiptId).toList());
    _db._changed();
  }

  @override
  Future<String> addBill(String householdId, Bill bill) async {
    final id = _db.newId('bill');
    _db.bills[householdId]![id] = bill.copyWith(id: id);
    _db._changed();
    return id;
  }

  @override
  Future<void> updateBill(String householdId, Bill bill) async {
    _db.bills[householdId]![bill.id] = bill;
    _db._changed();
  }

  @override
  Future<void> deleteBill(String householdId, String billId) async {
    _db.bills[householdId]!.remove(billId);
    _db._changed();
  }

  @override
  Future<void> payBill(
      String householdId, Bill updatedBill, Expense expense) async {
    _db.bills[householdId]![updatedBill.id] = updatedBill;
    final id = _db.newId('expense');
    _db.expenses[householdId]![id] = expense.copyWith(id: id);
    _db._changed();
  }

  @override
  Future<void> addPayment(String householdId, Payment payment) async {
    final id = _db.newId('payment');
    _db.payments[householdId]![id] = payment.copyWith(id: id);
    _db._changed();
  }

  @override
  Future<void> deletePayment(String householdId, String paymentId) async {
    _db.payments[householdId]!.remove(paymentId);
    _db._changed();
  }
}

/// The shopping list isn't covered by these tests yet, so it stays empty.
class _FakeShopping implements ShoppingRepository {
  @override
  Stream<List<ShoppingItem>> watchShoppingItems(String householdId) =>
      Stream.value(const []);

  @override
  Future<void> addShoppingItem({
    required String householdId,
    required String name,
    required String subtitle,
    required double price,
    required int iconCodePoint,
    required String addedBy,
  }) async {}

  @override
  Future<void> updateShoppingItem({
    required String householdId,
    required String itemId,
    required String name,
    required String subtitle,
    required double price,
    required int iconCodePoint,
  }) async {}

  @override
  Future<void> updateCartCount({
    required String householdId,
    required String itemId,
    required int cartCount,
  }) async {}

  @override
  Future<void> deleteShoppingItem({
    required String householdId,
    required String itemId,
  }) async {}
}

/// The Bulletin Board isn't covered by these tests yet, so it stays empty.
class _FakeBulletinBoard implements BulletinBoardRepository {
  @override
  Stream<List<BulletinMessage>> watchMessages(String householdId) =>
      Stream.value(const []);

  @override
  Future<void> sendMessage({
    required String householdId,
    required String text,
    required String authorId,
    required String authorName,
    Uint8List? photo,
  }) async {}

  @override
  Stream<Uint8List?> watchMessagePhoto(String householdId, String messageId) =>
      Stream.value(null);

  @override
  Stream<List<BulletinActivity>> watchActivities(String householdId) =>
      Stream.value(const []);

  @override
  Future<void> createActivity({
    required String householdId,
    required String title,
    required String description,
    required String createdBy,
    required String creatorName,
  }) async {}
}

class FakeInviteEmails implements InviteEmailService {
  @override
  bool isConfigured = false;

  /// When set, sending fails with this message.
  String? failWith;

  /// The member ids emails were sent to.
  final List<String> sentTo = [];

  @override
  Future<void> send({
    required String householdId,
    required String memberId,
  }) async {
    if (failWith != null) throw InviteEmailException(failWith!);
    sentTo.add(memberId);
  }
}

/// Records which phones were signed up for push notifications.
class FakePush implements PushService {
  final List<String> registered = [];
  final List<String> unregistered = [];

  @override
  Future<void> register(String uid) async => registered.add(uid);

  @override
  Future<void> unregister(String uid) async => unregistered.add(uid);

}
