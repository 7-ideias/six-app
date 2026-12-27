import 'package:sixpos/data/models/saldo_estoque.dart';
import 'package:sixpos/data/models/today_query.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/data/models/workspace_home_insights.dart';
import 'package:sixpos/presentation/screens/produto_list_mobile_screen_base.dart' as mobile;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/presentation/components/web/pdv_seletor_itens_web.dart';
import 'package:sixpos/presentation/screens/produto_lista_sub_painel_web.dart';
import 'package:sixpos/presentation/screens/produto_list_mobile_screen.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/produtos_list_provider.dart';
import 'package:sixpos/providers/usuario_provider.dart';

void main() {
  final eventosPreferencia = <http.Request>[];
  setUpAll(() {
    // O serviço da sessão conserva o cliente recebido na primeira inicialização.
    http.runWithClient(
      () => UsuarioService(),
      () => MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path.endsWith('/eventos/atualizacoes-simples')) {
          eventosPreferencia.add(request);
          return http.Response('', 202);
        }
        return http.Response('', 404);
      }),
    );
  });

  setUp(() {
    eventosPreferencia.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accessToken': 'token-test',
      'idUnicoDaEmpresa': 'empresa-test',
    });
  });

  test('saldo arredonda somente a soma, com o mesmo HALF_UP do backend', () {
    expect(somarQuantidades([0.1, 0.2, -0.3]), 0);
    expect(somarQuantidades([0.3, -0.2, -0.1]), 0);
    expect(somarQuantidades([0.004, 0.004]), 0.01);
    expect(somarQuantidades([-1.005]), -1.01);
    expect(somarQuantidades([1e-7, 1.005, -1e-7]), 1.01);
  });

  for (final web in [true, false]) {
    for (final key in ['negative', 'withoutStock', 'belowMinimum']) {
      testWidgets('Meu dia confere saldo, situação e quantidade de $key web=$web', (tester) async {
        _preferencias(ModoDeExibicaoUsuario.values.first);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(web ? 1500 : 390, 980);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final home = WorkspaceHomeModel.fromJson({
          'date':'2026-12-23',
          'stock':{'available':true,'withoutStock':1,'negative':2,'belowMinimum':3},
        });
        final metric = workspaceHomeInsights(WorkspaceHomeSection.stock,home).singleWhere((m)=>m.key==key);
        final query = TodayQuery(WorkspaceHomeSection.stock,metric.key);
        addTearDown(query.dispose);
        final amounts = switch(key){
          'negative' => [-1.005, -2.0],
          'withoutStock' => [0.1],
          _ => [1.0, 0.25, 0.75],
        };
        final items = [for(final (i,amount) in amounts.indexed)
          _produto(id:'id$i',nome:'Produto $i',codigo:'sku$i',categoria:'Peças',preco:10,quantidadeEstoque:amount)];
        if (key=='withoutStock') {
          for(final qty in [0.2,-0.3]) {
            items.first.objEntradaSaidaProduto!.add(ObjEntradaSaidaProduto(quantidade:qty,valorCusto:1,valorDaVenda:2));
          }
        }
        expect(items.map((p)=>p.situacaoEstoque.name), everyElement(query.stockFilter));
        await tester.pumpWidget(_buildTestApp(products:items,child:web
            ? Scaffold(body:ProdutoListaBody(today:query,exibirInformacoesEstoque:true,modoEdicao:true))
            : mobile.ProdutolistMobileScreen(today:query,exibirInformacoesEstoque:true)));
        await tester.pumpAndSettle();
        expect(query.count,metric.value);
        expect(find.textContaining('Produto 0'),findsWidgets);
        if (key=='withoutStock') {
          // A Web também exibe o atalho fixo "Estoque baixo" acima da lista.
          final low = find.text('Estoque baixo');
          final shortcut = find.descendant(
            of: find.byKey(const ValueKey('produto-web-quick-estoqueBaixo')),
            matching: low,
          );
          expect(low.evaluate().length, shortcut.evaluate().length);
          expect(find.text('Sem estoque'),findsWidgets);
        }
      });
    }
  }

  tearDown(() {
    UsuarioProvider().clear();
  });

  testWidgets(
    'Atualizar no seletor reflete a concessão e a retirada de cadastro',
    (tester) async {
      _preferencias(ModoDeExibicaoUsuario.grade);
      final acesso = _PermissoesDoPdv();
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>.value(
          value: acesso,
          child: _buildTestApp(
            child: const Scaffold(
              body: ProdutoListaBody(
                isSelecao: true,
                permitirSelecaoMultipla: true,
                apenasAtivosNoBackend: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Voltar ao PDV'), findsOneWidget);
      for (final permitir in [true, false]) {
        acesso.concessao = permitir;
        await tester.tap(find.byTooltip('Atualizar'));
        await tester.pumpAndSettle();
        expect(
          find.text('Cadastrar produtos'),
          permitir ? findsOneWidget : findsNothing,
        );
        expect(find.text('Cadastrar serviços'), findsNothing);
      }
    },
  );

  for (final mobile in [false, true]) {
    testWidgets(
      'PDV preserva produto e serviço na mesma seleção (mobile=$mobile)',
      (tester) async {
        _preferencias(ModoDeExibicaoUsuario.lista);
        await tester.binding.setSurfaceSize(
          mobile ? const Size(390, 844) : const Size(1440, 900),
        );
        addTearDown(() => tester.binding.setSurfaceSize(null));
        List<ProdutoModel>? added;
        await tester.pumpWidget(
          _buildTestApp(
            products: [
              _produto(
                id: '1',
                nome: 'Cabo USB',
                codigo: 'C1',
                categoria: 'Acessórios',
                preco: 20,
              ),
            ],
            services: [
              _servico(
                id: '1',
                nome: 'Reparo USB',
                codigo: 'S1',
                categoria: 'Reparo',
                preco: 50,
              ),
            ],
            child: Builder(
              builder:
                  (context) => Scaffold(
                    body: TextButton(
                      onPressed: () async {
                        added = await Navigator.of(
                          context,
                        ).push<List<ProdutoModel>>(
                          MaterialPageRoute(
                            builder:
                                (_) =>
                                    mobile
                                        ? const ProdutolistMobileScreen(
                                          isSelecao: true,
                                          permitirSelecaoMultipla: true,
                                          apenasAtivosNoBackend: true,
                                        )
                                        : const Scaffold(
                                          body: SubPainelWebProdutoLista(
                                            isSelecao: true,
                                            permitirSelecaoMultipla: true,
                                            apenasAtivosNoBackend: true,
                                          ),
                                        ),
                          ),
                        );
                      },
                      child: const Text('Abrir seletor'),
                    ),
                  ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir seletor'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cabo USB'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('pdv-categoria-SERVICO')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reparo USB'));
        await tester.pumpAndSettle();
        expect(find.textContaining('2 itens selecionados'), findsOneWidget);
        await tester.tap(find.text('Adicionar à venda'));
        await tester.pumpAndSettle();
        expect(added?.map((p) => p.nomeProduto), ['Cabo USB', 'Reparo USB']);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final tema in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('PDV sem produtos oferece serviço selecionável ($tema)', (
      tester,
    ) async {
      _preferencias(ModoDeExibicaoUsuario.grade);
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _buildTestApp(
          themeMode: tema,
          services: [
            _servico(
              id: 's1',
              nome: 'Troca de conector',
              codigo: 'S1',
              categoria: 'Reparo',
              preco: 89,
            ),
          ],
          child: const Scaffold(
            body: ProdutoListaBody(
              isSelecao: true,
              permitirSelecaoMultipla: true,
              apenasAtivosNoBackend: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ainda não há produtos cadastrados.'), findsOneWidget);
      expect(find.byTooltip('Marcadores'), findsNothing);
      expect(find.text('Cadastrar produtos'), findsNothing);
      await tester.tap(find.text('Ver serviços'));
      await tester.pumpAndSettle();
      expect(find.text('Troca de conector'), findsOneWidget);
      await tester.tap(find.text('Troca de conector'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final dark in [false, true]) {
    testWidgets('PDV Web revisa quantidades entre abas e modos (dark=$dark)', (
      tester,
    ) async {
      final size = dark ? const Size(480, 740) : const Size(1366, 768);
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      _preferencias(ModoDeExibicaoUsuario.vertical);
      final cabo = _produto(
        id: 'p',
        nome: 'Cabo USB-C',
        codigo: 'C01',
        categoria: 'Cabos',
        preco: 39.90,
        favorito: true,
      ).copyWith(detalhes: const ProdutoDetalhesModel(codigoInterno: 'INT-01'));
      List<ProdutoModel>? venda;
      await tester.pumpWidget(
        _buildTestApp(
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          products: [
            _produto(
              id: 'f',
              nome: 'Fonte',
              codigo: 'F01',
              categoria: 'Peças',
              preco: 30,
            ),
            cabo,
          ],
          services: [
            _servico(
              id: 's',
              nome: 'Troca de tela',
              codigo: 'T01',
              categoria: 'Reparo',
              preco: 100,
            ),
          ],
          child: Builder(
            builder:
                (context) => Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      venda = await showProdutoListaSelecaoWebDialog<
                        List<ProdutoModel>
                      >(
                        context: context,
                        permitirSelecaoMultipla: true,
                        apenasAtivosNoBackend: true,
                        widthFactor: 1,
                        maxWidth: 1040,
                        padding: const EdgeInsets.all(12),
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      final busca = find.byType(TextField);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
      expect(find.text('Lista'), findsOneWidget);
      expect(find.byType(SliverGrid), findsNothing);
      if (!dark) {
        expect(
          tester.getSize(find.byType(PdvSeletorItensWeb)).height,
          lessThan(500),
        );
      }
      await tester.enterText(busca, 'int-01');
      await tester.pumpAndSettle();
      expect(find.text('Fonte'), findsNothing);
      await tester.tap(find.text('Cabo USB-C'));
      await tester.tap(find.byKey(const ValueKey('pdv-categoria-SERVICO')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Troca de tela'));
      await tester.pumpAndSettle();
      if (dark) {
        // A preferência legada horizontal também deve restaurar a grade.
        _preferencias(ModoDeExibicaoUsuario.horizontal);
      } else {
        await tester.tap(find.text('Grade'));
      }
      await tester.pumpAndSettle();
      expect(find.byType(SliverGrid), findsOneWidget);
      if (!dark) {
        final evento = jsonDecode(eventosPreferencia.single.body);
        expect(
          evento['payload']['modoDeExibicaoProdutosWeb'],
          ModoDeExibicaoUsuario.grade.codigo,
        );
        final cache =
            await UsuarioService().carregarPreferenciasIndividuaisDoCache();
        expect(cache?.modoDeExibicaoProdutosWeb, ModoDeExibicaoUsuario.grade);
      }
      expect(find.text('2 itens selecionados'), findsOneWidget);
      expect(find.textContaining('139,90'), findsOneWidget);
      await tester.tap(find.text('2 itens selecionados'));
      await tester.pumpAndSettle();
      expect(find.text('Cabo USB-C'), findsOneWidget);
      await tester.tap(find.byTooltip('Aumentar quantidade · Cabo USB-C'));
      await tester.pumpAndSettle();
      expect(find.textContaining('179,80'), findsOneWidget);
      await tester.tap(find.byTooltip('Diminuir quantidade · Troca de tela'));
      await tester.pumpAndSettle();
      expect(find.text('Troca de tela'), findsNothing);
      await tester.tap(find.text('Adicionar à venda'));
      await tester.pumpAndSettle();
      expect(venda?.map((p) => p.id), ['p', 'p']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'grade do PDV filtra favoritos e envolve os cartões em novas linhas',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      _preferencias(ModoDeExibicaoUsuario.grade);
      await tester.pumpWidget(
        _buildTestApp(
          products: List.generate(
            6,
            (i) => _produto(
              id: '$i',
              nome: 'Item $i',
              codigo: 'SKU$i',
              categoria: 'Peças',
              preco: i + 10.0,
              favorito: i == 1,
            ),
          ),
          child: const Scaffold(
            body: ProdutoListaBody(
              isSelecao: true,
              permitirSelecaoMultipla: true,
              apenasAtivosNoBackend: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Item 3')).dy,
        greaterThan(tester.getTopLeft(find.text('Item 0')).dy),
      );
      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Todos itens'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favoritos').last);
      await tester.pumpAndSettle();
      expect(find.text('Filtros (1)'), findsOneWidget);
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 0'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('PDV mobile com catálogo vazio orienta o vendedor sem cadastro', (
    tester,
  ) async {
    _preferencias(ModoDeExibicaoUsuario.lista);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _buildTestApp(
        themeMode: ThemeMode.dark,
        child: const ProdutolistMobileScreen(
          isSelecao: true,
          permitirSelecaoMultipla: true,
          apenasAtivosNoBackend: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ainda não há produtos cadastrados.'), findsOneWidget);
    expect(find.text('Voltar ao PDV'), findsOneWidget);
    expect(find.text('Cadastrar produtos'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grade de edicao pagina e inclui servicos nos filtros rapidos', (
    WidgetTester tester,
  ) async {
    await _pumpCatalog(
      tester,
      size: const Size(1440, 900),
      viewMode: ModoDeExibicaoUsuario.grade,
      products: List<ProdutoModel>.generate(
        13,
        (int index) => _produto(
          id: 'p$index',
          nome: 'Produto ${(index + 1).toString().padLeft(2, '0')}',
          codigo: '7890000000${index + 1}',
          categoria: 'Ferramentas',
          preco: 100 + index.toDouble(),
          quantidadeEstoque: index == 0 ? 2 : 10,
          estoqueMinimo: 3,
          imagens:
              index == 0
                  ? <ProdutoImagemModel>[
                    ProdutoImagemModel(origem: 'UPLOAD', imagemBase64: _png1x1),
                  ]
                  : null,
        ),
      ),
      services: <ProdutoModel>[
        _servico(
          id: 's1',
          nome: 'Ajuste rápido',
          codigo: 'SRV-001',
          categoria: 'Serviços',
          preco: 49.9,
        ),
      ],
    );

    expect(find.text('Editar produtos'), findsNothing);
    expect(find.text('Produtos'), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('produto-web-quick-todos')),
      findsOneWidget,
    );
    expect(find.text('Produto 13'), findsNothing);
    expect(find.text('Ajuste rápido'), findsNothing);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('produto-web-page-2')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('produto-web-page-2')));
    await tester.pumpAndSettle();

    expect(find.text('Produto 13'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('produto-web-quick-todos')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ajuste rápido'), findsOneWidget);
  });

  testWidgets('lista web filtra por busca e preserva estrutura no dark mode', (
    WidgetTester tester,
  ) async {
    await _pumpCatalog(
      tester,
      size: const Size(1366, 768),
      themeMode: ThemeMode.dark,
      viewMode: ModoDeExibicaoUsuario.lista,
      products: <ProdutoModel>[
        _produto(
          id: 'p1',
          nome: 'Carregador Turbo',
          codigo: '78900001',
          categoria: 'Acessórios',
          preco: 129.9,
          quantidadeEstoque: 8,
        ),
        _produto(
          id: 'p2',
          nome: 'Cabo USB-C',
          codigo: '78900002',
          categoria: 'Cabos',
          preco: 39.9,
          quantidadeEstoque: 1,
          estoqueMinimo: 2,
        ),
      ],
      services: const <ProdutoModel>[],
    );

    expect(find.text('Produto'), findsWidgets);
    expect(find.text('Categoria'), findsNWidgets(2));
    expect(find.text('Preço'), findsOneWidget);
    expect(find.text('Carregador Turbo'), findsOneWidget);
    expect(find.text('Cabo USB-C'), findsOneWidget);
    expect(find.text('Ativo'), findsNWidgets(2));
    expect(find.text('78900001'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('produto-web-search-field')),
      '78900001',
    );
    await tester.pumpAndSettle();

    expect(find.text('Carregador Turbo'), findsOneWidget);
    expect(find.text('Cabo USB-C'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Produtos ordena, personaliza e abre detalhes ($theme)', (tester) async {
      await _pumpCatalog(
        tester,
        size: const Size(1440, 900),
        themeMode: theme,
        viewMode: ModoDeExibicaoUsuario.lista,
        products: [
          _produto(id:'a', nome:'Adaptador', codigo:'990', categoria:'Cabos', preco:100, quantidadeEstoque:1),
          _produto(id:'b', nome:'Bateria', codigo:'101', categoria:'Peças', preco:9, quantidadeEstoque:1),
        ],
        services: [],
      );
      Future<void> click(Finder target) async {
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      double y(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(find.text('Ordenação'), findsNothing);
      expect(find.text('Editar'), findsNothing);
      expect(find.byTooltip('Editar'), findsNWidgets(2));
      expect(y('Adaptador'), lessThan(y('Bateria')));
      await click(find.byKey(const ValueKey('ordenar-price')));
      expect(y('Bateria'), lessThan(y('Adaptador')));
      await click(find.byKey(const ValueKey('ordenar-price')));
      expect(y('Adaptador'), lessThan(y('Bateria')));
      await click(find.text('Colunas'));
      await click(find.byKey(const ValueKey('campo-price')));
      await click(find.byKey(const ValueKey('campo-sku')));
      await click(find.text('Aplicar'));
      expect(find.text('SKU'), findsOneWidget);
      expect(find.text('Preço'), findsNothing);
      await click(find.text('Bateria'));
      expect(find.text('Detalhes'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      await click(find.descendant(of:find.byType(AlertDialog), matching:find.byIcon(Icons.close)));
      await click(find.byTooltip('Detalhes').first);
      expect(find.text('Detalhes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Consulta sem edição mantém a busca e os filtros alinhados', (tester) async {
    _preferencias(ModoDeExibicaoUsuario.lista);
    await tester.binding.setSurfaceSize(const Size(1366, 768));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_buildTestApp(
      products: [
        _produto(id: 'a', nome: 'Adaptador', codigo: '01', categoria: 'Cabos', preco: 80, quantidadeEstoque: 1),
      ],
      child: const Scaffold(body: ProdutoListaBody(modoEdicao: true)),
    ));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Editar'), findsNothing);
    final center = tester.getCenter(find.byKey(const ValueKey('produto-web-search-field'))).dy;
    for (final label in ['Categoria', 'Status', 'Marcadores']) {
      expect(tester.getCenter(find.text(label).first).dy, closeTo(center, 18));
    }
    await tester.tap(find.text('Adaptador'));
    await tester.pumpAndSettle();
    expect(find.text('Detalhes'), findsOneWidget);
    expect(find.text('Editar'), findsNothing);
  });

  testWidgets('catalogo web renderiza sem excecao em larguras de referencia', (
    WidgetTester tester,
  ) async {
    for (final Size size in const <Size>[
      Size(1440, 900),
      Size(1180, 820),
      Size(980, 768),
      Size(720, 768),
    ]) {
      await _pumpCatalog(
        tester,
        size: size,
        viewMode: ModoDeExibicaoUsuario.grade,
        products: <ProdutoModel>[
          _produto(
            id: 'p1',
            nome: 'Alicate universal',
            codigo: '78910001',
            categoria: 'Ferramentas',
            preco: 89.9,
            quantidadeEstoque: 12,
          ),
          _produto(
            id: 'p2',
            nome: 'Multímetro digital',
            codigo: '78910002',
            categoria: 'Eletrônica',
            preco: 159.9,
            quantidadeEstoque: 4,
            estoqueMinimo: 2,
          ),
        ],
        services: <ProdutoModel>[
          _servico(
            id: 's1',
            nome: 'Limpeza técnica',
            codigo: 'SRV-LIM',
            categoria: 'Serviços',
            preco: 29.9,
          ),
        ],
      );

      expect(tester.takeException(), isNull, reason: size.toString());
    }
  });

  testWidgets('dialogo de selecao web aplica backdrop com blur', (
    WidgetTester tester,
  ) async {
    UsuarioProvider().setUsuario(
      UsuarioModel(
        nome: 'Ana',
        sobrenome: 'Souza',
        cpf: '',
        registroProfissional: '',
        email: 'ana@six.test',
        nomeDeGuerra: 'Ana',
        preferenciasIndividuaisDoUsuario:
            PreferenciasIndividuaisDoUsuarioModel.padrao(),
      ),
    );

    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() async {
      _preferencias(ModoDeExibicaoUsuario.grade);
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      _buildTestApp(
        child: Builder(
          builder: (BuildContext context) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    showProdutoListaSelecaoWebDialog<ProdutoModel>(
                      context: context,
                    );
                  },
                  child: const Text('abrir'),
                ),
              ),
            );
          },
        ),
        products: <ProdutoModel>[
          _produto(
            id: 'p1',
            nome: 'Carregador Turbo',
            codigo: '78900001',
            categoria: 'Acessórios',
            preco: 129.9,
          ),
        ],
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Selecionar item'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'selecao web usa filtro customizado e filtra favoritos e catalogo',
    (WidgetTester tester) async {
      UsuarioProvider().setUsuario(
        UsuarioModel(
          nome: 'Ana',
          sobrenome: 'Souza',
          cpf: '',
          registroProfissional: '',
          email: 'ana@six.test',
          nomeDeGuerra: 'Ana',
          preferenciasIndividuaisDoUsuario:
              PreferenciasIndividuaisDoUsuarioModel.padrao(),
        ),
      );

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
      });

      await tester.pumpWidget(
        _buildTestApp(
          products: <ProdutoModel>[
            _produto(
              id: 'p1',
              nome: 'Produto favorito',
              codigo: '78920001',
              categoria: 'Cabos',
              preco: 39.9,
              favorito: true,
            ),
            _produto(
              id: 'p2',
              nome: 'Produto catalogo',
              codigo: '78920002',
              categoria: 'Cabos',
              preco: 49.9,
              disponivelParaCatalogo: true,
            ),
            _produto(
              id: 'p3',
              nome: 'Produto completo',
              codigo: '78920003',
              categoria: 'Cabos',
              preco: 59.9,
              favorito: true,
              disponivelParaCatalogo: true,
            ),
          ],
          child: const Scaffold(
            body: ProdutoListaBody(
              isSelecao: true,
              permitirSelecaoMultipla: true,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate((Widget widget) => widget is DropdownButton),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Marcadores'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favoritos').last);
      await tester.pumpAndSettle();

      expect(find.text('Produto favorito'), findsOneWidget);
      expect(find.text('Produto completo'), findsOneWidget);
      expect(find.text('Produto catalogo'), findsNothing);

      await tester.tap(find.byTooltip('Marcadores'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No catálogo').last);
      await tester.pumpAndSettle();

      expect(find.text('Produto catalogo'), findsOneWidget);
      expect(find.text('Produto completo'), findsOneWidget);
      expect(find.text('Produto favorito'), findsNothing);

      await tester.tap(find.byTooltip('Marcadores'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favoritos e catálogo').last);
      await tester.pumpAndSettle();

      expect(find.text('Produto completo'), findsOneWidget);
      expect(find.text('Produto favorito'), findsNothing);
      expect(find.text('Produto catalogo'), findsNothing);
    },
  );
}

void _preferencias(ModoDeExibicaoUsuario viewMode) {
  UsuarioProvider().setUsuario(
    UsuarioModel(
      nome: 'Ana',
      sobrenome: 'Souza',
      cpf: '',
      registroProfissional: '',
      email: 'ana@six.test',
      nomeDeGuerra: 'Ana',
      preferenciasIndividuaisDoUsuario:
          PreferenciasIndividuaisDoUsuarioModel.padrao().copyWith(
            modoDeExibicaoProdutosWeb: viewMode,
          ),
    ),
  );
}

Future<void> _pumpCatalog(
  WidgetTester tester, {
  required Size size,
  required ModoDeExibicaoUsuario viewMode,
  required List<ProdutoModel> products,
  required List<ProdutoModel> services,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  _preferencias(viewMode);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });

  await tester.pumpWidget(
    _buildTestApp(
      themeMode: themeMode,
      products: products,
      services: services,
      child: ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
        create: (_) => _EditorCatalogo(),
        child: const Scaffold(body: ProdutoListaBody(modoEdicao: true)),
      ),
    ),
  );

  await tester.pump();
  await tester.pumpAndSettle();
}

Widget _buildTestApp({
  required Widget child,
  List<ProdutoModel> products = const <ProdutoModel>[],
  List<ProdutoModel> services = const <ProdutoModel>[],
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProdutosListProvider<ProdutoModel>>(
        create:
            (_) => ProdutosListProvider<ProdutoModel>(
              fetchFunction: (Map<String, String>? headers) async {
                final String tipo =
                    headers?['tipo']?.toUpperCase() ?? 'PRODUTO';
                final List<ProdutoModel> lista =
                    tipo == 'SERVICO' ? services : products;
                return ProdutoResponseModel(
                  skusTotaisNoEstoque: lista.length,
                  qtNoEstoque: lista.length.toDouble(),
                  erroNoEstoque: false,
                  qtSemEstoque: 0,
                  vlEstoqueEmGrana: 0,
                  produtosList: lista,
                );
              },
            ),
      ),
      ChangeNotifierProvider<LocaleSettingsProvider>(
        create:
            (_) => LocaleSettingsProvider(
              regionalizacaoService: RegionalizacaoService(
                apiClient: _FakeRegionalizacaoApiClient(),
              ),
            ),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      themeMode: themeMode,
      locale: const Locale('pt'),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const <Locale>[
        Locale('pt'),
        Locale('en'),
        Locale('es'),
      ],
      home: child,
    ),
  );
}

ProdutoModel _produto({
  required String id,
  required String nome,
  required String codigo,
  required String categoria,
  required double preco,
  double quantidadeEstoque = 6,
  int estoqueMinimo = 1,
  bool favorito = false,
  bool disponivelParaCatalogo = false,
  List<ProdutoImagemModel>? imagens,
}) {
  return ProdutoModel(
    id: id,
    ativo: true,
    favorito: favorito,
    disponivelParaCatalogo: disponivelParaCatalogo,
    codigoDeBarras: codigo,
    nomeProduto: nome,
    tipoProduto: 'PRODUTO',
    objCategoria: ObjCategoria(
      idCategoria: categoria,
      nomeCategoria: categoria,
    ),
    objAgrupamento: ObjAgrupamento(grupoDoProduto: categoria),
    modeloProduto: 'UNIDADE',
    estoqueMaximo: 100,
    estoqueMinimo: estoqueMinimo,
    precoVenda: preco,
    objComissao: ObjComissao(
      produtoTemComissaoEspecial: false,
      valorFixoDeComissaoParaEsseProduto: 0,
    ),
    objEntradaSaidaProduto: <ObjEntradaSaidaProduto>[
      ObjEntradaSaidaProduto(
        quantidade: quantidadeEstoque,
        valorCusto: preco / 2,
        valorDaVenda: preco,
      ),
    ],
    imagens: imagens,
  );
}

ProdutoModel _servico({
  required String id,
  required String nome,
  required String codigo,
  required String categoria,
  required double preco,
}) {
  return ProdutoModel(
    id: id,
    ativo: true,
    codigoDeBarras: codigo,
    nomeProduto: nome,
    tipoProduto: 'SERVICO',
    objCategoria: ObjCategoria(
      idCategoria: categoria,
      nomeCategoria: categoria,
    ),
    objAgrupamento: ObjAgrupamento(grupoDoProduto: categoria),
    objetoServico: ObjetoServico(
      tempoDaGarantia: '90 dias',
      podeAlterarOValorNaHora: true,
    ),
    modeloProduto: 'SERVICO',
    estoqueMaximo: 0,
    estoqueMinimo: 0,
    precoVenda: preco,
    objComissao: ObjComissao(
      produtoTemComissaoEspecial: false,
      valorFixoDeComissaoParaEsseProduto: 0,
    ),
    objEntradaSaidaProduto: const <ObjEntradaSaidaProduto>[],
  );
}

class _FakeRegionalizacaoApiClient implements RegionalizacaoApiClient {
  @override
  Future<ConfiguracaoRegionalizacaoResponse> buscarRegionalizacao() async {
    return _regionalizacao;
  }

  @override
  Future<ConfiguracaoRegionalizacaoResponse> salvarRegionalizacao(
    SalvarConfiguracaoRegionalizacaoRequest request,
  ) async {
    return _regionalizacao;
  }
}

final ConfiguracaoRegionalizacaoResponse _regionalizacao =
    ConfiguracaoRegionalizacaoResponse(
      languageCode: 'pt',
      countryCode: 'BR',
      currencyCode: 'BRL',
      timeZone: 'America/Sao_Paulo',
      dateFormat: 'dd/MM/yyyy',
      timeFormat: '24h',
      decimalSeparator: ',',
      thousandSeparator: '.',
      firstDayOfWeek: 'MONDAY',
      numberPattern: '#,##0.00',
      decimalPlaces: 2,
      allowMultipleCurrencies: false,
      applyFinancialRounding: true,
    );

const String _png1x1 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p94AAAAASUVORK5CYII=';

class _PermissoesDoPdv extends ColaboradorAutorizacoesProvider {
  bool concessao = false;
  bool _cadastrar = false;
  @override
  bool get podeCadastrarProduto => _cadastrar;
  @override
  Future<bool> atualizarAutorizacoesDoPdv() async {
    _cadastrar = concessao;
    notifyListeners();
    return true;
  }
}

class _EditorCatalogo extends ColaboradorAutorizacoesProvider {
  @override
  bool get podeEditarProduto => true;
}
