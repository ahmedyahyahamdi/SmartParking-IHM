import '../../l10n/app_localizations.dart';
import '../../models/parking.dart';

String localizedParkingName(AppLocalizations l10n, Parking parking) =>
    localizedParkingNameById(l10n, parking.id, parking.name);

String localizedParkingNameById(
  AppLocalizations l10n,
  int parkingId,
  String fallback,
) => switch (parkingId) {
  1 => l10n.parkingCityCenter,
  2 => l10n.parkingCentralStation,
  3 => l10n.parkingMedina,
  4 => l10n.parkingAvenue,
  5 => l10n.parkingMunicipal,
  6 => l10n.parkingRiverside,
  7 => l10n.parkingGreenParking,
  8 => l10n.parkingSmartGarage,
  9 => l10n.parkingBusinessCenter,
  10 => l10n.parkingMallParking,
  11 => l10n.parkingUniversity,
  12 => l10n.parkingEcoParking,
  13 => l10n.parkingRoyalGarage,
  14 => l10n.parkingParkAndRide,
  15 => l10n.parkingPremiumParking,
  16 => l10n.parkingSmartCentral,
  _ => fallback,
};

String localizedParkingCity(AppLocalizations l10n, String city) =>
    city == 'Tunis, Tunisia' ? l10n.tunisTunisia : city;

String localizedOpeningHours(AppLocalizations l10n, String value) {
  if (value == '24/7') return l10n.openAllDay;
  if (value.contains('5 AM')) return l10n.openFiveAmToOneAm;
  if (value.contains('7 AM')) return l10n.openSevenAmToTenPm;
  return value;
}
