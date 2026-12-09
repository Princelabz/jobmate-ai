import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/empty_state.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/onboarding_skipped_provider.dart';
import '../../features/applications/application_history_screen.dart';
import '../../features/applications/application_tracker_screen.dart';
import '../../features/applications/auto_apply_settings_screen.dart';
import '../../features/assistant/ai_assistant_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/onboarding_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/reset_password_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/jobs/home_screen.dart';
import '../../features/jobs/job_details_screen.dart';
import '../../features/jobs/job_filters_screen.dart';
import '../../features/jobs/job_search_screen.dart';
import '../../features/jobs/match_explanation_screen.dart';
import '../../features/jobs/saved_jobs_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/profile_setup_screen.dart';
import '../../features/onboarding/resume_analysis_screen.dart';
import '../../features/onboarding/resume_upload_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/shell/app_shell.dart';

/// GoRouter configuration for JOBMATE AI.
///
/// Structure:
/// - Auth flow (no shell): splash → onboarding → login / register /
///   forgot-password → reset-password → profile-setup → resume-upload
///   → resume-analysis.
/// - Main shell (StatefulShellRoute, 5 tabs): Home, Search, Saved,
///   Applications, Profile. Each tab keeps its own navigation stack.
///
/// Phase 2: auth is real Supabase Auth (see auth_provider.dart).
/// Signed-out users are redirected to /login; a password-reset link
/// sends the user to /reset-password while the recovery flag is set.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen(authProvider, (_, __) => refreshNotifier.notify());
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Center(
        child: EmptyState(
          icon: Icons.search_off,
          title: 'Page not found',
          message: 'This page does not exist or has moved.',
          actionLabel: 'Go home',
          onAction: () => context.go('/home'),
        ),
      ),
    ),
    redirect: (context, state) {
      final signedIn = ref.read(isSignedInProvider);
      final location = state.matchedLocation;
      // A password-reset link signs the user in with a recovery
      // session: send them to set a new password before anywhere else.
      if (ref.read(passwordRecoveryProvider) &&
          location != '/reset-password') {
        return '/reset-password';
      }
      const authRoutes = <String>[
        '/splash',
        '/onboarding',
        '/login',
        '/register',
        '/forgot-password',
        '/reset-password',
      ];
      final isAuthRoute = authRoutes.contains(location);
      if (!signedIn && !isAuthRoute) return '/login';
      if (signedIn &&
          (location == '/splash' ||
              location == '/onboarding' ||
              location == '/login' ||
              location == '/register' ||
              location == '/forgot-password')) {
        return '/home';
      }
      final skipped = ref.read(onboardingSkippedProvider);
      final profile = ref.read(authProvider);
      // Only judge completeness once the startup fetch has settled;
      // before that the profile is the auth-metadata stub (empty
      // education/skills) and would misroute a complete profile.
      final profileLoaded =
          ref.read(authProvider.notifier).isInitialLoadDone;
      final profileIncomplete = profileLoaded &&
          profile != null &&
          (profile.education.isEmpty && profile.skills.isEmpty);
      final isShellRoute = location == '/home' ||
          location.startsWith('/home/') ||
          location.startsWith('/search') ||
          location.startsWith('/saved') ||
          location.startsWith('/applications') ||
          location.startsWith('/profile');
      if (signedIn && profileIncomplete && !skipped && isShellRoute) {
        return '/profile-setup';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: '/resume-upload',
        builder: (context, state) => const ResumeUploadScreen(),
      ),
      GoRoute(
        path: '/resume-analysis',
        builder: (context, state) => const ResumeAnalysisScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          // Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  _jobDetailsRoute('/home'),
                  GoRoute(
                    path: 'assistant',
                    builder: (context, state) => const AIAssistantScreen(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    builder: (context, state) =>
                        const NotificationsScreen(),
                  ),
                ],
              ),
            ],
          ),
          // Search
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const JobSearchScreen(),
                routes: [
                  GoRoute(
                    path: 'filters',
                    builder: (context, state) => const JobFiltersScreen(),
                  ),
                  _jobDetailsRoute('/search'),
                ],
              ),
            ],
          ),
          // Saved
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/saved',
                builder: (context, state) => const SavedJobsScreen(),
                routes: [
                  _jobDetailsRoute('/saved'),
                ],
              ),
            ],
          ),
          // Applications
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/applications',
                builder: (context, state) =>
                    const ApplicationTrackerScreen(),
                routes: [
                  GoRoute(
                    path: 'history',
                    builder: (context, state) =>
                        const ApplicationHistoryScreen(),
                  ),
                  GoRoute(
                    path: 'auto-apply',
                    builder: (context, state) =>
                        const AutoApplySettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
          // Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Job details + match explanation, mounted under a tab's base path
/// (e.g. `/home/job/:id` and `/home/job/:id/match`).
GoRoute _jobDetailsRoute(String base) {
  return GoRoute(
    path: 'job/:id',
    builder: (context, state) {
      final id = state.pathParameters['id']!;
      return JobDetailsScreen(jobId: id);
    },
    routes: [
      GoRoute(
        path: 'match',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return MatchExplanationScreen(jobId: id);
        },
      ),
    ],
  );
}

/// Route helpers used by screens (keeps path strings in one place).
abstract final class AppRoutes {
  static String jobDetails(String base, String jobId) => '$base/job/$jobId';
  static String jobMatch(String base, String jobId) =>
      '$base/job/$jobId/match';
}

/// Re-evaluates the router's redirect whenever auth state changes, so a
/// sign-out (or sign-in) immediately moves the user off guarded routes
/// instead of waiting for the next manual navigation.
class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}
