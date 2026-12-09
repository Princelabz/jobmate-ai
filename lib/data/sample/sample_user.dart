import '../models/user_profile.dart';

/// Sample user for Phase 1.
///
/// Demo persona using Prince Kushwaha's name at his request (2026-12-08).
/// The email and phone here are dummy values (example.com / 98765 43210),
/// NOT his real contact details. Real profile data is collected in
/// onboarding (Phase 1) / Supabase (Phase 2).
const UserProfile sampleUser = UserProfile(
  name: 'Prince Kushwaha',
  email: 'prince.kushwaha@example.com',
  phone: '+91 98765 43210',
  education: 'B.Sc. Data Science, 2023 – 2027',
  experienceYears: 0,
  skills: ['Python', 'SQL', 'Pandas', 'Power BI', 'Excel'],
  preferredRoles: ['Data Analyst', 'Business Analyst', 'Data Science Intern'],
  preferredLocations: ['Bengaluru', 'Mumbai', 'Remote'],
  salaryExpectationLpa: 5,
  workMode: 'Hybrid',
  employmentType: 'Full-time',
  headline: 'Data Science fresher — Python, SQL & visualisation',
);
