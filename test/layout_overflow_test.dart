import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jobmate_ai/app.dart';
import 'package:jobmate_ai/core/widgets/skill_chip.dart';
import 'package:jobmate_ai/data/providers/auth_provider.dart';
import 'package:jobmate_ai/data/services/auth_service.dart';
import 'package:jobmate_ai/data/services/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_service.dart';

/// Regression tests for the two mobile layout overflows spotted
/// 8 Dec 2026 (Phase 2 close-out) and the profile-page display gaps:
/// - Login screen "Don't have an account? Create one" row overflowed
///   horizontally at 390px wide (fixed with a wrapping layout).
/// - Resume upload screen overflowed by 4px at viewport heights of
///   600px or less (fixed with a scrollable layout).
/// - Profile page did not show saved preferred roles, preferred
///   locations or the uploaded resume file name (fixed by adding
///   Preferred roles / Preferred locations rows; the file name was
///   already rendered in the completion card once stored).
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> pumpAppAt(
    WidgetTester tester,
    FakeAuthService fake,
    Size size,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final scope = ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authServiceProvider.overrideWithValue(fake),
      ],
      child: const MyApp(),
    );
    await tester.pumpWidget(scope);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  Future<void> registerFreshAccount(WidgetTester tester) async {
    expect(find.text('Discover jobs that fit you'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('Create one'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Test Fresh',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'fresh@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'secret123',
    );
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Fills profile setup with one skill, one role and one location,
  /// saves, and lands on the resume upload screen.
  Future<void> completeProfileSetup(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Test Fresh',
    );
    await tester.enterText(
      find.widgetWithText(
          TextFormField, 'Headline (e.g. Aspiring Data Analyst)'),
      'Aspiring Data Analyst',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Education (e.g. B.Sc. Data Science)'),
      'B.Sc. Data Science',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Experience (years)'),
      '0',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Expected salary (₹ LPA)'),
      '4',
    );
    await tapVisible(tester, find.widgetWithText(SkillChip, 'Python'));
    await tapVisible(
        tester, find.widgetWithText(SkillChip, 'Data Analyst'));
    await tapVisible(tester, find.widgetWithText(SkillChip, 'Mumbai'));
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('Upload your resume'), findsOneWidget);
  }

  testWidgets('login screen: no overflow at 390px wide', (tester) async {
    final fake = FakeAuthService();
    await pumpAppAt(tester, fake, const Size(390, 844));
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text("Don't have an account?"), findsOneWidget);
    expect(find.text('Create one'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login screen: no overflow at 390x600 short screen',
      (tester) async {
    final fake = FakeAuthService();
    await pumpAppAt(tester, fake, const Size(390, 600));
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('resume upload screen: no overflow at 800x600',
      (tester) async {
    final fake = FakeAuthService();
    await pumpAppAt(tester, fake, const Size(800, 600));
    await registerFreshAccount(tester);
    await completeProfileSetup(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('resume upload screen: no overflow at 390x600',
      (tester) async {
    final fake = FakeAuthService();
    await pumpAppAt(tester, fake, const Size(390, 600));
    await registerFreshAccount(tester);
    await completeProfileSetup(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'profile screen: shows preferred roles, locations and resume file',
      (tester) async {
    final fake = FakeAuthService();
    await pumpAppAt(tester, fake, const Size(390, 844));
    await registerFreshAccount(tester);
    await completeProfileSetup(tester);

    // Simulate a previously uploaded resume (file name stored on the
    // profile, as fetchProfile loads it from the database).
    final element = tester.element(find.text('Upload your resume'));
    ProviderScope.containerOf(element)
        .read(authProvider.notifier)
        .setResumeFileName('test-resume.pdf');
    await tester.pumpAndSettle();

    // Skip resume upload, open the Profile tab.
    await tapVisible(tester, find.text('Skip for now'));
    await tapVisible(tester, find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Preferred roles'), findsOneWidget);
    expect(find.text('Data Analyst'), findsWidgets);
    expect(find.text('Preferred locations'), findsOneWidget);
    expect(find.text('Mumbai'), findsWidgets);
    expect(find.textContaining('test-resume.pdf'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
