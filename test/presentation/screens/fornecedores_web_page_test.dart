import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sixpos/data/models/fornecedor_usuario_model.dart';
import 'package:sixpos/data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';
import 'package:sixpos/presentation/screens/fornecedores_web_page.dart';

class _ApiFalsa extends FornecedorUsuarioApiClient {
  @override
  Future<FornecedorAcesso> consultarAcesso() async => const FornecedorAcesso(
    consultar: true,
    cadastrar: true,
    editar: true,
    inativar: true,
  );
  @override
  Future<List<FornecedorUsuario>> listar() async => [
    FornecedorUsuario.fromJson({
      'id': 'f1',
      'idUnicoDaEmpresa': 'empresa-1',
      'nome': 'Distribuidora A',
      'documento': '123',
      'ativo': true,
    }),
    FornecedorUsuario.fromJson({
      'id': 'f2',
      'idUnicoDaEmpresa': 'empresa-1',
      'nome': 'Fornecedor B',
      'documento': '456',
      'ativo': false,
    }),
  ];

  @override
  Future<FornecedorUsuario> buscar(String id) async => (await listar()).first;

  @override
  Future<FornecedorUsuario> cadastrar(
    FornecedorUsuarioDraft fornecedor,
  ) async => throw UnimplementedError();

  @override
  Future<FornecedorUsuario> atualizar(
    String id,
    FornecedorUsuarioDraft fornecedor,
  ) async => throw UnimplementedError();
}

void main() {
  testWidgets(
    'lista, busca e filtra fornecedores sem dados simulados na tela',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt'),
          supportedLocales: const [Locale('pt')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: FornecedoresWebPage(
            apiClient: _ApiFalsa(),
            consulta: (q) async {
              expect(q['size'], '25');
              expect(q['sort'], 'name');
              final items = [
                for (final f in await _ApiFalsa().listar())
                  if (f.nome.contains(q['search']!) &&
                      (q['status'] != 'inactive' || !f.ativo))
                    {
                      'id': f.id,
                      'nome': f.nome,
                      'ativo': f.ativo,
                      'documento': f.documento,
                    },
              ];
              return {'items': items, 'page': 1, 'total': items.length};
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Distribuidora A'), findsOneWidget);
      expect(find.text('Fornecedor B'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('fornecedor-busca')),
        'Distribuidora',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Distribuidora A'), findsOneWidget);
      expect(find.text('Fornecedor B'), findsNothing);

      await tester.enterText(find.byKey(const Key('fornecedor-busca')), '');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Inativos'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Distribuidora A'), findsNothing);
      expect(find.text('Fornecedor B'), findsOneWidget);
    },
  );
}
