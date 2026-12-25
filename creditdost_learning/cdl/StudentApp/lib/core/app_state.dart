import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'mock_data.dart';
import 'models.dart';
import 'portal_repository.dart';

/// The screens before the app shell, in order.
enum AppScreen { welcome, login, profile, app }

/// What the OTP step leads to: the home page, the profile form for an existing account with a
/// missing profile, or the create-account form for a new number.
enum OtpStep { home, completeProfile, createAccount }

/// The full course price. The app shows it with GST added.
const kCoursePrice = 5000;
const kGstRate = 0.18;

/// App state. Courses, lessons, profile, case studies, notifications, tickets and languages come
/// from the Go backend through [PortalRepository]. The OTP check and the payment checkout are
/// still mock (the backend has no endpoint for them yet).
class AppState extends ChangeNotifier {
  AppState({required this.repo});

  final PortalRepository repo;

  AppScreen screen = AppScreen.welcome;
  int tab = 0;

  /// Mobile number typed at the OTP step. Used when the profile is saved.
  String otpMobile = '';

  /// True when the OTP step found an existing account, so the profile form skips the password.
  bool existingAccount = false;

  // --- Backend data -------------------------------------------------------------------------
  Profile? me;
  Uint8List? avatar;
  List<CourseCard> catalogue = [];

  /// The course shown on the Class tab: the first one the student is enrolled in, else the first.
  CourseDetail? detail;
  List<(String, String)> languages = [];
  List<CaseStudy> caseStudies = [];
  List<AppNotice> notices = [];
  final Set<int> readNotices = {};
  List<SupportTicket> tickets = [];
  final Map<int, TicketThread> threads = {};
  bool loading = false;
  String? loadError;

  // --- Local state --------------------------------------------------------------------------
  /// Set by the mock checkout. It mirrors the server enrollment, so the UI updates straight away.
  bool mockPaid = false;

  String caseFilter = 'All';
  String ticketFilter = 'All';
  String? openTicket;

  // --- Derived values -----------------------------------------------------------------------
  bool get signedIn => me != null;
  String get name => me?.name ?? '';
  String get firstName => name.trim().isEmpty ? '' : name.trim().split(' ').first;
  String get email => me?.email ?? '';
  String get stateName => me?.state ?? '';
  String get phone => (me?.mobile.isNotEmpty ?? false) ? me!.mobile : otpMobile;
  String get sid => me == null ? '' : 'CS-2026-${me!.id.toString().padLeft(5, '0')}';
  String get langCode => me?.preferredLanguage.isNotEmpty == true ? me!.preferredLanguage : 'en';

  /// Language name for the chips and sheets, looked up from the backend list when loaded.
  String get lang => langChoices.firstWhere((c) => c.$1 == langCode, orElse: () => (langCode, langCode)).$2;

  /// Languages from /languages, or the same list in the app until that has loaded.
  List<(String, String)> get langChoices => languages.isNotEmpty ? languages : kLanguageChoices;

  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();

  /// True when the server says the student is enrolled in the course shown.
  bool get enrolled => detail?.card.enrolled ?? false;

  /// Enrolled on the server, or unlocked by the mock checkout on this device (UI only).
  bool get paid => enrolled || mockPaid;

  List<ModuleItem> get modules => detail?.modules ?? const [];

  /// The free preview shown as the demo card: the first free module, else the first module.
  ModuleItem? get demo {
    if (modules.isEmpty) return null;
    return modules.firstWhere((m) => m.isFreePreview, orElse: () => modules.first);
  }

  /// Every module except the demo, in course order.
  List<ModuleItem> get lessons {
    final d = demo;
    return modules.where((m) => m.id != d?.id).toList();
  }

  int get doneCount => modules.where((m) => m.completed).length;
  int get paidDone => lessons.where((m) => m.completed).length;
  bool get allLessonsDone => lessons.isNotEmpty && paidDone == lessons.length;
  bool get certReady => paid && allLessonsDone;
  int get unread => notices.where((n) => !readNotices.contains(n.id)).length;

  /// Case-study issue filters: "All", then each issue once.
  List<String> get caseIssues => ['All', ...{for (final c in caseStudies) c.issue}];

  int get base => kCoursePrice;
  int get gst => (base * kGstRate).round();
  int get total => base + gst;

  bool isOpenTicket(SupportTicket t) => t.status != 'resolved';

  // --- Navigation ---------------------------------------------------------------------------
  void go(AppScreen s) {
    screen = s;
    notifyListeners();
  }

  void goTab(int i) {
    tab = i;
    notifyListeners();
  }

  // --- Sign-in and profile ------------------------------------------------------------------

  /// Mock OTP step: remembers the number. The WhatsApp OTP send goes here later.
  void sendOtp(String mobile) => otpMobile = mobile;

  /// After the OTP step. A registered student with a complete profile goes to the home page. A
  /// registered student with a missing profile fills it in. A new number creates an account.
  /// The OTP is mocked for now: no code is checked.
  Future<OtpStep> verifyMobile(String mobile) async {
    otpMobile = mobile;
    try {
      final profileComplete = await repo.mobileLogin(mobile);
      me = await repo.me();
      if (profileComplete) {
        screen = AppScreen.app;
        tab = 0;
        notifyListeners();
        await loadHome();
        return OtpStep.home;
      }
      existingAccount = true;
      screen = AppScreen.profile;
      notifyListeners();
      return OtpStep.completeProfile;
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
      me = null;
      existingAccount = false;
      screen = AppScreen.profile;
      notifyListeners();
      return OtpStep.createAccount;
    }
  }

