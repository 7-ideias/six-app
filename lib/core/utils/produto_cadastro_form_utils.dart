import 'package:sixpos/data/models/categoria_catalogo_model.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/data/models/produto_model.dart';

class ProdutoCadastroNumberFormat {
  const ProdutoCadastroNumberFormat({
    required this.decimalSeparator,
    required this.thousandSeparator,
  });

  final String decimalSeparator;
  final String thousandSeparator;
}

class ProdutoCadastroFormData {
  const ProdutoCadastroFormData({
    required this.id,
    this.versaoCatalogo,
    this.herdarRegras = true,
    this.limitesInformados = false,
    required this.ativo,
    required this.favorito,
    required this.disponivelParaCatalogo,
    required this.codigoDeBarras,
    required this.nomeProduto,
    required this.tipoProduto,
    required this.categoriaSelecionadaId,
    required this.categoriaSelecionadaNome,
    required this.categoriaSelecionada,
    required this.grupoProduto,
    required this.tempoGarantia,
    required this.podeAlterarValorNaHora,
    required this.modeloProduto,
    required this.estoqueMaximo,
    required this.estoqueMinimo,
    required this.precoVenda,
    required this.produtoTemComissaoEspecial,
    required this.valorComissao,
    required this.quantidadeEntrada,
    required this.valorCusto,
    required this.valorVendaEntrada,
    required this.imagens,
    required this.numberFormat,
    this.tipoCadastro = 'RESUMIDO',
    this.descricao = '',
    this.estrutura = 'SIMPLES',
    this.entregaDigital,
    this.componentes = const [],
    this.compatibilidades = const [],
    this.codigos = const [],
    this.referencias = const [],
    this.etiquetas = const [],
    this.ficha = const [],
    this.codigoInterno = '',
    this.marca = '',
    this.fabricante = '',
    this.categoriaUnidadeMedida = 'UNIDADE',
    required this.unidadeMedida,
    this.controlaEstoque = true,
    this.permiteVendaFracionada = false,
    this.permiteEstoqueNegativo = false,
    this.quantidadeMinimaVenda = '',
    this.ncm = '',
    this.cest = '',
    this.cfop = '',
    this.origemMercadoria = '',
    this.cstIcms = '',
    this.csosn = '',
    this.cstPis = '',
    this.cstCofins = '',
    this.usarPrecoVendaComoValorEntradaQuandoVazio = false,
  });

  final String? id;
  final bool ativo;
  final bool favorito;
  final bool disponivelParaCatalogo;
  final int? versaoCatalogo;
  final bool herdarRegras;
  final bool limitesInformados;
  final String codigoDeBarras;
  final String nomeProduto;
  final String tipoProduto;
  final String? categoriaSelecionadaId;
  final String? categoriaSelecionadaNome;
  final CategoriaCatalogoModel? categoriaSelecionada;
  final String grupoProduto;
  final String tempoGarantia;
  final bool podeAlterarValorNaHora;
  final String modeloProduto;
  final String estoqueMaximo;
  final String estoqueMinimo;
  final String precoVenda;
  final bool produtoTemComissaoEspecial;
  final String valorComissao;
  final String quantidadeEntrada;
  final String valorCusto;
  final String valorVendaEntrada;
  final List<ProdutoImagemModel> imagens;
  final ProdutoCadastroNumberFormat numberFormat;
  final String tipoCadastro;
  final String descricao;
  final String estrutura;
  final String? entregaDigital;
  final List<Map<String,dynamic>> componentes;
  final List<ModeloCompativel> compatibilidades;
  final List<String> codigos;
  final List<String> referencias;
  final List<String> etiquetas;
  final List<String> ficha;
  final String codigoInterno;
  final String marca;
  final String fabricante;
  final String categoriaUnidadeMedida;
  final String unidadeMedida;
  final bool controlaEstoque;
  final bool permiteVendaFracionada;
  final bool permiteEstoqueNegativo;
  final String quantidadeMinimaVenda;
  final String ncm;
  final String cest;
  final String cfop;
  final String origemMercadoria;
  final String cstIcms;
  final String csosn;
  final String cstPis;
  final String cstCofins;
  final bool usarPrecoVendaComoValorEntradaQuandoVazio;
}

enum CriterioQualidadeCadastroProduto {
  nome,
  preco,
  categoria,
  identificador,
  organizacao,
  estoque,
  imagem,
  detalhes,
  regrasOperacionais,
  dadosFiscais,
}

enum NivelQualidadeCadastroProduto {
  essencial,
  prontoParaVender,
  bemPreparado,
  excelente,
}

