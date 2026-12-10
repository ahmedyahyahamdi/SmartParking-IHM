import 'package:flutter/material.dart';

import '../core/localization/localization_extension.dart';
import '../core/localization/parking_localizations.dart';
import '../core/utils/formatters.dart';
import '../models/parking.dart';
import 'preference_badge.dart';
import 'surface_card.dart';

class ParkingCard extends StatelessWidget {
  const ParkingCard({
    super.key,
    required this.parking,
    required this.onTap,
    this.recommended = false,
  });

  final Parking parking;
  final VoidCallback onTap;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    return SurfaceCard(
      onTap: onTap,
      borderColor: recommended
          ? theme.brightness == Brightness.dark
                ? scheme.secondary
                : const Color(0xFF67DE66)
          : null,
      padding: const EdgeInsets.all(12),
      radius: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              parking.imageAsset,
              width: 88,
              height: 118,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (recommended)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        l10n.parkingRecommended,
                        style: TextStyle(
                          color: scheme.onSecondaryContainer,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                Text(
                  localizedParkingName(l10n, parking),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      Icons.directions_walk_rounded,
                      color: scheme.primary,
                      size: 19,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${context.formatDuration(parking.walkingDurationSeconds)} · ${context.formatDistance(parking.walkingDistanceMeters)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      Icons.directions_car_rounded,
                      color: scheme.secondary,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${context.formatDuration(parking.drivingDurationSeconds)} · ${context.formatDistance(parking.drivingDistanceMeters)}${parking.distancesEstimated ? l10n.parkingApproximately : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    PreferenceBadge(
                      label: l10n.parkingEvCount(parking.availableEvSpots),
                      icon: Icons.ev_station_rounded,
                      green: parking.availableEvSpots > 0,
                    ),
                    PreferenceBadge(
                      label: l10n.parkingPmrCount(parking.availablePmrSpots),
                      icon: Icons.accessible_rounded,
                      green: parking.availablePmrSpots > 0,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          SizedBox(
            width: 76,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  context.money(parking.pricePerHour),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  l10n.parkingPerHour,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 17),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    l10n.parkingAvailableSpots(parking.availableSpots),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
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
