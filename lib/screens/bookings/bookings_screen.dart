import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/localization/localization_extension.dart';
import '../../core/localization/parking_localizations.dart';
import '../../core/utils/formatters.dart';
import '../../providers/app_state.dart';
import '../../models/reservation.dart';
import '../../widgets/app_header.dart';
import '../../widgets/content_frame.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/surface_card.dart';
import '../navigation/navigation_screen.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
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
            const SizedBox(height: 23),
            ScreenTitle(l10n.myBookings),
            const SizedBox(height: 24),
            if (state.reservations.isEmpty)
              SurfaceCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Column(
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.calendar_month_outlined,
                          color: Theme.of(
                            context,
                          ).colorScheme.onPrimaryContainer,
                          size: 40,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        l10n.noBookingsYet,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        l10n.noBookingsMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: () => state.setTab(0),
                        icon: const Icon(Icons.search_rounded),
                        label: Text(l10n.homeFindParking),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...state.reservations.map((reservation) {
                final parking = state.parkingForReservation(reservation);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SurfaceCard(
                    onTap:
                        reservation.status != ReservationStatus.confirmed ||
                            parking == null
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => NavigationScreen(
                                parking: parking,
                                reservation: reservation,
                              ),
                            ),
                          ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            if (parking != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: Image.asset(
                                  parking.imageAsset,
                                  width: 82,
                                  height: 74,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Container(
                                width: 82,
                                height: 74,
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Icon(
                                  Icons.local_parking_outlined,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimaryContainer,
                                  size: 34,
                                ),
                              ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    localizedParkingNameById(
                                      l10n,
                                      reservation.parkingId,
                                      reservation.parkingName,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    reservation.address,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: reservation.hasArrived
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.primaryContainer
                                          : Theme.of(
                                              context,
                                            ).colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      switch (reservation.status) {
                                        ReservationStatus.confirmed =>
                                          l10n.bookingConfirmedStatus,
                                        ReservationStatus.parked =>
                                          l10n.bookingParkedStatus,
                                        ReservationStatus.cancelled =>
                                          l10n.bookingCancelledStatus,
                                      },
                                      style: TextStyle(
                                        color: reservation.hasArrived
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.onPrimaryContainer
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .onSecondaryContainer,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  if (reservation.status ==
                                      ReservationStatus.confirmed) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      l10n.bookingNotParkedStatus,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (reservation.status ==
                                    ReservationStatus.confirmed &&
                                parking != null)
                              Icon(
                                Icons.chevron_right_rounded,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                          ],
                        ),
                        const SizedBox(height: 13),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _BookingMeta(
                                icon: Icons.calendar_today_outlined,
                                value: context.formatDate(reservation.arrival),
                              ),
                            ),
                            Expanded(
                              child: _BookingMeta(
                                icon: Icons.schedule_rounded,
                                value: context.formatTime(reservation.arrival),
                              ),
                            ),
                            _BookingMeta(
                              icon: Icons.local_parking_rounded,
                              value: reservation.spotNumber,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _BookingMeta extends StatelessWidget {
  const _BookingMeta({required this.icon, required this.value});
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}
