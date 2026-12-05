import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_parking/app.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/models/reservation.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/booking/booking_screen.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/screens/parking_details/parking_details_screen.dart';
import 'package:smart_parking/screens/search/available_parking_screen.dart';
import 'package:smart_parking/widgets/primary_button.dart';

import 'test_database.dart';

const _goldenKey = Key('golden-root');
late TestFixture _fixture;

Future<AppState> _createState() async => _fixture.state;

void _setMobileViewport(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(471, 837)
    ..devicePixelRatio = 1;
  addTearDown(() {
    tester.view
      ..resetPhysicalSize()
      ..resetDevicePixelRatio();
  });
}

Widget _goldenApp(AppState state, Widget child) => RepaintBoundary(
  key: _goldenKey,
  child: AppScope(
    notifier: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: child,
    ),
  ),
);

Future<void> _capture(WidgetTester tester, String filename) async {
  await tester.pumpAndSettle();
  final context = tester.element(find.byKey(_goldenKey));
  const assets = <String>[
    'assets/illustrations/parking_hero.png',
    'assets/illustrations/booking_success.png',
    'assets/images/city_map.png',
    'assets/images/alex_carter.png',
    'assets/images/city_center_garage.png',
    'assets/images/riverside_parking.png',
    'assets/images/lakeside_parkade.png',
  ];
  await tester.runAsync(() async {
    for (final asset in assets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
  await expectLater(
    find.byKey(_goldenKey),
    matchesGoldenFile('goldens/$filename.png'),
  );
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Black.ttf'));
    await loader.load();
    final materialIcons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await materialIcons.load();
  });

  setUp(() async => _fixture = await createTestFixture());
  tearDown(() => _fixture.dispose());

  testWidgets('home visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _createState();
    await tester.pumpWidget(
      RepaintBoundary(
        key: _goldenKey,
        child: AppScope(
          notifier: state,
          child: SmartParkingApp(state: state),
        ),
      ),
    );
    await _capture(tester, '01_home');
  });

  testWidgets('available parking visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _createState();
    await tester.pumpWidget(
      _goldenApp(state, const AvailableParkingScreen(standalone: true)),
    );
    await _capture(tester, '02_available_parking');
  });

  testWidgets('parking details visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _createState();
    await tester.pumpWidget(
      _goldenApp(state, ParkingDetailsScreen(parking: state.parkings.first)),
    );
    await _capture(tester, '03_parking_details');
  });

  testWidgets('confirmed booking visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _createState();
    await tester.pumpWidget(
      _goldenApp(state, BookingScreen(parking: state.parkings.first)),
    );
    final button = find.byKey(const Key('confirmBookingButton'));
    await tester.scrollUntilVisible(
      button,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    tester.widget<PrimaryButton>(button).onPressed!.call();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pumpAndSettle();
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await _capture(tester, '04_booking_confirmation');
  });

  testWidgets('navigation visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _createState();
    await state.updateProfile(
      state.profile.copyWith(accessibilityNeeds: false),
    );
    final parking = state.parkings.first;
    final Reservation reservation = await state.confirmReservation(
      parking: parking,
      arrival: DateTime(2027, 1, 25, 10),
      durationHours: 3,
    );
    await tester.pumpWidget(
      _goldenApp(
        state,
        NavigationScreen(parking: parking, reservation: reservation),
      ),
    );
    await _capture(tester, '05_navigation');
  });

  testWidgets('profile visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _createState()
      ..setTab(3);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _goldenKey,
        child: AppScope(
          notifier: state,
          child: SmartParkingApp(state: state),
        ),
      ),
    );
    await _capture(tester, '06_profile_settings');
  });
}
