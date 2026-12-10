import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Parking'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get commonNotYet;

  /// No description provided for @commonConfirmArrival.
  ///
  /// In en, this message translates to:
  /// **'Confirm arrival'**
  String get commonConfirmArrival;

  /// No description provided for @currencyTnd.
  ///
  /// In en, this message translates to:
  /// **'{value} DT'**
  String currencyTnd(String value);

  /// No description provided for @distanceMeters.
  ///
  /// In en, this message translates to:
  /// **'{value} m'**
  String distanceMeters(String value);

  /// No description provided for @distanceKilometers.
  ///
  /// In en, this message translates to:
  /// **'{value} km'**
  String distanceKilometers(String value);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{value} min'**
  String durationMinutes(String value);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String durationHours(int count);

  /// No description provided for @durationShortHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String durationShortHours(int count);

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get navBookings;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @homeFindParking.
  ///
  /// In en, this message translates to:
  /// **'Find Parking'**
  String get homeFindParking;

  /// No description provided for @homeGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGoodMorning;

  /// No description provided for @homeDestinationHint.
  ///
  /// In en, this message translates to:
  /// **'Where are you going?'**
  String get homeDestinationHint;

  /// No description provided for @homeDestinationRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a destination to find nearby parking.'**
  String get homeDestinationRequired;

  /// No description provided for @homeCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current Location'**
  String get homeCurrentLocation;

  /// No description provided for @homeCurrentLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Enter current location'**
  String get homeCurrentLocationHint;

  /// No description provided for @homeSearchParking.
  ///
  /// In en, this message translates to:
  /// **'Search Parking'**
  String get homeSearchParking;

  /// No description provided for @homeEvCharging.
  ///
  /// In en, this message translates to:
  /// **'EV charging'**
  String get homeEvCharging;

  /// No description provided for @homeAccessible.
  ///
  /// In en, this message translates to:
  /// **'Accessible'**
  String get homeAccessible;

  /// No description provided for @homeBatterySavingActive.
  ///
  /// In en, this message translates to:
  /// **'Battery Saving Mode Active'**
  String get homeBatterySavingActive;

  /// No description provided for @homeMapHiddenPowerSaving.
  ///
  /// In en, this message translates to:
  /// **'Map hidden in power saving mode. Search remains available.'**
  String get homeMapHiddenPowerSaving;

  /// No description provided for @locationNotRecognizedTitle.
  ///
  /// In en, this message translates to:
  /// **'Location not recognized'**
  String get locationNotRecognizedTitle;

  /// No description provided for @locationNotRecognizedMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t recognize your current location. Please enable GPS or enter your location manually.'**
  String get locationNotRecognizedMessage;

  /// No description provided for @enableGps.
  ///
  /// In en, this message translates to:
  /// **'Enable GPS'**
  String get enableGps;

  /// No description provided for @enterLocationManually.
  ///
  /// In en, this message translates to:
  /// **'Enter location manually'**
  String get enterLocationManually;

  /// No description provided for @gpsOffSimulated.
  ///
  /// In en, this message translates to:
  /// **'GPS off (simulated)'**
  String get gpsOffSimulated;

  /// No description provided for @gpsActive.
  ///
  /// In en, this message translates to:
  /// **'GPS active'**
  String get gpsActive;

  /// No description provided for @gpsConnectingFallback.
  ///
  /// In en, this message translates to:
  /// **'GPS connecting · Central Park fallback'**
  String get gpsConnectingFallback;

  /// No description provided for @gpsPermissionDeniedFallback.
  ///
  /// In en, this message translates to:
  /// **'Permission denied · Central Park fallback'**
  String get gpsPermissionDeniedFallback;

  /// No description provided for @gpsPermissionBlockedFallback.
  ///
  /// In en, this message translates to:
  /// **'Permission blocked · Central Park fallback'**
  String get gpsPermissionBlockedFallback;

  /// No description provided for @gpsSystemOffFallback.
  ///
  /// In en, this message translates to:
  /// **'System GPS off · Central Park fallback'**
  String get gpsSystemOffFallback;

  /// No description provided for @gpsUnavailableFallback.
  ///
  /// In en, this message translates to:
  /// **'GPS unavailable · Central Park fallback'**
  String get gpsUnavailableFallback;

  /// No description provided for @availableParkingTitle.
  ///
  /// In en, this message translates to:
  /// **'Available Parking'**
  String get availableParkingTitle;

  /// No description provided for @filtersHelp.
  ///
  /// In en, this message translates to:
  /// **'Use the filters below to refine results.'**
  String get filtersHelp;

  /// No description provided for @nearDestination.
  ///
  /// In en, this message translates to:
  /// **'Near {destination}'**
  String nearDestination(String destination);

  /// No description provided for @mapDisabledPowerSaving.
  ///
  /// In en, this message translates to:
  /// **'Map disabled in power saving mode.'**
  String get mapDisabledPowerSaving;

  /// No description provided for @noParkingMatchesFilter.
  ///
  /// In en, this message translates to:
  /// **'No parking matches this filter.'**
  String get noParkingMatchesFilter;

  /// No description provided for @noParkingMatchesFilterMessage.
  ///
  /// In en, this message translates to:
  /// **'No parking currently meets this criterion. Availability may have changed.'**
  String get noParkingMatchesFilterMessage;

  /// No description provided for @showAllParkings.
  ///
  /// In en, this message translates to:
  /// **'Show all parking'**
  String get showAllParkings;

  /// No description provided for @exploreLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable your location'**
  String get exploreLocationTitle;

  /// No description provided for @exploreLocationMessage.
  ///
  /// In en, this message translates to:
  /// **'To identify the parking areas closest to your position, please enable your GPS.'**
  String get exploreLocationMessage;

  /// No description provided for @filterClosest.
  ///
  /// In en, this message translates to:
  /// **'Closest'**
  String get filterClosest;

  /// No description provided for @filterCheapest.
  ///
  /// In en, this message translates to:
  /// **'Cheapest'**
  String get filterCheapest;

  /// No description provided for @filterEv.
  ///
  /// In en, this message translates to:
  /// **'EV'**
  String get filterEv;

  /// No description provided for @filterAccessible.
  ///
  /// In en, this message translates to:
  /// **'Accessible'**
  String get filterAccessible;

  /// No description provided for @noEvTitle.
  ///
  /// In en, this message translates to:
  /// **'No EV charging available'**
  String get noEvTitle;

  /// No description provided for @noPmrTitle.
  ///
  /// In en, this message translates to:
  /// **'No accessible parking available'**
  String get noPmrTitle;

  /// No description provided for @noCompatibleTitle.
  ///
  /// In en, this message translates to:
  /// **'No compatible parking available'**
  String get noCompatibleTitle;

  /// No description provided for @noParkingTitle.
  ///
  /// In en, this message translates to:
  /// **'No parking available'**
  String get noParkingTitle;

  /// No description provided for @parkingAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Parking available'**
  String get parkingAvailableTitle;

  /// No description provided for @noEvMessage.
  ///
  /// In en, this message translates to:
  /// **'No parking spaces with EV charging are available within {radius} m of your destination.'**
  String noEvMessage(int radius);

  /// No description provided for @noPmrMessage.
  ///
  /// In en, this message translates to:
  /// **'No accessible parking spaces are available within {radius} m of your destination.'**
  String noPmrMessage(int radius);

  /// No description provided for @noCompatibleMessage.
  ///
  /// In en, this message translates to:
  /// **'No parking spaces match all your requirements within {radius} m of your destination.'**
  String noCompatibleMessage(int radius);

  /// No description provided for @noParkingMessage.
  ///
  /// In en, this message translates to:
  /// **'No parking spaces are currently available within {radius} m of your destination.'**
  String noParkingMessage(int radius);

  /// No description provided for @parkingAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Compatible parking spaces are available.'**
  String get parkingAvailableMessage;

  /// No description provided for @expandSearch.
  ///
  /// In en, this message translates to:
  /// **'Expand search to {kilometers} km'**
  String expandSearch(int kilometers);

  /// No description provided for @continueWithoutCharging.
  ///
  /// In en, this message translates to:
  /// **'Continue without charging'**
  String get continueWithoutCharging;

  /// No description provided for @parkingRecommended.
  ///
  /// In en, this message translates to:
  /// **'★  Recommended'**
  String get parkingRecommended;

  /// No description provided for @parkingApproximately.
  ///
  /// In en, this message translates to:
  /// **' approx.'**
  String get parkingApproximately;

  /// No description provided for @parkingEvCount.
  ///
  /// In en, this message translates to:
  /// **'{count} EV'**
  String parkingEvCount(int count);

  /// No description provided for @parkingPmrCount.
  ///
  /// In en, this message translates to:
  /// **'{count} accessible'**
  String parkingPmrCount(int count);

  /// No description provided for @parkingPerHour.
  ///
  /// In en, this message translates to:
  /// **'per hour'**
  String get parkingPerHour;

  /// No description provided for @parkingAvailableSpots.
  ///
  /// In en, this message translates to:
  /// **'●  {count, plural, =1{1 spot} other{{count} spots}}'**
  String parkingAvailableSpots(int count);

  /// No description provided for @parkingSavedFavorite.
  ///
  /// In en, this message translates to:
  /// **'Parking saved to favorites.'**
  String get parkingSavedFavorite;

  /// No description provided for @walkingTime.
  ///
  /// In en, this message translates to:
  /// **'Walking time'**
  String get walkingTime;

  /// No description provided for @drivingTime.
  ///
  /// In en, this message translates to:
  /// **'Driving time'**
  String get drivingTime;

  /// No description provided for @pricePerHour.
  ///
  /// In en, this message translates to:
  /// **'Price per hour'**
  String get pricePerHour;

  /// No description provided for @availableEvPmr.
  ///
  /// In en, this message translates to:
  /// **'Available · EV · Accessible'**
  String get availableEvPmr;

  /// No description provided for @amenities.
  ///
  /// In en, this message translates to:
  /// **'Amenities'**
  String get amenities;

  /// No description provided for @amenityEvCharging.
  ///
  /// In en, this message translates to:
  /// **'EV\nCharging'**
  String get amenityEvCharging;

  /// No description provided for @amenityAccessibleSpots.
  ///
  /// In en, this message translates to:
  /// **'Accessible\nSpots'**
  String get amenityAccessibleSpots;

  /// No description provided for @amenitySecurity.
  ///
  /// In en, this message translates to:
  /// **'CCTV /\nSecurity'**
  String get amenitySecurity;

  /// No description provided for @amenityCoveredParking.
  ///
  /// In en, this message translates to:
  /// **'Covered\nParking'**
  String get amenityCoveredParking;

  /// No description provided for @reserveNow.
  ///
  /// In en, this message translates to:
  /// **'Reserve Now'**
  String get reserveNow;

  /// No description provided for @pricePerHourValue.
  ///
  /// In en, this message translates to:
  /// **'{price} / h'**
  String pricePerHourValue(String price);

  /// No description provided for @bookingConfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking Confirmed'**
  String get bookingConfirmedTitle;

  /// No description provided for @confirmBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Booking'**
  String get confirmBookingTitle;

  /// No description provided for @bookingConfirmedHeading.
  ///
  /// In en, this message translates to:
  /// **'Booking Confirmed!'**
  String get bookingConfirmedHeading;

  /// No description provided for @reviewBooking.
  ///
  /// In en, this message translates to:
  /// **'Review your booking'**
  String get reviewBooking;

  /// No description provided for @parkingSpotReserved.
  ///
  /// In en, this message translates to:
  /// **'Your parking spot is reserved.'**
  String get parkingSpotReserved;

  /// No description provided for @chooseArrivalDuration.
  ///
  /// In en, this message translates to:
  /// **'Choose your arrival time and estimated duration.'**
  String get chooseArrivalDuration;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @arrivalTime.
  ///
  /// In en, this message translates to:
  /// **'Arrival Time'**
  String get arrivalTime;

  /// No description provided for @estimatedDuration.
  ///
  /// In en, this message translates to:
  /// **'Estimated Duration'**
  String get estimatedDuration;

  /// No description provided for @spotNumber.
  ///
  /// In en, this message translates to:
  /// **'Spot Number'**
  String get spotNumber;

  /// No description provided for @totalPrice.
  ///
  /// In en, this message translates to:
  /// **'Total Price'**
  String get totalPrice;

  /// No description provided for @confirming.
  ///
  /// In en, this message translates to:
  /// **'Confirming…'**
  String get confirming;

  /// No description provided for @startNavigation.
  ///
  /// In en, this message translates to:
  /// **'Start Navigation'**
  String get startNavigation;

  /// No description provided for @noCompatibleSpotError.
  ///
  /// In en, this message translates to:
  /// **'No compatible parking spot is available.'**
  String get noCompatibleSpotError;

  /// No description provided for @myBookings.
  ///
  /// In en, this message translates to:
  /// **'My Bookings'**
  String get myBookings;

  /// No description provided for @noBookingsYet.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet'**
  String get noBookingsYet;

  /// No description provided for @noBookingsMessage.
  ///
  /// In en, this message translates to:
  /// **'Find a nearby parking space and your reservation will appear here.'**
  String get noBookingsMessage;

  /// No description provided for @bookingArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get bookingArrived;

  /// No description provided for @bookingConfirmedStatus.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bookingConfirmedStatus;

  /// No description provided for @bookingParkedStatus.
  ///
  /// In en, this message translates to:
  /// **'Parked'**
  String get bookingParkedStatus;

  /// No description provided for @bookingNotParkedStatus.
  ///
  /// In en, this message translates to:
  /// **'Not parked'**
  String get bookingNotParkedStatus;

  /// No description provided for @bookingCancelledStatus.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingCancelledStatus;

  /// No description provided for @profileSettings.
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get profileSettings;

  /// No description provided for @premiumMember.
  ///
  /// In en, this message translates to:
  /// **'Premium Member'**
  String get premiumMember;

  /// No description provided for @myPreferences.
  ///
  /// In en, this message translates to:
  /// **'My Preferences'**
  String get myPreferences;

  /// No description provided for @vehicleType.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Type'**
  String get vehicleType;

  /// No description provided for @vehicleCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get vehicleCar;

  /// No description provided for @vehicleBike.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get vehicleBike;

  /// No description provided for @vehicleVan.
  ///
  /// In en, this message translates to:
  /// **'Van'**
  String get vehicleVan;

  /// No description provided for @evChargingPreference.
  ///
  /// In en, this message translates to:
  /// **'EV Charging\nPreference'**
  String get evChargingPreference;

  /// No description provided for @preferenceAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get preferenceAlways;

  /// No description provided for @preferenceIfAvailable.
  ///
  /// In en, this message translates to:
  /// **'If Available'**
  String get preferenceIfAvailable;

  /// No description provided for @preferenceNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get preferenceNever;

  /// No description provided for @accessibilityNeeds.
  ///
  /// In en, this message translates to:
  /// **'Accessibility\nNeeds'**
  String get accessibilityNeeds;

  /// No description provided for @accessibilityWheelchair.
  ///
  /// In en, this message translates to:
  /// **'Wheelchair'**
  String get accessibilityWheelchair;

  /// No description provided for @accessibilityVisual.
  ///
  /// In en, this message translates to:
  /// **'Visual'**
  String get accessibilityVisual;

  /// No description provided for @accessibilityHearing.
  ///
  /// In en, this message translates to:
  /// **'Hearing'**
  String get accessibilityHearing;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get appSettings;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Parking alerts, bookings & updates'**
  String get notificationsSubtitle;

  /// No description provided for @display.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get display;

  /// No description provided for @displaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Light or dark mode'**
  String get displaySubtitle;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @batterySavingMode.
  ///
  /// In en, this message translates to:
  /// **'Battery Saving Mode'**
  String get batterySavingMode;

  /// No description provided for @powerSavingActive.
  ///
  /// In en, this message translates to:
  /// **'Power saving mode is active'**
  String get powerSavingActive;

  /// No description provided for @powerSavingEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable simplified low-power interface'**
  String get powerSavingEnable;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'App language and region'**
  String get languageSubtitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @demoDestination.
  ///
  /// In en, this message translates to:
  /// **'Demo destination'**
  String get demoDestination;

  /// No description provided for @destinationNearby.
  ///
  /// In en, this message translates to:
  /// **'Destination nearby'**
  String get destinationNearby;

  /// No description provided for @reservedParkingNearby.
  ///
  /// In en, this message translates to:
  /// **'Reserved parking nearby'**
  String get reservedParkingNearby;

  /// No description provided for @confirmFinalArrivalMessage.
  ///
  /// In en, this message translates to:
  /// **'Your route progress indicates that you have reached the final destination. Confirm your arrival?'**
  String get confirmFinalArrivalMessage;

  /// No description provided for @confirmParkingArrivalMessage.
  ///
  /// In en, this message translates to:
  /// **'Your route progress indicates that you have reached the reserved parking. Confirm that you have parked?'**
  String get confirmParkingArrivalMessage;

  /// No description provided for @gpsRouteOrigin.
  ///
  /// In en, this message translates to:
  /// **'GPS route origin {latitude}, {longitude}'**
  String gpsRouteOrigin(String latitude, String longitude);

  /// No description provided for @centralParkGpsFallback.
  ///
  /// In en, this message translates to:
  /// **'Central Park (fallback - no current GPS fix)'**
  String get centralParkGpsFallback;

  /// No description provided for @centralParkManualFallback.
  ///
  /// In en, this message translates to:
  /// **'Central Park (manual fallback)'**
  String get centralParkManualFallback;

  /// No description provided for @destinationReached.
  ///
  /// In en, this message translates to:
  /// **'Destination Reached'**
  String get destinationReached;

  /// No description provided for @parkingArrivalTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached your destination!'**
  String get parkingArrivalTitle;

  /// No description provided for @parkingArrivalMessage.
  ///
  /// In en, this message translates to:
  /// **'You have successfully arrived at your selected parking. Thank you for using Smart Parking.'**
  String get parkingArrivalMessage;

  /// No description provided for @toYourDestination.
  ///
  /// In en, this message translates to:
  /// **'To Your Destination'**
  String get toYourDestination;

  /// No description provided for @toYourParking.
  ///
  /// In en, this message translates to:
  /// **'To Your Parking'**
  String get toYourParking;

  /// No description provided for @navigationLiveGps.
  ///
  /// In en, this message translates to:
  /// **'Navigation • Live GPS'**
  String get navigationLiveGps;

  /// No description provided for @navigationFallback.
  ///
  /// In en, this message translates to:
  /// **'Navigation • Fallback position'**
  String get navigationFallback;

  /// No description provided for @driveLeg.
  ///
  /// In en, this message translates to:
  /// **'1. Drive'**
  String get driveLeg;

  /// No description provided for @walkLeg.
  ///
  /// In en, this message translates to:
  /// **'2. Walk'**
  String get walkLeg;

  /// No description provided for @destinationReachedMessage.
  ///
  /// In en, this message translates to:
  /// **'You have reached {destination}.'**
  String destinationReachedMessage(String destination);

  /// No description provided for @vehicleRemainsParked.
  ///
  /// In en, this message translates to:
  /// **'Your vehicle remains parked at {parking}, spot {spot}. Your reservation remains confirmed.'**
  String vehicleRemainsParked(String parking, String spot);

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backToHome;

  /// No description provided for @textOnlyNavigation.
  ///
  /// In en, this message translates to:
  /// **'Power saving mode: text-only navigation.'**
  String get textOnlyNavigation;

  /// No description provided for @powerSavingNavigation.
  ///
  /// In en, this message translates to:
  /// **'Power-saving navigation'**
  String get powerSavingNavigation;

  /// No description provided for @remainingToParking.
  ///
  /// In en, this message translates to:
  /// **'Remaining to parking'**
  String get remainingToParking;

  /// No description provided for @repeatVoiceInstruction.
  ///
  /// In en, this message translates to:
  /// **'Repeat instruction'**
  String get repeatVoiceInstruction;

  /// No description provided for @enableVoiceGuidance.
  ///
  /// In en, this message translates to:
  /// **'Enable voice guidance'**
  String get enableVoiceGuidance;

  /// No description provided for @disableVoiceGuidance.
  ///
  /// In en, this message translates to:
  /// **'Disable voice guidance'**
  String get disableVoiceGuidance;

  /// No description provided for @voiceGuidanceOn.
  ///
  /// In en, this message translates to:
  /// **'Voice guidance on'**
  String get voiceGuidanceOn;

  /// No description provided for @voiceGuidanceOff.
  ///
  /// In en, this message translates to:
  /// **'Voice guidance off'**
  String get voiceGuidanceOff;

  /// No description provided for @voiceInstructionAhead.
  ///
  /// In en, this message translates to:
  /// **'In {distance}, {instruction}'**
  String voiceInstructionAhead(String distance, String instruction);

  /// No description provided for @voiceInstructionNow.
  ///
  /// In en, this message translates to:
  /// **'{instruction} now.'**
  String voiceInstructionNow(String instruction);

  /// No description provided for @voiceDeviationRerouting.
  ///
  /// In en, this message translates to:
  /// **'You have left your route. Recalculating.'**
  String get voiceDeviationRerouting;

  /// No description provided for @voiceRouteUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your new route is ready.'**
  String get voiceRouteUpdated;

  /// No description provided for @voiceArrivedAtDestination.
  ///
  /// In en, this message translates to:
  /// **'You have arrived at your destination.'**
  String get voiceArrivedAtDestination;

  /// No description provided for @travelDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get travelDistance;

  /// No description provided for @estimatedTime.
  ///
  /// In en, this message translates to:
  /// **'Estimated time'**
  String get estimatedTime;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @currentSpeed.
  ///
  /// In en, this message translates to:
  /// **'Current speed'**
  String get currentSpeed;

  /// No description provided for @speedKilometersPerHour.
  ///
  /// In en, this message translates to:
  /// **'{value} km/h'**
  String speedKilometersPerHour(String value);

  /// No description provided for @estimatedArrival.
  ///
  /// In en, this message translates to:
  /// **'Estimated arrival'**
  String get estimatedArrival;

  /// No description provided for @travelMode.
  ///
  /// In en, this message translates to:
  /// **'Travel mode'**
  String get travelMode;

  /// No description provided for @modeWalking.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get modeWalking;

  /// No description provided for @modeDriving.
  ///
  /// In en, this message translates to:
  /// **'Driving'**
  String get modeDriving;

  /// No description provided for @nextInstruction.
  ///
  /// In en, this message translates to:
  /// **'Next instruction'**
  String get nextInstruction;

  /// No description provided for @instructionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Instruction unavailable until the route is updated.'**
  String get instructionUnavailable;

  /// No description provided for @calculatingRoute.
  ///
  /// In en, this message translates to:
  /// **'Calculating route...'**
  String get calculatingRoute;

  /// No description provided for @noRouteInstruction.
  ///
  /// In en, this message translates to:
  /// **'No route instruction is available.'**
  String get noRouteInstruction;

  /// No description provided for @distanceToNextManeuver.
  ///
  /// In en, this message translates to:
  /// **'{distance} to the next maneuver'**
  String distanceToNextManeuver(String distance);

  /// No description provided for @from.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from;

  /// No description provided for @to.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get to;

  /// No description provided for @reservedSpot.
  ///
  /// In en, this message translates to:
  /// **'Reserved spot: {spot}'**
  String reservedSpot(String spot);

  /// No description provided for @routingPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Routing is provided by the external Valhalla service. The route origin, parking and destination coordinates are transmitted to calculate directions.'**
  String get routingPrivacy;

  /// No description provided for @routingSavedStale.
  ///
  /// In en, this message translates to:
  /// **' The displayed route is saved and is not currently updated.'**
  String get routingSavedStale;

  /// No description provided for @parkedMyCar.
  ///
  /// In en, this message translates to:
  /// **'I\'ve parked my car'**
  String get parkedMyCar;

  /// No description provided for @walkingRouteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The walking route to {destination} is not available yet.'**
  String walkingRouteUnavailable(String destination);

  /// No description provided for @walkingRouteNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {distance} on foot to {destination}.'**
  String walkingRouteNext(String distance, String destination);

  /// No description provided for @reachedMyDestination.
  ///
  /// In en, this message translates to:
  /// **'I\'ve reached my destination'**
  String get reachedMyDestination;

  /// No description provided for @trackingPausedNoGps.
  ///
  /// In en, this message translates to:
  /// **'Dynamic tracking is paused until a current GPS fix is available.'**
  String get trackingPausedNoGps;

  /// No description provided for @trackingGpsInaccurate.
  ///
  /// In en, this message translates to:
  /// **'GPS accuracy is too low. The last coherent route position is kept.'**
  String get trackingGpsInaccurate;

  /// No description provided for @trackingJumpIgnored.
  ///
  /// In en, this message translates to:
  /// **'An incoherent GPS jump was ignored. Navigation remains on the last coherent position.'**
  String get trackingJumpIgnored;

  /// No description provided for @trackingWaitingGps.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the first GPS position on this route.'**
  String get trackingWaitingGps;

  /// No description provided for @trackingActive.
  ///
  /// In en, this message translates to:
  /// **'Local route tracking is active. No new routing request is being sent.'**
  String get trackingActive;

  /// No description provided for @deviationGpsInaccurate.
  ///
  /// In en, this message translates to:
  /// **'GPS accuracy is insufficient — tracking temporarily paused.'**
  String get deviationGpsInaccurate;

  /// No description provided for @deviationPossible.
  ///
  /// In en, this message translates to:
  /// **'Possible deviation — checking position…'**
  String get deviationPossible;

  /// No description provided for @deviationRerouting.
  ///
  /// In en, this message translates to:
  /// **'Deviation detected — recalculating route…'**
  String get deviationRerouting;

  /// No description provided for @deviationRouteUpdated.
  ///
  /// In en, this message translates to:
  /// **'New route available'**
  String get deviationRouteUpdated;

  /// No description provided for @deviationReroutingFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to recalculate the route.'**
  String get deviationReroutingFailed;

  /// No description provided for @deviationGpsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'GPS unavailable — deviation detection paused.'**
  String get deviationGpsUnavailable;

  /// No description provided for @deviationOnRoute.
  ///
  /// In en, this message translates to:
  /// **'Navigation on the planned route.'**
  String get deviationOnRoute;

  /// No description provided for @retryRerouting.
  ///
  /// In en, this message translates to:
  /// **'Retry route recalculation'**
  String get retryRerouting;

  /// No description provided for @routeCalculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating the {mode} route...'**
  String routeCalculating(String mode);

  /// No description provided for @routeUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating the saved {mode} route...'**
  String routeUpdating(String mode);

  /// No description provided for @routeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No {mode} route is available.'**
  String routeUnavailable(String mode);

  /// No description provided for @routeSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved {mode} route: Internet is unavailable, so it is not updated.'**
  String routeSavedOffline(String mode);

  /// No description provided for @routeReady.
  ///
  /// In en, this message translates to:
  /// **'Valhalla {mode} route ready.'**
  String routeReady(String mode);

  /// No description provided for @retryRouteCalculation.
  ///
  /// In en, this message translates to:
  /// **'Retry route calculation'**
  String get retryRouteCalculation;

  /// No description provided for @routingTimeout.
  ///
  /// In en, this message translates to:
  /// **'The routing service did not respond in time.'**
  String get routingTimeout;

  /// No description provided for @routingNetwork.
  ///
  /// In en, this message translates to:
  /// **'The routing service could not be reached.'**
  String get routingNetwork;

  /// No description provided for @routingRateLimit.
  ///
  /// In en, this message translates to:
  /// **'The public routing service rate limit was reached.'**
  String get routingRateLimit;

  /// No description provided for @routingHttp.
  ///
  /// In en, this message translates to:
  /// **'The routing service returned HTTP {statusCode}.'**
  String routingHttp(int statusCode);

  /// No description provided for @routingInvalidResponse.
  ///
  /// In en, this message translates to:
  /// **'The routing service returned an invalid response.'**
  String get routingInvalidResponse;

  /// No description provided for @routingUnexpected.
  ///
  /// In en, this message translates to:
  /// **'The routing service returned an unexpected error.'**
  String get routingUnexpected;

  /// No description provided for @routingRouteOutdated.
  ///
  /// In en, this message translates to:
  /// **'The received route no longer matches the latest GPS position.'**
  String get routingRouteOutdated;

  /// No description provided for @gpsDiagnostic.
  ///
  /// In en, this message translates to:
  /// **'GPS diagnostic'**
  String get gpsDiagnostic;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @accuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracy;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @speedMetersPerSecond.
  ///
  /// In en, this message translates to:
  /// **'{value} m/s'**
  String speedMetersPerSecond(String value);

  /// No description provided for @lastGpsFix.
  ///
  /// In en, this message translates to:
  /// **'Last GPS fix'**
  String get lastGpsFix;

  /// No description provided for @gpsNoFixMapFallback.
  ///
  /// In en, this message translates to:
  /// **'No current GPS fix. The map uses the fallback position.'**
  String get gpsNoFixMapFallback;

  /// No description provided for @gpsOffMapFallback.
  ///
  /// In en, this message translates to:
  /// **'GPS is off. The map uses the manual fallback position.'**
  String get gpsOffMapFallback;

  /// No description provided for @gpsStatusInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get gpsStatusInactive;

  /// No description provided for @gpsStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get gpsStatusActive;

  /// No description provided for @gpsStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get gpsStatusConnecting;

  /// No description provided for @gpsStatusSimulatedOff.
  ///
  /// In en, this message translates to:
  /// **'Simulated off'**
  String get gpsStatusSimulatedOff;

  /// No description provided for @gpsStatusPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get gpsStatusPermissionDenied;

  /// No description provided for @gpsStatusPermissionBlocked.
  ///
  /// In en, this message translates to:
  /// **'Permission blocked'**
  String get gpsStatusPermissionBlocked;

  /// No description provided for @gpsStatusSystemOff.
  ///
  /// In en, this message translates to:
  /// **'System GPS off'**
  String get gpsStatusSystemOff;

  /// No description provided for @gpsStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get gpsStatusUnavailable;

  /// No description provided for @currentGpsPosition.
  ///
  /// In en, this message translates to:
  /// **'Current GPS position'**
  String get currentGpsPosition;

  /// No description provided for @fallbackNoGpsFix.
  ///
  /// In en, this message translates to:
  /// **'Fallback position, no current GPS fix'**
  String get fallbackNoGpsFix;

  /// No description provided for @reservedParking.
  ///
  /// In en, this message translates to:
  /// **'Reserved parking'**
  String get reservedParking;

  /// No description provided for @finalDestination.
  ///
  /// In en, this message translates to:
  /// **'Final destination'**
  String get finalDestination;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @followingCurrentPosition.
  ///
  /// In en, this message translates to:
  /// **'Following current position'**
  String get followingCurrentPosition;

  /// No description provided for @recenterCurrentPosition.
  ///
  /// In en, this message translates to:
  /// **'Recenter on current position'**
  String get recenterCurrentPosition;

  /// No description provided for @mapDataUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Map data unavailable'**
  String get mapDataUnavailable;

  /// No description provided for @textNavigationAvailable.
  ///
  /// In en, this message translates to:
  /// **'Text navigation remains available.'**
  String get textNavigationAvailable;

  /// No description provided for @retryMap.
  ///
  /// In en, this message translates to:
  /// **'Retry map'**
  String get retryMap;

  /// No description provided for @youGps.
  ///
  /// In en, this message translates to:
  /// **'You (GPS)'**
  String get youGps;

  /// No description provided for @fallbackPosition.
  ///
  /// In en, this message translates to:
  /// **'Fallback position'**
  String get fallbackPosition;

  /// No description provided for @batteryLowTitle.
  ///
  /// In en, this message translates to:
  /// **'Low battery'**
  String get batteryLowTitle;

  /// No description provided for @batteryLowSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Your battery is low. Would you like to enable power saving mode to extend its life?'**
  String get batteryLowSuggestion;

  /// No description provided for @batteryEnableAction.
  ///
  /// In en, this message translates to:
  /// **'Yes, enable'**
  String get batteryEnableAction;

  /// No description provided for @batteryDeclineAction.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get batteryDeclineAction;

  /// No description provided for @batteryAutoEnabledNotice.
  ///
  /// In en, this message translates to:
  /// **'Power saving mode was activated automatically because the battery is below 10%.'**
  String get batteryAutoEnabledNotice;

  /// No description provided for @batterySavingForced.
  ///
  /// In en, this message translates to:
  /// **'Required while the battery is below 10%'**
  String get batterySavingForced;

  /// No description provided for @batteryCriticalTitle.
  ///
  /// In en, this message translates to:
  /// **'Critical battery level'**
  String get batteryCriticalTitle;

  /// No description provided for @batteryCriticalMessage.
  ///
  /// In en, this message translates to:
  /// **'Your battery is almost empty. To preserve your phone\'s remaining battery life, Smart Parking is temporarily unavailable.'**
  String get batteryCriticalMessage;

  /// No description provided for @batteryCriticalInstruction.
  ///
  /// In en, this message translates to:
  /// **'Please charge your phone to continue using the application.'**
  String get batteryCriticalInstruction;

  /// No description provided for @batteryLevelPercent.
  ///
  /// In en, this message translates to:
  /// **'Battery level: {level}%'**
  String batteryLevelPercent(int level);

  /// No description provided for @tunisTunisia.
  ///
  /// In en, this message translates to:
  /// **'Tunis, Tunisia'**
  String get tunisTunisia;

  /// No description provided for @openAllDay.
  ///
  /// In en, this message translates to:
  /// **'Open 24/7'**
  String get openAllDay;

  /// No description provided for @openFiveAmToOneAm.
  ///
  /// In en, this message translates to:
  /// **'5:00 AM – 1:00 AM'**
  String get openFiveAmToOneAm;

  /// No description provided for @openSevenAmToTenPm.
  ///
  /// In en, this message translates to:
  /// **'7:00 AM – 10:00 PM'**
  String get openSevenAmToTenPm;

  /// No description provided for @parkingCityCenter.
  ///
  /// In en, this message translates to:
  /// **'City Center'**
  String get parkingCityCenter;

  /// No description provided for @parkingCentralStation.
  ///
  /// In en, this message translates to:
  /// **'Central Station'**
  String get parkingCentralStation;

  /// No description provided for @parkingMedina.
  ///
  /// In en, this message translates to:
  /// **'Medina'**
  String get parkingMedina;

  /// No description provided for @parkingAvenue.
  ///
  /// In en, this message translates to:
  /// **'Avenue'**
  String get parkingAvenue;

  /// No description provided for @parkingMunicipal.
  ///
  /// In en, this message translates to:
  /// **'Municipal'**
  String get parkingMunicipal;

  /// No description provided for @parkingRiverside.
  ///
  /// In en, this message translates to:
  /// **'Riverside'**
  String get parkingRiverside;

  /// No description provided for @parkingGreenParking.
  ///
  /// In en, this message translates to:
  /// **'Green Parking'**
  String get parkingGreenParking;

  /// No description provided for @parkingSmartGarage.
  ///
  /// In en, this message translates to:
  /// **'Smart Garage'**
  String get parkingSmartGarage;

  /// No description provided for @parkingBusinessCenter.
  ///
  /// In en, this message translates to:
  /// **'Business Center'**
  String get parkingBusinessCenter;

  /// No description provided for @parkingMallParking.
  ///
  /// In en, this message translates to:
  /// **'Mall Parking'**
  String get parkingMallParking;

  /// No description provided for @parkingUniversity.
  ///
  /// In en, this message translates to:
  /// **'University'**
  String get parkingUniversity;

  /// No description provided for @parkingEcoParking.
  ///
  /// In en, this message translates to:
  /// **'Eco Parking'**
  String get parkingEcoParking;

  /// No description provided for @parkingRoyalGarage.
  ///
  /// In en, this message translates to:
  /// **'Royal Garage'**
  String get parkingRoyalGarage;

  /// No description provided for @parkingParkAndRide.
  ///
  /// In en, this message translates to:
  /// **'Park & Ride'**
  String get parkingParkAndRide;

  /// No description provided for @parkingPremiumParking.
  ///
  /// In en, this message translates to:
  /// **'Premium Parking'**
  String get parkingPremiumParking;

  /// No description provided for @parkingSmartCentral.
  ///
  /// In en, this message translates to:
  /// **'Smart Central'**
  String get parkingSmartCentral;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
