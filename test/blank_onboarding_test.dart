import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jobmate_ai/app.dart';
import 'package:jobmate_ai/core/widgets/skill_chip.dart';
import 'package:jobmate_ai/data/services/auth_service.dart';
import 'package:jobmate_ai/data/services/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_service.dart';

/// Regression tests for the blank-start rule (Prince, 8 Dec 2026):
/// a fresh account must start completely BLANK with placeholder/hint
/// text only — never pre-filled with demo/sample persona details.
/// Demo data is only allowed behind the explicit demo entry point.
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<ProviderScope> pumpFreshApp(
    WidgetTester tester,
    FakeAuthService fake,
  ) async {
    // Tall viewport: the resume-upload screen's fixed Column overflows
    // by 4px at the default 800x600 test surface (a pre-existing
    // short-screen layout nit, not the blank-start bug). Width stays
    // at the default 800: at 390px wide the login screen's
    // "Don't have an account? Create one" row overflows horizontally
    // (another pre-existing narrow-screen nit).
    tester.view.physicalSize = const Size(800, 1200);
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
    // Splash auto-navigates after 2s.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    return scope;
  }

  Future<void> registerFreshAccount(
    WidgetTester tester, {
    String name = 'Test Fresh',
    String email = 'fresh@example.com',
  }) async {
    // Onboarding -> login.
    expect(find.text('Discover jobs that fit you'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // Login -> register.
    await tester.tap(find.text('Create one'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);

    // Fill the register form and submit.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      name,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      email,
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

    // A fresh account lands on profile setup (step 1).
    expect(find.text('Set up your profile'), findsOneWidget);
  }

  String fieldText(WidgetTester tester, String label) {
    final field =
        tester.widget<TextFormField>(find.widgetWithText(TextFormField, label));
    return field.controller?.text ?? '';
  }

  /// Scrolls a possibly below-the-fold widget into view before tapping
  /// it (the setup form lives in a SingleChildScrollView).
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('fresh account: profile setup starts blank',
      (tester) async {
    final fake = FakeAuthService();
    await pumpFreshApp(tester, fake);
    await registerFreshAccount(tester);

    // Every text field is empty — placeholders/hints only.
    expect(fieldText(tester, 'Full name'), isEmpty);
    expect(fieldText(tester, 'Headline (e.g. Aspiring Data Analyst)'),
        isEmpty);
    expect(fieldText(tester, 'Phone'), isEmpty);
    expect(fieldText(tester, 'Education (e.g. B.Sc. Data Science)'),
        isEmpty);
    expect(fieldText(tester, 'Experience (years)'), isEmpty);
    expect(fieldText(tester, 'Expected salary (₹ LPA)'), isEmpty);

    // No skill / role / location chip is pre-selected.
    expect(
      find.byWidgetPredicate(
        (w) => w is SkillChip && w.selected,
      ),
      findsNothing,
    );

    // No demo/sample persona detail anywhere on the screen.
    expect(find.text('Prince Kushwaha'), findsNothing);
    expect(find.text('prince.kushwaha@example.com'), findsNothing);
    expect(find.text('B.Sc. Data Science, 2023 – 2027'), findsNothing);
    expect(find.text('Data Science fresher — Python, SQL & visualisation'),
        findsNothing);
    expect(find.text('Alex Sharma'), findsNothing);
  });

  testWidgets('fresh account: profile screen shows own empty data',
      (tester) async {
    final fake = FakeAuthService();
    await pumpFreshApp(tester, fake);
    await registerFreshAccount(tester);

    // Skip setup, skip resume upload, land on home.
    await tapVisible(tester, find.text('Skip for now'));
    expect(find.text('Upload your resume'), findsOneWidget);
    await tapVisible(tester, find.text('Skip for now'));

    // Open the Profile tab.
    await tapVisible(tester, find.text('Profile'));
    expect(find.text('Profile'), findsWidgets);

    // The user's own name (typed at registration) — not the demo
    // persona — and empty sections, not demo details.
    expect(find.text('Test Fresh'), findsWidgets);
    expect(find.text('Prince Kushwaha'), findsNothing);
    expect(find.text('No skills added yet.'), findsOneWidget);
    expect(find.text('B.Sc. Data Science — KES Shroff College'),
        findsNothing);
  });

  testWidgets('saved profile: setup opens in edit mode pre-filled',
      (tester) async {
    final fake = FakeAuthService();
    await pumpFreshApp(tester, fake);
    await registerFreshAccount(tester);

    // Fill the form once and save: this is the user's own data now.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Test Fresh',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Headline (e.g. Aspiring Data Analyst)'),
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

    // Back to setup: edit mode must pre-fill the SAVED profile.
    final context = tester.element(find.text('Upload your resume'));
    GoRouter.of(context).go('/profile-setup');
    await tester.pumpAndSettle();
    expect(find.text('Edit your profile'), findsOneWidget);
    expect(fieldText(tester, 'Full name'), 'Test Fresh');
    expect(fieldText(tester, 'Education (e.g. B.Sc. Data Science)'),
        'B.Sc. Data Science');
    expect(
      find.byWidgetPredicate(
        (w) => w is SkillChip && w.selected && w.label == 'Python',
      ),
      findsOneWidget,
    );
  });
}

/// Regression tests end here.
