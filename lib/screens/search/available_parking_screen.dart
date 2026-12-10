import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/localization/localization_extension.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_bottom_navigation.dart';
import '../../widgets/app_header.dart';
import '../../widgets/content_frame.dart';
import '../../widgets/parking_card.dart';
import '../../widgets/parking_map.dart';
import '../../widgets/screen_title.dart';
import '../parking_details/parking_details_screen.dart';
import '../../models/parking_search.dart';
import '../../widgets/smart_action_dialog.dart';

enum _EvDialogAction { expandSearch, continueWithoutEv, cancel }

enum _LocationDialogAction { enableGps, cancel }

class AvailableParkingScreen extends StatefulWidget {
  const AvailableParkingScreen({super.key, this.standalone = false});

  final bool standalone;

  @override
  State<AvailableParkingScreen> createState() => _AvailableParkingScreenState();
}

class _AvailableParkingScreenState extends State<AvailableParkingScreen> {
  ParkingSearchResult? _handledResult;
  bool _dialogOpen = false;

  void _goToTab(BuildContext context, int index) {
    final state = AppScope.of(context, listen: false);
    state.setTab(index);

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _checkAdaptation(AppState state) {
    final result = state.lastSearchResult;

    if (!widget.standalone ||
        state.isSearching ||
        _dialogOpen ||
        result == null ||
        identical(result.searchIdentity, _handledResult?.searchIdentity)) {
      return;
    }

    debugPrint('SEARCH STATUS: ${result.status.name}');

    if (result.status != ParkingSearchStatus.noEvAvailable &&
        result.status != ParkingSearchStatus.noPmrAvailable &&
        result.status != ParkingSearchStatus.noCompatibleSpot) {
      return;
    }

    _handledResult = result;
    _dialogOpen = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      if (ModalRoute.of(context)?.isCurrent != true) {
        _dialogOpen = false;
        _handledResult = null;
        return;
      }

      try {
        await _showEvDialog(state, result);
      } finally {
        if (mounted) {
          setState(() {
            _dialogOpen = false;
          });
        }
      }
    });
  }

  Future<void> _onFilterTap(
    AppState state,
    ParkingFilter selectedFilter,
  ) async {
    if (widget.standalone) {
      state.setFilter(selectedFilter);
      return;
    }

    if (selectedFilter != ParkingFilter.closest) {
      state.toggleExploreFilter(selectedFilter);
      return;
    }

    if (state.exploreFilter == ParkingFilter.closest) {
      state.clearExploreFilter();
      return;
    }
    if (state.locationAvailable) {
      state.toggleExploreFilter(ParkingFilter.closest);
      return;
    }

    state.clearExploreFilter();
    final l10n = context.l10n;
    final action = await SmartActionDialog.show<_LocationDialogAction>(
      context: context,
      key: const Key('exploreLocationDialog'),
      icon: Icons.location_off_rounded,
      title: l10n.exploreLocationTitle,
      message: l10n.exploreLocationMessage,
      actions: [
        SmartDialogAction(
          value: _LocationDialogAction.enableGps,
          label: l10n.enableGps,
          icon: Icons.gps_fixed_rounded,
          style: SmartDialogActionStyle.primary,
          key: const Key('exploreEnableGpsButton'),
        ),
        SmartDialogAction(
          value: _LocationDialogAction.cancel,
          label: l10n.commonCancel,
          style: SmartDialogActionStyle.text,
          key: const Key('exploreCancelLocationButton'),
        ),
      ],
    );

    if (!mounted) return;
    if (action == _LocationDialogAction.enableGps) {
      await state.requestExploreClosestAndOpenSettings();
    } else {
      state.cancelExploreClosestRequest();
    }
  }

  Future<void> _showEvDialog(AppState state, ParkingSearchResult result) async {
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final nextRadius = result.possibleExpansionRadii.isNotEmpty
        ? result.possibleExpansionRadii.first
        : null;

    final canContinueWithoutEv =
        (result.status == ParkingSearchStatus.noEvAvailable ||
            result.status == ParkingSearchStatus.noCompatibleSpot) &&
        result.alternatives.availableWithoutEvConstraint > 0;

    final action = await SmartActionDialog.show<_EvDialogAction>(
      context: context,
      icon: result.status == ParkingSearchStatus.noPmrAvailable
          ? Icons.accessible_rounded
          : Icons.ev_station_rounded,
      iconColor: dark ? const Color(0xFF9A5500) : const Color(0xFFF59E0B),
      iconBackgroundColor: const Color(0xFFFFF3D6),
      title: switch (result.status) {
        ParkingSearchStatus.noEvAvailable => l10n.noEvTitle,

        ParkingSearchStatus.noPmrAvailable => l10n.noPmrTitle,

        ParkingSearchStatus.noCompatibleSpot => l10n.noCompatibleTitle,

        ParkingSearchStatus.noAvailableParking => l10n.noParkingTitle,

        ParkingSearchStatus.success => l10n.parkingAvailableTitle,
      },
      message: switch (result.status) {
        ParkingSearchStatus.noEvAvailable => l10n.noEvMessage(
          result.currentRadiusMeters,
        ),

        ParkingSearchStatus.noPmrAvailable => l10n.noPmrMessage(
          result.currentRadiusMeters,
        ),

        ParkingSearchStatus.noCompatibleSpot => l10n.noCompatibleMessage(
          result.currentRadiusMeters,
        ),

        ParkingSearchStatus.noAvailableParking => l10n.noParkingMessage(
          result.currentRadiusMeters,
        ),

        ParkingSearchStatus.success => l10n.parkingAvailableMessage,
      },
      actions: [
        if (nextRadius != null)
          SmartDialogAction(
            value: _EvDialogAction.expandSearch,
            label: l10n.expandSearch(nextRadius ~/ 1000),
            icon: Icons.search_rounded,
            style: SmartDialogActionStyle.primary,
          ),

        if (canContinueWithoutEv)
          SmartDialogAction(
            value: _EvDialogAction.continueWithoutEv,
            label: l10n.continueWithoutCharging,
            icon: Icons.directions_car_rounded,
            style: SmartDialogActionStyle.secondary,
          ),

        SmartDialogAction(
          value: _EvDialogAction.cancel,
          label: l10n.commonCancel,
          style: SmartDialogActionStyle.text,
        ),
      ],
    );

    if (!mounted) return;

    switch (action) {
      case _EvDialogAction.expandSearch:
        if (nextRadius != null) {
          await state.expandSearch(nextRadius);
        }
        break;

      case _EvDialogAction.continueWithoutEv:
        if (state.filter == ParkingFilter.ev) {
          state.setFilter(ParkingFilter.closest);
        }
        await state.searchWithoutEvForThisSearch();
        break;

      case _EvDialogAction.cancel:
        Navigator.of(context).maybePop();
        break;

      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    _checkAdaptation(state);

    final body = _AvailableParkingBody(
      showBack: widget.standalone,
      onFilterTap: (filter) => _onFilterTap(state, filter),
    );

    if (!widget.standalone) return body;

    return Scaffold(
      body: body,
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: 0,
        onTap: (index) => _goToTab(context, index),
      ),
    );
  }
}

