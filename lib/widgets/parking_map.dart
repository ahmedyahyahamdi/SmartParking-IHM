import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/parking.dart';

class ParkingMap extends StatelessWidget {
  const ParkingMap({
    super.key,
    this.height = 210,
    this.showRoute = false,
    this.singleParking = false,
    this.parkings,
  });

  final double height;
  final bool showRoute;
  final bool singleParking;
  final List<Parking>? parkings;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      border: Border.all(
        color: Theme.of(context).colorScheme.surface,
        width: 4,
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .13),
          blurRadius: 20,
          offset: const Offset(0, 9),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/city_map.png',
            fit: BoxFit.cover,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.black.withValues(alpha: .45)
                : null,
            colorBlendMode: BlendMode.darken,
          ),
          if (showRoute) const CustomPaint(painter: _RoutePainter()),
          if (!singleParking && !showRoute) ...[
            if (parkings == null) ...[
              const Positioned(left: 70, top: 28, child: _ParkingPin()),
              const Positioned(right: 70, top: 42, child: _ParkingPin()),
              const Positioned(left: 96, bottom: 36, child: _ParkingPin()),
            ] else
              _ParkingMarkerLayer(parkings: parkings!),
          ],
          if (singleParking)
            const Align(
              alignment: Alignment(0, -.42),
              child: _ParkingPin(size: 58),
            ),
          if (showRoute)
            Positioned(right: 52, top: 65, child: const _ParkingPin(size: 58)),
          Positioned(
            left: showRoute ? 55 : null,
            right: showRoute ? null : 0,
            bottom: showRoute ? 45 : 0,
            top: showRoute ? null : 0,
            child: Center(
              child: Container(
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: const Color(0xFF1877E8),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: .30),
                      spreadRadius: 14,
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ParkingMarkerLayer extends StatelessWidget {
  const _ParkingMarkerLayer({required this.parkings});

  final List<Parking> parkings;

  @override
  Widget build(BuildContext context) {
    if (parkings.isEmpty) return const SizedBox.shrink();

    final latitudes = parkings.map((parking) => parking.latitude);
    final longitudes = parkings.map((parking) => parking.longitude);
    final minLatitude = latitudes.reduce((a, b) => a < b ? a : b);
    final maxLatitude = latitudes.reduce((a, b) => a > b ? a : b);
    final minLongitude = longitudes.reduce((a, b) => a < b ? a : b);
    final maxLongitude = longitudes.reduce((a, b) => a > b ? a : b);
    final latitudeRange = maxLatitude - minLatitude;
    final longitudeRange = maxLongitude - minLongitude;

    return LayoutBuilder(
      builder: (context, constraints) {
        const markerSize = 34.0;
        const padding = 10.0;
        final usableWidth = constraints.maxWidth - markerSize - padding * 2;
        final usableHeight = constraints.maxHeight - markerSize - padding * 2;
        return Stack(
          children: [
            for (final parking in parkings)
              Positioned(
                left:
                    padding +
                    (longitudeRange == 0
                        ? usableWidth / 2
                        : ((parking.longitude - minLongitude) /
                                  longitudeRange) *
                              usableWidth),
                top:
                    padding +
                    (latitudeRange == 0
                        ? usableHeight / 2
                        : (1 -
                                  (parking.latitude - minLatitude) /
                                      latitudeRange) *
                              usableHeight),
                child: _ParkingPin(
                  key: ValueKey('parking-map-pin-${parking.id}'),
                  size: markerSize,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ParkingPin extends StatelessWidget {
  const _ParkingPin({super.key, this.size = 45});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(size * .5),
        topRight: Radius.circular(size * .5),
        bottomLeft: Radius.circular(size * .5),
        bottomRight: Radius.circular(size * .12),
      ),
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .25),
          blurRadius: 8,
        ),
      ],
    ),
    transform: Matrix4.rotationZ(.78),
    alignment: Alignment.center,
    child: Transform.rotate(
      angle: -.78,
      child: Text(
        'P',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * .48,
        ),
      ),
    ),
  );
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .17, size.height * .82)
      ..cubicTo(
        size.width * .28,
        size.height * .82,
        size.width * .26,
        size.height * .62,
        size.width * .39,
        size.height * .62,
      )
      ..cubicTo(
        size.width * .58,
        size.height * .62,
        size.width * .48,
        size.height * .38,
        size.width * .65,
        size.height * .38,
      )
      ..lineTo(size.width * .78, size.height * .38)
      ..quadraticBezierTo(
        size.width * .84,
        size.height * .36,
        size.width * .84,
        size.height * .26,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF1677F2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
