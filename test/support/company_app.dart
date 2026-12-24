import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

class _Admin extends ColaboradorAutorizacoesProvider {
  @override
  bool get ehAdministrador => true;
}

extension CompanyApp on WidgetTester {
  Future<void> pumpCompanyApp(Widget app) => pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
          create: (_) => _Admin(),
        ),
        ChangeNotifierProvider(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: RegionalizacaoService(
                  apiClient: HttpRegionalizacaoApiClient(),
                ),
              ),
        ),
      ],
      child: app,
    ),
  );
}
