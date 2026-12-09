import '../models/job.dart';

/// Phase 1 sample jobs.
///
/// These are SAMPLE listings for preview only. They are not real jobs, are
/// not fetched from any provider, and must never be presented as real.
/// Every screen that shows them carries the SAMPLE DATA banner (see
/// [SampleDataBanner]). Real listings arrive in Phase 4 via the modular
/// Adzuna / Jooble provider system.
const List<Job> sampleJobs = [
  Job(
    id: 'job-001',
    title: 'Junior Data Analyst',
    company: 'DataBridge Analytics',
    location: 'Bengaluru',
    salaryMinLpa: 4.5,
    salaryMaxLpa: 6.5,
    type: 'Full-time',
    mode: 'Hybrid',
    postedDaysAgo: 1,
    skills: ['Python', 'SQL', 'Pandas', 'Power BI', 'Excel'],
    matchScore: 92,
    matchingSkills: ['Python', 'SQL', 'Pandas', 'Power BI', 'Excel'],
    missingSkills: [],
    description:
        'Join our analytics team to clean, explore and visualise business '
        'data. You will build dashboards in Power BI, write SQL queries '
        'against our warehouse, and present weekly insights to stakeholders. '
        'Ideal for a fresher with strong Python and Pandas fundamentals.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-002',
    title: 'Flutter Developer',
    company: 'CloudNine Technologies',
    location: 'Mumbai',
    salaryMinLpa: 5,
    salaryMaxLpa: 8,
    type: 'Full-time',
    mode: 'Onsite',
    postedDaysAgo: 2,
    skills: ['Flutter', 'Dart', 'Firebase', 'REST APIs', 'Git'],
    matchScore: 64,
    matchingSkills: ['Git'],
    missingSkills: ['Flutter', 'Dart', 'Firebase', 'REST APIs'],
    description:
        'Build and ship cross-platform mobile apps with Flutter. You will '
        'work on our customer app used by 200k+ users, implement new '
        'features from Figma designs, and write widget tests. Prior Flutter '
        'project work is a plus.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-003',
    title: 'Software Engineer (Fresher)',
    company: 'NovaPay',
    location: 'Pune',
    salaryMinLpa: 6,
    salaryMaxLpa: 9,
    type: 'Full-time',
    mode: 'Hybrid',
    postedDaysAgo: 0,
    skills: ['Python', 'Java', 'DSA', 'SQL', 'Git'],
    matchScore: 78,
    matchingSkills: ['Python', 'SQL', 'Git'],
    missingSkills: ['Java', 'DSA'],
    description:
        'Our fresher engineering programme rotates you across backend '
        'services, data pipelines and internal tools. Strong CS '
        'fundamentals, clean code habits and a willingness to learn are '
        'more important than prior work experience.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-004',
    title: 'Business Analyst',
    company: 'RetailIQ',
    location: 'Delhi NCR',
    salaryMinLpa: 4,
    salaryMaxLpa: 6,
    type: 'Full-time',
    mode: 'Onsite',
    postedDaysAgo: 3,
    skills: ['SQL', 'Excel', 'Power BI', 'Communication', 'Stakeholder Mgmt'],
    matchScore: 85,
    matchingSkills: ['SQL', 'Excel', 'Power BI'],
    missingSkills: ['Communication', 'Stakeholder Mgmt'],
    description:
        'Translate business questions into data answers. You will gather '
        'requirements from category managers, build Excel and Power BI '
        'reports, and track KPIs for our retail operations across 40 '
        'stores.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-005',
    title: 'QA Engineer',
    company: 'HealthPlus Systems',
    location: 'Hyderabad',
    salaryMinLpa: 3.5,
    salaryMaxLpa: 5.5,
    type: 'Full-time',
    mode: 'Remote',
    postedDaysAgo: 5,
    skills: ['Manual Testing', 'Selenium', 'SQL', 'Jira', 'API Testing'],
    matchScore: 58,
    matchingSkills: ['SQL'],
    missingSkills: ['Selenium', 'Manual Testing', 'Jira', 'API Testing'],
    description:
        'Own quality for our health-tech platform. Write test cases, run '
        'regression suites, log defects in Jira and work with developers '
        'to ship reliable releases every two weeks.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-006',
    title: 'Product Analyst',
    company: 'TravelNest',
    location: 'Remote',
    salaryMinLpa: 6,
    salaryMaxLpa: 10,
    type: 'Full-time',
    mode: 'Remote',
    postedDaysAgo: 1,
    skills: ['SQL', 'Python', 'A/B Testing', 'Mixpanel', 'Excel'],
    matchScore: 81,
    matchingSkills: ['SQL', 'Python', 'Excel'],
    missingSkills: ['A/B Testing', 'Mixpanel'],
    description:
        'Measure what our travellers love. You will design A/B tests, '
        'analyse funnels in Mixpanel, and partner with product managers '
        'to decide what ships next. Fully remote, async-first team.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-007',
    title: 'Data Science Intern',
    company: 'EduSpark',
    location: 'Bengaluru',
    salaryMinLpa: 1.8,
    salaryMaxLpa: 2.4,
    type: 'Internship',
    mode: 'Hybrid',
    postedDaysAgo: 4,
    isMonthlyStipend: true,
    skills: ['Python', 'Pandas', 'Scikit-learn', 'Statistics', 'SQL'],
    matchScore: 88,
    matchingSkills: ['Python', 'Pandas', 'SQL'],
    missingSkills: ['Scikit-learn', 'Statistics'],
    description:
        'Six-month internship on our learning-analytics team. Build '
        'student-performance models, explore engagement data and present '
        'findings to mentors. Stipend ₹15,000–₹20,000/month with a '
        'pre-placement offer for strong performers.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-008',
    title: 'Backend Developer (Python)',
    company: 'LogiTrack',
    location: 'Singapore',
    salaryMinLpa: 18,
    salaryMaxLpa: 26,
    type: 'Full-time',
    mode: 'Onsite',
    postedDaysAgo: 2,
    skills: ['Python', 'FastAPI', 'PostgreSQL', 'Redis', 'Docker'],
    matchScore: 55,
    matchingSkills: ['Python'],
    missingSkills: ['FastAPI', 'PostgreSQL', 'Redis', 'Docker'],
    description:
        'Build the APIs that power real-time fleet tracking across South '
        'East Asia. You will work with FastAPI, PostgreSQL and Redis, and '
        'learn production systems from senior engineers. Relocation support '
        'provided.',
    provider: 'Sample data',
  ),
  Job(
    id: 'job-009',
    title: 'Data Analyst (Fresher)',
    company: 'GreenEnergy Labs',
    location: 'Mumbai',
    salaryMinLpa: 3.5,
    salaryMaxLpa: 5,
    type: 'Full-time',
    mode: 'Hybrid',
    postedDaysAgo: 6,
    skills: ['Excel', 'SQL', 'Power BI', 'Python', 'Reporting'],
    matchScore: 90,
    matchingSkills: ['Excel', 'SQL', 'Power BI', 'Python'],
    missingSkills: ['Reporting'],
    description:
        'Help India go solar, one dashboard at a time. Track installation '
        'performance, build monthly reports for investors and automate '
        'manual Excel workflows with Python. Great first role for a data '
        'fresher who likes real-world impact.',
    provider: 'Sample data',
  ),
];
