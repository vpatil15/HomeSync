import 'dart:async';

import 'package:homesync/core/app_services.dart';
import 'package:homesync/features/auth/data/auth_repository.dart';
import 'package:homesync/features/chores/data/chore_repository.dart';
import 'package:homesync/features/chores/models/chore.dart';
import 'package:homesync/features/household/data/household_repository.dart';
import 'package:homesync/features/household/models/household.dart';
import 'package:homesync/features/household/models/household_member.dart';
import 'package:homesync/features/profile/data/user_repository.dart';
import 'package:homesync/features/profile/models/user_profile.dart';
import 'package:homesync/shared/utils/email.dart';

/// An in-memory stand-in for Firebase, so tests run fast and offline.
/// Every write calls [_changed], which refreshes all open streams, just like
/// Firestore's live updates.
class FakeBackend {
  final _changes = StreamController<void>.broadcast(sync: true);
  int _nextId = 1;

  final Map<String, ({String uid, String password})> accounts = {};
  String? currentUid;
  final Map<String, UserProfile> users = {};
  final Map<String, Household> households = {};
  final Map<String, Map<String, HouseholdMember>> members = {};
  final Map<String, Map<String, Chore>> chores = {};

  /// Extra details stored with invitations: (householdName, invitedByName).
  final Map<String, (String, String)> inviteDetails = {};

  late final AppServices services = AppServices(
    auth: _FakeAuth(this),
    users: _FakeUsers(this),
    households: _FakeHouseholds(this),
    chores: _FakeChores(this),
  );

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
  }) {
    final uid = newId('uid');
    accounts[normalizeEmail(email)] = (uid: uid, password: password);
    users[uid] = UserProfile(
      uid: uid,
      firstName: firstName,
      lastName: lastName,
      email: normalizeEmail(email),
      dateOfBirth: DateTime(2000, 1, 1),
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
  }) async {
    final id = _db.addHousehold(owner.uid, name: name);
    _db._changed();
    return id;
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
            if (entry.value[email]?.status == MemberStatus.invited)
              PendingInvite(
                householdId: entry.key,
                householdName: _db.inviteDetails['${entry.key}/$email']!.$1,
                invitedByName: _db.inviteDetails['${entry.key}/$email']!.$2,
              ),
        ]);
  }

  @override
  Future<void> acceptInvite({
    required String householdId,
    required UserProfile profile,
  }) async {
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
