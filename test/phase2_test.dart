import 'package:flutter_test/flutter_test.dart';
import 'package:jobmate_ai/core/config/backend_config.dart';
import 'package:jobmate_ai/data/models/user_profile.dart';
import 'package:jobmate_ai/data/repositories/profile_repository.dart';
import 'package:jobmate_ai/data/repositories/resume_repository.dart';
import 'package:jobmate_ai/data/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Phase 2 unit tests: backend config, profile row mapping, friendly
/// auth error text, and resume record mapping. Nothing here touches
/// the network — live Supabase behaviour is verified separately
/// (see docs/PHASE2-REPORT.md).
void main() {
  group('BackendConfig', () {
    test('is unconfigured when .env was never loaded', () {
      // flutter test never calls BackendConfig.load(), so dotenv is
      // uninitialised and the app must report itself unconfigured
      // instead of crashing.
      expect(BackendConfig.isConfigured, isFalse);
      expect(BackendConfig.supabaseUrl, isEmpty);
      expect(BackendConfig.supabasePublishableKey, isEmpty);
    });
  });

  group('Profile row mapping', () {
    const profile = UserProfile(
      name: 'Test User',
      email: 'test@example.com',
      phone: '+91 90000 00000',
      headline: 'Aspiring Data Analyst',
      education: 'B.Sc. Data Science',
      experienceYears: 1,
      skills: ['Python', 'SQL'],
      preferredRoles: ['Data Analyst'],
      preferredLocations: ['Mumbai', 'Remote'],
      salaryExpectationLpa: 5.5,
      workMode: 'Remote',
      employmentType: 'Internship',
      resumeFileName: 'resume.pdf',
    );

    test('profile -> row -> profile round-trips every field', () {
      const userId = '00000000-0000-0000-0000-000000000001';
      final row = ProfileRepository.profileToRow(userId, profile);
      expect(row['id'], userId);
      expect(row['email'], 'test@example.com');
      expect(row['experience_years'], 1);
      expect(row['salary_expectation_lpa'], 5.5);

      final back = ProfileRepository.rowToProfile(
        row,
        fallbackEmail: 'fallback@example.com',
      );
      expect(back.name, profile.name);
      expect(back.email, profile.email);
      expect(back.phone, profile.phone);
      expect(back.headline, profile.headline);
      expect(back.education, profile.education);
      expect(back.experienceYears, profile.experienceYears);
      expect(back.skills, profile.skills);
      expect(back.preferredRoles, profile.preferredRoles);
      expect(back.preferredLocations, profile.preferredLocations);
      expect(back.salaryExpectationLpa, profile.salaryExpectationLpa);
      expect(back.workMode, profile.workMode);
      expect(back.employmentType, profile.employmentType);
      expect(back.resumeFileName, profile.resumeFileName);
    });

    test('missing columns fall back to safe defaults', () {
      final back = ProfileRepository.rowToProfile(
        {'name': 'Only Name'},
        fallbackEmail: 'fallback@example.com',
      );
      expect(back.name, 'Only Name');
      expect(back.email, 'fallback@example.com');
      expect(back.education, '');
      expect(back.experienceYears, 0);
      expect(back.skills, isEmpty);
      expect(back.workMode, 'Hybrid');
      expect(back.employmentType, 'Full-time');
      expect(back.salaryExpectationLpa, 0);
    });
  });

  group('Friendly auth errors', () {
    test('maps the common Supabase messages to plain language', () {
      expect(
        friendlyAuthError(
          const AuthException('Invalid login credentials'),
        ),
        'Incorrect email or password. Please try again.',
      );
      expect(
        friendlyAuthError(
          const AuthException('User already registered'),
        ),
        contains('already exists'),
      );
      expect(
        friendlyAuthError(const AuthException('Email not confirmed')),
        contains('confirm your email'),
      );
      expect(
        friendlyAuthError(
          const AuthException('Password should be at least 6 characters'),
        ),
        'Password must be at least 6 characters.',
      );
      expect(
        friendlyAuthError(
          const AuthException('Failed host lookup: \'example.com\''),
        ),
        contains('internet'),
      );
    });

    test('passes AuthFailure messages through unchanged', () {
      const failure = AuthFailure('Custom message.');
      expect(friendlyAuthError(failure), 'Custom message.');
    });
  });

  group('Resume record mapping', () {
    test('fromRow reads the metadata row', () {
      final record = ResumeRecord.fromRow({
        'id': '00000000-0000-0000-0000-000000000002',
        'storage_path': 'user-1/resume.pdf',
        'file_name': 'resume.pdf',
        'file_size_kb': 128,
        'created_at': '2026-12-07T10:00:00Z',
      });
      expect(record.id, '00000000-0000-0000-0000-000000000002');
      expect(record.storagePath, 'user-1/resume.pdf');
      expect(record.fileName, 'resume.pdf');
      expect(record.fileSizeKb, 128);
      expect(record.createdAt.year, 2026);
    });
  });
}
