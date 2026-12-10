import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/localization/localization_extension.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/app_state.dart';
import '../../services/gps_location_service.dart';
import '../../services/simulated_location_service.dart';
import '../../widgets/app_header.dart';
import '../../widgets/content_frame.dart';
import '../../widgets/parking_map.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/smart_action_dialog.dart';
import '../../widgets/surface_card.dart';
import '../search/available_parking_screen.dart';

enum _LocationNotRecognizedAction { enableGps, enterManually, cancel }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.locationService = const SimulatedLocationService(),
  });

  final SimulatedLocationService locationService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _destinationController;
  late final TextEditingController _currentLocationController;
  late final FocusNode _destinationFocusNode;
  late final FocusNode _currentLocationFocusNode;

  @override
  void initState() {
    super.initState();
    _destinationController = TextEditingController();
    _currentLocationController = TextEditingController(
      text: SimulatedLocationService.centralPark.label,
    );
    _destinationFocusNode = FocusNode();
    _currentLocationFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _currentLocationController.dispose();
    _destinationFocusNode.dispose();
    _currentLocationFocusNode.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final value = _destinationController.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.homeDestinationRequired)),
      );
      return;
    }

    final state = AppScope.of(context, listen: false);
    final manualLocation = widget.locationService.resolve(
      _currentLocationController.text,
    );
    if (!state.gpsEnabled && manualLocation == null) {
      FocusScope.of(context).unfocus();
      await _showLocationNotRecognized();
      return;
    }

    await state.searchDestination(
      value,
      currentPosition: state.gpsEnabled
          ? state.effectiveCurrentPosition
          : manualLocation!.position,
    );
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AvailableParkingScreen(standalone: true),
      ),
    );
  }

  Future<void> _showLocationNotRecognized() async {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final action = await SmartActionDialog.show<_LocationNotRecognizedAction>(
      context: context,
      key: const Key('locationNotRecognizedDialog'),
      icon: Icons.location_off_rounded,
      iconColor: dark ? const Color(0xFF9A5500) : const Color(0xFFF59E0B),
      iconBackgroundColor: const Color(0xFFFFF3D6),
      title: context.l10n.locationNotRecognizedTitle,
      message: context.l10n.locationNotRecognizedMessage,
      actions: [
        SmartDialogAction(
          key: const Key('enableGpsButton'),
          value: _LocationNotRecognizedAction.enableGps,
          label: context.l10n.enableGps,
          icon: Icons.my_location_rounded,
          style: SmartDialogActionStyle.primary,
        ),
        SmartDialogAction(
          key: const Key('enterLocationManuallyButton'),
          value: _LocationNotRecognizedAction.enterManually,
          label: context.l10n.enterLocationManually,
          icon: Icons.edit_location_alt_rounded,
          style: SmartDialogActionStyle.secondary,
        ),
        SmartDialogAction(
          key: const Key('cancelLocationDialogButton'),
          value: _LocationNotRecognizedAction.cancel,
          label: context.l10n.commonCancel,
          style: SmartDialogActionStyle.text,
        ),
      ],
    );
    if (!mounted) return;

    switch (action) {
      case _LocationNotRecognizedAction.enableGps:
        _setGpsEnabled(true);
      case _LocationNotRecognizedAction.enterManually:
        _setGpsEnabled(false);
        _currentLocationController.clear();
        _focusCurrentLocationField();
      case _LocationNotRecognizedAction.cancel || null:
        break;
    }
  }

  void _setGpsEnabled(bool enabled) {
    if (enabled) {
      _currentLocationController.text =
          SimulatedLocationService.centralPark.label;
      _currentLocationFocusNode.unfocus();
    }
    unawaited(AppScope.of(context, listen: false).setGpsEnabled(enabled));
  }

  void _focusCurrentLocationField() {
    _currentLocationFocusNode.requestFocus();
    _currentLocationController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _currentLocationController.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l10n = context.l10n;
    final lowBattery = state.batterySavingActive;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    final gpsEnabled = state.gpsEnabled;
    final gpsActive = state.locationAvailable;
    if (gpsEnabled) {
      final point = state.lastGpsPosition;
      final locationText = gpsActive && point != null
          ? '${point.latitude.toStringAsFixed(6)}, '
                '${point.longitude.toStringAsFixed(6)}'
          : SimulatedLocationService.centralPark.label;
      if (_currentLocationController.text != locationText) {
        _currentLocationController.value = TextEditingValue(
          text: locationText,
          selection: TextSelection.collapsed(offset: locationText.length),
        );
      }
    }
    final gpsColor = gpsActive
        ? scheme.secondary
        : dark
        ? const Color(0xFF9A5500)
        : const Color(0xFFF59E0B);
    final gpsBackground = gpsActive
        ? scheme.secondaryContainer
        : const Color(0xFFFFF3D6);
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
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (lowBattery) ...[
              Text(
                l10n.appTitle,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF392B13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.battery_alert_rounded,
                      color: Color(0xFFFFC857),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.homeBatterySavingActive,
                        style: const TextStyle(
                          color: Color(0xFFFFC857),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.homeFindParking,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ] else ...[
              const AppHeader(),
              const SizedBox(height: 22),
              SizedBox(
                height: 150,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ScreenTitle(
                        l10n.homeFindParking,
                        subtitle: l10n.homeGoodMorning,
                      ),
                    ),
                    Positioned(
                      right: -25,
                      top: 5,
                      width: 230,
                      height: 145,
                      child: IgnorePointer(
                        child: Image.asset(
                          'assets/illustrations/parking_hero.png',
                          fit: BoxFit.contain,
                          alignment: Alignment.centerRight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              key: const Key('destinationField'),
              controller: _destinationController,
              focusNode: _destinationFocusNode,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: l10n.homeDestinationHint,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: scheme.onSurfaceVariant,
                  size: 29,
                ),
              ),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            SurfaceCard(
              padding: const EdgeInsets.all(16),
              radius: 22,
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: gpsBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          gpsActive
                              ? Icons.gps_fixed_rounded
                              : gpsEnabled
                              ? Icons.gps_not_fixed_rounded
                              : Icons.gps_off_rounded,
                          color: gpsColor,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.homeCurrentLocation,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Container(
                                  key: const Key('gpsStatusIndicator'),
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: gpsColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _gpsStatusLabel(context, state),
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: gpsColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        key: const Key('simulatedGpsSwitch'),
                        value: gpsEnabled,
                        onChanged: _setGpsEnabled,
                        activeThumbColor: Colors.white,
                        activeTrackColor: scheme.secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  TextField(
                    key: const Key('currentLocationField'),
                    controller: _currentLocationController,
                    focusNode: _currentLocationFocusNode,
                    readOnly: gpsEnabled,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: l10n.homeCurrentLocationHint,
                      fillColor: dark
                          ? AppColors.darkBackground
                          : AppColors.background,
                      prefixIcon: Icon(
                        Icons.location_on_rounded,
                        color: gpsColor,
                        size: 27,
                      ),
                      suffixIcon: gpsEnabled
                          ? Icon(
                              Icons.lock_rounded,
                              color: scheme.onSurfaceVariant,
                              size: 20,
                            )
                          : null,
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (lowBattery)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outline),
                ),
                child: Row(
                  children: [
                    Icon(Icons.map_outlined, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.homeMapHiddenPowerSaving,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              const ParkingMap(height: 194),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      radius: 20,
                      child: Row(
                        children: [
                          Icon(
                            Icons.ev_station_rounded,
                            color: scheme.secondary,
                            size: 29,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.homeEvCharging,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      radius: 20,
                      child: Row(
                        children: [
                          Icon(
                            Icons.accessible_rounded,
                            color: scheme.primary,
                            size: 29,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.homeAccessible,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            if (lowBattery)
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  key: const Key('searchParkingButton'),
                  onPressed: _search,
                  icon: const Icon(Icons.search_rounded),
                  label: Text(
                    l10n.homeSearchParking,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              )
            else
              PrimaryButton(
                key: const Key('searchParkingButton'),
                label: l10n.homeSearchParking,
                icon: Icons.search_rounded,
                onPressed: _search,
              ),
          ],
        ),
      ),
    );
  }

  String _gpsStatusLabel(BuildContext context, AppState state) {
    final l10n = context.l10n;
    if (!state.gpsEnabled) return l10n.gpsOffSimulated;
    return switch (state.gpsStatus) {
      GpsStatus.active => l10n.gpsActive,
      GpsStatus.checking => l10n.gpsConnectingFallback,
      GpsStatus.permissionDenied => l10n.gpsPermissionDeniedFallback,
      GpsStatus.permissionDeniedForever => l10n.gpsPermissionBlockedFallback,
      GpsStatus.serviceDisabled => l10n.gpsSystemOffFallback,
      GpsStatus.unavailable => l10n.gpsUnavailableFallback,
      GpsStatus.simulatedOff => l10n.gpsOffSimulated,
    };
  }
}
