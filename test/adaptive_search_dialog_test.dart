import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/l10n/app_localizations.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/search/available_parking_screen.dart';

import 'test_database.dart';

void main() {
  for (final marine in [false, true]) {
    testWidgets(
      marine
          ? 'PMR dialog expands through both radii'
          : 'EV dialog expands to 1 km',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final fixture = (await tester.runAsync(createTestFixture))!;
        addTearDown(fixture.dispose);
        final state = fixture.state;
        await tester.runAsync(() async {
          await state.updateProfile(
            state.profile.copyWith(
              accessibilityNeeds: marine,
              evPreference: marine ? EvPreference.never : EvPreference.always,
              maxWalkingDistanceMeters: 500,
            ),
          );
          await state.searchDestination(
            marine ? 'Tunis Marine' : 'Gare Barcelone',
          );
        });
        await tester.pumpWidget(
          AppScope(
            notifier: state,
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: AvailableParkingScreen(standalone: true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            marine
                ? 'No accessible parking available'
                : 'No EV charging available',
          ),
          findsOneWidget,
        );
        expect(find.text('Expand search to 1 km'), findsOneWidget);
        await tester.tap(find.text('Expand search to 1 km'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pumpAndSettle();
        if (marine) {
          expect(find.text('No accessible parking available'), findsOneWidget);
          expect(find.text('Expand search to 2 km'), findsOneWidget);
          await tester.tap(find.text('Expand search to 2 km'));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 80)),
          );
          await tester.pumpAndSettle();
        }
        expect(state.lastSearchResult!.isSuccess, isTrue);
        expect(
          find.text(
            marine
                ? 'No accessible parking available'
                : 'No EV charging available',
          ),
          findsNothing,
        );
      },
    );
  }
}
