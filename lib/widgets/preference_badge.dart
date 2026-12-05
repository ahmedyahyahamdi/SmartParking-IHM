import 'package:flutter/material.dart';

class PreferenceBadge extends StatelessWidget {
  const PreferenceBadge({
    super.key,
    required this.label,
    required this.icon,
    this.green = false,
  });

  final String label;
  final IconData icon;
  final bool green;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final iconColor = green ? scheme.secondary : scheme.primary;
    final textColor = theme.brightness == Brightness.dark
        ? green
              ? scheme.onSecondaryContainer
              : scheme.onPrimaryContainer
        : scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: green ? scheme.secondaryContainer : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 19, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