class EntradaQualidadeCadastroProduto {
  const EntradaQualidadeCadastroProduto({
    required this.nomeInformado,
    required this.precoInformado,
    required this.categoriaInformada,
    required this.identificadorInformado,
    required this.organizacaoInformada,
    required this.estoqueConfigurado,
    required this.possuiImagem,
    required this.detalhesInformados,
    required this.regrasOperacionaisConfiguradas,
    required this.dadosFiscaisInformados,
  });

  final bool nomeInformado;
  final bool precoInformado;
  final bool categoriaInformada;
  final bool identificadorInformado;
  final bool organizacaoInformada;
  final bool estoqueConfigurado;
  final bool possuiImagem;
  final bool detalhesInformados;
  final bool regrasOperacionaisConfiguradas;
  final bool dadosFiscaisInformados;

  bool atende(CriterioQualidadeCadastroProduto criterio) {
    return switch (criterio) {
      CriterioQualidadeCadastroProduto.nome => nomeInformado,
      CriterioQualidadeCadastroProduto.preco => precoInformado,
      CriterioQualidadeCadastroProduto.categoria => categoriaInformada,
      CriterioQualidadeCadastroProduto.identificador => identificadorInformado,
      CriterioQualidadeCadastroProduto.organizacao => organizacaoInformada,
      CriterioQualidadeCadastroProduto.estoque => estoqueConfigurado,
      CriterioQualidadeCadastroProduto.imagem => possuiImagem,
      CriterioQualidadeCadastroProduto.detalhes => detalhesInformados,
      CriterioQualidadeCadastroProduto.regrasOperacionais =>
        regrasOperacionaisConfiguradas,
      CriterioQualidadeCadastroProduto.dadosFiscais => dadosFiscaisInformados,
    };
  }
}

class MelhoriaQualidadeCadastroProduto {
  const MelhoriaQualidadeCadastroProduto({
    required this.criterio,
    required this.pontos,
  });

  final CriterioQualidadeCadastroProduto criterio;
  final int pontos;
}

class QualidadeCadastroProduto {
  const QualidadeCadastroProduto({
    required this.percentual,
    required this.nivel,
    required this.melhorias,
  });

  final int percentual;
  final NivelQualidadeCadastroProduto nivel;
  final List<MelhoriaQualidadeCadastroProduto> melhorias;
}

class ProdutoCadastroFormUtils {
  ProdutoCadastroFormUtils._();

  static const String tipoProduto = 'PRODUTO';
  static const String tipoServico = 'SERVICO';
  static const String modeloPadrao = '';

  // Campos opcionais devem seguir vazios no payload; labels de ausência são
  // resolvidas na apresentação conforme o idioma ativo.
  static const String grupoPadrao = '';
  static const String garantiaPadrao = '';

  static QualidadeCadastroProduto calcularQualidadeCadastro({
    required String tipoCadastro,
    required EntradaQualidadeCadastroProduto entrada,
  }) {
    final bool cadastroCompleto =
        tipoCadastro.trim().toUpperCase() == 'COMPLETO';
    final Map<CriterioQualidadeCadastroProduto, int> pesos = cadastroCompleto
        ? const <CriterioQualidadeCadastroProduto, int>{
            CriterioQualidadeCadastroProduto.nome: 15,
            CriterioQualidadeCadastroProduto.preco: 15,
            CriterioQualidadeCadastroProduto.categoria: 10,
            CriterioQualidadeCadastroProduto.identificador: 10,
            CriterioQualidadeCadastroProduto.organizacao: 5,
            CriterioQualidadeCadastroProduto.estoque: 10,
            CriterioQualidadeCadastroProduto.imagem: 10,
            CriterioQualidadeCadastroProduto.detalhes: 10,
            CriterioQualidadeCadastroProduto.regrasOperacionais: 5,
            CriterioQualidadeCadastroProduto.dadosFiscais: 10,
          }
        : const <CriterioQualidadeCadastroProduto, int>{
            CriterioQualidadeCadastroProduto.nome: 25,
            CriterioQualidadeCadastroProduto.preco: 20,
            CriterioQualidadeCadastroProduto.categoria: 15,
            CriterioQualidadeCadastroProduto.identificador: 10,
            CriterioQualidadeCadastroProduto.organizacao: 10,
            CriterioQualidadeCadastroProduto.estoque: 10,
            CriterioQualidadeCadastroProduto.imagem: 10,
          };

    int percentual = 0;
    final List<MelhoriaQualidadeCadastroProduto> melhorias =
        <MelhoriaQualidadeCadastroProduto>[];

    for (final MapEntry<CriterioQualidadeCadastroProduto, int> peso
        in pesos.entries) {
      if (entrada.atende(peso.key)) {
        percentual += peso.value;
      } else {
        melhorias.add(
          MelhoriaQualidadeCadastroProduto(
            criterio: peso.key,
            pontos: peso.value,
          ),
        );
      }
    }

    melhorias.sort(
      (
        MelhoriaQualidadeCadastroProduto a,
        MelhoriaQualidadeCadastroProduto b,
      ) => b.pontos.compareTo(a.pontos),
    );

    return QualidadeCadastroProduto(
      percentual: percentual.clamp(0, 100).toInt(),
      nivel: switch (percentual) {
        >= 90 => NivelQualidadeCadastroProduto.excelente,
        >= 70 => NivelQualidadeCadastroProduto.bemPreparado,
        >= 40 => NivelQualidadeCadastroProduto.prontoParaVender,
        _ => NivelQualidadeCadastroProduto.essencial,
      },
      melhorias: List<MelhoriaQualidadeCadastroProduto>.unmodifiable(melhorias),
    );
  }

