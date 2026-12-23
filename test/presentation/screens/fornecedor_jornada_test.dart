import 'dart:async';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/fornecedor_usuario_model.dart';
import 'package:sixpos/data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';
import 'package:sixpos/providers/fornecedor_cadastro_controller.dart';
import 'package:sixpos/presentation/screens/fornecedores_web_page.dart';
import 'package:sixpos/presentation/screens/fornecedores_mobile_screen.dart';

class _Api extends FornecedorUsuarioApiClient {
  @override
  Future<FornecedorUsuario> buscar(String id) async => item;
  final item = FornecedorUsuario.fromJson({
    'id': 'a',
    'nome': 'Teste',
    'documento': 'AB-123',
    'ativo': true,
    'cidade': 'Itajaí',
  });
  FornecedorUsuarioDraft? recebido;
  @override
  Future<FornecedorAcesso> consultarAcesso() async => const FornecedorAcesso(
    consultar: true,
    cadastrar: true,
    editar: true,
    inativar: false,
  );
  @override
  Future<List<FornecedorUsuario>> listar() async => [item];
  @override
  Future<FornecedorUsuario> cadastrar(FornecedorUsuarioDraft fornecedor) async {
    recebido = fornecedor;
    return item;
  }

  @override
  Future<FornecedorUsuario> atualizar(
    String id,
    FornecedorUsuarioDraft fornecedor,
  ) => cadastrar(fornecedor);
}

