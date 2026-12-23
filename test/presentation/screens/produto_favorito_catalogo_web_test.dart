import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/data/services/unidades/catalogo_unidades.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/data/models/categoria_catalogo_model.dart';
import 'package:sixpos/data/models/imagem_sugestao_model.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/services/categoria_catalogo/categoria_catalogo_api_client.dart';
import 'package:sixpos/data/services/imagem_sugestao/imagem_sugestao_api_client.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/sub_painel_cadastro_produto_web.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accessToken': 'token-test',
      'idUnicoDaEmpresa': 'empresa-test',
    });
  });

  Future<_FakeProdutoService> montarFormulario(
    WidgetTester tester, {
    required bool editar,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1180, 860);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final _FakeProdutoService service = _FakeProdutoService();

    await tester.pumpWidget(
      ChangeNotifierProvider<LocaleSettingsProvider>(
        create: (_) => LocaleSettingsProvider(
          regionalizacaoService: RegionalizacaoService(
            apiClient: _FakeRegionalizacaoApiClient(),
          ),
        ),
        child: MaterialApp(
          locale: const Locale('pt'),
          supportedLocales: const <Locale>[Locale('pt')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: CadastroProdutoWebBody(
              modoEdicao: editar,
              produtoParaEdicao: editar ? _produto() : null,
              tipoInicial: editar ? 'PRODUTO' : 'SERVICO',
              produtoService: service,
              carregarCatalogoUnidades: () async => CatalogoUnidades({'catalogo':{'empresa':'empresa-test','padrao':'UN','unidades':[{'codigo':'UN','categoria':'UNIDADE','pt':'Unidade','ativa':true}]}}),
              categoriaApiClient: _FakeCategoriaCatalogoApiClient(),
              imagemSugestaoApiClient: _FakeImagemSugestaoApiClient(),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    return service;
  }

  testWidgets('web exige escolha explícita da unidade', (tester) async {
    await montarFormulario(tester, editar: false);
    expect(find.text('Como deseja cadastrar?'), findsOneWidget);
    expect(find.byKey(const ValueKey('produto-rascunhos')), findsNothing);
    await tester.tap(find.text('Cadastro resumido'));
    await tester.pumpAndSettle();
    final escolha = find.text('Selecione a unidade de medida');
    expect(escolha, findsOneWidget);
    expect(find.text('Unidade (UN)'), findsNothing);
    await tester.enterText(find.byType(TextFormField).at(1), 'Teste');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha uma unidade para continuar.'), findsOneWidget);
    await tester.ensureVisible(escolha);
    await tester.tap(escolha);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unidade (UN)').last);
    await tester.pumpAndSettle();
    expect(escolha, findsNothing);
    expect(find.text('Escolha uma unidade para continuar.'), findsNothing);
    expect(find.text('Unidade (UN)'), findsWidgets);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Etapa 2 de'), findsWidgets);
  });

  testWidgets('modal web alterna marcacoes e salva payload atual', (
    WidgetTester tester,
  ) async {
    final service = await montarFormulario(tester, editar: true);
    expect(find.text('Unidade (UN)'), findsWidgets);
    expect(find.byTooltip('Marcar como favorito'), findsOneWidget);
    expect(find.byTooltip('Disponibilizar para catálogo'), findsOneWidget);
    expect(find.text('Qualidade do cadastro'), findsOneWidget);
    expect(find.text('Pronto para envio'), findsNothing);

    await tester.tap(find.byTooltip('Marcar como favorito'));
    await tester.pump();
    expect(find.text('Favorito ativado'), findsOneWidget);

    await tester.tap(find.byTooltip('Disponibilizar para catálogo'));
    await tester.pump();
    expect(find.text('Disponível para catálogo ativado'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('produto-tipo-cadastro-compacto-web')),
      findsOneWidget,
    );
    expect(find.text('Como deseja cadastrar?'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('produto-tipo-cadastro-compacto-web')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cadastro completo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Etapa 1 de 5'), findsWidgets);

    for (int etapa = 0; etapa < 4; etapa++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }
    final originalPicker = ImagePickerPlatform.instance;
    addTearDown(() => ImagePickerPlatform.instance = originalPicker);
    ImagePickerPlatform.instance = _GaleriaProduto();
    final trocarFoto = find.text('Trocar imagem');
    await tester.ensureVisible(trocarFoto);
    await tester.tap(trocarFoto);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar alteração'));
    await tester.pump();

    final fotos = service.lastUpdatedProduct!.imagens!;
    expect(fotos, hasLength(2));
    expect(fotos.first.nomeArquivo, 'nova.png');
    expect(fotos.first.toJson()['imagemBase64'], _png);
    expect(fotos.last.id, 'outra-foto');
    expect(service.lastUpdatedProduct?.favorito, isTrue);
    expect(service.lastUpdatedProduct?.disponivelParaCatalogo, isTrue);
    expect(tester.takeException(), isNull);
  });
}

ProdutoModel _produto() {
  return ProdutoModel(
    id: 'produto-1',
    ativo: true,
    codigoDeBarras: '789123',
    nomeProduto: 'Cabo USB',
    imagens: [
      ProdutoImagemModel(id: 'original', origem: 'UPLOAD'),
      ProdutoImagemModel(id: 'outra-foto', origem: 'UPLOAD'),
    ],
    tipoProduto: 'PRODUTO',
    objCategoria: ObjCategoria(idCategoria: 'cat-1', nomeCategoria: 'Peças'),
    objAgrupamento: ObjAgrupamento(grupoDoProduto: 'Cabos'),
    objetoServico: ObjetoServico(
      tempoDaGarantia: '',
      podeAlterarOValorNaHora: false,
    ),
    modeloProduto: 'UNIDADE',
    estoqueMaximo: 10,
    estoqueMinimo: 1,
    precoVenda: 25.9,
    objComissao: ObjComissao(
      produtoTemComissaoEspecial: false,
      valorFixoDeComissaoParaEsseProduto: 0,
    ),
    objEntradaSaidaProduto: <ObjEntradaSaidaProduto>[
      ObjEntradaSaidaProduto(quantidade: 1, valorCusto: 10, valorDaVenda: 25.9),
    ],
  );
}

const _png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==';

class _GaleriaProduto extends ImagePickerPlatform {
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => _FotoSelecionada();
}

class _FotoSelecionada extends XFile {
  _FotoSelecionada() : super.fromData(base64Decode(_png), mimeType: 'image/png');
  @override
  String get name => 'nova.png';

  @override
  Future<Uint8List> readAsBytes() async => base64Decode(_png);
}

class _FakeProdutoService extends ProdutoService {
  @override
  Future<dynamic> catalogo(String caminho, {
    String metodo = 'GET',
    Map<String, String>? consulta,
    Map<String, dynamic>? dados,
    String? empresa,
  }) async {
    if (caminho == 'regras') return <String, dynamic>{};
    return <dynamic>[];
  }


  ProdutoModel? lastUpdatedProduct;

  @override
  Future<void> atualizarFavoritoProduto({required String produtoId, required bool ativo, required bool favorito}) async {}

  @override
  Future<void> atualizarDisponivelParaCatalogoProduto({required String produtoId, required bool ativo, required bool disponivelParaCatalogo}) async {}

  @override
  Future<void> atualizarProduto(ProdutoModel produto) async {
    lastUpdatedProduct = produto;
  }
}

class _FakeCategoriaCatalogoApiClient implements CategoriaCatalogoApiClient {
  @override
  Future<void> apagarCategoria(String idCategoria) {
    throw UnimplementedError();
  }

  @override
  Future<CategoriaCatalogoModel> atualizarCategoria(
    String idCategoria,
    CategoriaCatalogoRequest request,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<CategoriaCatalogoModel> cadastrarCategoria(
    CategoriaCatalogoRequest request,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<CategoriaCatalogoListResponse> listarCategorias() async {
    return const CategoriaCatalogoListResponse(
      idUnicoDaEmpresa: 'empresa-test',
      total: 1,
      categorias: <CategoriaCatalogoModel>[
        CategoriaCatalogoModel(
          id: 'cat-1',
          idUnicoDaEmpresa: 'empresa-test',
          nome: 'Peças',
          descricao: 'Itens físicos',
          tipo: 'PRODUTO',
          ativo: true,
          itensVinculados: 0,
        ),
      ],
    );
  }
}

class _FakeImagemSugestaoApiClient implements ImagemSugestaoApiClient {
  @override
  Future<ImagemSugestaoResponse> buscarSugestoes(
    ImagemSugestaoRequest request, {
    dynamic httpClient,
  }) async {
    return ImagemSugestaoResponse(
      tipo: request.tipo,
      consultasExecutadas: const <String>[],
      imagens: const <ImagemSugestao>[],
    );
  }
}

class _FakeRegionalizacaoApiClient implements RegionalizacaoApiClient {
  @override
  Future<ConfiguracaoRegionalizacaoResponse> buscarRegionalizacao() {
    throw UnimplementedError();
  }

  @override
  Future<ConfiguracaoRegionalizacaoResponse> salvarRegionalizacao(
    SalvarConfiguracaoRegionalizacaoRequest request,
  ) {
    throw UnimplementedError();
  }
}
