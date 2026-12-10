import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/app.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/home/home_screen.dart';
import 'package:smart_parking/screens/search/available_parking_screen.dart';
import 'package:smart_parking/widgets/app_bottom_navigation.dart';

import 'test_database.dart';

void main() {
  late TestFixture fixture;

  setUp(() async => fixture = await createTestFixture());
  tearDown(() => fixture.dispose());

  testWidgets('header profile photo selects the existing Profile tab', (
    tester,
  ) async {
    final state = fixture.state;
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: SmartParkingApp(state: state),
      ),
    );

    Navigator.of(tester.element(find.byType(HomeScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => const AvailableParkingScreen(standalone: true),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    expect(state.selectedTab, 3);
    expect(find.text('Profile & Settings'), findsOneWidget);
    expect(
      tester
          .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
          .currentIndex,
      3,
    );
    expect(find.byType(AvailableParkingScreen), findsNothing);
  });

  testWidgets('profile photo is disabled on the Profile page', (tester) async {
    final state = fixture.state..setTab(3);
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: SmartParkingApp(state: state),
      ),
    );
    await tester.pumpAndSettle();

    final avatarInkWell = find.descendant(
      of: find.byTooltip('Profile'),
      matching: find.byType(InkWell),
    );
    expect(tester.widget<InkWell>(avatarInkWell).onTap, isNull);
    expect(state.selectedTab, 3);
  });
}
