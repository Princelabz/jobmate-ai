import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';

/// Yellow banner shown on every screen that displays sample data.
///
/// Phase 1 has no backend and no live job providers. Sample jobs must
/// never be mistaken for real listings — this banner is the visible
/// guarantee, alongside the "SAMPLE DATA" chip on each job card.
class SampleDataBanner extends StatelessWidget {
  const SampleDataBanner({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              AppConstants.sampleDataLabel,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              compact
                  ? 'Sample listings for preview.'
                  : AppConstants.sampleDataNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
