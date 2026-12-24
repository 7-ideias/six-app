import 'dart:async';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/core/utils/sale_amounts.dart';
import 'package:sixpos/l10n/company_material_localizations.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:sixpos/presentation/components/central_autorizacoes.dart'
    show mensagemCentral;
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
  test(
    'empresa prevalece sobre perfil, jornada e preferência do navegador',
    () async {
      SharedPreferences.setMockInitialValues({});
      final api = _Api();
      final provider = _providerFor(api);
      addTearDown(provider.dispose);
      await provider.setUserLocale(const Locale('en', 'US'));
      await provider.applyAuthenticatedLocale(
        idiomaDePreferencia: 'en-US',
        idiomaDaJornada: 'pt-BR',
        primeiroAcesso: true,
        regionalizacao: await api.buscarRegionalizacao(),
      );
      expect(provider.currentLocale, const Locale('es', 'ES'));
      expect(provider.countryCode, 'PL');
      expect(provider.formatPercent(1234.5, decimalPlaces: 1), '1 234.5%');
    },
  );

  test('configuração padrão recuperada substitui o idioma provisório', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Api()..document = {};
    final provider = _providerFor(api);
    addTearDown(provider.dispose);
    await provider.applyAuthenticatedLocale(idiomaDePreferencia: 'en-US');
    expect(provider.currentLocale.languageCode, 'en');
    await provider.refreshCompanyConfig();
    expect(provider.hasActiveCompany, isTrue);
    expect(provider.currentLocale.languageCode, 'pt');
  });

  testWidgets(
    'evento de outro comércio é ignorado e o da sessão atual recarrega os 14 campos',
    (tester) async {
      SharedPreferences.setMockInitialValues({'idUnicoDaEmpresa': 'loja'});
      final changes = StreamController<String>.broadcast();
      final api = _Api()..document = {};
      final provider = _providerFor(api)..bindRegionalChanges(changes.stream);
      try {
        await provider.carregarRegionalizacaoDaEmpresa();
        api.document = {...saved};
        changes.add('outra');
        await tester.pump();
        expect(provider.currencyCode, 'BRL');
        changes.add('loja');
        await tester.pump();
        expect(
          ConfiguracaoRegionalizacaoMapper.toRequest(
            provider.companyConfig,
          ).toJson(),
          saved,
        );
        expect(provider.currentLocale, const Locale('es', 'ES'));
        expect(provider.formatCurrency(1234.5), '1 234.500 zł');
      } finally {
        provider.dispose();
        await changes.close();
      }
    },
  );

  testWidgets(
    'Empresa troca os textos com a tela aberta apesar do fallback em português',
    (tester) async {
      final api = _Api()..document = {};
      final provider = _providerFor(api);
      addTearDown(provider.dispose);
      await provider.carregarRegionalizacaoDaEmpresa();
      await tester.pumpWidget(
        ListenableBuilder(
          listenable: provider,
          builder:
              (context, child) => MaterialApp(
                locale: provider.currentLocale,
                supportedLocales: LocaleSettingsProvider.supportedLocales,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: child,
              ),
          child: Builder(
            builder:
                (context) => Text(
                  context.t(
                    'empresa.configuracao.saveChanges',
                    fallback: 'Salvar alterações',
                  ),
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Salvar alterações'), findsOneWidget);
      for (final change
          in {'en': 'Save changes', 'es': 'Guardar cambios'}.entries) {
        api.document['languageCode'] = change.key;
        await provider.refreshCompanyConfig();
        await provider.setUserLocale(const Locale('pt', 'BR'));
        await tester.pumpAndSettle();
        expect(find.text(change.value), findsOneWidget);
      }
    },
  );

  test('PDV soma preços decimais e fecha em centavos', () {
    const perItem = SaleAmounts(true);
    const atClose = SaleAmounts(false);
    const items = [(0.005, 1), (0.005, 1)];
    expect(perItem.total(items), 0.02);
    expect(atClose.total(items), 0.01);
    expect(atClose.total([(1.005, 1)]), 1.01);
    expect(atClose.total([(1e-7, 50000)]), 0.01);
    expect(atClose.total([(10, 2), (0.0025, 2)]), 20.01);
    expect(atClose.subtotal(0.005, 1), 0.005);
    expect(perItem.subtotal(0.005, 1), 0.01);
  });

  testWidgets('aviso de venda usa a moeda da empresa na leitura', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = _providerFor(_Api());
    addTearDown(provider.dispose);
    await provider.carregarRegionalizacaoDaEmpresa();
    final event = SixNotificationEvent.fromPayload({
      'tipoDeEvento': 'NOVA_VENDA',
      'numeroOperacao': '1234',
      'valorTotal': 1234.56,
      'operacaoLiquidada': true,
    });
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Text(mensagemCentral(context, event)),
          ),
        ),
      ),
    );
    expect(find.textContaining('1 234.560 zł'), findsOneWidget);
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'valores de API, digitação e precisão não confundem os separadores',
    () async {
      final api = _Api();
      final provider = _providerFor(api);
      addTearDown(provider.dispose);
      for (final example in AppRegionalFormatting.numberFormats.keys) {
        final f = provider.currentFormatting.withNumberExample(example);
        await provider.atualizarConfiguracaoDaEmpresa(
          provider.companyConfig.copyWith(formatting: f),
        );
        expect(provider.tryParseAmount(example), 1234.56);
        expect(
          provider.tryParseAmount(provider.formatCurrency(1234.56)),
          1234.56,
        );
        expect(provider.tryParseAmount('12x34'), isNull);
        expect(provider.parseApiNumber('1234.56'), 1234.56);
        expect(
          provider.tryParseAmount(provider.editableNumber(1.234567)),
          1.234567,
        );
      }
      await provider.carregarRegionalizacaoDaEmpresa();
      expect(provider.currencyPrefix, isNull);
      expect(provider.currencySuffix, ' zł');
      expect(provider.tryParseAmount('1 234.560 zł'), 1234.56);
      expect(provider.validAdjustment('12.567'), isFalse);
      expect(provider.validAdjustment('12.560'), isTrue);
      await provider.atualizarConfiguracaoDaEmpresa(
        provider.companyConfig.copyWith(
          formatting: provider.currentFormatting.copyWith(decimalPlaces: 0),
        ),
      );
      expect(provider.formatCurrency(15.75), '15.75 zł');
      expect(provider.formatCurrency(15), '15 zł');
      expect(provider.formatCurrency(15.5678), '15.5678 zł');
      expect(provider.formatCurrency(123456.78), '123 456.78 zł');
      expect(provider.formatQuantity(1234.56789), '1 234.56789');
      expect(provider.formatQuantity(2000), '2 000');
      expect(provider.tryParseAmount('1PLN23'), isNull);
      expect(provider.tryParseAmount('USD 12.50'), isNull);
      expect(provider.validAdjustment('1 23.50'), isFalse);
      expect(provider.validAdjustment(''), isTrue);
    },
  );

  test('calendários usam o início semanal e o formato da empresa', () async {
    for (final language in ['pt', 'es', 'en']) {
      for (final first in [0, 1, 6]) {
        final calendar = await CompanyMaterialDelegate(
          first,
          'yyyy-MM-dd',
          '12h',
        ).load(Locale(language));
        expect(calendar.firstDayOfWeekIndex, first);
        expect(
          calendar.formatCompactDate(DateTime(2026, 12, 23)),
          '2026-12-23',
        );
        expect(calendar.parseCompactDate('2026-12-23'), DateTime(2026, 12, 23));
      }
    }
  });

  test(
    'PUT e nova leitura aplicam os 14 campos da empresa sobre o idioma individual',
    () async {
      SharedPreferences.setMockInitialValues({});
      final api = _Api()..document = {};
      final provider = _providerFor(api);
      addTearDown(provider.dispose);
      await provider.setUserLocale(const Locale('en', 'US'));
      final draft = provider.companyConfig.copyWith(
        countryCode: 'PL',
        formatting: provider.currentFormatting
            .copyWith(
              currencyCode: 'PLN',
              currencySymbolPosition: 'AFTER',
              timeZone: 'Europe/Warsaw',
              dateFormat: 'yyyy-MM-dd',
              timeFormat: '12h',
              firstDayOfWeek: 'SUNDAY',
              decimalPlaces: 3,
              allowMultipleCurrencies: true,
              applyFinancialRounding: false,
            )
            .withNumberExample('1 234.56'),
      );
      await provider.saveRegionalSettings(
        draft,
        selectedLanguage: const Locale('es', 'ES'),
      );
      expect(api.document, saved);
      expect(provider.languageCode, 'es');
      expect(provider.currentLocale, const Locale('es', 'ES'));
      expect(provider.formatCurrency(1234.5), '1 234.500 zł');
      final reopened = _providerFor(api);
      addTearDown(reopened.dispose);
      final read = await reopened.carregarRegionalizacaoDaEmpresa();
      expect(read.podeAlterarFusoHorario, isTrue);
      expect(ConfiguracaoRegionalizacaoMapper.toRequest(read).toJson(), saved);
      expect(reopened.currentLocale, const Locale('es', 'ES'));
      expect(reopened.formatCurrency(1234.5), '1 234.500 zł');
    },
  );

  test(
    'alterar só a posição atualiza a prévia e mantém os outros campos',
    () async {
      final api = _Api();
      final provider = _providerFor(api);
      addTearDown(provider.dispose);
      final config = await provider.carregarRegionalizacaoDaEmpresa();
      await provider.saveRegionalSettings(
        config.copyWith(
          formatting: config.formatting.copyWith(
            currencySymbolPosition: 'BEFORE',
          ),
        ),
      );
      expect(api.document, {...saved, 'currencySymbolPosition': 'BEFORE'});
      expect(provider.formatCurrency(1234.5), 'zł 1 234.500');
    },
  );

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
        final next = f
            .withNumberExample(example)
            .copyWith(decimalPlaces: places);
        expect(next.numberExample, example);
        expect(next.decimalSeparator, isNot(next.thousandSeparator));
        expect(next.numberPattern.split('0').length, places + 2);
      }
    }
  });

  for (final brightness in Brightness.values) {
    for (final mobile in [true, false]) {
      testWidgets('restaura símbolo e formato em $brightness, mobile=$mobile', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(mobile ? 430 : 1300, 5200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final api = _Api();
        final provider = _providerFor(api);
        addTearDown(provider.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: provider,
            child: ListenableBuilder(
              listenable: provider,
              builder:
                  (context, _) => MaterialApp(
                    locale: provider.currentLocale,
                    supportedLocales: LocaleSettingsProvider.supportedLocales,
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    theme: ThemeData(brightness: brightness),
                    home:
                        mobile
                            ? const RegionalizacaoMobileScreen()
                            : const Scaffold(
                              body: RegionalizacaoConfiguracaoContent(
                                embedded: true,
                              ),
                            ),
                  ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        if (mobile) {
          final fields = tester
              .widgetList<SixMobileSelectionField>(
                find.byType(SixMobileSelectionField),
              )
              .map((field) => field.value);
          expect(fields, containsAll(['1 234.56', 'Después del importe']));
        } else {
          final fields = tester
              .widgetList<SixWebSelectField>(find.byType(SixWebSelectField))
              .map((field) => field.value);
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