  static String normalizarTipo(String value) {
    final tipo = value.trim().toUpperCase();
    if (tipo == tipoServico || tipo == 'SERVIÇO') {
      return tipoServico;
    }
    return tipoProduto;
  }

  static bool categoriaCompativelComTipo(
    CategoriaCatalogoModel categoria,
    String tipo,
  ) {
    return categoria.tipo == 'AMBOS' || categoria.tipo == normalizarTipo(tipo);
  }

  static CategoriaCatalogoModel? encontrarCategoriaPorId(
    List<CategoriaCatalogoModel> categorias,
    String? id,
  ) {
    final String? idNormalizado = id?.trim();
    if (idNormalizado == null || idNormalizado.isEmpty) return null;

    for (final CategoriaCatalogoModel categoria in categorias) {
      if (categoria.id == idNormalizado) return categoria;
    }

    return null;
  }

  static ObjCategoria? montarObjCategoria({
    required String? categoriaSelecionadaId,
    required String? categoriaSelecionadaNome,
    required CategoriaCatalogoModel? categoriaSelecionada,
  }) {
    final String? id = categoriaSelecionadaId?.trim();
    if (id == null || id.isEmpty) return null;

    return ObjCategoria(
      idCategoria: id,
      nomeCategoria:
          categoriaSelecionada?.nome ?? categoriaSelecionadaNome?.trim() ?? '',
    );
  }

