import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

enum SmartDialogActionStyle { primary, secondary, text }

class SmartDialogAction<T> {
  const SmartDialogAction({
    required this.value,
    required this.label,
    required this.style,
    this.icon,
    this.key,
  });

  final T value;
  final String label;
  final SmartDialogActionStyle style;
  final IconData? icon;
  final Key? key;
}

class SmartActionDialog<T> extends StatelessWidget {
  const SmartActionDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    this.highlight,
    this.iconColor,
    this.iconBackgroundColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<SmartDialogAction<T>> actions;
  final String? highlight;
  final Color? iconColor;
  final Color? iconBackgroundColor;

  static Future<T?> show<T>({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String message,
    required List<SmartDialogAction<T>> actions,
    String? highlight,
    Color? iconColor,
    Color? iconBackgroundColor,
    Key? key,
  }) => showDialog<T>(
    context: context,
    builder: (context) => SmartActionDialog<T>(
      key: key,
      icon: icon,
      title: title,
      message: message,
      actions: actions,
      highlight: highlight,
      iconColor: iconColor,
      iconBackgroundColor: iconBackgroundColor,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: dark ? scheme.outline : AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? .34 : .16),
              blurRadius: 34,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: iconBackgroundColor ?? scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: iconColor ?? scheme.onPrimaryContainer,
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            if (highlight != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  highlight!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.onSecondaryContainer,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 15.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            for (var index = 0; index < actions.length; index++) ...[
              _DialogActionButton<T>(action: actions[index]),
              if (index != actions.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _DialogActionButton<T> extends StatelessWidget {
  const _DialogActionButton({required this.action});

  final SmartDialogAction<T> action;

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop(action.value);
    final scheme = Theme.of(context).colorScheme;
    final icon = action.icon == null ? null : Icon(action.icon, size: 21);

    return switch (action.style) {
      SmartDialogActionStyle.primary => SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton.icon(
          key: action.key,
          onPressed: close,
          icon: icon ?? const SizedBox.shrink(),
          label: Text(action.label),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      SmartDialogActionStyle.secondary => SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton.icon(
          key: action.key,
          onPressed: close,
          icon: icon ?? const SizedBox.shrink(),
          label: Text(action.label),
          style: OutlinedButton.styleFrom(
            foregroundColor: scheme.secondary,
            side: BorderSide(color: scheme.secondary, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      SmartDialogActionStyle.text => SizedBox(
        width: double.infinity,
        height: 44,
        child: TextButton(
          key: action.key,
          onPressed: close,
          child: Text(
            action.label,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ),
      ),
    };
  }
}
