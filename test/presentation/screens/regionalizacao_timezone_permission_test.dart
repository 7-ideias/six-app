import 'package:sixpos/data/services/i18n/web_i18n_api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/screens/regionalizacao_mobile_screen.dart';
import 'package:sixpos/presentation/screens/regionalizacao_configuracao_content.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _Api implements RegionalizacaoApiClient {
  _Api(this.admin);
  final bool admin;
  @override
  Future<ConfiguracaoRegionalizacaoResponse> buscarRegionalizacao() async =>
      ConfiguracaoRegionalizacaoResponse.fromJson({
        'languageCode': 'pt',
        'countryCode': 'PL',
        'timeZone': 'America/Sao_Paulo',
        'podeAlterarFusoHorario': admin,
      });
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Catalog extends SixI18nApiClient {
  @override
  Future<Map<String, dynamic>?> fetchMessages(
    String languageTag, {
    bool force = false,
  }) async => {};
}

void main() {
  for (final mobile in [true, false]) {
    for (final admin in [true, false]) {
      testWidgets(
        'fuso ${mobile ? 'mobile' : 'web'} permite escolha somente com autorização da empresa: $admin',
        (tester) async {
          final provider = LocaleSettingsProvider(
            i18nApiClient: _Catalog(),
            regionalizacaoService: RegionalizacaoService(
              apiClient: _Api(admin),
            ),
          );
          addTearDown(provider.dispose);
          await tester.binding.setSurfaceSize(Size(mobile ? 390 : 1200, 1500));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            ChangeNotifierProvider<LocaleSettingsProvider>.value(
              value: provider,
              child: MaterialApp(
                home:
                    mobile
                        ? const RegionalizacaoMobileScreen()
                        : const Scaffold(
                          body: RegionalizacaoConfiguracaoContent(),
                        ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          // O idioma segue a empresa, independente da permissão para editar o fuso.
          expect(provider.currentLocale.languageCode, 'pt');
          expect(find.textContaining('pt-PL'), findsOneWidget);
          expect(find.textContaining('en-PL'), findsNothing);
          final zone = find.byKey(const ValueKey('company-time-zone'));
          expect(zone, findsOneWidget);
          final controls = tester.widgetList<InkWell>(
            find.descendant(of: zone, matching: find.byType(InkWell)),
          );
          expect(controls, isNotEmpty);
          expect(controls.every((control) => control.onTap != null), admin);
          if (!admin) expect(controls.length, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
