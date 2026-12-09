import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jobmate_ai/main.dart' as app;

/// End-to-end smoke test: boots the REAL app in a real browser and
/// drives register -> skip onboarding -> home -> job details -> save +
/// apply -> Saved tab -> Applications tab.
///
/// Run with:
///   flutter test integration_test/app_flow_test.dart -d chrome
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('full flow: register, skip onboarding, save + apply a job',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 30));

    // Onboarding (splash auto-advances after 2s).
    expect(find.text('Discover jobs that fit you'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Login + validation.
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Email is required'), findsOneWidget);

    // Register a real local account.
    await tester.tap(find.text('Create one'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'Smoke Test');
    await tester.enterText(fields.at(1), 'smoke@test.com');
    await tester.enterText(fields.at(2), 'secret123');
    await tester.enterText(fields.at(3), 'secret123');
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);

    // Skip profile setup and resume upload -> home.
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    expect(find.text('Upload your resume'), findsOneWidget);
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    expect(find.text('Top matches for you'), findsOneWidget);

    // Open the top job, save it, then apply.
    await tester.tap(find.text('Junior Data Analyst').first);
    await tester.pumpAndSettle();
    expect(find.text('Apply Now'), findsOneWidget);
    await tester.tap(find.byTooltip('Save job'));
    await tester.pump();
    expect(find.text('Job saved'), findsOneWidget);
    await tester.tap(find.text('Apply Now'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tracked — View Applications'), findsOneWidget);

    // Saved tab lists the saved job.
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Junior Data Analyst'), findsWidgets);

    // Applications tab lists the tracked job.
    await tester.tap(find.text('Applications'));
    await tester.pumpAndSettle();
    expect(find.text('Junior Data Analyst'), findsWidgets);
  });
}
