import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/services/routing_service.dart';
import 'package:smart_parking/widgets/navigation_map.dart';

import 'test_database.dart';

void main() {
  testWidgets('walking route and map use the selected destination', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(
        accessibilityNeeds: false,
        evPreference: EvPreference.never,
      ),
    );
    await state.searchDestination('Centre Urbain Nord');
    final parking = state.parkings.first;
    final reservation = await state.confirmReservation(
      parking: parking,
      arrival: DateTime(2030, 1, 25, 10),
      durationHours: 1,
    );
    await state.searchDestination('La Marsa');
    final saved = (await fixture.reservationRepository.getForUser(
      state.profile.id,
    )).singleWhere((item) => item.id == reservation.id);
    expect(saved.destinationName, 'Centre Urbain Nord');
    expect(saved.destinationPosition!.latitude, 36.839500);
    expect(saved.destinationPosition!.longitude, 10.197500);
    final bodies = <Map<String, dynamic>>[];
    final service = RoutingService(
      client: MockClient((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('', 500);
      }),
      retryDelay: Duration.zero,
      minimumRequestInterval: Duration.zero,
    );
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: MaterialApp(
          home: NavigationScreen(
            parking: parking,
            reservation: saved,
            routingService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pedestrian = bodies.firstWhere(
      (body) => body['costing'] == 'pedestrian',
    );
    final destination =
        (pedestrian['locations'] as List).last as Map<String, dynamic>;
    expect(destination['lat'], 36.839500);
    expect(destination['lon'], 10.197500);
    final map = tester.widget<NavigationMap>(find.byType(NavigationMap));
    expect(map.destinationPosition.latitude, 36.839500);
    expect(map.destinationPosition.longitude, 10.197500);
  });
}
