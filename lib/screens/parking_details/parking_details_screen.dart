import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/localization/localization_extension.dart';
import '../../core/localization/parking_localizations.dart';
import '../../core/utils/formatters.dart';
import '../../models/parking.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_bottom_navigation.dart';
import '../../widgets/content_frame.dart';
import '../../widgets/parking_map.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/smart_parking_logo.dart';
import '../../widgets/surface_card.dart';
import '../booking/booking_screen.dart';

class ParkingDetailsScreen extends StatelessWidget {
  const ParkingDetailsScreen({
    super.key,
    required this.parking,
    this.includeSearchDestination = false,
  });

  final Parking parking;
  final bool includeSearchDestination;

  void _goToTab(BuildContext context, int index) {
    AppScope.of(context, listen: false).setTab(index);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ContentFrame(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.horizontalPadding,
              16,
              AppDimensions.horizontalPadding,
              28,
            ),
            children: [
              Row(
                children: [
                  _SquareButton(
                    icon: Icons.arrow_back_rounded,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: SmartParkingLogo(compact: true)),
                  _SquareButton(
                    icon: Icons.bookmark_border_rounded,
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.parkingSavedFavorite)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 90,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ScreenTitle(localizedParkingName(l10n, parking)),
                    ),
                    Positioned(
                      right: -25,
                      top: 0,
                      width: 210,
                      height: 90,
                      child: IgnorePointer(
                        child: Image.asset(
                          'assets/illustrations/parking_hero.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (!AppScope.of(context).batterySavingActive)
                const ParkingMap(height: 140, singleParking: true)
              else
                Text(
                  l10n.mapDisabledPowerSaving,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 12),
              SurfaceCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      color: Theme.of(context).colorScheme.primary,
                      size: 30,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            parking.address,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${localizedParkingCity(l10n, parking.city)}  •  ${localizedOpeningHours(l10n, parking.openingHours)}',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(
                        Icons.navigation_rounded,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.directions_walk_rounded,
                      label: l10n.walkingTime,
                      value:
                          '${context.formatDuration(parking.walkingDurationSeconds)} · ${context.formatDistance(parking.walkingDistanceMeters)}',
                      green: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.directions_car_rounded,
                      label: l10n.drivingTime,
                      value:
                          '${context.formatDuration(parking.drivingDurationSeconds)} · ${context.formatDistance(parking.drivingDistanceMeters)}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.payments_outlined,
                      label: l10n.pricePerHour,
                      value: l10n.pricePerHourValue(
                        context.money(parking.pricePerHour),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.directions_car_rounded,
                      label: l10n.availableEvPmr,
                      value:
                          '${parking.availableSpots} · ${parking.availableEvSpots} · ${parking.availablePmrSpots}',
                      green: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SurfaceCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.amenities,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.15,
                      children: [
                        _Amenity(
                          icon: Icons.ev_station_rounded,
                          label: l10n.amenityEvCharging,
                          enabled: parking.hasEvCharging,
                          green: true,
                        ),
                        _Amenity(
                          icon: Icons.accessible_rounded,
                          label: l10n.amenityAccessibleSpots,
                          enabled: parking.hasAccessibleSpots,
                        ),
                        _Amenity(
                          icon: Icons.videocam_rounded,
                          label: l10n.amenitySecurity,
                          enabled: parking.hasCctv,
                        ),
                        _Amenity(
                          icon: Icons.garage_rounded,
                          label: l10n.amenityCoveredParking,
                          enabled: parking.isCovered,
                          green: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                key: const Key('reserveNowButton'),
                label: l10n.reserveNow,
                icon: Icons.calendar_month_outlined,
                onPressed: parking.availableSpots == 0
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BookingScreen(
                            parking: parking,
                            includeSearchDestination: includeSearchDestination,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: 0,
        onTap: (index) => _goToTab(context, index),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .07),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: scheme.onSurface),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.green = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool green;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(10),
      radius: 20,
      child: Row(
        children: [
          Icon(
            icon,
            color: green ? scheme.secondary : scheme.primary,
            size: 26,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 2,
                  style: TextStyle(
                    color: green ? scheme.secondary : null,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Amenity extends StatelessWidget {
  const _Amenity({
    required this.icon,
    required this.label,
    required this.enabled,
    this.green = false,
  });
  final IconData icon;
  final String label;
  final bool enabled;
  final bool green;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : .35,
    child: Container(
      decoration: BoxDecoration(
        color: green
            ? Theme.of(context).colorScheme.secondaryContainer
            : Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: green
                ? Theme.of(context).colorScheme.onSecondaryContainer
                : Theme.of(context).colorScheme.onPrimaryContainer,
            size: 27,
          ),
          const SizedBox(height: 3),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  height: 1.05,
                  color: green
                      ? Theme.of(context).colorScheme.onSecondaryContainer
                      : Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
