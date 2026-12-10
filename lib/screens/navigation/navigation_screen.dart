import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/localization/localization_extension.dart';
import '../../core/localization/parking_localizations.dart';
import '../../core/utils/flutter_test_environment.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_localizations.dart';
import '../../models/geo_point.dart';
import '../../models/navigation_progress.dart';
import '../../models/navigation_route.dart';
import '../../models/navigation_tracking_state.dart';
import '../../models/parking.dart';
import '../../models/reservation.dart';
import '../../providers/app_state.dart';
import '../../services/arrival_sound_player.dart';
import '../../services/distance_service.dart';
import '../../services/gps_location_service.dart';
import '../../services/navigation_progress_service.dart';
import '../../services/navigation_voice_guidance_service.dart';
import '../../services/route_deviation_service.dart';
import '../../services/routing_service.dart';
import '../../widgets/app_bottom_navigation.dart';
import '../../widgets/app_header.dart';
import '../../widgets/content_frame.dart';
import '../../widgets/navigation_map.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/smart_action_dialog.dart';
import '../../widgets/surface_card.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({
    super.key,
    required this.parking,
    required this.reservation,
    this.routingService,
    this.navigationProgressService,
    this.routeDeviationService,
    this.arrivalSoundPlayer,
    this.voiceGuidanceService,
    this.arrivalThresholdMeters = 15,
  });

  final Parking parking;
  final Reservation reservation;
  final RoutingService? routingService;
  final NavigationProgressService? navigationProgressService;
  final RouteDeviationService? routeDeviationService;
  final ArrivalSoundPlayer? arrivalSoundPlayer;
  final NavigationVoiceGuidanceService? voiceGuidanceService;
  final double arrivalThresholdMeters;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  bool _walking = false;
  bool _finished = false;
  bool _routingRequested = false;
  bool _routingLoading = false;
  bool _routesStale = false;
  String? _destination;
  GeoPoint? _destinationPosition;
  String? _drivingRouteError;
  String? _walkingRouteError;
  GeoPoint? _routeOrigin;
  bool _routeOriginHadGps = false;
  NavigationRoute? _drivingRoute;
  NavigationRoute? _walkingRoute;
  late final NavigationProgressService _progressService;
  late final RouteDeviationService _deviationService;
  late final ArrivalSoundPlayer _arrivalSoundPlayer;
  late final NavigationVoiceGuidanceService _voiceGuidanceService;
  final DistanceService _distanceService = DistanceService();
  NavigationProgress? _progress;
  DateTime? _processedGpsAt;
  GeoPoint? _processedGpsPoint;
  bool _arrivalPromptOffered = false;
  bool _arrivalPromptScheduled = false;
  bool _automaticRerouteScheduled = false;
  int _rerouteRequestSequence = 0;
  int? _activeRerouteRequest;
  bool _parkingArrivalNotified = false;
  bool _parkingArrivalAwaitingConfirmation = false;
  bool _parkingArrivalConfirmationInProgress = false;
  bool _voiceGuidanceEnabled = true;
  bool _voiceArrivalInProgress = false;

  @override
  void initState() {
    super.initState();
    _progressService =
        widget.navigationProgressService ??
        NavigationProgressService(
          arrivalThresholdMeters: widget.arrivalThresholdMeters,
        );
    _deviationService = widget.routeDeviationService ?? RouteDeviationService();
    _arrivalSoundPlayer =
        widget.arrivalSoundPlayer ?? AssetArrivalSoundPlayer();
    _voiceGuidanceService =
        widget.voiceGuidanceService ??
        NavigationVoiceGuidanceService(
          engine: isFlutterTestEnvironment
              ? const SilentNavigationSpeechEngine()
              : FlutterTtsNavigationSpeechEngine(),
        );
  }

  @override
  void dispose() {
    unawaited(_arrivalSoundPlayer.dispose());
    unawaited(_voiceGuidanceService.dispose());
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    _destinationPosition = widget.reservation.destinationPosition;
    final destination = widget.reservation.destinationName?.trim();
    _destination = destination == null || destination.isEmpty
        ? context.l10n.finalDestination
        : destination;
    _updateNavigationProgress(state);
    _syncVoiceGuidance(state);
    if (!_routingRequested && !_finished) {
      _routingRequested = true;
      if (!(isFlutterTestEnvironment && widget.routingService == null)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadRoutes();
        });
      }
    }
  }

  RoutingService get _routingService =>
      widget.routingService ?? RoutingService.shared;

  Future<void> _loadRoutes({bool forceRefresh = false}) async {
    if (_finished) return;
    final state = AppScope.of(context, listen: false);
    final origin = state.effectiveCurrentPosition;
    final originHadGps =
        state.locationAvailable && state.lastGpsPosition != null;
    final parking = GeoPoint(widget.parking.latitude, widget.parking.longitude);
    final destination = _destinationPosition;

    setState(() {
      _routingLoading = true;
      _drivingRouteError = null;
      _walkingRouteError = null;
      if (_drivingRoute == null) {
        _routeOrigin = origin;
        _routeOriginHadGps = originHadGps;
      }
    });

    final results = await Future.wait([
      _requestRoute(
        origin: origin,
        destination: parking,
        profile: RoutingProfile.auto,
        forceRefresh: forceRefresh,
      ),
      if (destination != null)
        _requestRoute(
          origin: parking,
          destination: destination,
          profile: RoutingProfile.pedestrian,
          forceRefresh: forceRefresh,
        ),
    ]);
    if (!mounted || _finished) return;

    final driving = results[0];
    final walking = results.length > 1 ? results[1] : const _RouteLoadResult();
    final activeRouteBefore = _walking ? _walkingRoute : _drivingRoute;
    setState(() {
      if (driving.route != null) {
        _drivingRoute = driving.route;
        _routeOrigin = origin;
        _routeOriginHadGps = originHadGps;
      }
      if (walking.route != null) _walkingRoute = walking.route;
      _drivingRouteError = driving.error;
      _walkingRouteError = walking.error;
      _routingLoading = false;
      _routesStale =
          (driving.error != null || walking.error != null) &&
          (_drivingRoute != null || _walkingRoute != null);
    });
    final activeRouteAfter = _walking ? _walkingRoute : _drivingRoute;
    if (!identical(activeRouteBefore, activeRouteAfter)) {
      _startActiveRoute(state);
    }
  }

  Future<_RouteLoadResult> _requestRoute({
    required GeoPoint origin,
    required GeoPoint destination,
    required RoutingProfile profile,
    required bool forceRefresh,
  }) async {
    final l10n = context.l10n;
    final language = AppScope.of(context, listen: false).profile.language;
    try {
      final route = await _routingService.getRoute(
        origin: origin,
        destination: destination,
        profile: profile,
        language: _routingLanguage(language),
        forceRefresh: forceRefresh,
      );
      return _RouteLoadResult(route: route);
    } on RoutingException catch (error) {
      return _RouteLoadResult(error: _routingErrorMessage(error, l10n));
    } on Object {
      return _RouteLoadResult(error: l10n.routingUnexpected);
    }
  }

  void _startActiveRoute(AppState state) {
    final activeRoute = _walking ? _walkingRoute : _drivingRoute;
    _progressService.startRoute(activeRoute);
    _deviationService.startRoute(activeRoute);
    _progress = null;
    _processedGpsAt = null;
    _processedGpsPoint = null;
    _arrivalPromptOffered = false;
    _arrivalPromptScheduled = false;
    _updateNavigationProgress(state);
    _syncVoiceGuidance(state);
  }

  void _syncVoiceGuidance(AppState state) {
    final active =
        state.batterySavingActive && (!_finished || _voiceArrivalInProgress);
    unawaited(
      _voiceGuidanceService.updateConfiguration(
        active: active,
        enabled: _voiceGuidanceEnabled,
        languageCode: _routingLanguage(state.profile.language),
      ),
    );
    if (!active || !_voiceGuidanceEnabled) return;

    final trackingState = _deviationService.state;
    switch (trackingState.status) {
      case NavigationTrackingStatus.offRoute:
      case NavigationTrackingStatus.rerouting:
        _voiceGuidanceService.announceStatus(
          statusKey: 'rerouting',
          message: context.l10n.voiceDeviationRerouting,
        );
        return;
      case NavigationTrackingStatus.routeUpdated:
        _voiceGuidanceService.announceStatus(
          statusKey: 'route-updated',
          message: context.l10n.voiceRouteUpdated,
        );
        return;
      case NavigationTrackingStatus.reroutingFailed:
        _voiceGuidanceService.announceStatus(
          statusKey: 'rerouting-failed',
          message: context.l10n.deviationReroutingFailed,
        );
        return;
      case NavigationTrackingStatus.onRoute:
      case NavigationTrackingStatus.possibleDeviation:
        break;
      case NavigationTrackingStatus.gpsUnavailable:
        return;
    }

    final route = _walking ? _walkingRoute : _drivingRoute;
    final instruction =
        _progress?.nextInstruction ??
        ((route?.instructions.isEmpty ?? true)
            ? null
            : route!.instructions.first);
    if (instruction == null) return;
    final distance =
        _progress?.distanceToNextManeuverMeters ?? instruction.distanceMeters;
    _voiceGuidanceService.announceInstruction(
      instructionIndex: _progress?.instructionIndex,
      instruction: instruction.text,
      distanceMeters: distance,
      aheadMessage: (instruction, meters) => context.l10n.voiceInstructionAhead(
        context.formatDistance(meters),
        instruction,
      ),
      nowMessage: context.l10n.voiceInstructionNow,
    );
  }

  void _announceVoiceArrival(AppState state) {
    if (!state.batterySavingActive || !_voiceGuidanceEnabled) return;
    _voiceArrivalInProgress = true;
    final delivery = _voiceGuidanceService.announceArrival(
      context.l10n.voiceArrivedAtDestination,
    );
    unawaited(
      delivery.whenComplete(() {
        _voiceArrivalInProgress = false;
        return _voiceGuidanceService.updateConfiguration(
          active: false,
          enabled: _voiceGuidanceEnabled,
          languageCode: _routingLanguage(state.profile.language),
        );
      }),
    );
  }

  void _toggleVoiceGuidance() {
    setState(() => _voiceGuidanceEnabled = !_voiceGuidanceEnabled);
    _syncVoiceGuidance(AppScope.of(context, listen: false));
  }

  Future<void> _repeatVoiceInstruction() async {
    await _voiceGuidanceService.repeatLast();
  }

  void _updateNavigationProgress(AppState state) {
    if (_scheduleParkingArrivalIfNeeded(state)) return;
    final activeRoute = _walking ? _walkingRoute : _drivingRoute;
    final point = state.lastGpsPosition;
    final timestamp = state.lastGpsPositionAt;
    if (_finished ||
        activeRoute == null ||
        !state.gpsEnabled ||
        !state.locationAvailable ||
        point == null ||
        timestamp == null) {
      if (!state.gpsEnabled || !state.locationAvailable || point == null) {
        _deviationService.markGpsUnavailable();
        _activeRerouteRequest = null;
      }
      return;
    }
    if (_processedGpsAt == timestamp && _processedGpsPoint == point) return;
    _processedGpsAt = timestamp;
    _processedGpsPoint = point;
    final tracking = _deviationService.updatePosition(
      position: point,
      timestamp: timestamp,
      profile: activeRoute.profile,
      accuracyMeters: state.gpsAccuracyMeters,
      speedMetersPerSecond: state.gpsSpeedMetersPerSecond,
      progressSegmentIndex: _progress?.segmentIndex,
    );
    if (tracking.gpsAccurate &&
        !tracking.currentPositionOutsideRoute &&
        tracking.status != NavigationTrackingStatus.rerouting) {
      _progress = _progressService.updatePosition(
        position: point,
        timestamp: timestamp,
        accuracyMeters: state.gpsAccuracyMeters,
        speedMetersPerSecond: state.gpsSpeedMetersPerSecond,
      );
    }
    if (tracking.deviationConfirmed &&
        tracking.status != NavigationTrackingStatus.rerouting &&
        !_automaticRerouteScheduled &&
        _activeRerouteRequest == null) {
      _automaticRerouteScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _automaticRerouteScheduled = false;
        if (mounted) _rerouteActiveRoute(automatic: true);
      });
    }
    if (_walking &&
        !tracking.deviationConfirmed &&
        _progress?.arrived == true &&
        !_arrivalPromptOffered &&
        !_arrivalPromptScheduled) {
      _arrivalPromptScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _arrivalPromptScheduled = false;
        if (mounted) _offerArrivalConfirmation();
      });
    }
  }

  bool _scheduleParkingArrivalIfNeeded(AppState state) {
    final point = state.lastGpsPosition;
    if (_walking ||
        _finished ||
        _parkingArrivalNotified ||
        !state.gpsEnabled ||
        !state.locationAvailable ||
        point == null) {
      return false;
    }
    final parkingPoint = GeoPoint(
      widget.parking.latitude,
      widget.parking.longitude,
    );
    final distance = _distanceService.distanceMetersBetween(
      point,
      parkingPoint,
    );
    if (distance > widget.arrivalThresholdMeters) return false;

    _parkingArrivalNotified = true;
    final notificationsEnabled = state.profile.notificationsEnabled;
    _parkingArrivalAwaitingConfirmation = !notificationsEnabled;
    _announceVoiceArrival(state);
    _stopNavigationTracking();
    if (notificationsEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_showParkingArrivalNotification());
      });
    }
    return true;
  }

  void _stopNavigationTracking() {
    _finished = true;
    _activeRerouteRequest = null;
    _rerouteRequestSequence++;
    _automaticRerouteScheduled = false;
    _arrivalPromptScheduled = false;
    _progressService.startRoute(null);
    _deviationService.startRoute(null);
  }

  Future<void> _showParkingArrivalNotification() async {
    final state = AppScope.of(context, listen: false);
    if (!state.profile.notificationsEnabled) {
      setState(() => _parkingArrivalAwaitingConfirmation = true);
      return;
    }
    unawaited(_arrivalSoundPlayer.play());
    final parkingName = localizedParkingName(context.l10n, widget.parking);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: SmartActionDialog<bool>(
          key: const Key('parkingArrivalDialog'),
          icon: Icons.check_rounded,
          iconColor: Theme.of(context).colorScheme.onSecondaryContainer,
          iconBackgroundColor: Theme.of(context).colorScheme.secondaryContainer,
          title: context.l10n.parkingArrivalTitle,
          highlight: parkingName,
          message: context.l10n.parkingArrivalMessage,
          actions: [
            SmartDialogAction<bool>(
              value: true,
              label: context.l10n.parkedMyCar,
              style: SmartDialogActionStyle.secondary,
              icon: Icons.local_parking_rounded,
              key: const Key('confirmParkingArrivalButton'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmed != true) return;

    await _confirmParkingArrival();
  }

  Future<void> _confirmParkingArrival() async {
    if (!_parkingArrivalNotified ||
        _walking ||
        _parkingArrivalConfirmationInProgress) {
      return;
    }
    setState(() => _parkingArrivalConfirmationInProgress = true);
    final state = AppScope.of(context, listen: false);
    try {
      await state.markParked(
        widget.reservation.id,
        arrivalThresholdMeters: widget.arrivalThresholdMeters,
      );
    } on Object {
      if (mounted) {
        setState(() {
          _parkingArrivalConfirmationInProgress = false;
          _parkingArrivalAwaitingConfirmation = true;
        });
      }
      return;
    }
    if (!mounted) return;
    await _voiceGuidanceService.stop();
    if (!mounted) return;
    if (widget.reservation.destinationPosition != null) {
      _switchToWalking();
    } else {
      _goToTab(context, 0);
    }
  }

  Future<void> _rerouteActiveRoute({required bool automatic}) async {
    if (_finished || _activeRerouteRequest != null) return;
    final state = AppScope.of(context, listen: false);
    final l10n = context.l10n;
    final origin = state.lastGpsPosition;
    final timestamp = state.lastGpsPositionAt;
    final accuracy = state.gpsAccuracyMeters;
    if (!state.gpsEnabled ||
        !state.locationAvailable ||
        origin == null ||
        timestamp == null ||
        (accuracy != null &&
            accuracy > _deviationService.maximumGpsAccuracyMeters)) {
      _deviationService.markGpsUnavailable();
      if (mounted) setState(() {});
      return;
    }
    if (!_deviationService.beginRerouting(timestamp, force: !automatic)) {
      return;
    }

    final request = ++_rerouteRequestSequence;
    final walkingAtRequest = _walking;
    _activeRerouteRequest = request;
    setState(() {});
    _syncVoiceGuidance(state);
    final destination = walkingAtRequest
        ? _destinationPosition!
        : GeoPoint(widget.parking.latitude, widget.parking.longitude);
    final profile = walkingAtRequest
        ? RoutingProfile.pedestrian
        : RoutingProfile.auto;

    try {
      final route = await _routingService.getRoute(
        origin: origin,
        destination: destination,
        profile: profile,
        language: _routingLanguage(state.profile.language),
        forceRefresh: true,
      );
      if (!mounted ||
          _activeRerouteRequest != request ||
          _walking != walkingAtRequest) {
        return;
      }
      final latestState = AppScope.of(context, listen: false);
      final latestPosition = latestState.lastGpsPosition;
      if (!latestState.gpsEnabled ||
          !latestState.locationAvailable ||
          latestPosition == null) {
        _deviationService.markGpsUnavailable();
        return;
      }
      if (!_deviationService.isRouteRelevant(
        route: route,
        position: latestPosition,
        accuracyMeters: latestState.gpsAccuracyMeters,
      )) {
        _deviationService.markReroutingFailed(l10n.routingRouteOutdated);
        return;
      }

      setState(() {
        if (walkingAtRequest) {
          _walkingRoute = route;
          _walkingRouteError = null;
        } else {
          _drivingRoute = route;
          _drivingRouteError = null;
          _routeOrigin = origin;
          _routeOriginHadGps = true;
        }
        _routesStale = false;
        _progressService.startRoute(route);
        _progress = _progressService.updatePosition(
          position: latestPosition,
          timestamp: latestState.lastGpsPositionAt ?? timestamp,
          accuracyMeters: latestState.gpsAccuracyMeters,
          speedMetersPerSecond: latestState.gpsSpeedMetersPerSecond,
        );
        _deviationService.markRouteUpdated(route);
        _processedGpsAt = latestState.lastGpsPositionAt;
        _processedGpsPoint = latestPosition;
        _arrivalPromptOffered = false;
        _arrivalPromptScheduled = false;
      });
      _syncVoiceGuidance(latestState);
    } on RoutingException catch (error) {
      if (mounted && _activeRerouteRequest == request) {
        setState(() {
          _routesStale = true;
          _deviationService.markReroutingFailed(
            _routingErrorMessage(error, l10n),
          );
        });
        _syncVoiceGuidance(AppScope.of(context, listen: false));
      }
    } on Object {
      if (mounted && _activeRerouteRequest == request) {
        setState(() {
          _deviationService.markReroutingFailed(l10n.routingUnexpected);
        });
        _syncVoiceGuidance(AppScope.of(context, listen: false));
      }
    } finally {
      if (mounted && _activeRerouteRequest == request) {
        setState(() => _activeRerouteRequest = null);
      }
    }
  }

  Future<void> _offerArrivalConfirmation() async {
    if (_arrivalPromptOffered || _finished || _progress?.arrived != true) {
      return;
    }
    _arrivalPromptOffered = true;
    final walking = _walking;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          walking
              ? context.l10n.destinationNearby
              : context.l10n.reservedParkingNearby,
        ),
        content: Text(
          walking
              ? context.l10n.confirmFinalArrivalMessage
              : context.l10n.confirmParkingArrivalMessage,
        ),
        actions: [
          TextButton(
            key: const Key('arrivalNotYetButton'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonNotYet),
          ),
          FilledButton(
            key: const Key('confirmDetectedArrivalButton'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.commonConfirmArrival),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    if (walking) _finishNavigation();
  }

  void _switchToWalking() {
    final state = AppScope.of(context, listen: false);

    setState(() {
      _finished = false;
      _parkingArrivalAwaitingConfirmation = false;
      _parkingArrivalConfirmationInProgress = false;

      _activeRerouteRequest = null;
      _rerouteRequestSequence++;

      _walking = true;

      _startActiveRoute(state);
    });

    if (_walkingRoute == null) {
      _loadRoutes();
    }
  }

  void _finishNavigation() {
    _announceVoiceArrival(AppScope.of(context, listen: false));
    setState(_stopNavigationTracking);
  }

  static String _routingLanguage(String language) {
    final normalized = language.toLowerCase();
    if (normalized.contains('fran') || normalized.startsWith('fr')) {
      return 'fr-FR';
    }
    return 'en-US';
  }

  String _routingErrorMessage(RoutingException error, AppLocalizations l10n) =>
      switch (error.failure) {
        RoutingFailure.timeout => l10n.routingTimeout,
        RoutingFailure.network => l10n.routingNetwork,
        RoutingFailure.http when error.statusCode == 429 =>
          l10n.routingRateLimit,
        RoutingFailure.http => l10n.routingHttp(error.statusCode ?? 0),
        RoutingFailure.invalidResponse => l10n.routingInvalidResponse,
      };

  void _markRoutesStale() {
    if (_routesStale ||
        (_drivingRoute == null && _walkingRoute == null) ||
        !mounted) {
      return;
    }
    setState(() => _routesStale = true);
  }

  void _goToTab(BuildContext context, int index) {
    AppScope.of(context, listen: false).setTab(index);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  static IconData _maneuverIcon(int? type) {
    if (type == null) return Icons.navigation_rounded;
    if ({2, 9, 10, 11, 18, 20, 23}.contains(type)) {
      return Icons.turn_right_rounded;
    }
    if ({3, 14, 15, 16, 19, 21, 24}.contains(type)) {
      return Icons.turn_left_rounded;
    }
    if ({12, 13}.contains(type)) return Icons.u_turn_right_rounded;
    if ({26, 27}.contains(type)) return Icons.roundabout_right_rounded;
    if ({4, 5, 6}.contains(type)) return Icons.flag_rounded;
    if (type == 25) return Icons.merge_rounded;
    return Icons.straight_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l10n = context.l10n;
    final lowBattery = state.batterySavingActive;
    final parking = widget.parking;
    final scheme = Theme.of(context).colorScheme;
    final color = _walking ? scheme.secondary : scheme.primary;
    final icon = _walking
        ? Icons.directions_walk_rounded
        : Icons.directions_car_rounded;
    final activeRoute = _walking ? _walkingRoute : _drivingRoute;
    final activeRouteError = _walking ? _walkingRouteError : _drivingRouteError;
    final trackingState = _deviationService.state;
    final gpsPoint = state.lastGpsPosition;
    final hasCurrentGpsFix = state.locationAvailable && gpsPoint != null;
    final currentPosition = state.effectiveCurrentPosition;
    final mapPosition = currentPosition;
    final remainingDistance =
        _progress?.remainingMeters ?? activeRoute?.distanceMeters;
    final remainingDuration =
        _progress?.remainingDurationSeconds ?? activeRoute?.durationSeconds;
    final instructionValid = !{
      NavigationTrackingStatus.offRoute,
      NavigationTrackingStatus.rerouting,
      NavigationTrackingStatus.reroutingFailed,
    }.contains(trackingState.status);
    final nextInstruction = instructionValid
        ? _progress?.nextInstruction ??
              (activeRoute?.instructions.isEmpty ?? true
                  ? null
                  : activeRoute!.instructions.first)
        : null;
    final distanceToNextManeuver =
        _progress?.distanceToNextManeuverMeters ??
        nextInstruction?.distanceMeters;
    final displayedOrigin = _routeOrigin ?? currentPosition;
    final parkingName = localizedParkingName(l10n, parking);
    final from = _walking
        ? parkingName
        : _routeOriginHadGps
        ? l10n.gpsRouteOrigin(
            displayedOrigin.latitude.toStringAsFixed(5),
            displayedOrigin.longitude.toStringAsFixed(5),
          )
        : state.gpsEnabled
        ? l10n.centralParkGpsFallback
        : l10n.centralParkManualFallback;
    final to = _walking ? _destination! : parkingName;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: lowBattery),
          child: ContentFrame(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.horizontalPadding,
                16,
                AppDimensions.horizontalPadding,
                28,
              ),
              children: [
                const AppHeader(),
                const SizedBox(height: 21),
                ScreenTitle(
                  _parkingArrivalAwaitingConfirmation
                      ? l10n.parkingArrivalTitle
                      : _finished
                      ? l10n.destinationReached
                      : _walking
                      ? l10n.toYourDestination
                      : l10n.toYourParking,
                  subtitle: hasCurrentGpsFix
                      ? l10n.navigationLiveGps
                      : l10n.navigationFallback,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _LegLabel(
                        icon: Icons.directions_car_rounded,
                        label: l10n.driveLeg,
                        selected: !_walking,
                        completed: _walking,
                      ),
                    ),
                    if (_destinationPosition != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: _LegLabel(
                          icon: Icons.directions_walk_rounded,
                          label: l10n.walkLeg,
                          selected: _walking && !_finished,
                          completed: _finished,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                _GpsDiagnosticCard(state: state),
                if (!_finished && activeRoute != null) ...[
                  const SizedBox(height: 10),
                  _TrackingStatusCard(
                    trackingSuspended: !hasCurrentGpsFix,
                    progress: _progress,
                  ),
                  if (trackingState.status !=
                          NavigationTrackingStatus.onRoute ||
                      !trackingState.gpsAccurate) ...[
                    const SizedBox(height: 10),
                    _DeviationStatusCard(
                      state: trackingState,
                      onRetry:
                          trackingState.status ==
                              NavigationTrackingStatus.reroutingFailed
                          ? () => _rerouteActiveRoute(automatic: false)
                          : null,
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                if (_finished) ...[
                  SurfaceCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: scheme.secondary,
                          size: 68,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _parkingArrivalAwaitingConfirmation
                              ? parkingName
                              : l10n.destinationReachedMessage(_destination!),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _parkingArrivalAwaitingConfirmation
                              ? l10n.parkingArrivalMessage
                              : l10n.vehicleRemainsParked(
                                  parkingName,
                                  widget.reservation.spotNumber,
                                ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_parkingArrivalAwaitingConfirmation)
                    PrimaryButton(
                      key: const Key('confirmParkingArrivalInlineButton'),
                      label: l10n.parkedMyCar,
                      icon: Icons.local_parking_rounded,
                      green: true,
                      onPressed: _parkingArrivalConfirmationInProgress
                          ? null
                          : _confirmParkingArrival,
                    )
                  else
                    PrimaryButton(
                      label: l10n.backToHome,
                      icon: Icons.home_rounded,
                      green: true,
                      onPressed: () => _goToTab(context, 0),
                    ),
                ] else ...[
                  if (!lowBattery)
                    NavigationMap(
                      currentPosition: mapPosition,
                      parkingPosition: GeoPoint(
                        parking.latitude,
                        parking.longitude,
                      ),
                      destinationPosition: _destinationPosition,
                      hasCurrentGpsFix: hasCurrentGpsFix,
                      isWalkingPhase: _walking,
                      drivingRoute: _drivingRoute,
                      walkingRoute: _walkingRoute,
                      activeProgress: _progress,
                      onNetworkUnavailable: _markRoutesStale,
                    )
                  else
                    _PowerSavingNavigationPanel(
                      directionIcon: _maneuverIcon(
                        nextInstruction?.maneuverType,
                      ),
                      instruction: !instructionValid
                          ? l10n.instructionUnavailable
                          : nextInstruction?.text ??
                                (_routingLoading
                                    ? l10n.calculatingRoute
                                    : l10n.noRouteInstruction),
                      distanceToManeuver: distanceToNextManeuver == null
                          ? '--'
                          : context.formatDistance(
                              distanceToNextManeuver.round(),
                            ),
                      remainingDistance: remainingDistance == null
                          ? '--'
                          : context.formatDistance(remainingDistance.round()),
                      remainingLabel: _walking
                          ? l10n.travelDistance
                          : l10n.remainingToParking,
                      parkingName: parkingName,
                      voiceEnabled: _voiceGuidanceEnabled,
                      repeatEnabled:
                          _voiceGuidanceEnabled &&
                          _voiceGuidanceService.hasLastMessage,
                      onToggleVoice: _toggleVoiceGuidance,
                      onRepeat: _repeatVoiceInstruction,
                    ),
                  const SizedBox(height: 12),
                  _RoutingStatusCard(
                    loading: _routingLoading,
                    stale: _routesStale,
                    route: activeRoute,
                    error: activeRouteError,
                    mode: (_walking ? l10n.modeWalking : l10n.modeDriving)
                        .toLowerCase(),
                    onRetry: _routingLoading
                        ? null
                        : () => _loadRoutes(forceRefresh: true),
                  ),
                  const SizedBox(height: 12),
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(icon, color: color, size: 30),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _NavStat(
                                label: l10n.travelDistance,
                                value: activeRoute == null
                                    ? '--'
                                    : context.formatDistance(
                                        remainingDistance!.round(),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _NavStat(
                                label: l10n.estimatedTime,
                                value: activeRoute == null
                                    ? '--'
                                    : context.formatDuration(
                                        remainingDuration!,
                                      ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        if (_progress != null) ...[
                          Wrap(
                            spacing: 24,
                            runSpacing: 12,
                            children: [
                              _CompactNavStat(
                                label: l10n.progress,
                                value:
                                    '${_progress!.percentage.toStringAsFixed(0)}%',
                              ),
                              _CompactNavStat(
                                label: l10n.currentSpeed,
                                value:
                                    _progress!.currentSpeedMetersPerSecond ==
                                        null
                                    ? '--'
                                    : l10n.speedKilometersPerHour(
                                        context.formatDecimal(
                                          _progress!
                                                  .currentSpeedMetersPerSecond! *
                                              3.6,
                                        ),
                                      ),
                              ),
                              _CompactNavStat(
                                label: l10n.estimatedArrival,
                                value: context.formatTime(
                                  _progress!.estimatedArrival,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                        ],
                        _LocationRow(
                          label: l10n.travelMode,
                          value: _walking ? l10n.modeWalking : l10n.modeDriving,
                          icon: icon,
                        ),
                        const SizedBox(height: 10),
                        _LocationRow(
                          label: l10n.nextInstruction,
                          value: !instructionValid
                              ? l10n.instructionUnavailable
                              : nextInstruction?.text ??
                                    (_routingLoading
                                        ? l10n.calculatingRoute
                                        : l10n.noRouteInstruction),
                          icon: _maneuverIcon(nextInstruction?.maneuverType),
                        ),
                        if (_progress?.nextInstruction != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            l10n.distanceToNextManeuver(
                              context.formatDistance(
                                _progress!.distanceToNextManeuverMeters.round(),
                              ),
                            ),
                            key: const Key('nextManeuverDistance'),
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        _LocationRow(
                          label: l10n.from,
                          value: from,
                          icon: Icons.my_location,
                        ),
                        const SizedBox(height: 10),
                        _LocationRow(
                          label: l10n.to,
                          value: to,
                          icon: _walking
                              ? Icons.location_on_rounded
                              : Icons.local_parking_rounded,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.reservedSpot(widget.reservation.spotNumber),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${l10n.routingPrivacy}'
                          '${_routesStale ? l10n.routingSavedStale : ''}',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (!_walking && _destinationPosition != null) ...[
                    Text(
                      _walkingRoute == null
                          ? l10n.walkingRouteUnavailable(_destination!)
                          : l10n.walkingRouteNext(
                              context.formatDistance(
                                _walkingRoute!.distanceMeters.round(),
                              ),
                              _destination!,
                            ),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ] else if (_walking)
                    PrimaryButton(
                      key: const Key('destinationReachedButton'),
                      label: l10n.reachedMyDestination,
                      green: true,
                      onPressed: _finishNavigation,
                    ),
                ],
              ],
            ),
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

class _PowerSavingNavigationPanel extends StatelessWidget {
  const _PowerSavingNavigationPanel({
    required this.directionIcon,
    required this.instruction,
    required this.distanceToManeuver,
    required this.remainingDistance,
    required this.remainingLabel,
    required this.parkingName,
    required this.voiceEnabled,
    required this.repeatEnabled,
    required this.onToggleVoice,
    required this.onRepeat,
  });

  final IconData directionIcon;
  final String instruction;
  final String distanceToManeuver;
  final String remainingDistance;
  final String remainingLabel;
  final String parkingName;
  final bool voiceEnabled;
  final bool repeatEnabled;
  final VoidCallback onToggleVoice;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SurfaceCard(
      key: const Key('powerSavingNavigationPanel'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.eco_rounded, color: scheme.secondary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  l10n.powerSavingNavigation,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                directionIcon,
                key: const Key('powerSavingDirectionIcon'),
                size: 88,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            instruction,
            key: const Key('powerSavingNextInstruction'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 7),
          Text(
            l10n.distanceToNextManeuver(distanceToManeuver),
            key: const Key('powerSavingManeuverDistance'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Divider(height: 30),
          Row(
            children: [
              Expanded(
                child: _NavStat(
                  label: remainingLabel,
                  value: remainingDistance,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _NavStat(label: l10n.to, value: parkingName),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            key: const Key('toggleVoiceGuidanceButton'),
            onPressed: onToggleVoice,
            icon: Icon(
              voiceEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            ),
            label: Text(
              voiceEnabled ? l10n.voiceGuidanceOn : l10n.voiceGuidanceOff,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('repeatVoiceInstructionButton'),
            onPressed: repeatEnabled ? onRepeat : null,
            icon: const Icon(Icons.replay_rounded),
            label: Text(l10n.repeatVoiceInstruction),
          ),
        ],
      ),
    );
  }
}

class _RouteLoadResult {
  const _RouteLoadResult({this.route, this.error});

  final NavigationRoute? route;
  final String? error;
}

class _TrackingStatusCard extends StatelessWidget {
  const _TrackingStatusCard({
    required this.trackingSuspended,
    required this.progress,
  });

  final bool trackingSuspended;
  final NavigationProgress? progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final inaccurate = progress != null && !progress!.isGpsAccurate;
    final rejected =
        progress != null &&
        progress!.isGpsAccurate &&
        !progress!.updateAccepted;
    final message = trackingSuspended
        ? l10n.trackingPausedNoGps
        : inaccurate
        ? l10n.trackingGpsInaccurate
        : rejected
        ? l10n.trackingJumpIgnored
        : progress == null
        ? l10n.trackingWaitingGps
        : l10n.trackingActive;
    final warning = trackingSuspended || inaccurate || rejected;
    return SurfaceCard(
      key: Key(warning ? 'trackingWarning' : 'trackingStatus'),
      padding: const EdgeInsets.all(12),
      radius: 16,
      child: Row(
        children: [
          Icon(
            warning ? Icons.gps_off_rounded : Icons.gps_fixed_rounded,
            size: 20,
            color: warning ? scheme.error : scheme.secondary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviationStatusCard extends StatelessWidget {
  const _DeviationStatusCard({required this.state, this.onRetry});

  final NavigationTrackingState state;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final (message, icon, color) = !state.gpsAccurate
        ? (
            l10n.deviationGpsInaccurate,
            Icons.gps_not_fixed_rounded,
            scheme.error,
          )
        : switch (state.status) {
            NavigationTrackingStatus.possibleDeviation => (
              l10n.deviationPossible,
              Icons.wrong_location_outlined,
              scheme.tertiary,
            ),
            NavigationTrackingStatus.offRoute ||
            NavigationTrackingStatus.rerouting => (
              l10n.deviationRerouting,
              Icons.alt_route_rounded,
              scheme.tertiary,
            ),
            NavigationTrackingStatus.routeUpdated => (
              l10n.deviationRouteUpdated,
              Icons.check_circle_outline_rounded,
              scheme.secondary,
            ),
            NavigationTrackingStatus.reroutingFailed => (
              l10n.deviationReroutingFailed,
              Icons.cloud_off_rounded,
              scheme.error,
            ),
            NavigationTrackingStatus.gpsUnavailable => (
              l10n.deviationGpsUnavailable,
              Icons.gps_off_rounded,
              scheme.error,
            ),
            NavigationTrackingStatus.onRoute => (
              l10n.deviationOnRoute,
              Icons.route_rounded,
              scheme.secondary,
            ),
          };

    return SurfaceCard(
      key: Key('navigationState-${state.status.name}'),
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Row(
        children: [
          if (state.status == NavigationTrackingStatus.rerouting)
            SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
            )
          else
            Icon(icon, color: color, size: 23),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    state.errorMessage!,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onRetry != null)
            IconButton(
              key: const Key('retryReroutingButton'),
              tooltip: l10n.retryRerouting,
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
    );
  }
}

class _RoutingStatusCard extends StatelessWidget {
  const _RoutingStatusCard({
    required this.loading,
    required this.stale,
    required this.route,
    required this.error,
    required this.mode,
    required this.onRetry,
  });

  final bool loading;
  final bool stale;
  final NavigationRoute? route;
  final String? error;
  final String mode;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final unavailable = route == null && !loading;
    final showRetry = !loading && (unavailable || stale);
    final message = loading
        ? route == null
              ? l10n.routeCalculating(mode)
              : l10n.routeUpdating(mode)
        : unavailable
        ? l10n.routeUnavailable(mode)
        : stale
        ? l10n.routeSavedOffline(mode)
        : l10n.routeReady(mode);

    return SurfaceCard(
      key: Key(
        unavailable
            ? 'noRouteNotice'
            : stale
            ? 'cachedRouteNotice'
            : 'routeStatusCard',
      ),
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (loading)
            const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          else
            Icon(
              unavailable
                  ? Icons.route_outlined
                  : stale
                  ? Icons.cloud_off_rounded
                  : Icons.route_rounded,
              color: unavailable || stale ? scheme.error : scheme.secondary,
            ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (error != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    error!,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showRetry) ...[
            const SizedBox(width: 6),
            IconButton(
              key: const Key('retryRoutesButton'),
              tooltip: l10n.retryRouteCalculation,
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ],
      ),
    );
  }
}

class _GpsDiagnosticCard extends StatelessWidget {
  const _GpsDiagnosticCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final point = state.locationAvailable ? state.lastGpsPosition : null;
    final values = [
      _DiagnosticValue(
        label: l10n.latitude,
        value: point?.latitude.toStringAsFixed(6) ?? '--',
      ),
      _DiagnosticValue(
        label: l10n.longitude,
        value: point?.longitude.toStringAsFixed(6) ?? '--',
      ),
      _DiagnosticValue(
        label: l10n.accuracy,
        value: state.gpsAccuracyMeters == null
            ? '--'
            : l10n.distanceMeters(
                context.formatDecimal(state.gpsAccuracyMeters!),
              ),
      ),
      _DiagnosticValue(
        label: l10n.speed,
        value: state.gpsSpeedMetersPerSecond == null
            ? '--'
            : l10n.speedMetersPerSecond(
                context.formatDecimal(state.gpsSpeedMetersPerSecond!),
              ),
      ),
    ];
    return SurfaceCard(
      key: const Key('gpsDiagnostic'),
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.sensors_rounded, size: 19, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.gpsDiagnostic,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              Text(
                state.batterySavingActive && state.gpsStatus != GpsStatus.active
                    ? l10n.gpsStatusInactive
                    : _statusLabel(context, state.gpsStatus),
                style: TextStyle(
                  color: state.locationAvailable
                      ? scheme.secondary
                      : scheme.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (state.batterySavingActive)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: values[0]),
                    const SizedBox(width: 16),
                    Expanded(child: values[1]),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(child: values[2]),
                    const SizedBox(width: 16),
                    Expanded(child: values[3]),
                  ],
                ),
              ],
            )
          else
            Wrap(
              spacing: 16,
              runSpacing: 9,
              children: [
                ...values,
                _DiagnosticValue(
                  label: l10n.lastGpsFix,
                  value: state.lastGpsPositionAt == null
                      ? '--'
                      : context.formatTimeWithSeconds(state.lastGpsPositionAt!),
                ),
              ],
            ),
          if (!state.locationAvailable) ...[
            const SizedBox(height: 10),
            Text(
              state.gpsEnabled
                  ? l10n.gpsNoFixMapFallback
                  : l10n.gpsOffMapFallback,
              key: const Key('gpsFallbackNotice'),
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _statusLabel(BuildContext context, GpsStatus status) =>
      switch (status) {
        GpsStatus.active => context.l10n.gpsStatusActive,
        GpsStatus.checking => context.l10n.gpsStatusConnecting,
        GpsStatus.simulatedOff => context.l10n.gpsStatusSimulatedOff,
        GpsStatus.permissionDenied => context.l10n.gpsStatusPermissionDenied,
        GpsStatus.permissionDeniedForever =>
          context.l10n.gpsStatusPermissionBlocked,
        GpsStatus.serviceDisabled => context.l10n.gpsStatusSystemOff,
        GpsStatus.unavailable => context.l10n.gpsStatusUnavailable,
      };
}

class _DiagnosticValue extends StatelessWidget {
  const _DiagnosticValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 112,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _LegLabel extends StatelessWidget {
  const _LegLabel({
    required this.icon,
    required this.label,
    required this.selected,
    required this.completed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = completed
        ? scheme.onSecondaryContainer
        : selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: completed
            ? scheme.secondaryContainer
            : selected
            ? scheme.primaryContainer
            : scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            completed ? Icons.check_circle_outline : icon,
            color: color,
            size: 21,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavStat extends StatelessWidget {
  const _NavStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
      ],
    );
  }
}

class _CompactNavStat extends StatelessWidget {
  const _CompactNavStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 130,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 21, color: scheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    );
  }
}
