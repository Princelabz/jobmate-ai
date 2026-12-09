import 'package:material_ui/material_ui.dart';

/// Pill-shaped skill chip.
///
/// Display-only chips (no [onTap] and no [onDeleted]) render as a plain
/// [Chip] so they do not look disabled; interactive chips keep the
/// [FilterChip] behaviour.
class SkillChip extends StatelessWidget {
  const SkillChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.onDeleted,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (onTap == null && onDeleted == null) {
      return Chip(
        label: Text(label),
        labelStyle: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
      );
    }
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onTap == null ? null : (_) => onTap!(),
      onDeleted: onDeleted,
      showCheckmark: false,
      selectedColor: theme.colorScheme.primaryContainer,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: selected
            ? theme.colorScheme.onPrimaryContainer
            : theme.colorScheme.onSurface,
      ),
    );
  }
}
