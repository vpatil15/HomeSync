import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/utils/email.dart';
import '../../profile/models/user_profile.dart';
import '../models/household.dart';
import '../models/household_member.dart';
import 'household_repository.dart';

/// Firestore layout:
///   households/{householdId}                  name, ownerId, address
///   households/{householdId}/members/{email}  name, email, status, role, uid
///   users/{uid}                               householdId (and profile)
class FirestoreHouseholdRepository implements HouseholdRepository {
  FirestoreHouseholdRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _households =>
      _db.collection('households');

  CollectionReference<Map<String, dynamic>> _members(String householdId) =>
      _households.doc(householdId).collection('members');

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Stream<Household?> watchHousehold(String householdId) {
    return _households.doc(householdId).snapshots().map((snapshot) =>
        snapshot.exists
            ? _householdFromDoc(snapshot.id, snapshot.data()!)
            : null);
  }

  @override
  Stream<List<HouseholdMember>> watchMembers(String householdId) {
    return _members(householdId).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => _memberFromDoc(doc.data())).toList());
  }

  @override
  Future<String> createHousehold({
    required String name,
    required UserProfile owner,
  }) async {
    final household = _households.doc();
    final batch = _db.batch()
      ..set(household, {
        'name': name.trim(),
        'ownerId': owner.uid,
        'address': _addressToMap(const HouseholdAddress()),
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..set(_members(household.id).doc(owner.email), {
        'name': owner.fullName,
        'email': owner.email,
        'status': MemberStatus.active.name,
        'role': MemberRole.owner.name,
        'uid': owner.uid,
        'joinedAt': FieldValue.serverTimestamp(),
      })
      ..update(_user(owner.uid), {'householdId': household.id});
    await batch.commit();
    return household.id;
  }

  @override
  Future<void> updateHousehold(Household household) {
    return _households.doc(household.id).update({
      'name': household.name.trim(),
      'address': _addressToMap(household.address),
    });
  }

  @override
  Future<void> inviteMember({
    required Household household,
    required String name,
    required String email,
    required UserProfile invitedBy,
  }) async {
    final memberId = normalizeEmail(email);
    final existing = await _members(household.id).doc(memberId).get();
    if (existing.exists) {
      throw const HouseholdException(
          'This person is already in the household or invited.');
    }
    await _members(household.id).doc(memberId).set({
      'name': name.trim(),
      'email': memberId,
      'status': MemberStatus.invited.name,
      'role': MemberRole.member.name,
      'uid': null,
      'invitedBy': invitedBy.uid,
      // Copied here because invited people cannot read the household yet.
      'invitedByName': invitedBy.fullName,
      'householdName': household.name,
      'invitedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> resendInvite({
    required String householdId,
    required String memberId,
  }) {
    // The Cloud Function notices this change and emails the person again.
    return _members(householdId)
        .doc(memberId)
        .update({'resendRequestedAt': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> removeMember({
    required String householdId,
    required String memberId,
  }) {
    return _members(householdId).doc(memberId).delete();
  }

  @override
  Stream<List<PendingInvite>> watchInvitesFor(String email) {
    return _db
        .collectionGroup('members')
        .where('email', isEqualTo: normalizeEmail(email))
        .snapshots()
        .map((snapshot) => [
              for (final doc in snapshot.docs)
                if (doc.data()['status'] == MemberStatus.invited.name)
                  PendingInvite(
                    householdId: doc.reference.parent.parent!.id,
                    householdName:
                        doc.data()['householdName'] as String? ?? 'A household',
                    invitedByName:
                        doc.data()['invitedByName'] as String? ?? 'Someone',
                  ),
            ]);
  }

  @override
  Future<void> acceptInvite({
    required String householdId,
    required UserProfile profile,
  }) {
    final batch = _db.batch()
      ..update(_members(householdId).doc(profile.email), {
        'status': MemberStatus.active.name,
        'uid': profile.uid,
        'name': profile.fullName,
        'joinedAt': FieldValue.serverTimestamp(),
      })
      ..update(_user(profile.uid), {'householdId': householdId});
    return batch.commit();
  }

  @override
  Future<void> declineInvite({
    required String householdId,
    required String email,
  }) {
    return _members(householdId).doc(normalizeEmail(email)).delete();
  }

  @override
  Future<void> leaveHousehold({
    required String householdId,
    required UserProfile profile,
  }) {
    final batch = _db.batch()
      ..delete(_members(householdId).doc(profile.email))
      ..update(_user(profile.uid), {'householdId': null});
    return batch.commit();
  }

  static Map<String, dynamic> _addressToMap(HouseholdAddress address) => {
        'street': address.street.trim(),
        'unit': address.unit.trim(),
        'city': address.city.trim(),
        'state': address.state.trim(),
        'postalCode': address.postalCode.trim(),
      };

  static Household _householdFromDoc(String id, Map<String, dynamic> data) {
    final address = (data['address'] as Map<String, dynamic>?) ?? const {};
    return Household(
      id: id,
      name: data['name'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      address: HouseholdAddress(
        street: address['street'] as String? ?? '',
        unit: address['unit'] as String? ?? '',
        city: address['city'] as String? ?? '',
        state: address['state'] as String? ?? '',
        postalCode: address['postalCode'] as String? ?? '',
      ),
    );
  }

  static HouseholdMember _memberFromDoc(Map<String, dynamic> data) {
    return HouseholdMember(
      email: data['email'] as String? ?? '',
      name: data['name'] as String? ?? '',
      status: MemberStatus.values.asNameMap()[data['status']] ??
          MemberStatus.invited,
      role: MemberRole.values.asNameMap()[data['role']] ?? MemberRole.member,
      uid: data['uid'] as String?,
      inviteEmail:
          InviteEmailStatus.values.asNameMap()[data['inviteEmailStatus']] ??
              InviteEmailStatus.sending,
    );
  }
}
