import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/colaborador_usuario_model.dart';
import 'package:sixpos/data/models/desempenho_colaborador_model.dart';
import 'package:sixpos/data/services/desempenho_colaborador/desempenho_colaborador_api_client.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/components/web/six_web_multi_select_field.dart';
import 'package:sixpos/presentation/screens/desempenho_colaborador_web_page.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _Api extends Fake implements DesempenhoColaboradorApiClient {
  List<String> ids = [];
  @override
  Future<List<ColaboradorUsuarioResumo>> listarParticipantes({
    bool incluirNaoAtivos = true,
  }) async => [
    for (final nome in ['Ana', 'Bia', 'Caio', 'Davi'])
      ColaboradorUsuarioResumo(
        idUnicoPessoal: nome,
        nome: nome,
        nomeDeGuerra: '',
        celularDeAcesso: '',
        email: '',
        foto: '',
        dataCadastro: null,
        ativo: nome != 'Davi',
      ),
  ];
  @override
  Future<List<MetaColaboradorModel>> listarMetas() async => [];
  @override
  Future<DesempenhoColaboradorResumoModel> buscarResumo({
    required DateTime dataInicio,
    required DateTime dataFim,
    String? idColaborador,
    List<String> idsColaboradores = const [],
  }) async {
    ids = idsColaboradores;
    return DesempenhoColaboradorResumoModel.empty();
  }
}

void main() {
  for (final brilho in Brightness.values) {
    testWidgets('resumo respeita seleção e situação em ${brilho.name}', (
      tester,
    ) async {
      final api = _Api();
      await tester.binding.setSurfaceSize(const Size(1500, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: RegionalizacaoService(
                  apiClient: HttpRegionalizacaoApiClient(),
                ),
              ),
          child: MaterialApp(
            theme: ThemeData(brightness: brilho),
            home: Scaffold(body: DesempenhoColaboradorWebPage(apiClient: api)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final campo = find.byType(SixWebMultiSelectField);
      expect(api.ids, ['Ana', 'Bia', 'Caio']);
      for (final ids in [
        {'Ana'},
        {'Ana', 'Caio'},
        <String>{},
      ]) {
        tester.widget<SixWebMultiSelectField>(campo).onChanged(ids);
        await tester.pumpAndSettle();
        expect(api.ids, ids.isEmpty ? ['Ana', 'Bia', 'Caio'] : ids.toList());
      }
      await tester.tap(
        find.textContaining('ativos (1)', findRichText: true).first,
      );
      await tester.pumpAndSettle();
      expect(api.ids, ['Davi']);
    });
  }
}
