import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/localization/localization_extension.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_header.dart';
import '../../widgets/content_frame.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/surface_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final profile = state.profile;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return SafeArea(
      bottom: false,
      child: ContentFrame(
        child: ListView(
          primary: false,
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.horizontalPadding,
            16,
            AppDimensions.horizontalPadding,
            28,
          ),
          children: [
            const AppHeader(),
            const SizedBox(height: 16),
            SizedBox(
              height: 92,
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ScreenTitle(l10n.profileSettings),
                  ),
                  Positioned(
                    right: -30,
                    top: 0,
                    width: 210,
                    height: 92,
                    child: Image.asset(
                      'assets/illustrations/parking_hero.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SurfaceCard(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 36,
                    backgroundImage: AssetImage(
                      'assets/images/alex_carter.png',
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          profile.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.person_outline_rounded,
                                  color: scheme.onSecondaryContainer,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.premiumMember,
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? scheme.onSecondaryContainer
                                        : scheme.onSurface,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionLabel(l10n.myPreferences),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              radius: 20,
              child: Row(
                children: [
                  SizedBox(
                    width: 145,
                    child: _SettingHeading(
                      icon: Icons.directions_car_rounded,
                      label: l10n.vehicleType,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: VehicleType.values.map((type) {
                        final label = switch (type) {
                          VehicleType.car => l10n.vehicleCar,
                          VehicleType.motorcycle => l10n.vehicleBike,
                          VehicleType.van => l10n.vehicleVan,
                        };
                        final icon = switch (type) {
                          VehicleType.car => Icons.directions_car_rounded,
                          VehicleType.motorcycle => Icons.two_wheeler_rounded,
                          VehicleType.van => Icons.airport_shuttle_rounded,
                        };
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: type == VehicleType.car ? 0 : 4,
                            ),
                            child: _ChoicePill(
                              label: label,
                              icon: icon,
                              compact: true,
                              selected: profile.vehicleType == type,
                              onTap: () => state.updateProfile(
                                profile.copyWith(vehicleType: type),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              radius: 20,
              child: Row(
                children: [
                  SizedBox(
                    width: 145,
                    child: _SettingHeading(
                      icon: Icons.ev_station_rounded,
                      label: l10n.evChargingPreference,
                      green: true,
                      compact: true,
                    ),
                  ),
                  SizedBox(
                    width: 42,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Switch(
                        value: profile.evPreference != EvPreference.never,
                        activeTrackColor: scheme.secondary,
                        onChanged: (value) => state.updateProfile(
                          profile.copyWith(
                            evPreference: value
                                ? EvPreference.ifAvailable
                                : EvPreference.never,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Row(
                      children: EvPreference.values.map((preference) {
                        final label = switch (preference) {
                          EvPreference.always => l10n.preferenceAlways,
                          EvPreference.ifAvailable =>
                            l10n.preferenceIfAvailable,
                          EvPreference.never => l10n.preferenceNever,
                        };
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: preference == EvPreference.always ? 0 : 4,
                            ),
                            child: _ChoicePill(
                              label: label,
                              compact: true,
                              selected: profile.evPreference == preference,
                              selectedGreen: true,
                              onTap: () => state.updateProfile(
                                profile.copyWith(evPreference: preference),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              radius: 20,
              child: Row(
                children: [
                  SizedBox(
                    width: 145,
                    child: _SettingHeading(
                      icon: Icons.accessible_rounded,
                      label: l10n.accessibilityNeeds,
                      compact: true,
                    ),
                  ),
                  SizedBox(
                    width: 42,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Switch(
                        value: profile.accessibilityNeeds,
                        activeTrackColor: scheme.secondary,
                        onChanged: (value) => state.updateProfile(
                          profile.copyWith(accessibilityNeeds: value),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _ChoicePill(
                            label: l10n.accessibilityWheelchair,
                            compact: true,
                            selected: profile.accessibilityNeeds,
                            selectedGreen: true,
                            onTap: () => state.updateProfile(
                              profile.copyWith(accessibilityNeeds: true),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _ChoicePill(
                            label: l10n.accessibilityVisual,
                            compact: true,
                            selected: false,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _ChoicePill(
                            label: l10n.accessibilityHearing,
                            compact: true,
                            selected: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionLabel(l10n.appSettings),
            const SizedBox(height: 8),
            _SettingsTile(
              icon: Icons.notifications_none_rounded,
              title: l10n.notifications,
              subtitle: l10n.notificationsSubtitle,
              trailing: Switch(
                value: profile.notificationsEnabled,
                activeTrackColor: scheme.secondary,
                onChanged: state.setNotificationsEnabled,
              ),
            ),
            const SizedBox(height: 5),
            SurfaceCard(
              padding: const EdgeInsets.all(12),
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SettingHeading(
                    icon: Icons.light_mode_outlined,
                    label: l10n.appearance,
                    green: true,
                    compact: true,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final mode in AppearanceMode.values) ...[
                        if (mode != AppearanceMode.system)
                          const SizedBox(width: 6),
                        Expanded(
                          child: Semantics(
                            selected: profile.appearanceMode == mode,
                            button: true,
                            child: _ChoicePill(
                              key: ValueKey('appearance-${mode.name}'),
                              label: switch (mode) {
                                AppearanceMode.system => l10n.themeSystem,
                                AppearanceMode.light => l10n.themeLight,
                                AppearanceMode.dark => l10n.themeDark,
                              },
                              selected: profile.appearanceMode == mode,
                              onTap: () => state.setAppearanceMode(mode),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            _SettingsTile(
              icon: Icons.eco_outlined,
              title: l10n.batterySavingMode,
              subtitle: state.batterySavingForced
                  ? l10n.batterySavingForced
                  : state.batterySavingActive
                  ? l10n.powerSavingActive
                  : l10n.powerSavingEnable,
              greenIcon: true,
              trailing: Switch(
                key: const Key('batterySavingSwitch'),
                value: state.batterySavingActive,
                activeTrackColor: scheme.secondary,
                onChanged: state.batterySavingForced
                    ? null
                    : state.setBatterySavingMode,
              ),
            ),
            const SizedBox(height: 5),
            _SettingsTile(
              icon: Icons.language_rounded,
              title: l10n.language,
              subtitle: l10n.languageSubtitle,
              trailing: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: state.languageCode,
                  borderRadius: BorderRadius.circular(18),
                  items: [
                    DropdownMenuItem(
                      value: 'fr',
                      child: _LanguageOption(
                        languageCode: 'fr',
                        label: l10n.languageFrench,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'en',
                      child: _LanguageOption(
                        languageCode: 'en',
                        label: l10n.languageEnglish,
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      state.setLanguage(value);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.languageCode, required this.label});

  final String languageCode;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _FlagIcon(languageCode: languageCode),
      const SizedBox(width: 6),
      Text(label),
    ],
  );
}

class _FlagIcon extends StatelessWidget {
  const _FlagIcon({required this.languageCode});

  final String languageCode;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: CustomPaint(
      size: const Size(22, 15),
      painter: _FlagPainter(languageCode),
    ),
  );
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter(this.languageCode);

  final String languageCode;

  @override
  void paint(Canvas canvas, Size size) {
    if (languageCode == 'fr') {
      final third = size.width / 3;
      canvas.drawRect(
        Rect.fromLTWH(0, 0, third, size.height),
        Paint()..color = const Color(0xFF0055A4),
      );
      canvas.drawRect(
        Rect.fromLTWH(third, 0, third, size.height),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH(third * 2, 0, third, size.height),
        Paint()..color = const Color(0xFFEF4135),
      );
      return;
    }

    canvas.drawColor(const Color(0xFF012169), BlendMode.src);
    final firstDiagonal = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height)
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height);
    canvas.drawPath(
      firstDiagonal,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      firstDiagonal,
      Paint()
        ..color = const Color(0xFFC8102E)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height / 2 - 2.5, size.width, 5),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 - 2.5, 0, 5, size.height),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height / 2 - 1.5, size.width, 3),
      Paint()..color = const Color(0xFFC8102E),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 - 1.5, 0, 3, size.height),
      Paint()..color = const Color(0xFFC8102E),
    );
  }

  @override
  bool shouldRepaint(_FlagPainter oldDelegate) =>
      languageCode != oldDelegate.languageCode;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      fontSize: 20,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _SettingHeading extends StatelessWidget {
  const _SettingHeading({
    required this.icon,
    required this.label,
    this.green = false,
    this.compact = false,
  });
  final IconData icon;
  final String label;
  final bool green;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = green
        ? scheme.onSecondaryContainer
        : scheme.onPrimaryContainer;
    return Row(
      children: [
        Container(
          width: compact ? 34 : 42,
          height: compact ? 34 : 42,
          decoration: BoxDecoration(
            color: green ? scheme.secondaryContainer : scheme.primaryContainer,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: foreground),
        ),
        SizedBox(width: compact ? 8 : 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: compact ? 13 : 17,
              height: compact ? 1.05 : null,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    this.icon,
    this.onTap,
    this.selectedGreen = false,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool selectedGreen;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final background = selected
        ? selectedGreen
              ? scheme.secondaryContainer
              : scheme.primary
        : dark
        ? scheme.primaryContainer
        : AppColors.softBlue.withValues(alpha: .65);
    final textColor = selected && !selectedGreen
        ? scheme.onPrimary
        : selectedGreen && dark
        ? scheme.onSecondaryContainer
        : dark
        ? scheme.onPrimaryContainer
        : scheme.onSurface;
    final iconColor = selected && !selectedGreen
        ? scheme.onPrimary
        : selectedGreen
        ? dark
              ? scheme.onSecondaryContainer
              : scheme.secondary
        : dark
        ? scheme.onPrimaryContainer
        : scheme.primary;
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 12,
            vertical: compact ? 7 : 9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Colors.transparent : scheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 15 : 18, color: iconColor),
                SizedBox(width: compact ? 3 : 6),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 11.5 : 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.greenIcon = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final bool greenIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = greenIcon
        ? scheme.onSecondaryContainer
        : scheme.onPrimaryContainer;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      radius: 20,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: greenIcon
                  ? scheme.secondaryContainer
                  : scheme.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: foreground),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 32),
            child: FittedBox(fit: BoxFit.scaleDown, child: trailing),
          ),
        ],
      ),
    );
  }
}
