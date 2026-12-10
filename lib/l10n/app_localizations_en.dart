// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Parking';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonNotYet => 'Not yet';

  @override
  String get commonConfirmArrival => 'Confirm arrival';

  @override
  String currencyTnd(String value) {
    return '$value DT';
  }

  @override
  String distanceMeters(String value) {
    return '$value m';
  }

  @override
  String distanceKilometers(String value) {
    return '$value km';
  }

  @override
  String durationMinutes(String value) {
    return '$value min';
  }

  @override
  String durationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String durationShortHours(int count) {
    return '$count h';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Explore';

  @override
  String get navBookings => 'Bookings';

  @override
  String get navProfile => 'Profile';

  @override
  String get homeFindParking => 'Find Parking';

  @override
  String get homeGoodMorning => 'Good morning';

  @override
  String get homeDestinationHint => 'Where are you going?';

  @override
  String get homeDestinationRequired =>
      'Enter a destination to find nearby parking.';

  @override
  String get homeCurrentLocation => 'Current Location';

  @override
  String get homeCurrentLocationHint => 'Enter current location';

  @override
  String get homeSearchParking => 'Search Parking';

  @override
  String get homeEvCharging => 'EV charging';

  @override
  String get homeAccessible => 'Accessible';

  @override
  String get homeBatterySavingActive => 'Battery Saving Mode Active';

  @override
  String get homeMapHiddenPowerSaving =>
      'Map hidden in power saving mode. Search remains available.';

  @override
  String get locationNotRecognizedTitle => 'Location not recognized';

  @override
  String get locationNotRecognizedMessage =>
      'We couldn\'t recognize your current location. Please enable GPS or enter your location manually.';

  @override
  String get enableGps => 'Enable GPS';

  @override
  String get enterLocationManually => 'Enter location manually';

  @override
  String get gpsOffSimulated => 'GPS off (simulated)';

  @override
  String get gpsActive => 'GPS active';

  @override
  String get gpsConnectingFallback => 'GPS connecting · Central Park fallback';

  @override
  String get gpsPermissionDeniedFallback =>
      'Permission denied · Central Park fallback';

  @override
  String get gpsPermissionBlockedFallback =>
      'Permission blocked · Central Park fallback';

  @override
  String get gpsSystemOffFallback => 'System GPS off · Central Park fallback';

  @override
  String get gpsUnavailableFallback =>
      'GPS unavailable · Central Park fallback';

  @override
  String get availableParkingTitle => 'Available Parking';

  @override
  String get filtersHelp => 'Use the filters below to refine results.';

  @override
  String nearDestination(String destination) {
    return 'Near $destination';
  }

  @override
  String get mapDisabledPowerSaving => 'Map disabled in power saving mode.';

  @override
  String get noParkingMatchesFilter => 'No parking matches this filter.';

  @override
  String get noParkingMatchesFilterMessage =>
      'No parking currently meets this criterion. Availability may have changed.';

  @override
  String get showAllParkings => 'Show all parking';

  @override
  String get exploreLocationTitle => 'Enable your location';

  @override
  String get exploreLocationMessage =>
      'To identify the parking areas closest to your position, please enable your GPS.';

  @override
  String get filterClosest => 'Closest';

  @override
  String get filterCheapest => 'Cheapest';

  @override
  String get filterEv => 'EV';

  @override
  String get filterAccessible => 'Accessible';

  @override
  String get noEvTitle => 'No EV charging available';

  @override
  String get noPmrTitle => 'No accessible parking available';

  @override
  String get noCompatibleTitle => 'No compatible parking available';

  @override
  String get noParkingTitle => 'No parking available';

  @override
  String get parkingAvailableTitle => 'Parking available';

  @override
  String noEvMessage(int radius) {
    return 'No parking spaces with EV charging are available within $radius m of your destination.';
  }

  @override
  String noPmrMessage(int radius) {
    return 'No accessible parking spaces are available within $radius m of your destination.';
  }

  @override
  String noCompatibleMessage(int radius) {
    return 'No parking spaces match all your requirements within $radius m of your destination.';
  }

  @override
  String noParkingMessage(int radius) {
    return 'No parking spaces are currently available within $radius m of your destination.';
  }

  @override
  String get parkingAvailableMessage =>
      'Compatible parking spaces are available.';

  @override
  String expandSearch(int kilometers) {
    return 'Expand search to $kilometers km';
  }

  @override
  String get continueWithoutCharging => 'Continue without charging';

  @override
  String get parkingRecommended => '★  Recommended';

  @override
  String get parkingApproximately => ' approx.';

  @override
  String parkingEvCount(int count) {
    return '$count EV';
  }

  @override
  String parkingPmrCount(int count) {
    return '$count accessible';
  }

  @override
  String get parkingPerHour => 'per hour';

  @override
  String parkingAvailableSpots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spots',
      one: '1 spot',
    );
    return '●  $_temp0';
  }

  @override
  String get parkingSavedFavorite => 'Parking saved to favorites.';

  @override
  String get walkingTime => 'Walking time';

  @override
  String get drivingTime => 'Driving time';

  @override
  String get pricePerHour => 'Price per hour';

  @override
  String get availableEvPmr => 'Available · EV · Accessible';

  @override
  String get amenities => 'Amenities';

  @override
  String get amenityEvCharging => 'EV\nCharging';

  @override
  String get amenityAccessibleSpots => 'Accessible\nSpots';

  @override
  String get amenitySecurity => 'CCTV /\nSecurity';

  @override
  String get amenityCoveredParking => 'Covered\nParking';

  @override
  String get reserveNow => 'Reserve Now';

  @override
  String pricePerHourValue(String price) {
    return '$price / h';
  }

  @override
  String get bookingConfirmedTitle => 'Booking Confirmed';

  @override
  String get confirmBookingTitle => 'Confirm Booking';

  @override
  String get bookingConfirmedHeading => 'Booking Confirmed!';

  @override
  String get reviewBooking => 'Review your booking';

  @override
  String get parkingSpotReserved => 'Your parking spot is reserved.';

  @override
  String get chooseArrivalDuration =>
      'Choose your arrival time and estimated duration.';

  @override
  String get date => 'Date';

  @override
  String get arrivalTime => 'Arrival Time';

  @override
  String get estimatedDuration => 'Estimated Duration';

  @override
  String get spotNumber => 'Spot Number';

  @override
  String get totalPrice => 'Total Price';

  @override
  String get confirming => 'Confirming…';

  @override
  String get startNavigation => 'Start Navigation';

  @override
  String get noCompatibleSpotError =>
      'No compatible parking spot is available.';

  @override
  String get myBookings => 'My Bookings';

  @override
  String get noBookingsYet => 'No bookings yet';

  @override
  String get noBookingsMessage =>
      'Find a nearby parking space and your reservation will appear here.';

  @override
  String get bookingArrived => 'Arrived';

  @override
  String get bookingConfirmedStatus => 'Confirmed';

  @override
  String get bookingParkedStatus => 'Parked';

  @override
  String get bookingNotParkedStatus => 'Not parked';

  @override
  String get bookingCancelledStatus => 'Cancelled';

  @override
  String get profileSettings => 'Profile & Settings';

  @override
  String get premiumMember => 'Premium Member';

  @override
  String get myPreferences => 'My Preferences';

  @override
  String get vehicleType => 'Vehicle Type';

  @override
  String get vehicleCar => 'Car';

  @override
  String get vehicleBike => 'Bike';

  @override
  String get vehicleVan => 'Van';

  @override
  String get evChargingPreference => 'EV Charging\nPreference';

  @override
  String get preferenceAlways => 'Always';

  @override
  String get preferenceIfAvailable => 'If Available';

  @override
  String get preferenceNever => 'Never';

  @override
  String get accessibilityNeeds => 'Accessibility\nNeeds';

  @override
  String get accessibilityWheelchair => 'Wheelchair';

  @override
  String get accessibilityVisual => 'Visual';

  @override
  String get accessibilityHearing => 'Hearing';

  @override
  String get appSettings => 'App Settings';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsSubtitle => 'Parking alerts, bookings & updates';

  @override
  String get display => 'Display';

  @override
  String get displaySubtitle => 'Light or dark mode';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get batterySavingMode => 'Battery Saving Mode';

  @override
  String get powerSavingActive => 'Power saving mode is active';

  @override
  String get powerSavingEnable => 'Enable simplified low-power interface';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'App language and region';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get demoDestination => 'Demo destination';

  @override
  String get destinationNearby => 'Destination nearby';

  @override
  String get reservedParkingNearby => 'Reserved parking nearby';

  @override
  String get confirmFinalArrivalMessage =>
      'Your route progress indicates that you have reached the final destination. Confirm your arrival?';

  @override
  String get confirmParkingArrivalMessage =>
      'Your route progress indicates that you have reached the reserved parking. Confirm that you have parked?';

  @override
  String gpsRouteOrigin(String latitude, String longitude) {
    return 'GPS route origin $latitude, $longitude';
  }

  @override
  String get centralParkGpsFallback =>
      'Central Park (fallback - no current GPS fix)';

  @override
  String get centralParkManualFallback => 'Central Park (manual fallback)';

  @override
  String get destinationReached => 'Destination Reached';

  @override
  String get parkingArrivalTitle => 'You\'ve reached your destination!';

  @override
  String get parkingArrivalMessage =>
      'You have successfully arrived at your selected parking. Thank you for using Smart Parking.';

  @override
  String get toYourDestination => 'To Your Destination';

  @override
  String get toYourParking => 'To Your Parking';

  @override
  String get navigationLiveGps => 'Navigation • Live GPS';

  @override
  String get navigationFallback => 'Navigation • Fallback position';

  @override
  String get driveLeg => '1. Drive';

  @override
  String get walkLeg => '2. Walk';

  @override
  String destinationReachedMessage(String destination) {
    return 'You have reached $destination.';
  }

  @override
  String vehicleRemainsParked(String parking, String spot) {
    return 'Your vehicle remains parked at $parking, spot $spot. Your reservation remains confirmed.';
  }

  @override
  String get backToHome => 'Back to Home';

  @override
  String get textOnlyNavigation => 'Power saving mode: text-only navigation.';

  @override
  String get powerSavingNavigation => 'Power-saving navigation';

  @override
  String get remainingToParking => 'Remaining to parking';

  @override
  String get repeatVoiceInstruction => 'Repeat instruction';

  @override
  String get enableVoiceGuidance => 'Enable voice guidance';

  @override
  String get disableVoiceGuidance => 'Disable voice guidance';

  @override
  String get voiceGuidanceOn => 'Voice guidance on';

  @override
  String get voiceGuidanceOff => 'Voice guidance off';

  @override
  String voiceInstructionAhead(String distance, String instruction) {
    return 'In $distance, $instruction';
  }

  @override
  String voiceInstructionNow(String instruction) {
    return '$instruction now.';
  }

  @override
  String get voiceDeviationRerouting =>
      'You have left your route. Recalculating.';

  @override
  String get voiceRouteUpdated => 'Your new route is ready.';

  @override
  String get voiceArrivedAtDestination =>
      'You have arrived at your destination.';

  @override
  String get travelDistance => 'Distance';

  @override
  String get estimatedTime => 'Estimated time';

  @override
  String get progress => 'Progress';

  @override
  String get currentSpeed => 'Current speed';

  @override
  String speedKilometersPerHour(String value) {
    return '$value km/h';
  }

  @override
  String get estimatedArrival => 'Estimated arrival';

  @override
  String get travelMode => 'Travel mode';

  @override
  String get modeWalking => 'Walking';

  @override
  String get modeDriving => 'Driving';

  @override
  String get nextInstruction => 'Next instruction';

  @override
  String get instructionUnavailable =>
      'Instruction unavailable until the route is updated.';

  @override
  String get calculatingRoute => 'Calculating route...';

  @override
  String get noRouteInstruction => 'No route instruction is available.';

  @override
  String distanceToNextManeuver(String distance) {
    return '$distance to the next maneuver';
  }

  @override
  String get from => 'From';

  @override
  String get to => 'To';

  @override
  String reservedSpot(String spot) {
    return 'Reserved spot: $spot';
  }

  @override
  String get routingPrivacy =>
      'Routing is provided by the external Valhalla service. The route origin, parking and destination coordinates are transmitted to calculate directions.';

  @override
  String get routingSavedStale =>
      ' The displayed route is saved and is not currently updated.';

  @override
  String get parkedMyCar => 'I\'ve parked my car';

  @override
  String walkingRouteUnavailable(String destination) {
    return 'The walking route to $destination is not available yet.';
  }

  @override
  String walkingRouteNext(String distance, String destination) {
    return 'Next: $distance on foot to $destination.';
  }

  @override
  String get reachedMyDestination => 'I\'ve reached my destination';

  @override
  String get trackingPausedNoGps =>
      'Dynamic tracking is paused until a current GPS fix is available.';

  @override
  String get trackingGpsInaccurate =>
      'GPS accuracy is too low. The last coherent route position is kept.';

  @override
  String get trackingJumpIgnored =>
      'An incoherent GPS jump was ignored. Navigation remains on the last coherent position.';

  @override
  String get trackingWaitingGps =>
      'Waiting for the first GPS position on this route.';

  @override
  String get trackingActive =>
      'Local route tracking is active. No new routing request is being sent.';

  @override
  String get deviationGpsInaccurate =>
      'GPS accuracy is insufficient — tracking temporarily paused.';

  @override
  String get deviationPossible => 'Possible deviation — checking position…';

  @override
  String get deviationRerouting => 'Deviation detected — recalculating route…';

  @override
  String get deviationRouteUpdated => 'New route available';

  @override
  String get deviationReroutingFailed => 'Unable to recalculate the route.';

  @override
  String get deviationGpsUnavailable =>
      'GPS unavailable — deviation detection paused.';

  @override
  String get deviationOnRoute => 'Navigation on the planned route.';

  @override
  String get retryRerouting => 'Retry route recalculation';

  @override
  String routeCalculating(String mode) {
    return 'Calculating the $mode route...';
  }

  @override
  String routeUpdating(String mode) {
    return 'Updating the saved $mode route...';
  }

  @override
  String routeUnavailable(String mode) {
    return 'No $mode route is available.';
  }

  @override
  String routeSavedOffline(String mode) {
    return 'Saved $mode route: Internet is unavailable, so it is not updated.';
  }

  @override
  String routeReady(String mode) {
    return 'Valhalla $mode route ready.';
  }

  @override
  String get retryRouteCalculation => 'Retry route calculation';

  @override
  String get routingTimeout => 'The routing service did not respond in time.';

  @override
  String get routingNetwork => 'The routing service could not be reached.';

  @override
  String get routingRateLimit =>
      'The public routing service rate limit was reached.';

  @override
  String routingHttp(int statusCode) {
    return 'The routing service returned HTTP $statusCode.';
  }

  @override
  String get routingInvalidResponse =>
      'The routing service returned an invalid response.';

  @override
  String get routingUnexpected =>
      'The routing service returned an unexpected error.';

  @override
  String get routingRouteOutdated =>
      'The received route no longer matches the latest GPS position.';

  @override
  String get gpsDiagnostic => 'GPS diagnostic';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get accuracy => 'Accuracy';

  @override
  String get speed => 'Speed';

  @override
  String speedMetersPerSecond(String value) {
    return '$value m/s';
  }

  @override
  String get lastGpsFix => 'Last GPS fix';

  @override
  String get gpsNoFixMapFallback =>
      'No current GPS fix. The map uses the fallback position.';

  @override
  String get gpsOffMapFallback =>
      'GPS is off. The map uses the manual fallback position.';

  @override
  String get gpsStatusInactive => 'Inactive';

  @override
  String get gpsStatusActive => 'Active';

  @override
  String get gpsStatusConnecting => 'Connecting';

  @override
  String get gpsStatusSimulatedOff => 'Simulated off';

  @override
  String get gpsStatusPermissionDenied => 'Permission denied';

  @override
  String get gpsStatusPermissionBlocked => 'Permission blocked';

  @override
  String get gpsStatusSystemOff => 'System GPS off';

  @override
  String get gpsStatusUnavailable => 'Unavailable';

  @override
  String get currentGpsPosition => 'Current GPS position';

  @override
  String get fallbackNoGpsFix => 'Fallback position, no current GPS fix';

  @override
  String get reservedParking => 'Reserved parking';

  @override
  String get finalDestination => 'Final destination';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get followingCurrentPosition => 'Following current position';

  @override
  String get recenterCurrentPosition => 'Recenter on current position';

  @override
  String get mapDataUnavailable => 'Map data unavailable';

  @override
  String get textNavigationAvailable => 'Text navigation remains available.';

  @override
  String get retryMap => 'Retry map';

  @override
  String get youGps => 'You (GPS)';

  @override
  String get fallbackPosition => 'Fallback position';

  @override
  String get batteryLowTitle => 'Low battery';

  @override
  String get batteryLowSuggestion =>
      'Your battery is low. Would you like to enable power saving mode to extend its life?';

  @override
  String get batteryEnableAction => 'Yes, enable';

  @override
  String get batteryDeclineAction => 'No, thanks';

  @override
  String get batteryAutoEnabledNotice =>
      'Power saving mode was activated automatically because the battery is below 10%.';

  @override
  String get batterySavingForced => 'Required while the battery is below 10%';

  @override
  String get batteryCriticalTitle => 'Critical battery level';

  @override
  String get batteryCriticalMessage =>
      'Your battery is almost empty. To preserve your phone\'s remaining battery life, Smart Parking is temporarily unavailable.';

  @override
  String get batteryCriticalInstruction =>
      'Please charge your phone to continue using the application.';

  @override
  String batteryLevelPercent(int level) {
    return 'Battery level: $level%';
  }

  @override
  String get tunisTunisia => 'Tunis, Tunisia';

  @override
  String get openAllDay => 'Open 24/7';

  @override
  String get openFiveAmToOneAm => '5:00 AM – 1:00 AM';

  @override
  String get openSevenAmToTenPm => '7:00 AM – 10:00 PM';

  @override
  String get parkingCityCenter => 'City Center';

  @override
  String get parkingCentralStation => 'Central Station';

  @override
  String get parkingMedina => 'Medina';

  @override
  String get parkingAvenue => 'Avenue';

  @override
  String get parkingMunicipal => 'Municipal';

  @override
  String get parkingRiverside => 'Riverside';

  @override
  String get parkingGreenParking => 'Green Parking';

  @override
  String get parkingSmartGarage => 'Smart Garage';

  @override
  String get parkingBusinessCenter => 'Business Center';

  @override
  String get parkingMallParking => 'Mall Parking';

  @override
  String get parkingUniversity => 'University';

  @override
  String get parkingEcoParking => 'Eco Parking';

  @override
  String get parkingRoyalGarage => 'Royal Garage';

  @override
  String get parkingParkAndRide => 'Park & Ride';

  @override
  String get parkingPremiumParking => 'Premium Parking';

  @override
  String get parkingSmartCentral => 'Smart Central';
}
