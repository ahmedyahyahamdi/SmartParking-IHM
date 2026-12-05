import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/app.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/l10n/app_localizations.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/booking/booking_screen.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';

import 'test_database.dart';

Widget localizedScreen(AppState state, Widget child) => AppScope(
  notifier: state,
  child: MaterialApp(
    locale: Locale(state.languageCode),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: child,
  ),
);

void main() {
  late TestFixture fixture;

  setUp(() async => fixture = await createTestFixture());
  tearDown(() => fixture.dispose());

  testWidgets('profile language selection updates every tab immediately', (
    tester,
  ) async {
    final state = fixture.state;
    state.setTab(3);
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: SmartParkingApp(state: state),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profile & Settings'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Français').last);
    await tester.pumpAndSettle();

    expect(state.languageCode, 'fr');
    expect(state.selectedTab, 3);
    expect(find.text('Langue'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    expect(tester.takeException(), isNull);

    state.setTab(0);
    await tester.pumpAndSettle();
    expect(find.text('Trouver un parking'), findsWidgets);

    state.setTab(1);
    await tester.pumpAndSettle();
    expect(find.text('Parkings disponibles'), findsOneWidget);

    state.setTab(2);
    await tester.pumpAndSettle();
    expect(find.text('Mes réservations'), findsOneWidget);
    expect(tester.takeException(), isNull);

    state.setBatterySavingMode(true);
    state.setTab(0);
    await tester.pumpAndSettle();
    expect(find.text('Mode économie d’énergie actif'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('French booking and navigation screens render without overflow', (
    tester,
  ) async {
    final state = fixture.state;
    await state.setLanguage('fr');
    final parking = state.filteredParkings.first;

    await tester.pumpWidget(
      localizedScreen(state, BookingScreen(parking: parking)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Confirmer la réservation'), findsWidgets);
    expect(tester.takeException(), isNull);

    final reservation = await state.confirmReservation(
      parking: parking,
      arrival: DateTime.now().add(const Duration(days: 1)),
      durationHours: 3,
    );
    state.destination = 'Musée du centre-ville';
    await tester.pumpWidget(
      localizedScreen(
        state,
        NavigationScreen(parking: parking, reservation: reservation),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vers votre parking'), findsOneWidget);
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
    expect(find.text("J'ai garé mon véhicule"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'selected language is persisted in the existing profile database',
    () async {
      final state = fixture.state;
      expect(state.languageCode, 'en');

      await state.setLanguage('fr');
      final reloadedState = await fixture.createAdditionalState();
      addTearDown(reloadedState.closeLocation);

      expect(reloadedState.languageCode, 'fr');
      expect(reloadedState.profile.language, 'fr');
    },
  );
}
