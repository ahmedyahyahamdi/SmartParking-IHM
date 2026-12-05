import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../localization/localization_extension.dart';

var _dateFormattingInitialized = false;

void _ensureDateFormatting() {
  if (_dateFormattingInitialized) return;
  // The local data initializer registers its symbols synchronously before
  // returning its already-completed Future. Keeping this here also supports
  // widgets mounted independently from main() in tests and previews.
  initializeDateFormatting('en');
  initializeDateFormatting('fr');
  _dateFormattingInitialized = true;
}

extension LocalizedFormatters on BuildContext {
  String formatDate(DateTime value) {
    _ensureDateFormatting();
    return DateFormat.yMMMEd(l10n.localeName).format(value);
  }

  String formatTime(DateTime value) {
    _ensureDateFormatting();
    return DateFormat.jm(l10n.localeName).format(value);
  }

  String formatTimeWithSeconds(DateTime value) {
    _ensureDateFormatting();
    return DateFormat.jms(l10n.localeName).format(value);
  }

  String money(double value) {
    final decimals = value == value.roundToDouble() ? 0 : 1;
    final number = NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: decimals,
    ).format(value);
    return l10n.currencyTnd(number);
  }

  String formatDistance(int meters) {
    if (meters < 1000) {
      return l10n.distanceMeters(
        NumberFormat.decimalPattern(l10n.localeName).format(meters),
      );
    }
    final kilometers = NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: 1,
    ).format(meters / 1000);
    return l10n.distanceKilometers(kilometers);
  }

  String formatDuration(int seconds) => l10n.durationMinutes(
    NumberFormat.decimalPattern(l10n.localeName).format((seconds / 60).ceil()),
  );

  String formatDecimal(num value, {int decimalDigits = 1}) =>
      NumberFormat.decimalPatternDigits(
        locale: l10n.localeName,
        decimalDigits: decimalDigits,
      ).format(value);
}
