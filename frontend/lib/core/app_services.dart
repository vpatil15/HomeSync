import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/chores/data/chore_repository.dart';
import '../features/chores/data/firestore_chore_repository.dart';
import '../features/household/data/firestore_household_repository.dart';
import '../features/household/data/household_repository.dart';
import '../features/profile/data/firestore_user_repository.dart';
import '../features/profile/data/user_repository.dart';

/// Every repository the app uses, in one place. The app uses the Firebase
/// versions; tests pass in-memory fakes instead.
class AppServices {
  const AppServices({
    required this.auth,
    required this.users,
    required this.households,
    required this.chores,
  });

  factory AppServices.firebase() {
    return AppServices(
      auth: FirebaseAuthRepository(),
      users: FirestoreUserRepository(),
      households: FirestoreHouseholdRepository(),
      chores: FirestoreChoreRepository(),
    );
  }

  final AuthRepository auth;
  final UserRepository users;
  final HouseholdRepository households;
  final ChoreRepository chores;
}
