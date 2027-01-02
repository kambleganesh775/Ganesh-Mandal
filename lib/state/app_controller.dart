import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/localization/app_strings.dart';
import '../core/utils/error_formatter.dart';
import '../models/contribution_payment.dart';
import '../models/contributor.dart';
import '../models/expense.dart';
import '../models/festival_season.dart';
import '../models/operations_models.dart';
import '../models/receipt_record.dart';
import '../models/settings_and_audit.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/contributor_service.dart';
import '../services/expense_service.dart';
import '../services/mandal_tools_service.dart';
import '../services/payment_service.dart';
import '../services/season_service.dart';
import '../services/user_management_service.dart';

/// Central application state backed exclusively by live Supabase data.
class AppController extends ChangeNotifier {
  AppController()
      : auth = AuthService(),
        seasonsService = SeasonService(),
        contributorService = ContributorService(),
        paymentService = PaymentService(),
        expenseService = ExpenseService(),
        toolsService = MandalToolsService(),
        storageService = StorageService(),
        userManagementService = UserManagementService() {
    _authSub = auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedIn ||
          data.event == AuthChangeEvent.tokenRefreshed) {
        if (!_initializedForUser) {
          initializeSignedInUser();
        }
      } else if (data.event == AuthChangeEvent.signedOut) {
        _clearState();
        notifyListeners();
      }
    });
  }

  final AuthService auth;
  final SeasonService seasonsService;
  final ContributorService contributorService;
  final PaymentService paymentService;
  final ExpenseService expenseService;
  final MandalToolsService toolsService;
  final StorageService storageService;
  final UserManagementService userManagementService;

  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _realtimeChannel;
  bool _initializedForUser = false;

  String _languageCode = 'mr';
  String get languageCode => _languageCode;
  L10n get l10n => L10n(_languageCode);
  bool get isEnglish => _languageCode == 'en';

  bool isLoading = false;
  String? errorMessage;

  UserProfile? profile;
  List<FestivalSeason> seasons = [];
  FestivalSeason? activeSeason;
  MandalSettings settings = const MandalSettings(
    upiId: '',
    payeeName: 'Gopal Krishna Nagar Rahivasi Mandal',
  );

  List<Contributor> contributors = [];
  List<ContributionPayment> payments = [];
  List<ReceiptRecord> receipts = [];
  List<Expense> expenses = [];
  List<BudgetItem> budgets = [];
  List<Volunteer> volunteers = [];
  List<MandalEvent> events = [];
  List<MandalTask> tasks = [];
  List<InventoryItem> inventory = [];
  List<EntryHistoryItem> history = [];

  bool get isSignedIn => auth.currentSession != null;
  bool get isApproved => profile?.isApproved ?? false;
  bool get isAdmin => profile?.isAdmin ?? false;
  bool hasPermission(String key) => profile?.hasPermission(key) ?? false;

  // Computed financial totals strictly from live DB records
  int get totalTarget => contributors.fold(0, (s, c) => s + c.expectedAmount);
  int get totalCollected => contributors.fold(0, (s, c) => s + c.paidAmount);
  int get totalPending => totalTarget - totalCollected;
  int get totalSpent => expenses.fold(0, (s, e) => s + e.amount);
  int get openingBalance => activeSeason?.openingBalance ?? 0;
  int get currentBalance => openingBalance + totalCollected - totalSpent;

  ReceiptRecord? receiptForPayment(String paymentId) {
    for (final r in receipts) {
      if (r.paymentId == paymentId) return r;
    }
    return null;
  }

  Future<void> setLanguage(String code) async {
    if (code != 'mr' && code != 'en') return;
    _languageCode = code;
    notifyListeners();
    if (isSignedIn && profile != null) {
      try {
        await auth.updateProfile(
          fullName: profile!.fullName,
          phone: profile!.phone,
          preferredLanguage: code,
        );
      } catch (_) {
        // Keep UI language change even if network hiccups
      }
    }
  }

  Future<void> initializeSignedInUser() async {
    if (!isSignedIn) return;
    _initializedForUser = true;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      profile = await auth.fetchProfile();
      if (profile != null && (profile!.preferredLanguage == 'mr' || profile!.preferredLanguage == 'en')) {
        _languageCode = profile!.preferredLanguage;
      }
      // Do NOT query Mandal records until Admin approves this user!
      if (!(profile?.isApproved ?? false)) {
        return;
      }
      final boot = await Future.wait<dynamic>([
        toolsService.fetchSettings(),
        seasonsService.fetchSeasons(),
      ]);
      settings = boot[0];
      seasons = boot[1];
      activeSeason = seasons.isEmpty
          ? null
          : seasons.firstWhere((s) => s.isActive, orElse: () => seasons.first);

      if (activeSeason != null) {
        await _loadSeasonData(activeSeason!.id);
        _subscribeRealtime(activeSeason!.id);
      }
    } catch (e) {
      errorMessage = ErrorFormatter.friendly(e, isEnglish: isEnglish);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfileAndAccess() async {
    _initializedForUser = false;
    await initializeSignedInUser();
  }

  Future<void> refreshAll() async {
    if (!isSignedIn) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final boot = await Future.wait<dynamic>([
        toolsService.fetchSettings(),
        seasonsService.fetchSeasons(),
      ]);
      settings = boot[0];
      seasons = boot[1];
      activeSeason = seasons.isEmpty
          ? null
          : seasons.firstWhere((s) => s.isActive, orElse: () => seasons.first);
      if (activeSeason != null) {
        await _loadSeasonData(activeSeason!.id);
      }
    } catch (e) {
      errorMessage = ErrorFormatter.friendly(e, isEnglish: isEnglish);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshSeasonData() async {
    final sid = activeSeason?.id;
    if (sid == null) return;
    try {
      await _loadSeasonData(sid);
      errorMessage = null;
      notifyListeners();
    } catch (e) {
      errorMessage = ErrorFormatter.friendly(e, isEnglish: isEnglish);
      notifyListeners();
    }
  }

  Future<void> _loadSeasonData(String seasonId) async {
    final results = await Future.wait([
      contributorService.fetchBySeason(seasonId),
      paymentService.fetchPayments(seasonId),
      paymentService.fetchReceipts(seasonId),
      expenseService.fetchBySeason(seasonId),
      toolsService.fetchBudgets(seasonId),
      toolsService.fetchVolunteers(seasonId),
      toolsService.fetchEvents(seasonId),
      toolsService.fetchTasks(seasonId),
      toolsService.fetchInventory(seasonId),
      toolsService.fetchHistory(seasonId),
    ]);
    contributors = results[0] as List<Contributor>;
    payments = results[1] as List<ContributionPayment>;
    receipts = results[2] as List<ReceiptRecord>;
    expenses = results[3] as List<Expense>;
    budgets = results[4] as List<BudgetItem>;
    volunteers = results[5] as List<Volunteer>;
    events = results[6] as List<MandalEvent>;
    tasks = results[7] as List<MandalTask>;
    inventory = results[8] as List<InventoryItem>;
    history = results[9] as List<EntryHistoryItem>;
  }

  void _subscribeRealtime(String seasonId) {
    _realtimeChannel?.unsubscribe();
    final client = Supabase.instance.client;
    _realtimeChannel = client
        .channel('mandal-season-$seasonId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'season_id',
            value: seasonId,
          ),
          callback: (_) => refreshSeasonData(),
        )
        .subscribe();
  }

  void _clearState() {
    _initializedForUser = false;
    _realtimeChannel?.unsubscribe();
    _realtimeChannel = null;
    profile = null;
    seasons = [];
    activeSeason = null;
    contributors = [];
    payments = [];
    receipts = [];
    expenses = [];
    budgets = [];
    volunteers = [];
    events = [];
    tasks = [];
    inventory = [];
    history = [];
    errorMessage = null;
    isLoading = false;
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }
}
