// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Smart Parking';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonNotYet => 'Pas encore';

  @override
  String get commonConfirmArrival => 'Confirmer l’arrivée';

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
      other: '$count heures',
      one: '1 heure',
    );
    return '$_temp0';
  }

  @override
  String durationShortHours(int count) {
    return '$count h';
  }

  @override
  String get navHome => 'Accueil';

  @override
  String get navExplore => 'Explorer';

  @override
  String get navBookings => 'Réservations';

  @override
  String get navProfile => 'Profil';

  @override
  String get homeFindParking => 'Trouver un parking';

  @override
  String get homeGoodMorning => 'Bonjour';

  @override
  String get homeDestinationHint => 'Où allez-vous ?';

  @override
  String get homeDestinationRequired =>
      'Saisissez une destination pour trouver un parking à proximité.';

  @override
  String get homeCurrentLocation => 'Position actuelle';

  @override
  String get homeCurrentLocationHint => 'Saisissez votre position actuelle';

  @override
  String get homeSearchParking => 'Rechercher un parking';

  @override
  String get homeEvCharging => 'Recharge électrique';

  @override
  String get homeAccessible => 'Accessible PMR';

  @override
  String get homeBatterySavingActive => 'Mode économie d’énergie actif';

  @override
  String get homeMapHiddenPowerSaving =>
      'Carte masquée en mode économie d’énergie. La recherche reste disponible.';

  @override
  String get locationNotRecognizedTitle => 'Position non reconnue';

  @override
  String get locationNotRecognizedMessage =>
      'Nous n’avons pas reconnu votre position actuelle. Activez le GPS ou saisissez votre position manuellement.';

  @override
  String get enableGps => 'Activer le GPS';

  @override
  String get enterLocationManually => 'Saisir la position manuellement';

  @override
  String get gpsOffSimulated => 'GPS désactivé (simulation)';

  @override
  String get gpsActive => 'GPS actif';

  @override
  String get gpsConnectingFallback => 'Connexion GPS · repli sur Central Park';

  @override
  String get gpsPermissionDeniedFallback =>
      'Autorisation refusée · repli sur Central Park';

  @override
  String get gpsPermissionBlockedFallback =>
      'Autorisation bloquée · repli sur Central Park';

  @override
  String get gpsSystemOffFallback =>
      'GPS système désactivé · repli sur Central Park';

  @override
  String get gpsUnavailableFallback =>
      'GPS indisponible · repli sur Central Park';

  @override
  String get availableParkingTitle => 'Parkings disponibles';

  @override
  String get filtersHelp =>
      'Utilisez les filtres ci-dessous pour affiner les résultats.';

  @override
  String nearDestination(String destination) {
    return 'À proximité de $destination';
  }

  @override
  String get mapDisabledPowerSaving =>
      'Carte désactivée en mode économie d’énergie.';

  @override
  String get noParkingMatchesFilter =>
      'Aucun parking ne correspond à ce filtre.';

  @override
  String get noParkingMatchesFilterMessage =>
      'Aucun parking ne répond actuellement à ce critère. Les disponibilités ont peut-être changé.';

  @override
  String get showAllParkings => 'Afficher tous les parkings';

  @override
  String get exploreLocationTitle => 'Activez votre localisation';

  @override
  String get exploreLocationMessage =>
      'Pour identifier les parkings les plus proches de votre position, veuillez activer votre GPS.';

  @override
  String get filterClosest => 'Proche';

  @override
  String get filterCheapest => 'Moins cher';

  @override
  String get filterEv => 'Recharge';

  @override
  String get filterAccessible => 'PMR';

  @override
  String get noEvTitle => 'Aucune borne de recharge disponible';

  @override
  String get noPmrTitle => 'Aucune place PMR disponible';

  @override
  String get noCompatibleTitle => 'Aucun parking compatible disponible';

  @override
  String get noParkingTitle => 'Aucun parking disponible';

  @override
  String get parkingAvailableTitle => 'Parking disponible';

  @override
  String noEvMessage(int radius) {
    return 'Aucune place avec borne de recharge n’est disponible dans un rayon de $radius m autour de votre destination.';
  }

  @override
  String noPmrMessage(int radius) {
    return 'Aucune place PMR n’est disponible dans un rayon de $radius m autour de votre destination.';
  }

  @override
  String noCompatibleMessage(int radius) {
    return 'Aucune place ne répond à tous vos critères dans un rayon de $radius m autour de votre destination.';
  }

  @override
  String noParkingMessage(int radius) {
    return 'Aucune place n’est actuellement disponible dans un rayon de $radius m autour de votre destination.';
  }

  @override
  String get parkingAvailableMessage =>
      'Des places de parking compatibles sont disponibles.';

  @override
  String expandSearch(int kilometers) {
    return 'Étendre la recherche à $kilometers km';
  }

  @override
  String get continueWithoutCharging => 'Continuer sans recharge';

  @override
  String get parkingRecommended => '★  Recommandé';

  @override
  String get parkingApproximately => ' env.';

  @override
  String parkingEvCount(int count) {
    return '$count recharge';
  }

  @override
  String parkingPmrCount(int count) {
    return '$count PMR';
  }

  @override
  String get parkingPerHour => 'par heure';

  @override
  String parkingAvailableSpots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '●  $_temp0';
  }

  @override
  String get parkingSavedFavorite => 'Parking ajouté aux favoris.';

  @override
  String get walkingTime => 'Temps à pied';

  @override
  String get drivingTime => 'Temps en voiture';

  @override
  String get pricePerHour => 'Prix par heure';

  @override
  String get availableEvPmr => 'Disponibles · Recharge · PMR';

  @override
  String get amenities => 'Équipements';

  @override
  String get amenityEvCharging => 'Recharge\nélectrique';

  @override
  String get amenityAccessibleSpots => 'Places\nPMR';

  @override
  String get amenitySecurity => 'Vidéosurveillance /\nSécurité';

  @override
  String get amenityCoveredParking => 'Parking\ncouvert';

  @override
  String get reserveNow => 'Réserver maintenant';

  @override
  String pricePerHourValue(String price) {
    return '$price / h';
  }

  @override
  String get bookingConfirmedTitle => 'Réservation confirmée';

  @override
  String get confirmBookingTitle => 'Confirmer la réservation';

  @override
  String get bookingConfirmedHeading => 'Réservation confirmée !';

  @override
  String get reviewBooking => 'Vérifiez votre réservation';

  @override
  String get parkingSpotReserved => 'Votre place de parking est réservée.';

  @override
  String get chooseArrivalDuration =>
      'Choisissez votre heure d’arrivée et la durée estimée.';

  @override
  String get date => 'Date';

  @override
  String get arrivalTime => 'Heure d’arrivée';

  @override
  String get estimatedDuration => 'Durée estimée';

  @override
  String get spotNumber => 'Numéro de place';

  @override
  String get totalPrice => 'Prix total';

  @override
  String get confirming => 'Confirmation…';

  @override
  String get startNavigation => 'Démarrer la navigation';

  @override
  String get noCompatibleSpotError =>
      'Aucune place de parking compatible n’est disponible.';

  @override
  String get myBookings => 'Mes réservations';

  @override
  String get noBookingsYet => 'Aucune réservation';

  @override
  String get noBookingsMessage =>
      'Trouvez une place à proximité et votre réservation apparaîtra ici.';

  @override
  String get bookingArrived => 'Arrivé';

  @override
  String get bookingConfirmedStatus => 'Confirmée';

  @override
  String get bookingParkedStatus => 'Stationné';

  @override
  String get bookingNotParkedStatus => 'Non stationné';

  @override
  String get bookingCancelledStatus => 'Annulée';

  @override
  String get profileSettings => 'Profil et paramètres';

  @override
  String get premiumMember => 'Membre Premium';

  @override
  String get myPreferences => 'Mes préférences';

  @override
  String get vehicleType => 'Type de véhicule';

  @override
  String get vehicleCar => 'Voiture';

  @override
  String get vehicleBike => 'Moto';

  @override
  String get vehicleVan => 'Utilitaire';

  @override
  String get evChargingPreference => 'Préférence de\nrecharge';

  @override
  String get preferenceAlways => 'Toujours';

  @override
  String get preferenceIfAvailable => 'Si disponible';

  @override
  String get preferenceNever => 'Jamais';

  @override
  String get accessibilityNeeds => 'Besoins\nd’accessibilité';

  @override
  String get accessibilityWheelchair => 'Fauteuil';

  @override
  String get accessibilityVisual => 'Visuel';

  @override
  String get accessibilityHearing => 'Auditif';

  @override
  String get appSettings => 'Paramètres de l’application';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsSubtitle =>
      'Alertes parking, réservations et actualités';

  @override
  String get display => 'Affichage';

  @override
  String get displaySubtitle => 'Mode clair ou sombre';

  @override
  String get appearance => 'Apparence';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get batterySavingMode => 'Mode économie d’énergie';

  @override
  String get powerSavingActive => 'Le mode économie d’énergie est actif';

  @override
  String get powerSavingEnable =>
      'Activer l’interface simplifiée basse consommation';

  @override
  String get language => 'Langue';

  @override
  String get languageSubtitle => 'Langue et région de l’application';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get demoDestination => 'Destination de démonstration';

  @override
  String get destinationNearby => 'Destination à proximité';

  @override
  String get reservedParkingNearby => 'Parking réservé à proximité';

  @override
  String get confirmFinalArrivalMessage =>
      'Votre progression indique que vous avez atteint la destination finale. Confirmer votre arrivée ?';

  @override
  String get confirmParkingArrivalMessage =>
      'Votre progression indique que vous avez atteint le parking réservé. Confirmer que vous êtes garé ?';

  @override
  String gpsRouteOrigin(String latitude, String longitude) {
    return 'Origine GPS de l’itinéraire $latitude, $longitude';
  }

  @override
  String get centralParkGpsFallback =>
      'Central Park (repli — aucune position GPS actuelle)';

  @override
  String get centralParkManualFallback => 'Central Park (repli manuel)';

  @override
  String get destinationReached => 'Destination atteinte';

  @override
  String get parkingArrivalTitle => 'Vous êtes arrivé à destination !';

  @override
  String get parkingArrivalMessage =>
      'Vous êtes arrivé au parking sélectionné. Merci d\'utiliser Smart Parking.';

  @override
  String get toYourDestination => 'Vers votre destination';

  @override
  String get toYourParking => 'Vers votre parking';

  @override
  String get navigationLiveGps => 'Navigation • GPS en direct';

  @override
  String get navigationFallback => 'Navigation • Position de repli';

  @override
  String get driveLeg => '1. Voiture';

  @override
  String get walkLeg => '2. À pied';

  @override
  String destinationReachedMessage(String destination) {
    return 'Vous avez atteint $destination.';
  }

  @override
  String vehicleRemainsParked(String parking, String spot) {
    return 'Votre véhicule reste garé à $parking, place $spot. Votre réservation reste confirmée.';
  }

  @override
  String get backToHome => 'Retour à l’accueil';

  @override
  String get textOnlyNavigation =>
      'Mode économie d’énergie : navigation textuelle uniquement.';

  @override
  String get powerSavingNavigation => 'Navigation en économie d’énergie';

  @override
  String get remainingToParking => 'Distance restante jusqu’au parking';

  @override
  String get repeatVoiceInstruction => 'Répéter l’instruction';

  @override
  String get enableVoiceGuidance => 'Activer le guidage vocal';

  @override
  String get disableVoiceGuidance => 'Désactiver le guidage vocal';

  @override
  String get voiceGuidanceOn => 'Guidage vocal activé';

  @override
  String get voiceGuidanceOff => 'Guidage vocal désactivé';

  @override
  String voiceInstructionAhead(String distance, String instruction) {
    return 'Dans $distance, $instruction';
  }

  @override
  String voiceInstructionNow(String instruction) {
    return '$instruction maintenant.';
  }

  @override
  String get voiceDeviationRerouting =>
      'Vous avez quitté votre itinéraire. Recalcul en cours.';

  @override
  String get voiceRouteUpdated => 'Votre nouvel itinéraire est prêt.';

  @override
  String get voiceArrivedAtDestination => 'Vous êtes arrivé à destination.';

  @override
  String get travelDistance => 'Distance';

  @override
  String get estimatedTime => 'Temps estimé';

  @override
  String get progress => 'Progression';

  @override
  String get currentSpeed => 'Vitesse actuelle';

  @override
  String speedKilometersPerHour(String value) {
    return '$value km/h';
  }

  @override
  String get estimatedArrival => 'Arrivée estimée';

  @override
  String get travelMode => 'Mode de déplacement';

  @override
  String get modeWalking => 'À pied';

  @override
  String get modeDriving => 'En voiture';

  @override
  String get nextInstruction => 'Instruction suivante';

  @override
  String get instructionUnavailable =>
      'Instruction indisponible jusqu’à la mise à jour de l’itinéraire.';

  @override
  String get calculatingRoute => 'Calcul de l’itinéraire…';

  @override
  String get noRouteInstruction =>
      'Aucune instruction d’itinéraire disponible.';

  @override
  String distanceToNextManeuver(String distance) {
    return '$distance avant la prochaine manœuvre';
  }

  @override
  String get from => 'Depuis';

  @override
  String get to => 'Vers';

  @override
  String reservedSpot(String spot) {
    return 'Place réservée : $spot';
  }

  @override
  String get routingPrivacy =>
      'L’itinéraire est fourni par le service externe Valhalla. Les coordonnées de l’origine, du parking et de la destination sont transmises pour calculer le trajet.';

  @override
  String get routingSavedStale =>
      ' L’itinéraire affiché est enregistré et n’est pas actualisé actuellement.';

  @override
  String get parkedMyCar => 'J\'ai garé mon véhicule';

  @override
  String walkingRouteUnavailable(String destination) {
    return 'L’itinéraire à pied vers $destination n’est pas encore disponible.';
  }

  @override
  String walkingRouteNext(String distance, String destination) {
    return 'Ensuite : $distance à pied jusqu’à $destination.';
  }

  @override
  String get reachedMyDestination => 'J’ai atteint ma destination';

  @override
  String get trackingPausedNoGps =>
      'Le suivi dynamique est suspendu jusqu’à l’obtention d’une position GPS actuelle.';

  @override
  String get trackingGpsInaccurate =>
      'La précision GPS est insuffisante. La dernière position cohérente est conservée.';

  @override
  String get trackingJumpIgnored =>
      'Un saut GPS incohérent a été ignoré. La navigation reste sur la dernière position cohérente.';

  @override
  String get trackingWaitingGps =>
      'En attente de la première position GPS sur cet itinéraire.';

  @override
  String get trackingActive =>
      'Le suivi local est actif. Aucune nouvelle requête d’itinéraire n’est envoyée.';

  @override
  String get deviationGpsInaccurate =>
      'Précision GPS insuffisante — suivi temporairement suspendu.';

  @override
  String get deviationPossible =>
      'Écart possible — vérification de la position…';

  @override
  String get deviationRerouting =>
      'Déviation détectée — recalcul de l’itinéraire…';

  @override
  String get deviationRouteUpdated => 'Nouvel itinéraire disponible';

  @override
  String get deviationReroutingFailed =>
      'Impossible de recalculer l’itinéraire.';

  @override
  String get deviationGpsUnavailable =>
      'GPS indisponible — détection de déviation suspendue.';

  @override
  String get deviationOnRoute => 'Navigation sur l’itinéraire prévu.';

  @override
  String get retryRerouting => 'Réessayer le recalcul';

  @override
  String routeCalculating(String mode) {
    return 'Calcul de l’itinéraire $mode…';
  }

  @override
  String routeUpdating(String mode) {
    return 'Mise à jour de l’itinéraire $mode enregistré…';
  }

  @override
  String routeUnavailable(String mode) {
    return 'Aucun itinéraire $mode n’est disponible.';
  }

  @override
  String routeSavedOffline(String mode) {
    return 'Itinéraire $mode enregistré : Internet est indisponible, il n’est donc pas actualisé.';
  }

  @override
  String routeReady(String mode) {
    return 'Itinéraire Valhalla $mode prêt.';
  }

  @override
  String get retryRouteCalculation => 'Réessayer le calcul de l’itinéraire';

  @override
  String get routingTimeout =>
      'Le service d’itinéraire n’a pas répondu à temps.';

  @override
  String get routingNetwork => 'Le service d’itinéraire est inaccessible.';

  @override
  String get routingRateLimit =>
      'La limite de requêtes du service public d’itinéraire a été atteinte.';

  @override
  String routingHttp(int statusCode) {
    return 'Le service d’itinéraire a renvoyé le code HTTP $statusCode.';
  }

  @override
  String get routingInvalidResponse =>
      'Le service d’itinéraire a renvoyé une réponse invalide.';

  @override
  String get routingUnexpected =>
      'Le service d’itinéraire a renvoyé une erreur inattendue.';

  @override
  String get routingRouteOutdated =>
      'L’itinéraire reçu ne correspond plus à la dernière position GPS.';

  @override
  String get gpsDiagnostic => 'Diagnostic GPS';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get accuracy => 'Précision';

  @override
  String get speed => 'Vitesse';

  @override
  String speedMetersPerSecond(String value) {
    return '$value m/s';
  }

  @override
  String get lastGpsFix => 'Dernière position GPS';

  @override
  String get gpsNoFixMapFallback =>
      'Aucune position GPS actuelle. La carte utilise la position de repli.';

  @override
  String get gpsOffMapFallback =>
      'Le GPS est désactivé. La carte utilise la position de repli manuelle.';

  @override
  String get gpsStatusInactive => 'Inactif';

  @override
  String get gpsStatusActive => 'Actif';

  @override
  String get gpsStatusConnecting => 'Connexion';

  @override
  String get gpsStatusSimulatedOff => 'Désactivé (simulation)';

  @override
  String get gpsStatusPermissionDenied => 'Autorisation refusée';

  @override
  String get gpsStatusPermissionBlocked => 'Autorisation bloquée';

  @override
  String get gpsStatusSystemOff => 'GPS système désactivé';

  @override
  String get gpsStatusUnavailable => 'Indisponible';

  @override
  String get currentGpsPosition => 'Position GPS actuelle';

  @override
  String get fallbackNoGpsFix =>
      'Position de repli, aucune position GPS actuelle';

  @override
  String get reservedParking => 'Parking réservé';

  @override
  String get finalDestination => 'Destination finale';

  @override
  String get zoomIn => 'Zoomer';

  @override
  String get zoomOut => 'Dézoomer';

  @override
  String get followingCurrentPosition => 'Suivi de la position actuelle';

  @override
  String get recenterCurrentPosition => 'Recentrer sur la position actuelle';

  @override
  String get mapDataUnavailable => 'Données cartographiques indisponibles';

  @override
  String get textNavigationAvailable =>
      'La navigation textuelle reste disponible.';

  @override
  String get retryMap => 'Réessayer la carte';

  @override
  String get youGps => 'Vous (GPS)';

  @override
  String get fallbackPosition => 'Position de repli';

  @override
  String get batteryLowTitle => 'Batterie faible';

  @override
  String get batteryLowSuggestion =>
      'Votre batterie est faible. Souhaitez-vous activer le mode économie d\'énergie pour prolonger votre autonomie ?';

  @override
  String get batteryEnableAction => 'Oui, activer';

  @override
  String get batteryDeclineAction => 'Non, merci';

  @override
  String get batteryAutoEnabledNotice =>
      'Le mode économie d\'énergie a été activé automatiquement car la batterie est inférieure à 10 %.';

  @override
  String get batterySavingForced =>
      'Requis tant que la batterie est inférieure à 10 %';

  @override
  String get batteryCriticalTitle => 'Niveau de batterie critique';

  @override
  String get batteryCriticalMessage =>
      'Votre batterie est presque déchargée. Pour préserver l\'autonomie restante de votre téléphone, Smart Parking est temporairement indisponible.';

  @override
  String get batteryCriticalInstruction =>
      'Veuillez recharger votre téléphone pour continuer à utiliser l\'application.';

  @override
  String batteryLevelPercent(int level) {
    return 'Niveau de batterie : $level %';
  }

  @override
  String get tunisTunisia => 'Tunis, Tunisie';

  @override
  String get openAllDay => 'Ouvert 24 h/24, 7 j/7';

  @override
  String get openFiveAmToOneAm => '05:00 – 01:00';

  @override
  String get openSevenAmToTenPm => '07:00 – 22:00';

  @override
  String get parkingCityCenter => 'Centre-ville';

  @override
  String get parkingCentralStation => 'Gare centrale';

  @override
  String get parkingMedina => 'Médina';

  @override
  String get parkingAvenue => 'Avenue';

  @override
  String get parkingMunicipal => 'Parking municipal';

  @override
  String get parkingRiverside => 'Bord du lac';

  @override
  String get parkingGreenParking => 'Parking écologique';

  @override
  String get parkingSmartGarage => 'Garage intelligent';

  @override
  String get parkingBusinessCenter => 'Centre d’affaires';

  @override
  String get parkingMallParking => 'Parking du centre commercial';

  @override
  String get parkingUniversity => 'Université';

  @override
  String get parkingEcoParking => 'Parking écoresponsable';

  @override
  String get parkingRoyalGarage => 'Garage Royal';

  @override
  String get parkingParkAndRide => 'Parc relais';

  @override
  String get parkingPremiumParking => 'Parking Premium';

  @override
  String get parkingSmartCentral => 'Smart Central';
}
