import 'package:material_ui/material_ui.dart';

/// Primary filled button used across the app.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    if (isLoading) {
      return FilledButton.icon(
        onPressed: null,
        icon: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        ),
        label: Text(label),
      );
    }
    if (icon != null) {
      return FilledButton.icon(
        onPressed: effectiveOnPressed,
        icon: Icon(icon, size: 20),
        label: Text(label),
      );
    }
    return FilledButton(
      onPressed: effectiveOnPressed,
      child: Text(label),
    );
  }
}