  /// Saves the details for a registered student whose profile was incomplete, then opens the app.
  Future<void> completeExistingProfile({required String name, required String stateName, required String langCode}) async {
    final p = me!;
    me = await repo.updateProfile(
      name: name,
      mobile: p.mobile,
      city: p.city,
      state: stateName,
      preferredLanguage: langCode,
    );
    screen = AppScreen.app;
    tab = 0;
    notifyListeners();
    await loadHome();
  }

  /// Creates the account (or signs in if it already exists), saves the profile and loads the app.
  /// Throws [ApiException] with the server's message when something is rejected.
  Future<void> completeSignUp({
    required String name,
    required String email,
    required String password,
    required String stateName,
    required String langCode,
  }) async {
    try {
      await repo.register(name: name, email: email, password: password);
    } on ApiException catch (e) {
      if (e.statusCode != 409) rethrow; // 409: the account exists, so sign in with it instead
    }
    final profile = await repo.login(email: email, password: password);
    me = await repo.updateProfile(
      name: name,
      mobile: otpMobile.isNotEmpty ? otpMobile : profile.mobile,
      city: profile.city,
      state: stateName,
      preferredLanguage: langCode,
    );
    screen = AppScreen.app;
    tab = 0;
    notifyListeners();
    await loadHome();
  }

  /// Saves the state and language from the profile page.
  Future<void> updateProfile({String? stateName, String? langCode}) async {
    final p = me!;
    me = await repo.updateProfile(
      name: p.name,
      mobile: p.mobile,
      city: p.city,
      state: stateName ?? p.state,
      preferredLanguage: langCode ?? p.preferredLanguage,
    );
    notifyListeners();
  }

  void setLang(String code) {
    updateProfile(langCode: code);
  }

  Future<void> uploadAvatar(List<int> bytes, String filename) async {
    me = await repo.uploadAvatar(bytes, filename);
    final fresh = await repo.avatarBytes();
    avatar = fresh == null ? null : Uint8List.fromList(fresh);
    notifyListeners();
  }

  Future<void> removeAvatar() async {
    me = await repo.deleteAvatar();
    avatar = null;
    notifyListeners();
  }

  /// Loads everything the signed-in app shows. Called after sign-in and on pull to refresh.
  Future<void> loadHome() async {
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      me = await repo.me();
      catalogue = await repo.catalogue();
      final enrolledCourses = catalogue.where((c) => c.enrolled).toList();
      final pick = enrolledCourses.isNotEmpty ? enrolledCourses.first : (catalogue.isEmpty ? null : catalogue.first);
      detail = pick == null ? null : await repo.course(pick.id);
      caseStudies = await repo.caseStudies();
      notices = await repo.notifications();
      tickets = await repo.tickets();
      languages = await repo.languages();
      final fresh = me!.hasAvatar ? await repo.avatarBytes() : null;
      avatar = fresh == null ? null : Uint8List.fromList(fresh);
    } on ApiException catch (e) {
      loadError = e.message;
    }
    loading = false;
    notifyListeners();
  }

  /// Reloads the course after a lesson's progress changed.
  Future<void> refreshCourse() async {
    final id = detail?.card.id;
    if (id != null) {
      detail = await repo.course(id);
      catalogue = await repo.catalogue();
    }
    notifyListeners();
  }

  // --- Lessons ------------------------------------------------------------------------------

  /// Saves watch position and completion for a lesson.
  Future<void> recordProgress(int moduleId, {required int watchedSeconds, required bool completed}) =>
      repo.saveProgress(moduleId, watchedSeconds: watchedSeconds, completed: completed);

  // --- Payment (mock) -----------------------------------------------------------------------

  /// Mock checkout: enrols the student in the course through the server's mock route, then reloads
  /// the course. Throws [ApiException] when the server refuses (for example, mock checkout is off).
  Future<void> mockPay() async {
    final id = detail?.card.id;
    if (id == null) throw ApiException('No course is available to enrol in.');
    await repo.mockEnroll(id);
    mockPaid = true;
    await refreshCourse();
  }

  // --- Notifications ------------------------------------------------------------------------

  void readAll() {
    readNotices.addAll(notices.map((n) => n.id));
    notifyListeners();
  }

  // --- Support ------------------------------------------------------------------------------

  Future<void> loadTickets() async {
    tickets = await repo.tickets();
    notifyListeners();
  }

  Future<void> raiseTicket(String topic, String message) async {
    await repo.raiseTicket(category: topic, subject: topic, body: message);
    ticketFilter = 'All';
    await loadTickets();
  }

  Future<TicketThread> loadThread(int id) async {
    final t = await repo.ticket(id);
    threads[id] = t;
    notifyListeners();
    return t;
  }

  Future<void> replyTicket(int id, String body) async {
    threads[id] = await repo.replyToTicket(id, body);
    await loadTickets();
  }

  // --- Filters ------------------------------------------------------------------------------

  void setCaseFilter(String f) {
    caseFilter = f;
    notifyListeners();
  }

  void setTicketFilter(String f) {
    ticketFilter = f;
    notifyListeners();
  }

  void toggleTicket(int id) {
    openTicket = openTicket == '$id' ? null : '$id';
    notifyListeners();
  }

  // --- Sign-out -----------------------------------------------------------------------------

  Future<void> logout() async {
    try {
      await repo.logout();
    } on ApiException {
      // The token is already forgotten on this device; nothing else to do.
    }
    screen = AppScreen.welcome;
    tab = 0;
    otpMobile = '';
    existingAccount = false;
    me = null;
    avatar = null;
    catalogue = [];
    detail = null;
    languages = [];
    caseStudies = [];
    notices = [];
    readNotices.clear();
    tickets = [];
    threads.clear();
    mockPaid = false;
    caseFilter = 'All';
    ticketFilter = 'All';
    openTicket = null;
    notifyListeners();
  }
}
