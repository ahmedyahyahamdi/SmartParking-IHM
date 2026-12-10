import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_parking/app.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/models/parking.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/repositories/parking_repository.dart';
import 'package:smart_parking/screens/bookings/bookings_screen.dart';
import 'package:smart_parking/screens/home/home_screen.dart';
import 'package:smart_parking/widgets/parking_card.dart';
import 'package:smart_parking/widgets/primary_button.dart';
import 'package:smart_parking/widgets/surface_card.dart';

import 'test_database.dart';

class _MissingParkingRepository extends ParkingRepository {
  _MissingParkingRepository(super.databaseService);

  @override
  Future<Parking?> getParkingById(
    int parkingId, {
    required DateTime arrival,
    required int durationMinutes,
  }) async => null;
}

Future<void> invokePrimaryButton(WidgetTester tester, Key key) async {
  final target = find.byKey(key);
  final scrollable = find.byType(Scrollable).first;
  await tester.scrollUntilVisible(target, 420, scrollable: scrollable);
  tester.widget<PrimaryButton>(target).onPressed!.call();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 40)),
  );
  await tester.pumpAndSettle();
}

Future<void> pumpHome(WidgetTester tester, AppState state) => tester.pumpWidget(
  AppScope(
    notifier: state,
    child: MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(body: HomeScreen()),
    ),
  ),
);

TextField field(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.byKey(Key(key)));

Future<void> disableGps(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('simulatedGpsSwitch')));
  await tester.pumpAndSettle();
}

Future<void> submitSearch(WidgetTester tester) =>
    invokePrimaryButton(tester, const Key('searchParkingButton'));

