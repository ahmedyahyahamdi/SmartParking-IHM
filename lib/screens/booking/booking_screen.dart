import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/localization/localization_extension.dart';
import '../../core/localization/parking_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/parking.dart';
import '../../models/reservation.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_bottom_navigation.dart';
import '../../widgets/content_frame.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/surface_card.dart';
import '../navigation/navigation_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.parking,
    this.includeSearchDestination = false,
  });

  final Parking parking;
  final bool includeSearchDestination;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late DateTime _arrival;
  int _duration = 3;
  Reservation? _reservation;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _arrival = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10);
  }

  Future<void> _pickArrival() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_arrival),
    );
    if (time == null || !mounted) return;
    setState(() {
      _arrival = DateTime(
        _arrival.year,
        _arrival.month,
        _arrival.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _confirm() async {
    if (_submitting || _reservation != null) return;
    setState(() => _submitting = true);
    try {
      final reservation = await AppScope.of(context, listen: false)
          .confirmReservation(
            parking: widget.parking,
            arrival: _arrival,
            durationHours: _duration,
            includeSearchDestination: widget.includeSearchDestination,
          );
      if (mounted) setState(() => _reservation = reservation);
    } on StateError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.noCompatibleSpotError)),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _goToTab(int index) {
    AppScope.of(context, listen: false).setTab(index);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final currentReservation = _reservation == null
        ? null
        : state.reservations
                  .where((item) => item.id == _reservation!.id)
                  .firstOrNull ??
              _reservation;
    final confirmed = currentReservation != null;
    final total = widget.parking.pricePerHour * _duration;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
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
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        confirmed
                            ? l10n.bookingConfirmedTitle
                            : l10n.confirmBookingTitle,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 145,
                child: Image.asset(
                  'assets/illustrations/booking_success.png',
                  fit: BoxFit.contain,
                ),
              ),
              Text(
                confirmed ? l10n.bookingConfirmedHeading : l10n.reviewBooking,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.8,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                confirmed
                    ? l10n.parkingSpotReserved
                    : l10n.chooseArrivalDuration,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 13),
              SurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'P',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 27,
                            ),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                localizedParkingName(l10n, widget.parking),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 19,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.parking.address,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 7),
                    _BookingRow(
                      icon: Icons.calendar_month_outlined,
                      label: l10n.date,
                      value: context.formatDate(_arrival),
                    ),
                    _BookingRow(
                      icon: Icons.schedule_rounded,
                      label: l10n.arrivalTime,
                      value: context.formatTime(_arrival),
                      onTap: confirmed ? null : _pickArrival,
                    ),
                    _BookingRow(
                      icon: Icons.hourglass_bottom_rounded,
                      label: l10n.estimatedDuration,
                      trailing: confirmed
                          ? Text(
                              l10n.durationHours(_duration),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            )
                          : _DurationControl(
                              value: _duration,
                              onChanged: (value) =>
                                  setState(() => _duration = value),
                            ),
                    ),
                    if (confirmed)
                      _BookingRow(
                        icon: Icons.info_outline_rounded,
                        label: switch (currentReservation.status) {
                          ReservationStatus.confirmed =>
                            l10n.bookingConfirmedStatus,
                          ReservationStatus.parked => l10n.bookingParkedStatus,
                          ReservationStatus.cancelled =>
                            l10n.bookingCancelledStatus,
                        },
                        value:
                            currentReservation.status ==
                                ReservationStatus.confirmed
                            ? l10n.bookingNotParkedStatus
                            : '',
                      ),
                    if (confirmed)
                      _BookingRow(
                        icon: Icons.directions_car_outlined,
                        label: l10n.spotNumber,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _reservation!.spotNumber,
                            style: TextStyle(
                              color: scheme.onSecondaryContainer,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 5),
                    const Divider(height: 1),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.payments_outlined,
                            color: scheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.totalPrice,
                              style: TextStyle(
                                color: theme.brightness == Brightness.dark
                                    ? scheme.onSecondaryContainer
                                    : scheme.onSurface,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                          ),
                          Text(
                            context.money(total),
                            style: TextStyle(
                              color: scheme.onSecondaryContainer,
                              fontWeight: FontWeight.w900,
                              fontSize: 23,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              if (!confirmed) ...[
                PrimaryButton(
                  key: const Key('confirmBookingButton'),
                  label: _submitting
                      ? l10n.confirming
                      : l10n.confirmBookingTitle,
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: _submitting ? null : _confirm,
                ),
                const SizedBox(height: 11),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    foregroundColor: scheme.onSurface,
                    side: BorderSide(
                      color: theme.brightness == Brightness.dark
                          ? scheme.outline
                          : Colors.white,
                      width: 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: Text(
                    l10n.commonCancel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ] else
                PrimaryButton(
                  key: const Key('startNavigationButton'),
                  label: l10n.startNavigation,
                  icon: Icons.navigation_rounded,
                  green: true,
                  onPressed:
                      currentReservation.status != ReservationStatus.confirmed
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NavigationScreen(
                              parking: widget.parking,
                              reservation: currentReservation,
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
        onTap: _goToTab,
      ),
    );
  }
}

class _BookingRow extends StatelessWidget {
  const _BookingRow({
    required this.icon,
    required this.label,
    this.value,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, color: scheme.onSurfaceVariant, size: 23),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            trailing ??
                Text(
                  value!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
            if (onTap != null)
              Padding(
                padding: EdgeInsets.only(left: 5),
                child: Icon(
                  Icons.edit_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DurationControl extends StatelessWidget {
  const _DurationControl({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _MiniButton(
        icon: Icons.remove,
        onTap: value <= 1 ? null : () => onChanged(value - 1),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Text(
          context.l10n.durationShortHours(value),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
      ),
      _MiniButton(
        icon: Icons.add,
        onTap: value >= 12 ? null : () => onChanged(value + 1),
      ),
    ],
  );
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 18, color: scheme.onPrimaryContainer),
        ),
      ),
    );
  }
}
