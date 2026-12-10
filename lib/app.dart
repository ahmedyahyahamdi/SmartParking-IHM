import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/localization/localization_extension.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'models/user_profile.dart';
import 'providers/app_state.dart';
import 'screens/battery/critical_battery_screen.dart';
import 'screens/bookings/bookings_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/search/available_parking_screen.dart';
import 'widgets/app_bottom_navigation.dart';

class SmartParkingApp extends StatefulWidget {
  const SmartParkingApp({super.key, required this.state});

  final AppState state;

  @override
  State<SmartParkingApp> createState() => _SmartParkingAppState();
}

class _SmartParkingAppState extends State<SmartParkingApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  bool _batteryDialogOpen = false;
  bool _presentationScheduled = false;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.addListener(_scheduleBatteryPresentation);
    _scheduleBatteryPresentation();
  }

  @override
  void didUpdateWidget(covariant SmartParkingApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state == state) return;
    oldWidget.state.removeListener(_scheduleBatteryPresentation);
    state.addListener(_scheduleBatteryPresentation);
    _scheduleBatteryPresentation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      unawaited(state.handleAppResumed());
    }
  }

  void _scheduleBatteryPresentation() {
    if (!mounted || _presentationScheduled) return;
    _presentationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _presentationScheduled = false;
      if (mounted) _presentBatteryAdaptations();
    });
  }

  void _presentBatteryAdaptations() {
    final navigator = _navigatorKey.currentState;
    final navigatorContext = _navigatorKey.currentContext;
    if (navigator == null || navigatorContext == null) return;

    if (_batteryDialogOpen &&
        (state.batteryCritical || !state.shouldSuggestBatterySaving)) {
      navigator.pop();
      return;
    }
    if (state.batteryCritical) return;

    if (state.automaticBatterySavingNoticePending) {
      state.consumeAutomaticBatterySavingNotice();
      final l10n = AppLocalizations.of(navigatorContext)!;
      _messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.eco_rounded,
                  color: Theme.of(
                    navigatorContext,
                  ).snackBarTheme.contentTextStyle?.color,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.batteryAutoEnabledNotice)),
              ],
            ),
          ),
        );
    }

    if (!state.shouldSuggestBatterySaving || _batteryDialogOpen) return;
    final l10n = AppLocalizations.of(navigatorContext)!;
    _batteryDialogOpen = true;
    showDialog<bool>(
      context: navigatorContext,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.battery_2_bar_rounded),
        title: Text(l10n.batteryLowTitle),
        content: Text(l10n.batteryLowSuggestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.batteryDeclineAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.batteryEnableAction),
          ),
        ],
      ),
    ).then((accepted) {
      if (!mounted) return;
      _batteryDialogOpen = false;
      if (accepted == true) {
        state.acceptLowBatterySuggestion();
      } else if (accepted == false) {
        state.dismissLowBatterySuggestion();
      }
      _scheduleBatteryPresentation();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    state.removeListener(_scheduleBatteryPresentation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state,
    builder: (context, _) => MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appTitle,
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
      themeMode: switch (state.profile.appearanceMode) {
        AppearanceMode.system => ThemeMode.system,
        AppearanceMode.light => ThemeMode.light,
        AppearanceMode.dark => ThemeMode.dark,
      },
      themeAnimationDuration: state.batterySavingActive
          ? Duration.zero
          : const Duration(milliseconds: 200),
      builder: (context, child) {
        final navigator = child ?? const SizedBox.shrink();
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: theme.scaffoldBackgroundColor,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarContrastEnforced: false,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: TickerMode(
                  enabled: !state.batteryCritical,
                  child: ExcludeSemantics(
                    excluding: state.batteryCritical,
                    child: AbsorbPointer(
                      absorbing: state.batteryCritical,
                      child: navigator,
                    ),
                  ),
                ),
              ),
              if (state.batteryCritical)
                Positioned.fill(
                  child: CriticalBatteryScreen(level: state.batteryLevel),
                ),
            ],
          ),
        );
      },
      home: const MainShell(),
    ),
  );
}

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    const screens = <Widget>[
      HomeScreen(),
      AvailableParkingScreen(),
      BookingsScreen(),
      ProfileScreen(),
    ];
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: IndexedStack(index: state.selectedTab, children: screens),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: state.selectedTab,
        onTap: state.setTab,
      ),
    );
  }
}