  static ProdutoModel montarProduto(ProdutoCadastroFormData data) {
    final double precoVenda = parseDecimal(
      data.precoVenda,
      numberFormat: data.numberFormat,
    );
    final valorVendaEntrada = precoVenda;

    return ProdutoModel(
      versaoCatalogo: data.versaoCatalogo,
      herdarRegras: data.herdarRegras,
      limitesInformados: data.limitesInformados,
      limiteMinimo: tryParseDecimal(data.estoqueMinimo, numberFormat: data.numberFormat),
      limiteMaximo: tryParseDecimal(data.estoqueMaximo, numberFormat: data.numberFormat),
      precoPendente: data.precoVenda.trim().isEmpty,
      custoReferencia: tryParseDecimal(data.valorCusto, numberFormat: data.numberFormat),
      id: data.id,
      ativo: data.ativo,
      favorito: data.favorito,
      disponivelParaCatalogo: data.disponivelParaCatalogo,
      codigoDeBarras: data.codigoDeBarras.trim(),
      nomeProduto: data.nomeProduto.trim(),
      tipoProduto: normalizarTipo(data.tipoProduto),
      objCategoria: montarObjCategoria(
        categoriaSelecionadaId: data.categoriaSelecionadaId,
        categoriaSelecionadaNome: data.categoriaSelecionadaNome,
        categoriaSelecionada: data.categoriaSelecionada,
      ),
      objAgrupamento: ObjAgrupamento(
        grupoDoProduto: data.grupoProduto.trim().isEmpty
            ? grupoPadrao
            : data.grupoProduto.trim(),
      ),
      objetoServico: ObjetoServico(
        tempoDaGarantia: data.tempoGarantia.trim().isEmpty
            ? garantiaPadrao
            : data.tempoGarantia.trim(),
        podeAlterarOValorNaHora: data.podeAlterarValorNaHora,
      ),
      modeloProduto: data.modeloProduto.trim().isEmpty
          ? modeloPadrao
          : data.modeloProduto.trim(),
      estoqueMaximo: parseInteger(
        data.estoqueMaximo,
        numberFormat: data.numberFormat,
      ),
      estoqueMinimo: parseInteger(
        data.estoqueMinimo,
        numberFormat: data.numberFormat,
      ),
      precoVenda: precoVenda,
      objComissao: ObjComissao(
        produtoTemComissaoEspecial: data.produtoTemComissaoEspecial,
        valorFixoDeComissaoParaEsseProduto: parseDecimal(
          data.valorComissao,
          numberFormat: data.numberFormat,
        ),
      ),
      objEntradaSaidaProduto: <ObjEntradaSaidaProduto>[
        if (data.id == null && normalizarTipo(data.tipoProduto) != tipoServico &&
            parseDecimal(data.quantidadeEntrada, numberFormat: data.numberFormat) > 0)
          ObjEntradaSaidaProduto(
          quantidade: parseDecimal(
            data.quantidadeEntrada,
            numberFormat: data.numberFormat,
          ),
          valorCusto: parseDecimal(
            data.valorCusto,
            numberFormat: data.numberFormat,
          ),
          valorDaVenda: valorVendaEntrada,
        ),
      ],
      imagens: data.imagens,
      tipoCadastro: data.tipoCadastro.trim().toUpperCase() == 'COMPLETO'
          ? 'COMPLETO'
          : 'RESUMIDO',
      detalhes: ProdutoDetalhesModel(
        descricao: data.descricao.trim(),
        estrutura: data.estrutura,
        entregaDigital: data.entregaDigital,
        componentes: data.componentes,
        compatibilidades: data.compatibilidades,
        codigos: data.codigos,
        referencias: data.referencias,
        etiquetas: data.etiquetas,
        ficha: data.ficha,
        codigoInterno: data.codigoInterno.trim(),
        marca: data.marca.trim(),
        fabricante: data.fabricante.trim(),
      ),
      regrasOperacionais: ProdutoRegrasOperacionaisModel(
        categoriaUnidadeMedida: data.categoriaUnidadeMedida.trim().isEmpty
            ? 'UNIDADE'
            : data.categoriaUnidadeMedida.trim().toUpperCase(),
        unidadeMedida: data.unidadeMedida.trim(),
        controlaEstoque: data.controlaEstoque,
        permiteVendaFracionada: data.permiteVendaFracionada,
        permiteEstoqueNegativo: data.permiteEstoqueNegativo,
        quantidadeMinimaVenda: parseDecimal(
          data.quantidadeMinimaVenda,
          numberFormat: data.numberFormat,
        ),
      ),
      dadosFiscais: ProdutoDadosFiscaisModel(
        ncm: data.ncm.trim(),
        cest: data.cest.trim(),
        cfop: data.cfop.trim(),
        origemMercadoria: data.origemMercadoria.trim(),
        cstIcms: data.cstIcms.trim(),
        csosn: data.csosn.trim(),
        cstPis: data.cstPis.trim(),
        cstCofins: data.cstCofins.trim(),
      ),
    );
  }

  static double parseDecimal(
    String value, {
    required ProdutoCadastroNumberFormat numberFormat,
  }) {
    return tryParseDecimal(value, numberFormat: numberFormat) ?? 0;
  }

  static double? tryParseDecimal(
    String value, {
    required ProdutoCadastroNumberFormat numberFormat,
  }) {
    final String decimalSeparator = numberFormat.decimalSeparator.trim();
    final String thousandSeparator = numberFormat.thousandSeparator.trim();
    String normalized = value.trim().replaceAll(RegExp(r'\s+'), '');
    if (normalized.isEmpty) return null;

    if (thousandSeparator.isNotEmpty && thousandSeparator != decimalSeparator) {
      normalized = normalized.replaceAll(thousandSeparator, '');
    }
    if (decimalSeparator.isNotEmpty && decimalSeparator != '.') {
      normalized = normalized.replaceAll(decimalSeparator, '.');
    }

    if (!RegExp(r'^-?[0-9]+(?:\.[0-9]+)?$').hasMatch(normalized)) return null;

    return double.tryParse(normalized);
  }

  static int parseInteger(
    String value, {
    required ProdutoCadastroNumberFormat numberFormat,
  }) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return 0;

    final int? integer = int.tryParse(trimmed);
    if (integer != null) return integer;

    return parseDecimal(trimmed, numberFormat: numberFormat).toInt();
  }
}
