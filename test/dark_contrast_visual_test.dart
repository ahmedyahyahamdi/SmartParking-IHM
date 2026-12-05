import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_parking/core/theme/app_colors.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/booking/booking_screen.dart';
import 'package:smart_parking/screens/bookings/bookings_screen.dart';
import 'package:smart_parking/screens/home/home_screen.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/screens/parking_details/parking_details_screen.dart';
import 'package:smart_parking/screens/profile/profile_screen.dart';
import 'package:smart_parking/screens/search/available_parking_screen.dart';

import 'test_database.dart';

const _auditRoot = Key('dark-audit-root');
late TestFixture _fixture;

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

Future<AppState> _darkState({bool batterySaving = true}) async {
  final state = _fixture.state;
  await state.updateProfile(
    state.profile.copyWith(accessibilityNeeds: false, darkMode: true),
  );
  state.setBatterySavingMode(batterySaving);
  return state;
}

Widget _auditApp(AppState state, Widget home) => RepaintBoundary(
  key: _auditRoot,
  child: AppScope(
    notifier: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: home,
    ),
  ),
);

Future<void> _capture(WidgetTester tester, String filename) async {
  await tester.pumpAndSettle();
  final context = tester.element(find.byKey(_auditRoot));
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
    find.byKey(_auditRoot),
    matchesGoldenFile('goldens/dark_audit_after/$filename.png'),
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

  test('dark semantic text colors meet WCAG AA contrast', () {
    final theme = AppTheme.dark;
    final scheme = theme.colorScheme;

    double contrast(Color foreground, Color background) {
      final light = foreground.computeLuminance();
      final dark = background.computeLuminance();
      return (light > dark ? light + .05 : dark + .05) /
          (light > dark ? dark + .05 : light + .05);
    }

    final pairs = <(Color, Color)>[
      (scheme.onSurface, scheme.surface),
      (scheme.onSurfaceVariant, scheme.surface),
      (scheme.onSurface, theme.scaffoldBackgroundColor),
      (scheme.onSurfaceVariant, theme.scaffoldBackgroundColor),
      (scheme.primary, scheme.surface),
      (scheme.secondary, scheme.surface),
      (scheme.onPrimaryContainer, scheme.primaryContainer),
      (scheme.onSecondaryContainer, scheme.secondaryContainer),
      (scheme.onPrimary, scheme.primary),
      (scheme.onSecondary, scheme.secondary),
      (scheme.onPrimary, AppColors.primaryBright),
      (scheme.onSecondary, AppColors.greenBright),
    ];

    for (final (foreground, background) in pairs) {
      expect(
        contrast(foreground, background),
        greaterThanOrEqualTo(4.5),
        reason:
            '${foreground.toARGB32().toRadixString(16)} on '
            '${background.toARGB32().toRadixString(16)}',
      );
    }
  });

  testWidgets('dark home visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState(batterySaving: false);
    await tester.pumpWidget(
      _auditApp(state, const Scaffold(body: HomeScreen())),
    );
    await _capture(tester, '00_home_dark');
  });

  testWidgets('dark home and battery saving visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    await tester.pumpWidget(
      _auditApp(state, const Scaffold(body: HomeScreen())),
    );
    await _capture(tester, '01_home');
  });

  testWidgets('dark available parking visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    await tester.pumpWidget(
      _auditApp(state, const AvailableParkingScreen(standalone: true)),
    );
    await _capture(tester, '02_available_parking');
  });

  testWidgets('dark parking details visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    await tester.pumpWidget(
      _auditApp(state, ParkingDetailsScreen(parking: state.parkings.first)),
    );
    await _capture(tester, '03_parking_details');
  });

  testWidgets('dark confirm booking visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    await tester.pumpWidget(
      _auditApp(state, BookingScreen(parking: state.parkings.first)),
    );
    await _capture(tester, '04_confirm_booking_top');

    await tester.scrollUntilVisible(
      find.byKey(const Key('confirmBookingButton')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await _capture(tester, '05_confirm_booking_actions');
  });

  testWidgets('dark bookings visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    await state.confirmReservation(
      parking: state.parkings.first,
      arrival: DateTime(2027, 1, 25, 10),
      durationHours: 3,
    );
    await tester.pumpWidget(
      _auditApp(state, const Scaffold(body: BookingsScreen())),
    );
    await _capture(tester, '06_bookings');
  });

  testWidgets('dark navigation visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    final parking = state.parkings.first;
    final reservation = await state.confirmReservation(
      parking: parking,
      arrival: DateTime(2027, 1, 25, 10),
      durationHours: 3,
    );
    await tester.pumpWidget(
      _auditApp(
        state,
        NavigationScreen(parking: parking, reservation: reservation),
      ),
    );
    await _capture(tester, '07_navigation');
  });

  testWidgets('dark profile visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    await tester.pumpWidget(
      _auditApp(state, const Scaffold(body: ProfileScreen())),
    );
    await _capture(tester, '08_profile');
  });

  testWidgets('dark adaptation dialog visual', (tester) async {
    _setMobileViewport(tester);
    final state = await _darkState();
    await tester.pumpWidget(
      _auditApp(state, const Scaffold(body: HomeScreen())),
    );
    await tester.tap(find.byKey(const Key('simulatedGpsSwitch')));
    await tester.enterText(
      find.byKey(const Key('currentLocationField')),
      'Unknown Avenue',
    );
    await tester.enterText(
      find.byKey(const Key('destinationField')),
      'City Museum',
    );
    await tester.tap(find.byKey(const Key('searchParkingButton')));
    await tester.pumpAndSettle();
    await _capture(tester, '09_adaptation_dialog');
  });
}
