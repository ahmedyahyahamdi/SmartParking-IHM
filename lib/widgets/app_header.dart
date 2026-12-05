import 'package:flutter/material.dart';

import '../core/localization/localization_extension.dart';
import '../core/theme/app_colors.dart';
import '../providers/app_state.dart';
import 'smart_parking_logo.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.showLogo = true});

  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final alreadyOnProfile = state.selectedTab == 3;
    final avatarBackground = theme.brightness == Brightness.dark
        ? scheme.primaryContainer
        : ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: Brightness.light,
            primary: AppColors.primary,
            secondary: AppColors.green,
            surface: AppColors.card,
          ).primaryContainer;
    return Row(
      children: [
        if (showLogo) const Expanded(child: SmartParkingLogo(compact: true)),
        if (!showLogo) const Spacer(),
        Tooltip(
          message: context.l10n.navProfile,
          child: Material(
            color: avatarBackground,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                image: DecorationImage(
                  image: AssetImage('assets/images/alex_carter.png'),
                  fit: BoxFit.cover,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                splashColor: scheme.primary.withValues(alpha: .20),
                highlightColor: scheme.primary.withValues(alpha: .12),
                onTap: alreadyOnProfile
                    ? null
                    : () {
                        state.setTab(3);
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
