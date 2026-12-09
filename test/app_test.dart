import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jobmate_ai/app.dart';
import 'package:jobmate_ai/core/widgets/job_card.dart';
import 'package:jobmate_ai/data/models/job.dart';
import 'package:jobmate_ai/data/providers/filters_provider.dart';
import 'package:jobmate_ai/data/providers/jobs_provider.dart';
import 'package:jobmate_ai/data/providers/saved_jobs_provider.dart';
import 'package:jobmate_ai/features/jobs/home_screen.dart';

void main() {
  // google_fonts must not fetch from the network in tests.
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Sample data', () {
    test('loads 9 sample jobs', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final jobs = container.read(jobsProvider);
      expect(jobs.length, 9);
      expect(jobs.map((j) => j.id).toSet().length, 9);
      expect(jobs.every((j) => j.isSample), isTrue);
    });

    test('every sample job has a transparent match score', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      for (final Job job in container.read(jobsProvider)) {
        expect(job.matchScore, inInclusiveRange(0, 100));
        expect(
          job.matchingSkills.length + job.missingSkills.length,
          job.skills.length,
        );
      }
    });
  });

  group('Saved jobs', () {
    test('toggle saves and unsaves', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(savedJobsProvider.notifier);
      expect(notifier.toggle('job-001'), isTrue);
      expect(container.read(savedJobsProvider), contains('job-001'));
      expect(notifier.toggle('job-001'), isFalse);
      expect(container.read(savedJobsProvider), isNot(contains('job-001')));
    });
  });

  group('Search and filters', () {
    test('query narrows the list', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(filtersProvider.notifier).setQuery('data analyst');
      final results = container.read(filteredJobsProvider);
      expect(results, isNotEmpty);
      for (final job in results) {
        final haystack =
            '${job.title} ${job.company} ${job.location} ${job.skills.join(' ')}'
                .toLowerCase();
        expect(haystack, contains('data analyst'));
      }
    });

    test('minimum match score filters the list', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(filtersProvider.notifier).setMinMatchScore(90);
      final results = container.read(filteredJobsProvider);
      expect(results, isNotEmpty);
      expect(results.every((job) => job.matchScore >= 90), isTrue);
    });

    test('clear resets all filters', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(filtersProvider.notifier);
      notifier.setQuery('flutter');
      notifier.setMinMatchScore(80);
      notifier.clear();
      expect(container.read(filteredJobsProvider).length, 9);
    });
  });

  group('Widgets', () {
    testWidgets('app boots and shows the splash screen', (tester) async {
      await tester.pumpWidget(const ProviderScope(child: MyApp()));
      expect(find.text('JOBMATE AI'), findsOneWidget);
      // Splash auto-navigates after 2s.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Discover jobs that fit you'), findsOneWidget);
    });

    testWidgets('home screen renders sample jobs', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Top matches for you'), findsOneWidget);
      expect(find.text('Junior Data Analyst'), findsWidgets);
      expect(find.text('SAMPLE DATA'), findsWidgets);
    });

    testWidgets('job card bookmark toggles saved state', (tester) async {
      const job = Job(
        id: 'job-001',
        title: 'Junior Data Analyst',
        company: 'DataBridge Analytics',
        location: 'Bengaluru',
        salaryMinLpa: 4.5,
        salaryMaxLpa: 6.5,
        type: 'Full-time',
        mode: 'Hybrid',
        postedDaysAgo: 1,
        skills: ['Python', 'SQL'],
        matchScore: 92,
        matchingSkills: ['Python', 'SQL'],
        missingSkills: [],
        description: 'Sample job.',
        provider: 'Sample data',
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: JobCard(job: job, onTap: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Junior Data Analyst'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.bookmark_border));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.bookmark), findsOneWidget);
    });
  });
}