void main() {
  test(
    'normaliza documento, exclui o próprio registro e trata conflito do servidor',
    () async {
      final api = _Api();
      final c = FornecedorCadastroController(null, [api.item], 'BR');
      addTearDown(c.dispose);
      c.campos['nome']!.text = 'A';
      expect(c.qualidade, 'basic');
      c.campos['documento']!.text = 'ab.123';
      expect(c.duplicado, isTrue);
      final editar = FornecedorCadastroController(api.item, [api.item], 'BR');
      addTearDown(editar.dispose);
      expect(editar.duplicado, isFalse);
      expect(editar.alterado, isFalse);
      editar.etapa = 2;
      await editar.salvar(
        (_) async => throw const FornecedorUsuarioApiException(409, ''),
      );
      expect(editar.etapa, 0);
      expect(editar.duplicado, isTrue);
      expect(editar.draft.cidade, 'Itajaí');
      editar.campos['documento']!.text = '456';
      expect(editar.valido, isTrue);
    },
  );
  test('CEP ignora retorno atrasado e protege texto manual', () async {
    final p = Completer<Map<String, String>>();
    final c = FornecedorCadastroController(
      null,
      [],
      'BR',
      buscarCep:
          (cep) async =>
              cep == '11111111' ? p.future : {'cidade': 'Nova', 'uf': 'SC'},
    );
    addTearDown(c.dispose);
    c.campos['cep']!.text = '11111111';
    final primeiro = c.preencherCep();
    c.campos['cidade']!.text = 'Manual';
    c.campos['cep']!.text = '22222222';
    c.digitou('cep');
    p.complete({'cidade': 'Antiga', 'uf': 'SP'});
    await primeiro;
    expect(c.draft.uf, 'SC');
    expect(c.draft.cidade, 'Manual');
    c.campos['pais']!.text = 'Portugal';
    expect(c.brasil, isFalse);
  });
  for (final lang in ['es', 'en']) {
    testWidgets('cadastro compacto em $lang', (tester) async {
      final mobile = lang == 'es';
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize =
          mobile ? const Size(320, 720) : const Size(510, 750);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _Api();
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          supportedLocales: [Locale(lang)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body:
                mobile
                    ? FornecedoresMobileScreen(apiClient: api)
                    : FornecedoresWebPage(
                      apiClient: api,
                      consulta:
                          (_) async => {
                            'page': 1,
                            'total': 1,
                            'items': [
                              {
                                'nome': api.item.nome,
                                'id': api.item.id,
                                'ativo': true,
                                'cidade': api.item.cidade,
                                'documento': api.item.documento,
                              },
                            ],
                          },
                    ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byKey(const Key('fornecedor-novo')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text(mobile ? 'Guardar proveedor' : 'Save supplier'),
        findsOneWidget,
      );
      expect(
        find.text(mobile ? 'Registro simple' : 'Quick entry'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
  for (final mobile in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets('jornada mobile=$mobile escuro=$dark', (tester) async {
        tester.view.physicalSize =
            mobile ? const Size(390, 844) : const Size(1440, 960);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final api = _Api();
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            locale: const Locale('pt', 'BR'),
            supportedLocales: const [Locale('pt', 'BR')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body:
                  mobile
                      ? FornecedoresMobileScreen(apiClient: api)
                      : FornecedoresWebPage(
                        apiClient: api,
                        consulta:
                            (_) async => {
                              'page': 1,
                              'total': 1,
                              'items': [
                                {
                                  'nome': api.item.nome,
                                  'id': api.item.id,
                                  'ativo': true,
                                  'cidade': api.item.cidade,
                                  'documento': api.item.documento,
                                },
                              ],
                            },
                      ),
            ),
          ),
        );
        Future<void> settle() async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 500));
        }

        Future<void> tap(Finder f) async {
          if (f.hitTestable().evaluate().isEmpty) {
            await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
            await settle();
          }
          await tester.tap(f);
          await settle();
        }

        Finder key(String k) => find.byKey(Key('fornecedor-$k'));
        await settle();
        if (mobile) {
          expect(find.text('Saúde do cadastro'), findsOneWidget);
          expect(find.text('Fornecedores encontrados'), findsOneWidget);
          expect(find.byType(ChoiceChip), findsNothing);
          await tap(key('filtro'));
          await tap(find.text('Inativos').last);
          expect(find.text('Nenhum fornecedor encontrado.'), findsOneWidget);
          await tap(key('filtro'));
          await tap(find.text('Todos').last);
        }
        await tap(key('novo'));
        if (mobile) {
          expect(find.text('Escolha a jornada'), findsOneWidget);
          expect(find.text('Qualidade do cadastro'), findsOneWidget);
          expect(
            tester.getTopLeft(find.text('Cadastro completo')).dy,
            greaterThan(tester.getTopLeft(find.text('Cadastro simples')).dy),
          );
          final nome = tester.widget<TextFormField>(key('campo-nome'));
          expect(nome.enabled, isTrue);
          final cores =
              dark ? SixMobileColorScheme.dark : SixMobileColorScheme.light;
          final campo = tester.widget<TextField>(
            find.descendant(
              of: key('campo-nome'),
              matching: find.byType(TextField),
            ),
          );
          expect(campo.decoration?.fillColor, cores.surface);
          expect(campo.decoration?.enabledBorder, isA<OutlineInputBorder>());
          expect(find.byIcon(Icons.business_outlined), findsWidgets);
        }
        if (!mobile) {
          expect(tester.getSize(key('modal')).width, 1368);
          expect(tester.getSize(key('modal')).height, closeTo(960 * .84, .01));
          expect(find.text('Escolha a jornada'), findsOneWidget);
          expect(find.text('Qualidade do cadastro'), findsOneWidget);
          expect(find.text('0%'), findsOneWidget);
          expect(
            tester.getTopLeft(key('campo-nome')).dy,
            tester.getTopLeft(key('campo-email')).dy,
          );
          expect(tester.getCenter(key('salvar')).dx, greaterThan(1100));
        }
        await tap(key('salvar'));
        expect(find.text('Campo obrigatório'), findsOneWidget);
        await tester.enterText(key('campo-nome'), 'Loja');
        await settle();
        if (!mobile) expect(find.text('40%'), findsOneWidget);
        if (!dark) {
          if (mobile) await tap(key('tipo'));
          await tap(find.text('Pessoa física').hitTestable());
          expect(key('campo-contatoResponsavel'), findsNothing);
          await tap(key('salvar'));
          expect(api.recebido?.tipoPessoa, 'PF');
          await tap(key('novo'));
          await tester.enterText(key('campo-nome'), 'Outro');
          await settle();
          await tester.binding.handlePopRoute();
          await settle();
          await tap(find.text('Continuar editando'));
          expect(find.text('Outro'), findsOneWidget);
          await tester.binding.handlePopRoute();
          await settle();
          await tap(find.text('Descartar'));
          expect(key('salvar'), findsNothing);
        } else {
          await tap(find.text('Cadastro completo').first);
          await tap(key('continuar'));
          await tester.enterText(key('campo-cidade'), 'Itajaí');
          await tap(find.text('Voltar'));
          await tap(find.text('Cadastro simples'));
          await tap(find.text('Cadastro completo').first);
          await tap(key('continuar'));
          await tap(key('continuar'));
          await tester.enterText(key('campo-observacoes'), 'Urgente');
          await tap(key('salvar'));
          expect(api.recebido?.cidade, 'Itajaí');
          expect(api.recebido?.observacoes, 'Urgente');
        }
        expect(api.recebido?.nome, 'Loja');
        await tap(
          find
              .byIcon(
                mobile ? Icons.chevron_right_rounded : Icons.edit_outlined,
              )
              .last,
        );
        expect(key('salvar'), findsNothing);
        expect(key('continuar'), findsOneWidget);
        expect(find.text('5/200 · restam 195'), findsOneWidget);
        await tap(key('continuar'));
        expect(key('campo-cidade'), findsOneWidget);
        await tap(find.text('Voltar'));
        expect(key('campo-nome'), findsOneWidget);
        if (dark) {
          await tap(find.textContaining('Condições comerciais').first);
        } else {
          await tap(key('continuar'));
          await tap(key('continuar'));
        }
        expect(key('continuar'), findsNothing);
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
          isNull,
        );
        await tester.enterText(key('campo-observacoes'), 'Editado');
        await tap(key('salvar'));
        expect(api.recebido?.nome, 'Teste');
        expect(api.recebido?.cidade, 'Itajaí');
        expect(api.recebido?.observacoes, 'Editado');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
