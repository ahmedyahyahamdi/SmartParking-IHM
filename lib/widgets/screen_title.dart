import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (subtitle != null) ...[
        Text(
          subtitle!,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 3),
      ],
      Text(
        title,
        style: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.1,
          height: 1.1,
        ),
      ),
      const SizedBox(height: 9),
      Container(
        width: 96,
        height: 5,
        decoration: BoxDecoration(
          color: AppColors.greenBright,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    ],
  );
}
