import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/localization/localization_extension.dart';
import '../core/utils/flutter_test_environment.dart';
import '../models/geo_point.dart';
import '../models/navigation_progress.dart';
import '../models/navigation_route.dart';

class NavigationMap extends StatefulWidget {
  const NavigationMap({
    super.key,
    required this.currentPosition,
    required this.parkingPosition,
    required this.destinationPosition,
    required this.hasCurrentGpsFix,
    required this.isWalkingPhase,
    this.drivingRoute,
    this.walkingRoute,
    this.activeProgress,
    this.onNetworkUnavailable,
    this.height = 350,
  });

  final GeoPoint currentPosition;
  final GeoPoint parkingPosition;
  final GeoPoint? destinationPosition;
  final bool hasCurrentGpsFix;
  final bool isWalkingPhase;
  final NavigationRoute? drivingRoute;
  final NavigationRoute? walkingRoute;
  final NavigationProgress? activeProgress;
  final VoidCallback? onNetworkUnavailable;
  final double height;

  @override
  State<NavigationMap> createState() => _NavigationMapState();
}

class _NavigationMapState extends State<NavigationMap> {
  static const _initialZoom = 14.5;
  static const _minimumZoom = 4.0;
  static const _maximumZoom = 19.0;
  static final _openStreetMapCopyright = Uri.parse(
    'https://www.openstreetmap.org/copyright',
  );

  final MapController _mapController = MapController();
  final StreamController<void> _tileResetController =
      StreamController<void>.broadcast();

  bool _mapReady = false;
  bool _followingUser = true;
  bool _tilesUnavailable = false;
  bool _hasFittedRoutes = false;
  int _consecutiveTileErrors = 0;
  double _zoom = _initialZoom;

