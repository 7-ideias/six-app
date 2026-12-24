import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

/// Keep Material translations in the user's language, with the company's calendar.
class CompanyMaterialDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const CompanyMaterialDelegate(
    this.firstDay,
    this.pattern,
    this.clock, [
    this.revision = 0,
  ]);
  final int revision;

  final int firstDay;
  final String pattern;
  final String clock;

  @override
  bool isSupported(Locale locale) =>
      const ['pt', 'en', 'es'].contains(locale.languageCode);

  @override
  Future<MaterialLocalizations> load(Locale locale) async {
    await GlobalMaterialLocalizations.delegate.load(locale);
    final tag = locale.toString();
    return switch (locale.languageCode) {
      'pt' => _Pt(tag, this),
      'es' => _Es(tag, this),
      _ => _En(tag, this),
    };
  }

  @override
  bool shouldReload(CompanyMaterialDelegate old) =>
      old.revision != revision ||
      old.firstDay != firstDay ||
      old.pattern != pattern ||
      old.clock != clock;
}

mixin _CompanyCalendar on GlobalMaterialLocalizations {
  CompanyMaterialDelegate get settings;

  @override
  int get firstDayOfWeekIndex => settings.firstDay;

  @override
  String get dateHelpText => settings.pattern.toUpperCase();

  @override
  TimeOfDayFormat timeOfDayFormat({bool alwaysUse24HourFormat = false}) =>
      settings.clock == '12h'
          ? TimeOfDayFormat.h_colon_mm_space_a
          : TimeOfDayFormat.HH_colon_mm;
}

class _Pt extends MaterialLocalizationPt with _CompanyCalendar {
  _Pt(String tag, this.settings)
    : super(
        localeName: tag,
        fullYearFormat: DateFormat.y(tag),
        compactDateFormat: DateFormat(settings.pattern, tag),
        shortDateFormat: DateFormat(settings.pattern, tag),
        mediumDateFormat: DateFormat.MMMEd(tag),
        longDateFormat: DateFormat.yMMMMEEEEd(tag),
        yearMonthFormat: DateFormat.yMMMM(tag),
        shortMonthDayFormat: DateFormat.MMMd(tag),
        decimalFormat: NumberFormat.decimalPattern(tag),
        twoDigitZeroPaddedFormat: NumberFormat('00', tag),
      );

  @override
  final CompanyMaterialDelegate settings;
}

class _En extends MaterialLocalizationEn with _CompanyCalendar {
  _En(String tag, this.settings)
    : super(
        localeName: tag,
        fullYearFormat: DateFormat.y(tag),
        compactDateFormat: DateFormat(settings.pattern, tag),
        shortDateFormat: DateFormat(settings.pattern, tag),
        mediumDateFormat: DateFormat.MMMEd(tag),
        longDateFormat: DateFormat.yMMMMEEEEd(tag),
        yearMonthFormat: DateFormat.yMMMM(tag),
        shortMonthDayFormat: DateFormat.MMMd(tag),
        decimalFormat: NumberFormat.decimalPattern(tag),
        twoDigitZeroPaddedFormat: NumberFormat('00', tag),
      );

  @override
  final CompanyMaterialDelegate settings;
}

class _Es extends MaterialLocalizationEs with _CompanyCalendar {
  _Es(String tag, this.settings)
    : super(
        localeName: tag,
        fullYearFormat: DateFormat.y(tag),
        compactDateFormat: DateFormat(settings.pattern, tag),
        shortDateFormat: DateFormat(settings.pattern, tag),
        mediumDateFormat: DateFormat.MMMEd(tag),
        longDateFormat: DateFormat.yMMMMEEEEd(tag),
        yearMonthFormat: DateFormat.yMMMM(tag),
        shortMonthDayFormat: DateFormat.MMMd(tag),
        decimalFormat: NumberFormat.decimalPattern(tag),
        twoDigitZeroPaddedFormat: NumberFormat('00', tag),
      );

  @override
  final CompanyMaterialDelegate settings;
}
