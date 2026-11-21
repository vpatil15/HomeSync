import '../../profile/models/user_profile.dart';
import '../models/household.dart';
import '../models/household_member.dart';

/// Thrown when a household action fails. [message] is safe to show.
class HouseholdException implements Exception {
  const HouseholdException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Households, their members and invitations
/// (Firestore: households/{id} and households/{id}/members/{email}).
abstract class HouseholdRepository {
  Stream<Household?> watchHousehold(String householdId);

  /// Everyone in the household, including people who are only invited.
  Stream<List<HouseholdMember>> watchMembers(String householdId);

  /// Creates a household with [owner] as its first member and returns its id.
  Future<String> createHousehold({
    required String name,
    required UserProfile owner,
  });

  /// Saves the household name and address.
  Future<void> updateHousehold(Household household);

  /// Adds someone to the household as "invited". They join when they sign up
  /// (or log in) with this email and accept.
  Future<void> inviteMember({
    required Household household,
    required String name,
    required String email,
    required UserProfile invitedBy,
  });

  /// Emails the invitation to an invited person again.
  Future<void> resendInvite({
    required String householdId,
    required String memberId,
  });

  /// Removes a member, or cancels an invitation.
  Future<void> removeMember({
    required String householdId,
    required String memberId,
  });

  /// Invitations waiting for the person with this email.
  Stream<List<PendingInvite>> watchInvitesFor(String email);

  Future<void> acceptInvite({
    required String householdId,
    required UserProfile profile,
  });

  Future<void> declineInvite({
    required String householdId,
    required String email,
  });

  /// Removes the person from the household and clears it from their profile.
  Future<void> leaveHousehold({
    required String householdId,
    required UserProfile profile,
  });
}
