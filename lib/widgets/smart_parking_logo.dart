import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class SmartParkingLogo extends StatelessWidget {
  const SmartParkingLogo({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: compact ? 38 : 46,
        height: compact ? 38 : 46,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryBright, AppColors.primary],
          ),
          borderRadius: BorderRadius.circular(13),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: .22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          'P',
          style: TextStyle(
            color: Colors.white,
            fontSize: compact ? 26 : 32,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Smart ',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Theme.of(context).colorScheme.onSurface
                        : AppColors.primary,
                  ),
                ),
                const TextSpan(
                  text: 'Parking',
                  style: TextStyle(color: AppColors.greenBright),
                ),
              ],
            ),
            maxLines: 1,
            style: TextStyle(
              fontSize: compact ? 22 : 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -.6,
            ),
          ),
        ),
      ),
    ],
  );
}