  @override
  void didUpdateWidget(covariant NavigationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final routesArrived =
        oldWidget.drivingRoute != widget.drivingRoute ||
        oldWidget.walkingRoute != widget.walkingRoute;
    if (routesArrived && !_hasFittedRoutes && _hasAnyRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitRoutes());
    }
    if (_samePoint(oldWidget.currentPosition, widget.currentPosition) ||
        !_followingUser ||
        !_mapReady) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_followingUser || !_mapReady) return;
      _mapController.move(_latLng(widget.currentPosition), _zoom);
    });
  }

  @override
  void dispose() {
    _tileResetController.close();
    _mapController.dispose();
    super.dispose();
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _zoom = camera.zoom;
    if (hasGesture && _followingUser) {
      setState(() => _followingUser = false);
    }
  }

  void _recenter() {
    if (!_mapReady) return;
    setState(() => _followingUser = true);
    _mapController.move(_latLng(widget.currentPosition), _zoom);
  }

  void _changeZoom(double delta) {
    if (!_mapReady) return;
    final nextZoom = (_zoom + delta).clamp(_minimumZoom, _maximumZoom);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  void _onTileError(TileImage _, Object _, StackTrace? _) {
    if (!mounted || _tilesUnavailable) return;
    _consecutiveTileErrors++;
    if (_consecutiveTileErrors < 3) return;
    setState(() => _tilesUnavailable = true);
    widget.onNetworkUnavailable?.call();
  }

  void _retryTiles() {
    setState(() {
      _tilesUnavailable = false;
      _consecutiveTileErrors = 0;
    });
    _tileResetController.add(null);
  }

  Future<void> _openAttribution() async {
    await launchUrl(
      _openStreetMapCopyright,
      mode: LaunchMode.externalApplication,
    );
  }

  bool get _hasAnyRoute =>
      widget.drivingRoute != null || widget.walkingRoute != null;

  List<LatLng> get _fitPoints => [
    ...?widget.drivingRoute?.points.map(_latLng),
    ...?widget.walkingRoute?.points.map(_latLng),
    _latLng(widget.currentPosition),
    _latLng(widget.parkingPosition),
    if (widget.destinationPosition != null)
      _latLng(widget.destinationPosition!),
  ];

  void _fitRoutes() {
    if (!mounted || !_mapReady || !_hasAnyRoute) return;
    _hasFittedRoutes = true;
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: _fitPoints,
        padding: const EdgeInsets.fromLTRB(42, 76, 42, 54),
        maxZoom: 16,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final dark = theme.brightness == Brightness.dark;
    final parkingOverlapsDestination =
        widget.destinationPosition != null &&
        _samePoint(widget.parkingPosition, widget.destinationPosition!);
    final routePolylines = _routePolylines(dark: dark);

    return Container(
      key: const Key('navigationMapContainer'),
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: scheme.surface, width: 4),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: .18),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            FlutterMap(
              key: const Key('interactiveNavigationMap'),
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _latLng(widget.currentPosition),
                initialZoom: _initialZoom,
                initialCameraFit: CameraFit.coordinates(
                  coordinates: _fitPoints,
                  padding: const EdgeInsets.fromLTRB(42, 76, 42, 54),
                  maxZoom: 16,
                ),
                minZoom: _minimumZoom,
                maxZoom: _maximumZoom,
                backgroundColor: dark
                    ? const Color(0xFF18242C)
                    : const Color(0xFFE8EEF1),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onMapReady: () {
                  _mapReady = true;
                  if (_hasAnyRoute) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _fitRoutes(),
                    );
                  }
                },
                onPositionChanged: _onPositionChanged,
              ),
              children: [
                if (!isFlutterTestEnvironment)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.smartparking.smart_parking',
                    maxNativeZoom: 19,
                    reset: _tileResetController.stream,
                    errorTileCallback: _onTileError,
                    evictErrorTileStrategy:
                        EvictErrorTileStrategy.notVisibleRespectMargin,
                    tileBuilder: dark ? darkModeTileBuilder : null,
                  ),
                if (routePolylines.isNotEmpty)
                  PolylineLayer(polylines: routePolylines),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _latLng(widget.currentPosition),
                      width: 56,
                      height: 56,
                      child: _MapMarker(
                        key: Key(
                          widget.hasCurrentGpsFix
                              ? 'gpsUserMarker'
                              : 'fallbackPositionMarker',
                        ),
                        color: widget.hasCurrentGpsFix
                            ? const Color(0xFF1565D8)
                            : const Color(0xFFF59E0B),
                        icon: widget.hasCurrentGpsFix
                            ? Icons.navigation_rounded
                            : Icons.location_searching_rounded,
                        semanticLabel: widget.hasCurrentGpsFix
                            ? l10n.currentGpsPosition
                            : l10n.fallbackNoGpsFix,
                      ),
                    ),
                    Marker(
                      point: _latLng(widget.parkingPosition),
                      width: 56,
                      height: 56,
                      alignment: parkingOverlapsDestination
                          ? const Alignment(1.1, 0)
                          : Alignment.center,
                      child: _MapMarker(
                        key: const Key('reservedParkingMarker'),
                        color: const Color(0xFF16803A),
                        icon: Icons.local_parking_rounded,
                        semanticLabel: l10n.reservedParking,
                      ),
                    ),
                    if (widget.destinationPosition != null)
                      Marker(
                        point: _latLng(widget.destinationPosition!),
                        width: 56,
                        height: 56,
                        alignment: parkingOverlapsDestination
                            ? const Alignment(-1.1, 0)
                            : Alignment.center,
                        child: _MapMarker(
                          key: const Key('finalDestinationMarker'),
                          color: const Color(0xFFC62828),
                          icon: Icons.flag_rounded,
                          semanticLabel: l10n.finalDestination,
                        ),
                      ),
                  ],
                ),
                SimpleAttributionLayer.singleLink(
                  text: '\u00A9 OpenStreetMap contributors',
                  onTap: _openAttribution,
                  alignment: Alignment.bottomLeft,
                  backgroundColor: scheme.surface.withValues(alpha: .92),
                  foregroundColor: scheme.onSurface,
                  textStyle: const TextStyle(fontSize: 10),
                ),
              ],
            ),
            Positioned(
              top: 10,
              left: 10,
              child: _MapLegend(
                hasCurrentGpsFix: widget.hasCurrentGpsFix,
                hasDestination: widget.destinationPosition != null,
                surfaceColor: scheme.surface.withValues(alpha: .94),
                foregroundColor: scheme.onSurface,
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Column(
                children: [
                  _MapControlButton(
                    key: const Key('zoomInMapButton'),
                    icon: Icons.add_rounded,
                    tooltip: l10n.zoomIn,
                    onPressed: () => _changeZoom(1),
                  ),
                  const SizedBox(height: 7),
                  _MapControlButton(
                    key: const Key('zoomOutMapButton'),
                    icon: Icons.remove_rounded,
                    tooltip: l10n.zoomOut,
                    onPressed: () => _changeZoom(-1),
                  ),
                  const SizedBox(height: 7),
                  _MapControlButton(
                    key: const Key('recenterMapButton'),
                    icon: _followingUser
                        ? Icons.gps_fixed_rounded
                        : Icons.my_location_rounded,
                    tooltip: _followingUser
                        ? l10n.followingCurrentPosition
                        : l10n.recenterCurrentPosition,
                    selected: _followingUser,
                    onPressed: _recenter,
                  ),
                ],
              ),
            ),
            if (_tilesUnavailable)
              Positioned.fill(
                child: ColoredBox(
                  key: const Key('mapOfflineFallback'),
                  color: scheme.surface.withValues(alpha: .92),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            color: scheme.onSurfaceVariant,
                            size: 40,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.mapDataUnavailable,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.textNavigationAvailable,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            key: const Key('retryMapTilesButton'),
                            onPressed: _retryTiles,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(l10n.retryMap),
                          ),
                        ],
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

  static LatLng _latLng(GeoPoint point) =>
      LatLng(point.latitude, point.longitude);

  List<Polyline> _routePolylines({required bool dark}) {
    final driving = widget.drivingRoute;
    final walking = widget.walkingRoute;
    final drivingActive = !widget.isWalkingPhase;
    final polylines = <Polyline>[];

    Polyline line({
      required List<GeoPoint> points,
      required Color color,
      required bool active,
      required StrokePattern pattern,
    }) => Polyline(
      points: points.map(_latLng).toList(growable: false),
      color: color.withValues(alpha: active ? 1 : .5),
      strokeWidth: active ? 7 : 4,
      borderStrokeWidth: active ? 2 : 1,
      borderColor: (dark ? Colors.black : Colors.white).withValues(
        alpha: active ? .75 : .45,
      ),
      pattern: pattern,
    );

    if (driving != null && !drivingActive) {
      polylines.add(
        line(
          points: driving.points,
          color: dark ? const Color(0xFF64B5F6) : const Color(0xFF1565C0),
          active: false,
          pattern: const StrokePattern.solid(),
        ),
      );
    }
    if (walking != null && drivingActive) {
      polylines.add(
        line(
          points: walking.points,
          color: dark ? const Color(0xFF81C784) : const Color(0xFF16803A),
          active: false,
          pattern: StrokePattern.dashed(segments: const [12, 8]),
        ),
      );
    }
    if (driving != null && drivingActive) {
      _addActiveProgressLines(
        polylines: polylines,
        route: driving,
        color: dark ? const Color(0xFF64B5F6) : const Color(0xFF1565C0),
        pattern: const StrokePattern.solid(),
        dark: dark,
        line: line,
      );
    }
    if (walking != null && !drivingActive) {
      _addActiveProgressLines(
        polylines: polylines,
        route: walking,
        color: dark ? const Color(0xFF81C784) : const Color(0xFF16803A),
        pattern: StrokePattern.dashed(segments: const [12, 8]),
        dark: dark,
        line: line,
      );
    }
    return polylines;
  }

  void _addActiveProgressLines({
    required List<Polyline> polylines,
    required NavigationRoute route,
    required Color color,
    required StrokePattern pattern,
    required bool dark,
    required Polyline Function({
      required List<GeoPoint> points,
      required Color color,
      required bool active,
      required StrokePattern pattern,
    })
    line,
  }) {
    final progress = widget.activeProgress;
    if (progress == null) {
      polylines.add(
        line(
          points: route.points,
          color: color,
          active: true,
          pattern: pattern,
        ),
      );
      return;
    }
    if (progress.traveledPoints.length >= 2) {
      polylines.add(
        line(
          points: progress.traveledPoints,
          color: dark ? const Color(0xFF9AA7B0) : const Color(0xFF7A858D),
          active: true,
          pattern: const StrokePattern.solid(),
        ),
      );
    }
    if (progress.remainingPoints.length >= 2) {
      polylines.add(
        line(
          points: progress.remainingPoints,
          color: color,
          active: true,
          pattern: pattern,
        ),
      );
    }
  }

  static bool _samePoint(GeoPoint first, GeoPoint second) =>
      (first.latitude - second.latitude).abs() < .0000001 &&
      (first.longitude - second.longitude).abs() < .0000001;
}

