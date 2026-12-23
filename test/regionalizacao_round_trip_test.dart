import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/services/i18n/web_i18n_api_client.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/models/regionalizacao_models.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/mappers/configuracao_regionalizacao_mapper.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_selection_sheet.dart';
import 'package:sixpos/presentation/components/web/six_web_select_field.dart';
import 'package:sixpos/presentation/screens/regionalizacao_configuracao_content.dart';
import 'package:sixpos/presentation/screens/regionalizacao_mobile_screen.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

const saved = <String, dynamic>{
  'languageCode': 'es',
  'countryCode': 'PL',
  'currencyCode': 'PLN',
  'currencySymbolPosition': 'AFTER',
  'timeZone': 'Europe/Warsaw',
  'dateFormat': 'yyyy-MM-dd',
  'timeFormat': '12h',
  'firstDayOfWeek': 'SUNDAY',
  'numberPattern': '# ##0.000',
  'decimalPlaces': 3,
  'decimalSeparator': '.',
  'thousandSeparator': ' ',
  'allowMultipleCurrencies': true,
  'applyFinancialRounding': false,
};

class _Api implements RegionalizacaoApiClient {
  Map<String, dynamic> document = {...saved};

  @override
  Future<ConfiguracaoRegionalizacaoResponse> buscarRegionalizacao() async =>
      ConfiguracaoRegionalizacaoResponse.fromJson({
        ...document,
        'podeAlterarFusoHorario': true,
      });

  @override
  Future<ConfiguracaoRegionalizacaoResponse> salvarRegionalizacao(
    SalvarConfiguracaoRegionalizacaoRequest request,
  ) async {
    document = request.toJson();
    return buscarRegionalizacao();
  }
}

class _Translations extends SixI18nApiClient {
  @override
  Future<Map<String, dynamic>?> fetchMessages(
    String languageTag, {
    bool force = false,
  }) async => null;
}

LocaleSettingsProvider _providerFor(_Api api) => LocaleSettingsProvider(
  regionalizacaoService: RegionalizacaoService(apiClient: api),
  i18nApiClient: _Translations(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PUT e nova leitura preservam os 14 campos e o idioma individual', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Api()..document = {};
    final provider = _providerFor(api);
    addTearDown(provider.dispose);
    await provider.setUserLocale(const Locale('en', 'US'));
    final draft = provider.companyConfig.copyWith(
      countryCode: 'PL',
      formatting: provider.currentFormatting.copyWith(
        currencyCode: 'PLN',
        currencySymbolPosition: 'AFTER',
        timeZone: 'Europe/Warsaw',
        dateFormat: 'yyyy-MM-dd',
        timeFormat: '12h',
        firstDayOfWeek: 'SUNDAY',
        decimalPlaces: 3,
        allowMultipleCurrencies: true,
        applyFinancialRounding: false,
      ).withNumberExample('1 234.56'),
    );
    await provider.saveRegionalSettings(draft, selectedLanguage: const Locale('es', 'ES'));
    expect(api.document, saved);
    expect(provider.languageCode, 'es');
    expect(provider.currentLocale, const Locale('en', 'US'));
    expect(provider.formatCurrency(1234.5), '1 234.500 zł');
    final reopened = _providerFor(api);
    addTearDown(reopened.dispose);
    final read = await reopened.carregarRegionalizacaoDaEmpresa();
    expect(read.podeAlterarFusoHorario, isTrue);
    expect(ConfiguracaoRegionalizacaoMapper.toRequest(read).toJson(), saved);
    expect(reopened.currentLocale, const Locale('es', 'ES'));
    expect(reopened.formatCurrency(1234.5), '1 234.500 zł');
  });

  test('alterar só a posição atualiza a prévia e mantém os outros campos', () async {
    final api = _Api();
    final provider = _providerFor(api);
    addTearDown(provider.dispose);
    final config = await provider.carregarRegionalizacaoDaEmpresa();
    await provider.saveRegionalSettings(config.copyWith(
      formatting: config.formatting.copyWith(currencySymbolPosition: 'BEFORE'),
    ));
    expect(api.document, {...saved, 'currencySymbolPosition': 'BEFORE'});
    expect(provider.formatCurrency(1234.5), 'zł 1 234.500');
  });

  test('configuração antiga e mudanças de separador e precisão', () {
    final config = ConfiguracaoRegionalizacaoMapper.fromResponse(
      ConfiguracaoRegionalizacaoResponse.fromJson({
        'regionalizacao': {'thousandSeparator': ',', 'decimalSeparator': ','},
      }),
    );
    final f = config.formatting;
    expect(f.currencySymbolPosition, 'BEFORE');
    expect(f.numberPattern, '#.##0,00');
    expect(f.copyWith(decimalSeparator: '.').numberExample, '1,234.56');
    expect(f.copyWith(thousandSeparator: ',').numberExample, '1,234.56');
    expect(f.copyWith(decimalPlaces: 0).numberPattern, '#.##0');
    for (final example in AppRegionalFormatting.numberFormats.keys) {
      for (var places = 0; places <= 6; places++) {
        final next = f.withNumberExample(example).copyWith(decimalPlaces: places);
        expect(next.numberExample, example);
        expect(next.decimalSeparator, isNot(next.thousandSeparator));
        expect(next.numberPattern.split('0').length, places + 2);
      }
    }
  });

  for (final brightness in Brightness.values) {
    for (final mobile in [true, false]) {
      testWidgets('restaura símbolo e formato em $brightness, mobile=$mobile', (tester) async {
        await tester.binding.setSurfaceSize(Size(mobile ? 430 : 1300, 5200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final api = _Api();
        final provider = _providerFor(api);
        addTearDown(provider.dispose);
        await tester.pumpWidget(ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: mobile
                ? const RegionalizacaoMobileScreen()
                : const Scaffold(body: RegionalizacaoConfiguracaoContent(embedded: true)),
          ),
        ));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        if (mobile) {
          final fields = tester.widgetList<SixMobileSelectionField>(
            find.byType(SixMobileSelectionField),
          ).map((field) => field.value);
          expect(fields, containsAll(['1 234.56', 'Depois do valor']));
        } else {
          final fields = tester.widgetList<SixWebSelectField>(
            find.byType(SixWebSelectField),
          ).map((field) => field.value);
          expect(fields, containsAll(['1 234.56', 'AFTER']));
        }
        api.document = {};
        await tester.ensureVisible(find.byIcon(Icons.save_rounded));
        await tester.tap(find.byIcon(Icons.save_rounded));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(api.document, saved);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
