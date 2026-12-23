import '../data/models/regionalizacao_models.dart';
import '../domain/models/regionalizacao_models.dart';

class ConfiguracaoRegionalizacaoMapper {
  static ConfiguracaoRegionalizacaoSistema fromResponse(
    ConfiguracaoRegionalizacaoResponse response,
  ) {
    return ConfiguracaoRegionalizacaoSistema(
      id: response.id,
      idEmpresa: response.idEmpresa,
      podeAlterarFusoHorario: response.podeAlterarFusoHorario,
      languageCode: response.languageCode,
      countryCode: response.countryCode,
      formatting: AppRegionalFormatting(
        currencyCode: response.currencyCode,
        currencySymbolPosition: response.currencySymbolPosition,
        timeZone: response.timeZone,
        dateFormat: response.dateFormat,
        timeFormat: response.timeFormat,
        decimalSeparator: response.decimalSeparator,
        thousandSeparator: response.thousandSeparator,
        firstDayOfWeek: response.firstDayOfWeek,
        numberPattern: response.numberPattern,
        decimalPlaces: response.decimalPlaces,
        allowMultipleCurrencies: response.allowMultipleCurrencies,
        applyFinancialRounding: response.applyFinancialRounding,
      ).copyWith(),
    );
  }

  static SalvarConfiguracaoRegionalizacaoRequest toRequest(
    ConfiguracaoRegionalizacaoSistema dominio,
  ) {
    final formatting = dominio.formatting.copyWith();
    return SalvarConfiguracaoRegionalizacaoRequest(
      currencySymbolPosition: formatting.currencySymbolPosition,
      languageCode: dominio.languageCode,
      countryCode: dominio.countryCode,
      currencyCode: formatting.currencyCode,
      timeZone: formatting.timeZone,
      dateFormat: formatting.dateFormat,
      timeFormat: formatting.timeFormat,
      decimalSeparator: formatting.decimalSeparator,
      thousandSeparator: formatting.thousandSeparator,
      firstDayOfWeek: formatting.firstDayOfWeek,
      numberPattern: formatting.numberPattern,
      decimalPlaces: formatting.decimalPlaces,
      allowMultipleCurrencies: formatting.allowMultipleCurrencies,
      applyFinancialRounding: formatting.applyFinancialRounding,
    );
  }
}