class _MapMarker extends StatelessWidget {
  const _MapMarker({
    super.key,
    required this.color,
    required this.icon,
    required this.semanticLabel,
  });

  final Color color;
  final IconData icon;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: Tooltip(
      message: semanticLabel,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 7,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    ),
  );
}

class _MapLegend extends StatelessWidget {
  const _MapLegend({
    required this.hasCurrentGpsFix,
    required this.hasDestination,
    required this.surfaceColor,
    required this.foregroundColor,
  });

  final bool hasCurrentGpsFix;
  final bool hasDestination;
  final Color surfaceColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: surfaceColor,
      borderRadius: BorderRadius.circular(11),
      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)],
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LegendItem(
            color: hasCurrentGpsFix
                ? const Color(0xFF1565D8)
                : const Color(0xFFF59E0B),
            label: hasCurrentGpsFix
                ? context.l10n.youGps
                : context.l10n.fallbackPosition,
            foregroundColor: foregroundColor,
          ),
          const SizedBox(height: 4),
          _LegendItem(
            color: const Color(0xFF16803A),
            label: context.l10n.reservedParking,
            foregroundColor: foregroundColor,
          ),
          if (hasDestination) ...[
            const SizedBox(height: 4),
            _LegendItem(
              color: const Color(0xFFC62828),
              label: context.l10n.finalDestination,
              foregroundColor: foregroundColor,
            ),
          ],
        ],
      ),
    ),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.foregroundColor,
  });

  final Color color;
  final String label;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: TextStyle(
          color: foregroundColor,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surface.withValues(alpha: .96),
      elevation: 3,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        constraints: const BoxConstraints.tightFor(width: 42, height: 42),
        padding: EdgeInsets.zero,
        icon: Icon(
          icon,
          size: 22,
          color: selected ? scheme.onPrimary : scheme.onSurface,
        ),
      ),
    );
  }
}
