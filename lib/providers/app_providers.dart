import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/analysis_repository.dart';
import '../data/children_repository.dart';
import '../data/credits_repository.dart';
import '../data/legal_repository.dart';
import '../data/profile_repository.dart';
import '../data/reminders_repository.dart';
import '../models/analysis_job.dart';
import '../models/child_model.dart';
import '../models/credit_pack.dart';
import '../models/legal_document_model.dart';
import '../models/reminder_model.dart';
import '../models/recording_limits.dart';
import '../services/storage_service.dart';
import 'auth_providers.dart';

final storageServiceProvider = Provider((ref) {
  return StorageService(ref.watch(supabaseClientProvider));
});

final childrenRepositoryProvider = Provider((ref) {
  return ChildrenRepository(ref.watch(supabaseClientProvider));
});

final remindersRepositoryProvider = Provider((ref) {
  return RemindersRepository(ref.watch(supabaseClientProvider));
});

final profileRepositoryProvider = Provider((ref) {
  return ProfileRepository(ref.watch(supabaseClientProvider));
});

final creditsRepositoryProvider = Provider((ref) {
  return CreditsRepository(ref.watch(supabaseClientProvider));
});

final analysisRepositoryProvider = Provider((ref) {
  return AnalysisRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(storageServiceProvider),
  );
});

/// List of children belonging to the currently logged-in user.
final childrenListProvider =
    FutureProvider.autoDispose<List<ChildModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(childrenRepositoryProvider).getChildren(user.id);
});

/// The child currently "active"/selected on Home (defaults to the first child).
final activeChildProvider = StateProvider<ChildModel?>((ref) => null);

final todayRemindersProvider =
    FutureProvider.autoDispose<List<ReminderModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(remindersRepositoryProvider).getTodayReminders(user.id);
});

/// Stream for one specific job - used on the Analysis Result screen.
/// Just pass a jobId, this provider automatically handles the initial fetch + realtime.
final analysisJobStreamProvider =
    StreamProvider.autoDispose.family<AnalysisJob, String>((ref, jobId) {
  return ref.watch(analysisRepositoryProvider).watchJob(jobId);
});

/// History of all of the user's analyses.
final historyStreamProvider =
    StreamProvider.autoDispose<List<AnalysisJob>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(analysisRepositoryProvider).watchHistory(user.id);
});

/// Realtime AI Credits balance for the logged-in user. Updates automatically
/// once a RevenueCat purchase is credited server-side, or when a job
/// consumes/refunds a credit.
final creditsBalanceProvider = StreamProvider.autoDispose<int>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(0);
  return ref.watch(creditsRepositoryProvider).watchBalance(user.id);
});

/// Whether the user has ever completed an AI Credits purchase - updates in
/// realtime the moment the RevenueCat webhook credits their wallet. Used to
/// unlock the blurred/locked parts of a free-trial analysis result: once
/// this flips to true, it stays true (even if they later spend the credits),
/// so a result generated on the free trial doesn't re-lock itself later.
final hasPurchasedCreditsProvider = StreamProvider.autoDispose<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(false);
  return ref.watch(creditsRepositoryProvider).watchHasPurchased(user.id);
});

/// What THIS recording session should look like: free trial (once ever) or
/// paid, and how many seconds are allowed. Re-fetched every time
/// RecordScreen opens (autoDispose) since trial/balance state can change
/// between visits.
final recordingSessionProvider =
    FutureProvider.autoDispose<RecordingSession>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    // Not logged in yet (shouldn't normally reach RecordScreen anyway,
    // router redirects to /login) - fall back to the paid default.
    return const RecordingSession(maxSeconds: 15, isFreeTrial: false);
  }
  return ref.watch(creditsRepositoryProvider).getRecordingSession(user.id);
});

/// The raw `recording_limits` app setting (free trial on/off, free trial
/// seconds, paid max seconds) - NOT combined with this user's trial-used
/// state like `recordingSessionProvider` above. Used where we just need
/// e.g. "how long can a paid recording be" regardless of trial status,
/// like the free-trial upgrade teaser's "up to Xs" copy.
final recordingLimitsProvider = FutureProvider<RecordingLimits>((ref) {
  return ref.watch(creditsRepositoryProvider).getRecordingLimits();
});

/// product_id -> AI Credits granted, from the `credit_packs` table. Used to
/// label RevenueCat's packages (which only carry name/price) with how many
/// credits each one actually grants.
final creditPacksProvider = FutureProvider<Map<String, CreditPack>>((ref) async {
  final packs = await ref.watch(creditsRepositoryProvider).getCreditPacks();
  return {for (final pack in packs) pack.productId: pack};
});

final legalRepositoryProvider = Provider((ref) {
  return LegalRepository(ref.watch(supabaseClientProvider));
});

/// Fetches one legal document (Terms of Use or Privacy Policy) by doc_type
/// from the `legal_documents` table - see LegalDocumentScreen, which renders
/// `contentHtml` with an HTML viewer. autoDispose + family so each doc_type
/// gets its own fresh fetch and nothing lingers in memory once the screen
/// closes.
final legalDocumentProvider =
    FutureProvider.autoDispose.family<LegalDocumentModel, String>((ref, docType) {
  return ref.watch(legalRepositoryProvider).getDocument(docType);
});