void main() {
  late TestFixture fixture;

  setUp(() async => fixture = await createTestFixture());
  tearDown(() => fixture.dispose());

  testWidgets('arbitrary non-empty destination opens parking results', (
    tester,
  ) async {
    final state = fixture.state;
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: SmartParkingApp(state: state),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'Waterfront Museum',
    );
    await submitSearch(tester);

    expect(find.text('Available Parking'), findsOneWidget);
    expect(find.text('Near Waterfront Museum'), findsOneWidget);
    final firstParkingName = state.filteredParkings.first.name;
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text(firstParkingName), findsWidgets);
    expect(state.destination, 'Waterfront Museum');
  });

  testWidgets('complete booking journey reaches simulated navigation', (
    tester,
  ) async {
    final state = fixture.state;
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: SmartParkingApp(state: state),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'University Campus',
    );
    await submitSearch(tester);

    final firstParkingName = state.filteredParkings.first.name;
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    final parkingName = find.text(firstParkingName).first;
    await tester.scrollUntilVisible(
      parkingName,
      420,
      scrollable: find.byType(Scrollable).first,
    );
    final cardFinder = find.ancestor(
      of: parkingName,
      matching: find.byType(ParkingCard),
    );
    tester.widget<ParkingCard>(cardFinder).onTap();
    await tester.pumpAndSettle();

    await invokePrimaryButton(tester, const Key('reserveNowButton'));
    await invokePrimaryButton(tester, const Key('confirmBookingButton'));
    expect(state.reservations, hasLength(1));

    final bookingScroll = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    bookingScroll.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Booking Confirmed!'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Not parked'), findsOneWidget);

    await invokePrimaryButton(tester, const Key('startNavigationButton'));
    expect(find.text('To Your Parking'), findsOneWidget);
    final navigationScrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    navigationScrollable.position.jumpTo(
      navigationScrollable.position.maxScrollExtent,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('arrivedButton')), findsNothing);
  });

  testWidgets('GPS ON fills and locks Central Park', (tester) async {
    await pumpHome(tester, fixture.state);

    final location = field(tester, 'currentLocationField');
    final gpsSwitch = tester.widget<Switch>(
      find.byKey(const Key('simulatedGpsSwitch')),
    );

    expect(gpsSwitch.value, isTrue);
    expect(location.controller!.text, 'Central Park');
    expect(location.readOnly, isTrue);
    expect(find.textContaining('Central Park fallback'), findsOneWidget);
  });

  testWidgets('GPS OFF makes current location editable', (tester) async {
    await pumpHome(tester, fixture.state);
    await disableGps(tester);

    final location = field(tester, 'currentLocationField');
    expect(location.readOnly, isFalse);
    expect(find.text('GPS off (simulated)'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('currentLocationField')),
      'Manual location',
    );
    expect(location.controller!.text, 'Manual location');
  });

  testWidgets('GPS OFF with Central Park allows the search', (tester) async {
    await pumpHome(tester, fixture.state);
    await disableGps(tester);
    await tester.enterText(
      find.byKey(const Key('currentLocationField')),
      '  CENTRAL PARK  ',
    );
    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'Airport Terminal',
    );

    await submitSearch(tester);

    expect(find.text('Available Parking'), findsOneWidget);
    expect(find.text('Near Airport Terminal'), findsOneWidget);
  });

  testWidgets('unknown manual location shows the adaptive popup', (
    tester,
  ) async {
    await pumpHome(tester, fixture.state);
    await disableGps(tester);
    await tester.enterText(
      find.byKey(const Key('currentLocationField')),
      'Unknown Avenue',
    );
    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'City Museum',
    );

    await submitSearch(tester);

    expect(
      find.byKey(const Key('locationNotRecognizedDialog')),
      findsOneWidget,
    );
    expect(find.text('Location not recognized'), findsOneWidget);
    expect(
      find.text(
        "We couldn't recognize your current location. Please enable GPS or enter your location manually.",
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('enableGpsButton')), findsOneWidget);
    expect(
      find.byKey(const Key('enterLocationManuallyButton')),
      findsOneWidget,
    );
    expect(find.text('Available Parking'), findsNothing);
  });

  testWidgets('Enable GPS corrects location and preserves destination', (
    tester,
  ) async {
    await pumpHome(tester, fixture.state);
    await disableGps(tester);
    await tester.enterText(
      find.byKey(const Key('currentLocationField')),
      'Unknown Avenue',
    );
    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'City Museum',
    );
    await submitSearch(tester);

    await tester.tap(find.byKey(const Key('enableGpsButton')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Switch>(find.byKey(const Key('simulatedGpsSwitch'))).value,
      isTrue,
    );
    expect(
      field(tester, 'currentLocationField').controller!.text,
      'Central Park',
    );
    expect(field(tester, 'currentLocationField').readOnly, isTrue);
    expect(field(tester, 'destinationField').controller!.text, 'City Museum');
    expect(find.text('Available Parking'), findsNothing);

    await submitSearch(tester);
    expect(find.text('Near City Museum'), findsOneWidget);
  });

  testWidgets('Enter location manually clears and focuses current location', (
    tester,
  ) async {
    await pumpHome(tester, fixture.state);
    await disableGps(tester);
    await tester.enterText(
      find.byKey(const Key('currentLocationField')),
      'Unknown Avenue',
    );
    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'City Museum',
    );
    await submitSearch(tester);

    await tester.tap(find.byKey(const Key('enterLocationManuallyButton')));
    await tester.pumpAndSettle();

    final location = field(tester, 'currentLocationField');
    expect(location.controller!.text, isEmpty);
    expect(location.readOnly, isFalse);
    expect(location.focusNode!.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(field(tester, 'destinationField').controller!.text, 'City Museum');
  });

  testWidgets('Cancel closes popup and preserves both fields', (tester) async {
    await pumpHome(tester, fixture.state);
    await disableGps(tester);
    await tester.enterText(
      find.byKey(const Key('currentLocationField')),
      'Unknown Avenue',
    );
    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'City Museum',
    );
    await submitSearch(tester);

    await tester.tap(find.byKey(const Key('cancelLocationDialogButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('locationNotRecognizedDialog')), findsNothing);
    expect(
      field(tester, 'currentLocationField').controller!.text,
      'Unknown Avenue',
    );
    expect(field(tester, 'destinationField').controller!.text, 'City Museum');
    expect(find.byKey(const Key('searchParkingButton')), findsOneWidget);
    expect(find.text('Available Parking'), findsNothing);
  });

  testWidgets('empty destination shows validation and stays home', (
    tester,
  ) async {
    await pumpHome(tester, fixture.state);

    await submitSearch(tester);

    expect(
      find.text('Enter a destination to find nearby parking.'),
      findsOneWidget,
    );
    expect(find.text('Available Parking'), findsNothing);
    expect(find.byKey(const Key('locationNotRecognizedDialog')), findsNothing);
  });

  test(
    'confirming a booking is coherent and decrements availability',
    () async {
      final state = fixture.state;
      final parking = state.parkings.first;
      final originalAvailability = parking.availableSpots;

      final reservation = await state.confirmReservation(
        parking: parking,
        arrival: DateTime(2027, 1, 25, 10),
        durationHours: 3,
      );

      expect(reservation.parkingName, parking.name);
      expect(reservation.address, parking.address);
      expect(reservation.totalPrice, parking.pricePerHour * 3);
      expect(state.parkings.first.availableSpots, originalAvailability - 1);
      expect(state.reservations, hasLength(1));
    },
  );

  testWidgets('bookings do not depend on the current search results', (
    tester,
  ) async {
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(accessibilityNeeds: false),
    );
    final reservedParking = state.parkings.first;
    final reservation = await state.confirmReservation(
      parking: reservedParking,
      arrival: DateTime(2027, 1, 25, 10),
      durationHours: 3,
    );

    state.parkings = const [];
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: BookingsScreen()),
        ),
      ),
    );

    expect(find.text(reservation.parkingName), findsOneWidget);
    expect(state.parkingForReservation(reservation)?.id, reservation.parkingId);
    expect(tester.takeException(), isNull);

    final bookingCard = find.ancestor(
      of: find.text(reservation.parkingName),
      matching: find.byType(SurfaceCard),
    );
    tester.widget<SurfaceCard>(bookingCard).onTap!.call();
    await tester.pumpAndSettle();
    expect(find.text('To Your Parking'), findsOneWidget);
  });

  testWidgets('a booking stays visible when its parking is unavailable', (
    tester,
  ) async {
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(accessibilityNeeds: false),
    );
    final reservation = await state.confirmReservation(
      parking: state.parkings.first,
      arrival: DateTime(2027, 1, 25, 10),
      durationHours: 3,
    );
    final missingParkingState = AppState(
      parkingRepository: _MissingParkingRepository(fixture.databaseService),
      profileRepository: fixture.profileRepository,
      reservationRepository: fixture.reservationRepository,
      searchService: fixture.searchService,
    );
    await missingParkingState.initialize();

    await tester.pumpWidget(
      AppScope(
        notifier: missingParkingState,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: BookingsScreen()),
        ),
      ),
    );

    expect(find.text(reservation.parkingName), findsOneWidget);
    expect(find.text(reservation.address), findsOneWidget);
    final bookingCard = find.ancestor(
      of: find.text(reservation.parkingName),
      matching: find.byType(SurfaceCard),
    );
    expect(tester.widget<SurfaceCard>(bookingCard).onTap, isNull);
    expect(tester.takeException(), isNull);
  });

  test('profile preferences persist locally', () async {
    final state = fixture.state;
    final notificationUpdate = state.setNotificationsEnabled(false);
    expect(state.profile.notificationsEnabled, isFalse);
    await notificationUpdate;
    await state.updateProfile(
      state.profile.copyWith(
        vehicleType: VehicleType.van,
        evPreference: EvPreference.always,
        accessibilityNeeds: false,
      ),
    );

    final reloaded = await fixture.createAdditionalState();
    expect(reloaded.profile.vehicleType, VehicleType.van);
    expect(reloaded.profile.evPreference, EvPreference.always);
    expect(reloaded.profile.accessibilityNeeds, isFalse);
    expect(reloaded.profile.notificationsEnabled, isFalse);
  });
}
