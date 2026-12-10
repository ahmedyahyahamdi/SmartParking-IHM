enum NavigationTrackingStatus {
  onRoute,
  possibleDeviation,
  offRoute,
  rerouting,
  routeUpdated,
  reroutingFailed,
  gpsUnavailable,
}

class NavigationTrackingState {
  const NavigationTrackingState({
    required this.status,
    this.distanceFromRouteMeters,
    this.consecutiveOffRoutePositions = 0,
    this.consecutiveWrongDirectionPositions = 0,
    this.gpsAccurate = true,
    this.currentPositionOutsideRoute = false,
    this.deviationConfirmed = false,
    this.errorMessage,
  });

  const NavigationTrackingState.gpsUnavailable()
    : this(status: NavigationTrackingStatus.gpsUnavailable);

  final NavigationTrackingStatus status;
  final double? distanceFromRouteMeters;
  final int consecutiveOffRoutePositions;
  final int consecutiveWrongDirectionPositions;
  final bool gpsAccurate;
  final bool currentPositionOutsideRoute;
  final bool deviationConfirmed;
  final String? errorMessage;
}
