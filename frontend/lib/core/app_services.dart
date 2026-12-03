import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/bulletin_board/data/bulletin_board_repository.dart';
import '../features/bulletin_board/data/firebase_bulletin_board_repository.dart';
import '../features/chores/data/chore_repository.dart';
import '../features/chores/data/firestore_chore_repository.dart';
import '../features/expenses/data/finance_repository.dart';
import '../features/expenses/data/firestore_finance_repository.dart';
import '../features/household/data/apps_script_invite_email_service.dart';
import '../features/household/data/firestore_household_repository.dart';
import '../features/household/data/household_repository.dart';
import '../features/household/data/invite_email_service.dart';
import '../features/notifications/data/firebase_push_service.dart';
import '../features/notifications/data/local_reminder_service.dart';
import '../features/notifications/data/push_service.dart';
import '../features/notifications/data/reminder_service.dart';
import '../features/profile/data/firestore_user_repository.dart';
import '../features/profile/data/user_repository.dart';
import '../features/shopping/data/shopping_repository.dart';
import '../features/shopping/data/firebase_shopping_repository.dart';
import '../features/shopping/data/firebase_store_search_service.dart';
import '../features/shopping/data/store_search_service.dart';
import 'app_config.dart';

/// Every repository the app uses, in one place. The app uses the Firebase
/// versions; tests pass in-memory fakes instead.
class AppServices {
  const AppServices({
    required this.auth,
    required this.users,
    required this.households,
    required this.chores,
    required this.finances,
    required this.shopping,
    required this.bulletinBoard,
    required this.inviteEmails,
    this.reminders = const NoReminderService(),
    this.push = const NoPushService(),
    this.storeSearch = const NoStoreSearchService(),
  });

  factory AppServices.firebase() {
    return AppServices(
      auth: FirebaseAuthRepository(),
      users: FirestoreUserRepository(),
      households: FirestoreHouseholdRepository(),
      chores: FirestoreChoreRepository(),
      finances: FirestoreFinanceRepository(),
      shopping: FirebaseShoppingRepository(),
      bulletinBoard: FirebaseBulletinBoardRepository(),
      inviteEmails: AppsScriptInviteEmailService(
          scriptUrl: AppConfig.inviteEmailScriptUrl),
      reminders: LocalReminderService(),
      push: FirebasePushService(),
      storeSearch: FirebaseStoreSearchService(),
    );
  }

  final AuthRepository auth;
  final UserRepository users;
  final HouseholdRepository households;
  final ChoreRepository chores;
  final FinanceRepository finances;
  final ShoppingRepository shopping;
  final BulletinBoardRepository bulletinBoard;
  final InviteEmailService inviteEmails;

  /// Chore and bill reminders scheduled on this phone.
  final ReminderService reminders;

  /// Push notifications (Firebase Cloud Messaging) between household members.
  final PushService push;

  /// Nearby grocery stores (Google Places API, through a Cloud Function).
  final StoreSearchService storeSearch;
}
