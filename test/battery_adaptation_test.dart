import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/app.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/services/battery_level_source.dart';
import 'package:smart_parking/widgets/app_bottom_navigation.dart';

import 'test_database.dart';

class _FakeBatteryLevelSource implements BatteryLevelSource {
  _FakeBatteryLevelSource(this.level);

  int level;
  final _changes = StreamController<void>.broadcast(sync: true);
  Completer<int>? _nextRead;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<int> readLevel() {
    final delayed = _nextRead;
    if (delayed == null) return Future.value(level);
    _nextRead = null;
    return delayed.future;
  }

  Completer<int> delayNextRead() {
    final delayed = Completer<int>();
    _nextRead = delayed;
    return delayed;
  }

  void emitChange() => _changes.add(null);

  Future<void> close() => _changes.close();
}

Future<void> _pumpApp(WidgetTester tester, AppState state) => tester.pumpWidget(
  AppScope(
    notifier: state,
    child: SmartParkingApp(state: state),
  ),
);

void main() {
  test(
    'device readings are applied at startup and when the source changes',
    () async {
      final source = _FakeBatteryLevelSource(14);
      final fixture = await createTestFixture(batteryLevelSource: source);
      addTearDown(() async {
        await fixture.dispose();
        await source.close();
      });

      expect(fixture.state.batteryLevel, 14);
      expect(fixture.state.shouldSuggestBatterySaving, isTrue);

      source.level = 9;
      source.emitChange();
      await Future<void>.delayed(Duration.zero);

      expect(fixture.state.batterySavingForced, isTrue);
      expect(fixture.state.batterySavingActive, isTrue);
      expect(fixture.state.automaticBatterySavingNoticePending, isTrue);
    },
  );

  test(
    'manual preference is restored after forced power saving ends',
    () async {
      final fixture = await createTestFixture();
      addTearDown(fixture.dispose);
      final state = fixture.state;

      state.setSimulatedBatteryLevel(9);
      expect(state.batterySavingActive, isTrue);
      expect(state.batterySavingForced, isTrue);

      await state.setBatterySavingMode(false);
      expect(state.batterySavingActive, isTrue);

      state.setSimulatedBatteryLevel(12);
      expect(state.batterySavingForced, isFalse);
      expect(state.batterySavingActive, isFalse);
      expect(state.shouldSuggestBatterySaving, isTrue);

      state.setSimulatedBatteryLevel(20);
      await state.setBatterySavingMode(true);
      state.setSimulatedBatteryLevel(8);
      state.setSimulatedBatteryLevel(18);
      expect(state.batterySavingActive, isTrue);
      expect(state.manualBatterySavingActive, isTrue);
    },
  );

  test('exact threshold values select the correct adaptation', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;

    state.setSimulatedBatteryLevel(15);
    expect(state.shouldSuggestBatterySaving, isFalse);
    expect(state.batterySavingForced, isFalse);

    state.setSimulatedBatteryLevel(10);
    expect(state.shouldSuggestBatterySaving, isTrue);
    expect(state.batterySavingForced, isFalse);

    state.setSimulatedBatteryLevel(9);
    expect(state.shouldSuggestBatterySaving, isFalse);
    expect(state.batterySavingForced, isTrue);
    expect(state.batteryCritical, isFalse);

    state.setSimulatedBatteryLevel(5);
    expect(state.batterySavingForced, isTrue);
    expect(state.batteryCritical, isFalse);

    state.setSimulatedBatteryLevel(4);
    expect(state.batteryCritical, isTrue);
  });

  test(
    'periodic polling refreshes a level change without a stream event',
    () async {
      final source = _FakeBatteryLevelSource(20);
      final fixture = await createTestFixture(
        batteryLevelSource: source,
        batteryRefreshInterval: const Duration(milliseconds: 10),
      );
      addTearDown(() async {
        await fixture.dispose();
        await source.close();
      });

      source.level = 9;
      await Future<void>.delayed(const Duration(milliseconds: 35));

      expect(fixture.state.batteryLevel, 9);
      expect(fixture.state.batterySavingForced, isTrue);
    },
  );

  test('newer readings and simulation override stale native reads', () async {
    final source = _FakeBatteryLevelSource(20);
    final fixture = await createTestFixture(batteryLevelSource: source);
    addTearDown(() async {
      await fixture.dispose();
      await source.close();
    });
    final state = fixture.state;

    final staleRead = source.delayNextRead();
    final staleRefresh = state.refreshBatteryLevel();
    source.level = 9;
    await state.refreshBatteryLevel();
    staleRead.complete(80);
    await staleRefresh;
    expect(state.batteryLevel, 9);

    final nativeRead = source.delayNextRead();
    final nativeRefresh = state.refreshBatteryLevel();
    state.setSimulatedBatteryLevel(4);
    nativeRead.complete(80);
    await nativeRefresh;
    expect(state.batteryLevel, 4);
    expect(state.batteryCritical, isTrue);
  });

  test(
    'manual power-saving preference persists across state reloads',
    () async {
      final fixture = await createTestFixture();
      addTearDown(fixture.dispose);

      await fixture.state.setBatterySavingMode(true);
      final reloaded = await fixture.createAdditionalState();
      addTearDown(reloaded.closeLocation);

      expect(reloaded.manualBatterySavingActive, isTrue);
      expect(reloaded.batterySavingActive, isTrue);
    },
  );

  testWidgets('low-battery refusal is shown once per episode', (tester) async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await _pumpApp(tester, state);

    state.setSimulatedBatteryLevel(14);
    await tester.pumpAndSettle();
    expect(find.text('Low battery'), findsOneWidget);

    await tester.tap(find.text('No, thanks'));
    await tester.pumpAndSettle();
    state.setTab(1);
    await tester.pumpAndSettle();
    expect(find.text('Low battery'), findsNothing);

    state.setSimulatedBatteryLevel(15);
    await tester.pump();
    state.setSimulatedBatteryLevel(14);
    await tester.pumpAndSettle();
    expect(find.text('Low battery'), findsOneWidget);
  });

  testWidgets('automatic mode locks its Profile switch below ten percent', (
    tester,
  ) async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;
    state.setSimulatedBatteryLevel(9);
    state.setTab(3);

    await _pumpApp(tester, state);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Power saving mode was activated automatically because the battery is below 10%.',
      ),
      findsOneWidget,
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    final powerSwitch = tester.widget<Switch>(
      find.byKey(const Key('batterySavingSwitch')),
    );
    expect(powerSwitch.value, isTrue);
    expect(powerSwitch.onChanged, isNull);
  });

  testWidgets('returning to the foreground refreshes the real level', (
    tester,
  ) async {
    final source = _FakeBatteryLevelSource(20);
    final fixture = await createTestFixture(batteryLevelSource: source);
    addTearDown(() async {
      await fixture.dispose();
      await source.close();
    });
    await _pumpApp(tester, fixture.state);
    await tester.pumpAndSettle();

    source.level = 4;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(fixture.state.batteryLevel, 4);
    expect(find.byKey(const Key('criticalBatteryScreen')), findsOneWidget);
    unawaited(fixture.state.closeBatteryMonitoring());
  });

  testWidgets(
    'critical screen blocks and restores the existing shell in French',
    (tester) async {
      final fixture = await createTestFixture();
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.setLanguage('fr');
      state.setTab(2);

      await _pumpApp(tester, state);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(AppBottomNavigation))).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Route preserved')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Route preserved'), findsOneWidget);

      state.setSimulatedBatteryLevel(4);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('criticalBatteryScreen')), findsOneWidget);
      expect(find.text('Niveau de batterie critique'), findsWidgets);
      expect(
        find.text(
          'Veuillez recharger votre téléphone pour continuer à utiliser l\'application.',
        ),
        findsOneWidget,
      );
      expect(find.byType(AppBottomNavigation), findsNothing);

      state.setSimulatedBatteryLevel(5);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('criticalBatteryScreen')), findsNothing);
      expect(find.text('Route preserved'), findsOneWidget);
      expect(state.selectedTab, 2);
    },
  );
}
