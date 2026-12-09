import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jobmate_ai/data/models/application.dart';
import 'package:jobmate_ai/data/models/user_profile.dart';
import 'package:jobmate_ai/data/providers/applications_provider.dart';
import 'package:jobmate_ai/data/providers/auth_provider.dart';
import 'package:jobmate_ai/data/providers/auto_apply_provider.dart';
import 'package:jobmate_ai/data/providers/filters_provider.dart';
import 'package:jobmate_ai/data/providers/saved_jobs_provider.dart';
import 'package:jobmate_ai/data/providers/theme_provider.dart';
import 'package:jobmate_ai/data/services/auth_service.dart';
import 'package:jobmate_ai/data/services/local_store.dart';
import 'package:jobmate_ai/data/services/match_service.dart';
import 'package:jobmate_ai/features/auth/login_screen.dart';
import 'package:jobmate_ai/features/jobs/job_details_screen.dart';
import 'package:jobmate_ai/features/jobs/job_filters_screen.dart';
import 'package:jobmate_ai/features/jobs/job_search_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_service.dart';

/// Functionality tests added by the fix pass (2026-11-19).
///
/// These test the behaviours the audit found broken: real auth
/// (register / wrong password / unknown email — against a fake
/// [AuthService] in tests, real Supabase Auth in the app), persistence
/// of saved jobs / tracker / auto-apply / theme across a fresh
/// container, login form validation, search filtering + clear sync,
/// the filters draft (discard on back, apply on "Show Results"), the
/// Apply flow, and computed (not sample) match scores.
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  /// A fresh mock-backed SharedPreferences + overrides for one test.
  Future<SharedPreferences> freshPrefs() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    return prefs;
  }

  List<Override> prefsOverrides(SharedPreferences prefs) =>
      [sharedPreferencesProvider.overrideWithValue(prefs)];

  /// Overrides for auth tests: the fake service plus the prefs store.
  /// One fake instance shared across containers models one backend.
  List<Override> authOverrides(
    SharedPreferences prefs,
    FakeAuthService fake,
  ) => [
        ...prefsOverrides(prefs),
        authServiceProvider.overrideWithValue(fake),
      ];

  group('Auth — fake accounts (Phase 2 contract)', () {
    test('register, wrong password fails, right password signs in',
        () async {
      final prefs = await freshPrefs();
      final fake = FakeAuthService();
      final container =
          ProviderContainer(overrides: authOverrides(prefs, fake));
      addTearDown(container.dispose);
      final auth = container.read(authProvider.notifier);

      await auth.register('Test User', 'test@example.com', 'secret123');
      final created = container.read(authProvider);
      expect(created?.name, 'Test User');
      expect(created?.email, 'test@example.com');
      expect(container.read(authProvider)?.email, 'test@example.com');

      await auth.signOut();
      expect(container.read(authProvider), isNull);

      await expectLater(
        auth.signIn('test@example.com', 'wrongpass'),
        throwsA(isA<AuthFailure>()),
      );
      await expectLater(
        auth.signIn('nobody@example.com', 'secret123'),
        throwsA(isA<AuthFailure>()),
      );

      await auth.signIn('test@example.com', 'secret123');
      expect(container.read(authProvider)?.name, 'Test User');
    });

    test('duplicate registration is rejected', () async {
      final prefs = await freshPrefs();
      final fake = FakeAuthService();
      final container =
          ProviderContainer(overrides: authOverrides(prefs, fake));
      addTearDown(container.dispose);
      final auth = container.read(authProvider.notifier);
      await auth.register('Dup', 'dup@example.com', 'secret123');
      await expectLater(
        auth.register('Dup Again', 'dup@example.com', 'secret123'),
        throwsA(isA<AuthFailure>()),
      );
    });

    test('session survives a fresh container (persistence)', () async {
      final prefs = await freshPrefs();
      final fake = FakeAuthService();
      final overrides = authOverrides(prefs, fake);
      final container1 = ProviderContainer(overrides: overrides);
      addTearDown(container1.dispose);
      await container1.read(authProvider.notifier).register(
            'Persist User',
            'persist@example.com',
            'secret123',
          );
      // Flush the async SharedPreferences writes.
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final container2 = ProviderContainer(overrides: overrides);
      addTearDown(container2.dispose);
      expect(container2.read(authProvider)?.email, 'persist@example.com');
      expect(container2.read(authProvider)?.name, 'Persist User');
    });

    test('email confirmation pending never signs the user in', () async {
      final prefs = await freshPrefs();
      final fake = FakeAuthService(requireEmailConfirmation: true);
      final container =
          ProviderContainer(overrides: authOverrides(prefs, fake));
      addTearDown(container.dispose);
      final auth = container.read(authProvider.notifier);
      await expectLater(
        auth.register('Confirm User', 'confirm@example.com', 'secret123'),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            contains('Check your email'),
          ),
        ),
      );
      expect(container.read(authProvider), isNull);
    });
  });

  group('Persistence across restarts (fresh container, same store)', () {
    test('saved jobs persist', () async {
      final prefs = await freshPrefs();
      final overrides = prefsOverrides(prefs);
      final container1 = ProviderContainer(overrides: overrides);
      addTearDown(container1.dispose);
      expect(container1.read(savedJobsProvider.notifier).toggle('job-001'),
          isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final container2 = ProviderContainer(overrides: overrides);
      addTearDown(container2.dispose);
      expect(container2.read(savedJobsProvider), contains('job-001'));
      expect(container2.read(savedJobsProvider.notifier).isSaved('job-001'),
          isTrue);
    });

    test('tracker add / withdraw / notes persist', () async {
      final prefs = await freshPrefs();
      final overrides = prefsOverrides(prefs);
      final container1 = ProviderContainer(overrides: overrides);
      addTearDown(container1.dispose);
      final tracker = container1.read(applicationsProvider.notifier);
      // job-009 is seeded as app-007; remove it, then re-add via Apply.
      expect(tracker.remove('app-007'), isTrue);
      expect(tracker.addAsReadyToApply('job-009'), isTrue);
      expect(tracker.addAsReadyToApply('job-009'), isFalse,
          reason: 'duplicate add must be rejected');
      final added = container1
          .read(applicationsProvider)
          .firstWhere((a) => a.job.id == 'job-009');
      expect(tracker.updateNotes(added.id, 'Follow up Monday'), isTrue);
      expect(tracker.withdraw('app-001'), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final container2 = ProviderContainer(overrides: overrides);
      addTearDown(container2.dispose);
      final apps = container2.read(applicationsProvider);
      final reAdded =
          apps.firstWhere((a) => a.job.id == 'job-009');
      expect(reAdded.notes, 'Follow up Monday');
      expect(reAdded.status, ApplicationStatus.readyToApply);
      expect(
        apps
            .firstWhere((a) => a.id == 'app-001')
            .status,
        ApplicationStatus.withdrawn,
      );
    });

    test('auto-apply rules and theme persist', () async {
      final prefs = await freshPrefs();
      final overrides = prefsOverrides(prefs);
      final container1 = ProviderContainer(overrides: overrides);
      addTearDown(container1.dispose);
      container1.read(autoApplyProvider.notifier).setEnabled(true);
      container1.read(autoApplyProvider.notifier).setMinScore(85);
      container1
          .read(themeModeProvider.notifier)
          .setMode(ThemeMode.dark);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final container2 = ProviderContainer(overrides: overrides);
      addTearDown(container2.dispose);
      expect(container2.read(autoApplyProvider).enabled, isTrue);
      expect(container2.read(autoApplyProvider).minScore, 85);
      expect(container2.read(themeModeProvider), ThemeMode.dark);
    });
  });

  group('Match scoring is computed from the profile', () {
    test('score uses real profile skills, not the sample score', () {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(FakeAuthService()),
        ],
      );
      addTearDown(container.dispose);
      // No profile → sample score, flagged as such.
      final sample = container.read(jobMatchProvider('job-001'));
      expect(sample.isSampleScore, isTrue);
      expect(sample.score, 92);

      // Profile with exactly Python + SQL.
      container.read(authProvider.notifier).updateProfile(
            const UserProfile(
              name: 'Tester',
              email: 't@example.com',
              skills: ['Python', 'SQL'],
              preferredRoles: ['Data Analyst'],
              preferredLocations: ['Bengaluru'],
              salaryExpectationLpa: 5,
            ),
          );
      final match = container.read(jobMatchProvider('job-001'));
      expect(match.isSampleScore, isFalse);
      // job-001 needs Python, SQL, Pandas, Power BI, Excel:
      // 2/5 skills → 28 pts + 10 role + 10 location + 10 salary = 58.
      expect(match.score, 58);
      expect(match.matchingSkills, ['Python', 'SQL']);
      expect(
        match.missingSkills,
        ['Pandas', 'Power BI', 'Excel'],
      );
      expect(match.reasons.where((r) => r.met).length, 4);
    });
  });

  group('Login validation (widget)', () {
    testWidgets('empty submit shows required errors', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(FakeAuthService()),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('bad email and short password show format errors',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(FakeAuthService()),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'not-an-email',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '123',
      );
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
    });

    testWidgets('unknown email shows an inline auth error',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(FakeAuthService()),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'ghost@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text('No account found for this email. Please register first.'),
        findsWidgets,
        reason: 'inline error text (and the SnackBar) show the message',
      );
    });
  });

  group('Search filtering (widget)', () {
    testWidgets('typing narrows the list and × clears it', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: JobSearchScreen()),
        ),
      );
      await tester.pump();
      expect(find.text('9 jobs found'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'flutter');
      await tester.pump();
      expect(find.text('1 job found'), findsOneWidget);
      expect(find.text('Flutter Developer'), findsOneWidget);
      expect(find.text('Junior Data Analyst'), findsNothing);

      // The × clear icon empties the visible text AND the results.
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();
      expect(find.text('9 jobs found'), findsOneWidget);
      expect(
        (tester.widget(find.byType(TextField)) as TextField)
            .controller
            ?.text,
        '',
      );
    });
  });

  group('Filters draft (widget)', () {
    testWidgets('back discards the draft, Show Results applies it',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final router = GoRouter(
        initialLocation: '/search',
        routes: [
          GoRoute(
            path: '/search',
            builder: (_, __) =>
                const Scaffold(body: Text('search home')),
            routes: [
              GoRoute(
                path: 'filters',
                builder: (_, __) => const JobFiltersScreen(),
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Open filters, toggle Bengaluru, then go back: draft discarded.
      router.push('/search/filters');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bengaluru'));
      await tester.pump();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('search home'), findsOneWidget);
      expect(container.read(filtersProvider).locations, isEmpty);

      // Open again, toggle Bengaluru, tap Show Results: applied.
      router.push('/search/filters');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bengaluru'));
      await tester.pump();
      // The button sits below the fold on the 800x600 test surface.
      await tester.ensureVisible(find.text('Show Results'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show Results'));
      await tester.pumpAndSettle();
      expect(find.text('search home'), findsOneWidget);
      expect(
        container.read(filtersProvider).locations,
        contains('Bengaluru'),
      );
    });
  });

  group('Apply flow (widget)', () {
    testWidgets('Apply Now tracks the job and flips the label',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      // job-009 is seeded as tracked (app-007); untrack it first so
      // the details screen shows "Apply Now".
      container.read(applicationsProvider.notifier).remove('app-007');
      final router = GoRouter(
        initialLocation: '/search/job/job-009',
        routes: [
          GoRoute(
            path: '/search/job/:id',
            builder: (_, state) => JobDetailsScreen(
              jobId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/applications',
            builder: (_, __) =>
                const Scaffold(body: Text('applications')),
          ),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Apply Now'), findsOneWidget);

      await tester.tap(find.text('Apply Now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Tracked — View Applications'), findsOneWidget);
      expect(
        container
            .read(applicationsProvider)
            .any((a) => a.job.id == 'job-009'),
        isTrue,
      );
    });
  });
}
