import 'package:flutter/material.dart';

class AppRegionalFormatting {
  const AppRegionalFormatting({
    required this.currencyCode,
    this.currencySymbolPosition = 'BEFORE',
    required this.timeZone,
    required this.dateFormat,
    required this.timeFormat,
    required this.decimalSeparator,
    required this.thousandSeparator,
    required this.firstDayOfWeek,
    required this.numberPattern,
    required this.decimalPlaces,
    required this.allowMultipleCurrencies,
    required this.applyFinancialRounding,
  });

  final String currencyCode;
  final String currencySymbolPosition;
  final String timeZone;
  final String dateFormat;
  final String timeFormat;
  final String decimalSeparator;
  final String thousandSeparator;
  final String firstDayOfWeek;
  final String numberPattern;
  final int decimalPlaces;
  final bool allowMultipleCurrencies;
  final bool applyFinancialRounding;

  factory AppRegionalFormatting.defaultFormatting() {
    return const AppRegionalFormatting(
      currencyCode: 'BRL',
      timeZone: 'America/Sao_Paulo',
      dateFormat: 'dd/MM/yyyy',
      timeFormat: '24h',
      decimalSeparator: ',',
      thousandSeparator: '.',
      firstDayOfWeek: 'MONDAY',
      numberPattern: '#.##0,00',
      decimalPlaces: 2,
      allowMultipleCurrencies: false,
      applyFinancialRounding: true,
    );
  }

  String withCurrencySymbol(String amount, String symbol) =>
      currencySymbolPosition == 'AFTER' ? '$amount $symbol' : '$symbol $amount';

  static String patternFor(String decimal, String thousand, int places) {
    final fraction = places == 0 ? '' : decimal + '0' * places;
    return '#${thousand}##0$fraction';
  }

  // Fixed examples identify the conventions even with zero decimal places.
  static const numberFormats = <String, (String, String)>{
    '1.234,56': (',', '.'),
    '1,234.56': ('.', ','),
    '1 234,56': (',', ' '),
    '1 234.56': ('.', ' '),
  };

  String get numberExample => numberFormats.entries.firstWhere(
    (e) => e.value == (decimalSeparator, thousandSeparator),
    orElse: () => numberFormats.entries.first,
  ).key;

  AppRegionalFormatting withNumberExample(String example) {
    final (decimal, thousand) = numberFormats[example]!;
    return copyWith(decimalSeparator: decimal, thousandSeparator: thousand);
  }

  AppRegionalFormatting copyWith({
    String? currencyCode,
    String? currencySymbolPosition,
    String? timeZone,
    String? dateFormat,
    String? timeFormat,
    String? decimalSeparator,
    String? thousandSeparator,
    String? firstDayOfWeek,
    int? decimalPlaces,
    bool? allowMultipleCurrencies,
    bool? applyFinancialRounding,
  }) {
    var decimal = decimalSeparator ?? this.decimalSeparator;
    var thousand = thousandSeparator ?? this.thousandSeparator;
    if (decimal != '.' && decimal != ',') decimal = ',';
    if (!const {'.', ',', ' '}.contains(thousand)) thousand = decimal;
    if (decimal == thousand) {
      // Keep the user's last choice and swap the conflicting separator.
      if (thousandSeparator != null && decimalSeparator == null) {
        decimal = thousand == '.' ? ',' : '.';
      } else {
        thousand = decimal == '.' ? ',' : '.';
      }
    }
    final places = (decimalPlaces ?? this.decimalPlaces).clamp(0, 6).toInt();
    return AppRegionalFormatting(
      currencySymbolPosition: currencySymbolPosition ?? this.currencySymbolPosition,
      currencyCode: currencyCode ?? this.currencyCode,
      timeZone: timeZone ?? this.timeZone,
      dateFormat: dateFormat ?? this.dateFormat,
      timeFormat: timeFormat ?? this.timeFormat,
      decimalSeparator: decimal,
      thousandSeparator: thousand,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      numberPattern: patternFor(decimal, thousand, places),
      decimalPlaces: places,
      allowMultipleCurrencies:
          allowMultipleCurrencies ?? this.allowMultipleCurrencies,
      applyFinancialRounding:
          applyFinancialRounding ?? this.applyFinancialRounding,
    );
  }
}

class ConfiguracaoRegionalizacaoSistema {
  const ConfiguracaoRegionalizacaoSistema({
    this.id,
    this.idEmpresa,
    this.podeAlterarFusoHorario = false,
    required this.languageCode,
    required this.countryCode,
    required this.formatting,
  });

  final String? id;
  final String? idEmpresa;
  final bool podeAlterarFusoHorario;
  final String languageCode;
  final String countryCode;
  final AppRegionalFormatting formatting;

  Locale get locale => Locale(languageCode, countryCode);

  factory ConfiguracaoRegionalizacaoSistema.defaultConfiguration() {
    return ConfiguracaoRegionalizacaoSistema(
      languageCode: 'pt',
      countryCode: 'BR',
      formatting: AppRegionalFormatting.defaultFormatting(),
    );
  }

  ConfiguracaoRegionalizacaoSistema copyWith({
    String? id,
    String? idEmpresa,
    bool? podeAlterarFusoHorario,
    String? languageCode,
    String? countryCode,
    AppRegionalFormatting? formatting,
  }) {
    return ConfiguracaoRegionalizacaoSistema(
      id: id ?? this.id,
      idEmpresa: idEmpresa ?? this.idEmpresa,
      podeAlterarFusoHorario:
          podeAlterarFusoHorario ?? this.podeAlterarFusoHorario,
      languageCode: languageCode ?? this.languageCode,
      countryCode: countryCode ?? this.countryCode,
      formatting: formatting ?? this.formatting,
    );
  }
}