class _AvailableParkingBody extends StatelessWidget {
  const _AvailableParkingBody({
    required this.showBack,
    required this.onFilterTap,
  });

  final bool showBack;
  final ValueChanged<ParkingFilter> onFilterTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final parkings = showBack
        ? state.filteredParkings
        : state.filteredExploreParkings;
    final selectedFilter = showBack ? state.filter : state.exploreFilter;
    final recommendedId = showBack ? state.recommendedParking?.id : null;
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
            const SizedBox(height: 22),
            Row(
              children: [
                if (showBack) ...[
                  _RoundIconButton(
                    icon: Icons.arrow_back_rounded,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 15),
                ],
                Expanded(child: ScreenTitle(l10n.availableParkingTitle)),
              ],
            ),
            if (showBack && state.destination.isNotEmpty) ...[
              const SizedBox(height: 13),
              Text(
                l10n.nearDestination(state.destination),
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (!state.batterySavingActive)
              ParkingMap(height: 190, parkings: showBack ? null : parkings)
            else
              Text(
                l10n.mapDisabledPowerSaving,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            const SizedBox(height: 17),
            Row(
              children: ParkingFilter.values.indexed.map((entry) {
                final (index, filter) = entry;
                final selected = selectedFilter == filter;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == ParkingFilter.values.length - 1 ? 0 : 6,
                    ),
                    child: _FilterChip(
                      filter: filter,
                      selected: selected,
                      onTap: () => onFilterTap(filter),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 19),
            if (parkings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 50),
                child: Column(
                  children: [
                    Icon(
                      Icons.local_parking_rounded,
                      size: 58,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.noParkingMatchesFilter,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (!showBack && state.exploreFilter != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.noParkingMatchesFilterMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        key: const Key('showAllExploreParkingsButton'),
                        onPressed: state.clearExploreFilter,
                        child: Text(l10n.showAllParkings),
                      ),
                    ],
                  ],
                ),
              )
            else
              ...parkings.map(
                (parking) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ParkingCard(
                    parking: parking,
                    recommended: parking.id == recommendedId,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ParkingDetailsScreen(
                          parking: parking,
                          includeSearchDestination: showBack,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});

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
            blurRadius: 15,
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final ParkingFilter filter;
  final bool selected;
  final VoidCallback onTap;

  IconData get icon => switch (filter) {
    ParkingFilter.closest => Icons.location_on_rounded,
    ParkingFilter.cheapest => Icons.payments_outlined,
    ParkingFilter.ev => Icons.bolt_rounded,
    ParkingFilter.accessible => Icons.accessible_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final label = switch (filter) {
      ParkingFilter.closest => l10n.filterClosest,
      ParkingFilter.cheapest => l10n.filterCheapest,
      ParkingFilter.ev => l10n.filterEv,
      ParkingFilter.accessible => l10n.filterAccessible,
    };
    final foreground = selected && theme.brightness == Brightness.dark
        ? scheme.onSecondaryContainer
        : scheme.onSurface;
    return Material(
      color: selected ? scheme.secondaryContainer : scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? theme.brightness == Brightness.dark
                        ? scheme.secondary
                        : const Color(0xFF8BE68E)
                  : scheme.outlineVariant,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? scheme.secondary : scheme.primary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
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
