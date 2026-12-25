import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:credit_dost_student/core/api_client.dart';
import 'package:credit_dost_student/core/app_state.dart';
import 'package:credit_dost_student/core/portal_repository.dart';
import 'package:credit_dost_student/main.dart';
import 'package:credit_dost_student/screens/app_scope.dart';

import 'fake_backend.dart';

/// Taps a bottom-nav item by its label (tab headings use the same words).
Future<void> navTap(WidgetTester tester, String label) async {
  await tester.tap(find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first);
  await tester.pumpAndSettle();
}

/// Scrolls [list] (the top-most scroll view by default) until [target] is inside it, then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder target, {Finder? list}) async {
  final view = list ?? find.byType(Scrollable).first;
  for (var i = 0; i < 30; i++) {
    if (target.evaluate().isNotEmpty) {
      final box = tester.getRect(target);
      final bounds = tester.getRect(view);
      if (bounds.top <= box.top && box.bottom <= bounds.bottom) break;
    }
    await tester.drag(view, const Offset(0, -150));
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
}

/// Walks the app flow against the fake backend on a phone-sized screen. Any overflow or exception
/// fails the test.
void main() {
  testWidgets('onboarding with the backend, class tab, support ticket, case study and sign-out', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    // Same shape as the production base (ends in /api); the fake answers /api/student/... routes.
    final dio = Dio(BaseOptions(baseUrl: 'http://fake.test/api'))..httpClientAdapter = FakeBackend();
    final state = AppState(repo: PortalRepository(ApiClient.withDio(dio)));
    addTearDown(state.dispose); // cancels the one-second clock timer

    await tester.pumpWidget(AppScope(state: state, child: const CreditSaarApp()));
    expect(find.text('Become a Credit Repair Consultant'), findsOneWidget);

    // Welcome -> mock OTP login.
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tester.pump();
    await tester.tap(find.text('Send OTP'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pump();
    await tester.tap(find.text('Verify and continue'));
    await tester.pumpAndSettle();

    // The mobile number has no account in the fake, so the student goes straight to create account.
    expect(find.text('Create your account'), findsOneWidget);

    // Profile step: an empty save shows the validation messages.
    await scrollAndTap(tester, find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(find.text('Please select your state'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Priya Sharma');
    await tester.enterText(find.byType(TextField).at(1), 'priya@example.com');
    await tester.enterText(find.byType(TextField).at(2), FakeBackend.password);
    // Dropdown menus are fiddly to drive in tests, so set the state through its callback.
    tester.widget<DropdownButtonFormField<String>>(find.byType(DropdownButtonFormField<String>).at(0)).onChanged!('Delhi');
    await tester.pump();
    await scrollAndTap(tester, find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(find.text('Please select your state'), findsNothing);
    expect(find.textContaining('error'), findsNothing);

    // Class tab: the course comes from the backend. Two lessons after the demo, one of them locked.
    expect(find.text('Hello, Priya'), findsOneWidget);
    expect(find.text('Unlock all 2 videos'), findsOneWidget);
    expect(find.text('Chapter 1'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chapter 2'), findsOneWidget); // listed as "1. Chapter 2"

    // Pay now goes to the payment tab; the mock checkout unlocks the UI on this device.
    await tester.tap(find.text('Pay now'));
    await tester.pumpAndSettle();
    expect(find.text('Unlock the full course'), findsOneWidget);

    // Support: an empty message is refused inline, a described one becomes a ticket from the backend.
    await navTap(tester, 'Support');
    await scrollAndTap(tester, find.text('Submit ticket'));
    await tester.pump();
    expect(find.text('Please describe your issue'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Test issue from smoke test');
    await scrollAndTap(tester, find.text('Submit ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Open (1)'), findsOneWidget);

    // Open the ticket: its conversation is loaded from GET /tickets/{id}.
    await scrollAndTap(tester, find.textContaining('CD-T-'));
    await tester.pumpAndSettle();
    expect(find.text('Test issue from smoke test'), findsOneWidget);

    // Case study detail (mock content).
    await navTap(tester, 'Case Studies');
    await tester.tap(find.text('Three missed credit card EMIs'));
    await tester.pumpAndSettle();
    expect(find.text('WHAT WAS WRONG'), findsOneWidget); // Eyebrow upper-cases its label
    expect(find.text('Late payment'), findsWidgets);
    await tester.tap(find.text('← Back'));
    await tester.pumpAndSettle();

    // Profile page and log out return to the welcome screen.
    await tester.tap(find.text('PS'));
    await tester.pumpAndSettle();
    expect(find.text('My profile'), findsOneWidget);
    await scrollAndTap(tester, find.text('Log out'), list: find.byType(ListView).last);
    await tester.pumpAndSettle();
    expect(find.text('Become a Credit Repair Consultant'), findsOneWidget);
  });
}
