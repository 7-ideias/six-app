import 'produto_imagem_model.dart';

class ProdutoModel {
  bool conflitoRevisado=false;
  final int? versaoCatalogo;
  final bool precoPendente;
  final bool alertaPreco;
  final double? custoReferencia;
  final bool margemReduzida;
  final bool herdarRegras;
  final bool limitesInformados;
  final double? limiteMinimo;
  final double? limiteMaximo;
  String get sku => detalhes?.codigoInterno.trim() ?? '';
  bool correspondeCodigo(String valor) => valor.trim().isNotEmpty &&
      [codigoDeBarras, sku, ...?detalhes?.codigos].any((s) => s.trim().toLowerCase() == valor.trim().toLowerCase());
  bool get abaixoDoCusto => !precoPendente && (alertaPreco || (custoReferencia != null && precoVenda < custoReferencia!));
  final String? id;
  final bool ativo;
  final bool favorito;
  final bool disponivelParaCatalogo;
  final String codigoDeBarras;
  final String nomeProduto;
  final String tipoProduto;
  final ObjCategoria? objCategoria;
  final ObjAgrupamento? objAgrupamento;
  final ObjetoServico? objetoServico;
  final String modeloProduto;
  final int estoqueMaximo;
  final int estoqueMinimo;
  final double precoVenda;
  final ObjComissao objComissao;
  final List<ObjEntradaSaidaProduto>? objEntradaSaidaProduto;
  final List<ProdutoImagemModel>? imagens;
  final String tipoCadastro;
  final ProdutoDetalhesModel? detalhes;
  final ProdutoRegrasOperacionaisModel? regrasOperacionais;
  final ProdutoDadosFiscaisModel? dadosFiscais;

  ProdutoModel({
    this.versaoCatalogo,
    this.precoPendente = false,
    this.alertaPreco=false,
    this.custoReferencia,
    this.margemReduzida = false,
    this.herdarRegras = true,
    this.limitesInformados = false,
    this.limiteMinimo,
    this.limiteMaximo,
    this.id,
    required this.ativo,
    this.favorito = false,
    this.disponivelParaCatalogo = false,
    required this.codigoDeBarras,
    required this.nomeProduto,
    required this.tipoProduto,
    this.objCategoria,
    this.objAgrupamento,
    this.objetoServico,
    required this.modeloProduto,
    required this.estoqueMaximo,
    required this.estoqueMinimo,
    required this.precoVenda,
    required this.objComissao,
    this.objEntradaSaidaProduto,
    this.imagens,
    this.tipoCadastro = 'RESUMIDO',
    this.detalhes,
    this.regrasOperacionais,
    this.dadosFiscais,
  });

  factory ProdutoModel.fromJson(Map<String, dynamic> json) {
    final dynamic objetoServicoJson =
        json['objetoServico'] ?? json['objServico'];

    return ProdutoModel(
      versaoCatalogo: (json['versaoCatalogo'] as num?)?.toInt() ?? 0,
      alertaPreco:json['alertaPreco']==true,
      precoPendente: json['precoPendente'] == true || json['precoVenda'] == null,
      custoReferencia: double.tryParse('${json['custoReferencia']}'),
      margemReduzida: json['margemReduzida'] == true,
      herdarRegras: json['herdarRegras'] != false,
      limiteMinimo: double.tryParse('${json['estoqueMinimo']}'),
      limiteMaximo: double.tryParse('${json['estoqueMaximo']}'),
      id: json['id']?.toString(),
      ativo: json['ativo'] ?? true,
      favorito: json['favorito'] == true,
      disponivelParaCatalogo: json['disponivelParaCatalogo'] == true,
      codigoDeBarras: json['codigoDeBarras'] ?? '',
      nomeProduto: json['nomeProduto'] ?? '',
      tipoProduto:
          json['tipoPoduto'] ?? 'PRODUTO', // Note o 'tipoPoduto' do curl
      objCategoria: json['objCategoria'] != null
          ? ObjCategoria.fromJson(
              Map<String, dynamic>.from(json['objCategoria']),
            )
          : null,
      objAgrupamento: json['objAgrupamento'] != null
          ? ObjAgrupamento.fromJson(
              Map<String, dynamic>.from(json['objAgrupamento']),
            )
          : null,
      objetoServico: objetoServicoJson != null
          ? ObjetoServico.fromJson(Map<String, dynamic>.from(objetoServicoJson))
          : null,
      modeloProduto: json['modeloProduto'] ?? 'UNIDADE',
      estoqueMaximo: (json['estoqueMaximo'] ?? 0).toInt(),
      estoqueMinimo: (json['estoqueMinimo'] ?? 0).toInt(),
      precoVenda: (json['precoVenda'] ?? 0.0).toDouble(),
      objComissao: json['objComissao'] != null
          ? ObjComissao.fromJson(Map<String, dynamic>.from(json['objComissao']))
          : ObjComissao(
              produtoTemComissaoEspecial: false,
              valorFixoDeComissaoParaEsseProduto: 0,
            ),
      objEntradaSaidaProduto: json['objEntradaSaidaProduto'] != null
          ? (json['objEntradaSaidaProduto'] as List)
                .whereType<Map>()
                .map(
                  (Map i) => ObjEntradaSaidaProduto.fromJson(
                    Map<String, dynamic>.from(i),
                  ),
                )
                .toList()
          : null,
      imagens: _imagensFromJson(json),
      tipoCadastro: json['tipoCadastro']?.toString() ?? 'RESUMIDO',
      detalhes: json['detalhes'] is Map
          ? ProdutoDetalhesModel.fromJson(
              Map<String, dynamic>.from(json['detalhes'] as Map),
            )
          : null,
      regrasOperacionais: json['regrasOperacionais'] is Map
          ? ProdutoRegrasOperacionaisModel.fromJson(
              Map<String, dynamic>.from(json['regrasOperacionais'] as Map),
            )
          : null,
      dadosFiscais: json['dadosFiscais'] is Map
          ? ProdutoDadosFiscaisModel.fromJson(
              Map<String, dynamic>.from(json['dadosFiscais'] as Map),
            )
          : null,
    );
  }

  static List<ProdutoImagemModel>? _imagensFromJson(Map<String, dynamic> json) {
    final dynamic imagensJson = json['imagens'];
    if (imagensJson is List && imagensJson.isNotEmpty) {
      return imagensJson
          .whereType<Map>()
          .map(
            (Map item) =>
                ProdutoImagemModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    }

    final dynamic fotoProdutoListJson = json['fotoProdutoList'];
    if (fotoProdutoListJson is! List || fotoProdutoListJson.isEmpty) {
      return imagensJson is List ? <ProdutoImagemModel>[] : null;
    }

    return fotoProdutoListJson
        .map((item) => item?.toString().trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .take(5)
        .map((value) {
          final bool isUrl =
              value.startsWith('http://') ||
              value.startsWith('https://') ||
              value.startsWith('data:image');

          return ProdutoImagemModel.fromJson({
            'origem': 'LEGADO',
            'nomeArquivo': 'Imagem do produto',
            if (isUrl) 'url': value,
            if (!isUrl) 'imagemBase64': value,
          });
        })
        .toList();
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'ativo': ativo,
      'favorito': favorito,
      'disponivelParaCatalogo': disponivelParaCatalogo,
      'codigoDeBarras': codigoDeBarras,
      'nomeProduto': nomeProduto,
      'tipoPoduto': tipoProduto, // Note o 'tipoPoduto' do curl
      'objCategoria': objCategoria?.toJson(),
      'objAgrupamento': objAgrupamento?.toJson(),
      'objServico': objetoServico?.toJson(),
      'modeloProduto': modeloProduto,
      if(conflitoRevisado)'conflitoRevisado':true,
      if (versaoCatalogo != null) 'versaoCatalogo': versaoCatalogo,
      if (limitesInformados) ...{
        'limitesInformados': true,
        'estoqueMaximo': limiteMaximo,
        'estoqueMinimo': limiteMinimo,
      },
      'herdarRegras': herdarRegras,
      'precoPendente': precoPendente,
      'precoVenda': precoPendente ? null : precoVenda,
      if (custoReferencia != null) 'custoReferencia': custoReferencia,
      'objComissao': objComissao.toJson(),
      if (id == null) 'objEntradaSaidaProduto': objEntradaSaidaProduto
          ?.where((e) => e.quantidade > 0)
          .map((e) => {...e.toJson(), 'valorCusto': custoReferencia, 'valorDaVenda': precoPendente ? null : precoVenda})
          .toList(),
      'imagens': imagens?.take(5).map((e) => e.toJson()).toList(),
      'tipoCadastro': tipoCadastro,
      'detalhes': detalhes?.toJson(),
      'regrasOperacionais': regrasOperacionais?.toJson(),
      'dadosFiscais': dadosFiscais?.toJson(),
    };
  }

  ProdutoModel copyWith({
    String? id,
    bool? ativo,
    bool? favorito,
    bool? disponivelParaCatalogo,
    String? codigoDeBarras,
    String? nomeProduto,
    String? tipoProduto,
    ObjCategoria? objCategoria,
    ObjAgrupamento? objAgrupamento,
    ObjetoServico? objetoServico,
    String? modeloProduto,
    int? estoqueMaximo,
    int? estoqueMinimo,
    double? precoVenda,
    double? custoVariacao,
    ObjComissao? objComissao,
    List<ObjEntradaSaidaProduto>? objEntradaSaidaProduto,
    List<ProdutoImagemModel>? imagens,
    String? tipoCadastro,
    ProdutoDetalhesModel? detalhes,
    ProdutoRegrasOperacionaisModel? regrasOperacionais,
    ProdutoDadosFiscaisModel? dadosFiscais,
  }) {
    return ProdutoModel(
      versaoCatalogo: versaoCatalogo,
      precoPendente: precoVenda == null && precoPendente,
      alertaPreco: precoVenda == null && alertaPreco,
      custoReferencia: custoVariacao ?? custoReferencia,
      margemReduzida: margemReduzida,
      herdarRegras: herdarRegras,
      limitesInformados: limitesInformados,
      limiteMinimo: limiteMinimo,
      limiteMaximo: limiteMaximo,
      id: id ?? this.id,
      ativo: ativo ?? this.ativo,
      favorito: favorito ?? this.favorito,
      disponivelParaCatalogo:
          disponivelParaCatalogo ?? this.disponivelParaCatalogo,
      codigoDeBarras: codigoDeBarras ?? this.codigoDeBarras,
      nomeProduto: nomeProduto ?? this.nomeProduto,
      tipoProduto: tipoProduto ?? this.tipoProduto,
      objCategoria: objCategoria ?? this.objCategoria,
      objAgrupamento: objAgrupamento ?? this.objAgrupamento,
      objetoServico: objetoServico ?? this.objetoServico,
      modeloProduto: modeloProduto ?? this.modeloProduto,
      estoqueMaximo: estoqueMaximo ?? this.estoqueMaximo,
      estoqueMinimo: estoqueMinimo ?? this.estoqueMinimo,
      precoVenda: precoVenda ?? this.precoVenda,
      objComissao: objComissao ?? this.objComissao,
      objEntradaSaidaProduto:
          objEntradaSaidaProduto ?? this.objEntradaSaidaProduto,
      imagens: imagens ?? this.imagens,
      tipoCadastro: tipoCadastro ?? this.tipoCadastro,
      detalhes: detalhes ?? this.detalhes,
      regrasOperacionais: regrasOperacionais ?? this.regrasOperacionais,
      dadosFiscais: dadosFiscais ?? this.dadosFiscais,
    );
  }
}

class ModeloCompativel {
  const ModeloCompativel(this.id, this.fabricante, this.modelo, this.global);
  final String id, fabricante, modelo;
  final bool global;
  String get nome => '$fabricante · $modelo';

  factory ModeloCompativel.fromJson(Map json) => ModeloCompativel(
    json['id'] as String, json['fabricante'] as String, json['modelo'] as String,
    json['global'] == true,
  );
  Map<String, dynamic> toJson() => {
    'id': id, 'fabricante': fabricante, 'modelo': modelo, 'global': global,
  };
}

class ProdutoDetalhesModel {
  const ProdutoDetalhesModel({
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
  });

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

  factory ProdutoDetalhesModel.fromJson(Map<String, dynamic> json) {
    return ProdutoDetalhesModel(
      descricao: json['descricao']?.toString() ?? '',
      entregaDigital: json['entregaDigital']?.toString(),
      estrutura: json['estrutura']?.toString() ?? 'SIMPLES',
      componentes: (json['componentes'] as List? ?? const []).whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList(),
      compatibilidades: (json['compatibilidades'] as List? ?? const [])
          .whereType<Map>().map(ModeloCompativel.fromJson).toList(),
      codigos: (json['codigos'] as List?)?.whereType<String>().toList() ?? const [],
      referencias: (json['referencias'] as List?)?.whereType<String>().toList() ?? const [],
      etiquetas: (json['etiquetas'] as List?)?.whereType<String>().toList() ?? const [],
      ficha: (json['ficha'] as List?)?.whereType<String>().toList() ?? const [],
      codigoInterno: json['codigoInterno']?.toString() ?? '',
      marca: json['marca']?.toString() ?? '',
      fabricante: json['fabricante']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'descricao': descricao,
    if (estrutura == 'DIGITAL') 'entregaDigital': entregaDigital,
    'estrutura': estrutura,
    'componentes': componentes,
    'compatibilidades': compatibilidades.map((m) => m.toJson()).toList(),
    'codigos': codigos,
    'referencias': referencias,
    'etiquetas': etiquetas,
    'ficha': ficha,
    'codigoInterno': codigoInterno,
    'marca': marca,
    'fabricante': fabricante,
  };
}

class ProdutoRegrasOperacionaisModel {
  const ProdutoRegrasOperacionaisModel({
    this.categoriaUnidadeMedida = 'UNIDADE',
    this.unidadeMedida = 'UN',
    this.controlaEstoque = true,
    this.permiteVendaFracionada = false,
    this.permiteEstoqueNegativo = false,
    this.quantidadeMinimaVenda = 0,
  });

  final String categoriaUnidadeMedida;
  final String unidadeMedida;
  final bool controlaEstoque;
  final bool permiteVendaFracionada;
  final bool permiteEstoqueNegativo;
  final double quantidadeMinimaVenda;

  factory ProdutoRegrasOperacionaisModel.fromJson(Map<String, dynamic> json) {
    return ProdutoRegrasOperacionaisModel(
      categoriaUnidadeMedida:
          json['categoriaUnidadeMedida']?.toString() ?? 'UNIDADE',
      unidadeMedida: json['unidadeMedida']?.toString() ?? 'UN',
      controlaEstoque: json['controlaEstoque'] != false,
      permiteVendaFracionada: json['permiteVendaFracionada'] == true,
      permiteEstoqueNegativo: json['permiteEstoqueNegativo'] == true,
      quantidadeMinimaVenda:
          (json['quantidadeMinimaVenda'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'categoriaUnidadeMedida': categoriaUnidadeMedida,
    'unidadeMedida': unidadeMedida,
    'controlaEstoque': controlaEstoque,
    'permiteVendaFracionada': permiteVendaFracionada,
    'permiteEstoqueNegativo': permiteEstoqueNegativo,
    'quantidadeMinimaVenda': quantidadeMinimaVenda,
  };
}

class ProdutoDadosFiscaisModel {
  const ProdutoDadosFiscaisModel({
    this.ncm = '',
    this.cest = '',
    this.cfop = '',
    this.origemMercadoria = '',
    this.cstIcms = '',
    this.csosn = '',
    this.cstPis = '',
    this.cstCofins = '',
  });

  final String ncm;
  final String cest;
  final String cfop;
  final String origemMercadoria;
  final String cstIcms;
  final String csosn;
  final String cstPis;
  final String cstCofins;

  factory ProdutoDadosFiscaisModel.fromJson(Map<String, dynamic> json) {
    return ProdutoDadosFiscaisModel(
      ncm: json['ncm']?.toString() ?? '',
      cest: json['cest']?.toString() ?? '',
      cfop: json['cfop']?.toString() ?? '',
      origemMercadoria: json['origemMercadoria']?.toString() ?? '',
      cstIcms: json['cstIcms']?.toString() ?? '',
      csosn: json['csosn']?.toString() ?? '',
      cstPis: json['cstPis']?.toString() ?? '',
      cstCofins: json['cstCofins']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'ncm': ncm,
    'cest': cest,
    'cfop': cfop,
    'origemMercadoria': origemMercadoria,
    'cstIcms': cstIcms,
    'csosn': csosn,
    'cstPis': cstPis,
    'cstCofins': cstCofins,
  };
}

class ProdutoAtualizacaoParcialRequest {
  final String id;
  final bool? ativo;
  final bool? favorito;
  final bool? disponivelParaCatalogo;

  const ProdutoAtualizacaoParcialRequest({
    required this.id,
    this.ativo,
    this.favorito,
    this.disponivelParaCatalogo,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (ativo != null) 'ativo': ativo,
      if (favorito != null) 'favorito': favorito,
      if (disponivelParaCatalogo != null)
        'disponivelParaCatalogo': disponivelParaCatalogo,
    };
  }
}

class ProdutoResponseModel {
  final int skusTotaisNoEstoque;
  final double qtNoEstoque;
  final bool erroNoEstoque;
  final double qtSemEstoque;
  final double vlEstoqueEmGrana;
  final List<ProdutoModel> produtosList;

  ProdutoResponseModel({
    required this.skusTotaisNoEstoque,
    required this.qtNoEstoque,
    required this.erroNoEstoque,
    required this.qtSemEstoque,
    required this.vlEstoqueEmGrana,
    required this.produtosList,
  });

  factory ProdutoResponseModel.fromJson(Map<String, dynamic> json) {
    return ProdutoResponseModel(
      skusTotaisNoEstoque: json['skusTotaisNoEstoque'],
      qtNoEstoque: (json['qtNoEstoque'] ?? 0.0).toDouble(),
      erroNoEstoque: (json['erroNoEstoque'] ?? false) as bool,
      qtSemEstoque: (json['qtSemEstoque'] ?? 0.0).toDouble(),
      vlEstoqueEmGrana: (json['vlEstoqueEmGrana'] ?? 0.0).toDouble(),
      produtosList: json['produtosList'] != null
          ? (json['produtosList'] as List)
                .map((i) => ProdutoModel.fromJson(Map<String, dynamic>.from(i)))
                .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'skusTotaisNoEstoque': skusTotaisNoEstoque,
      'qtNoEstoque': qtNoEstoque,
      'erroNoEstoque': erroNoEstoque,
      'qtSemEstoque': qtSemEstoque,
      'vlEstoqueEmGrana': vlEstoqueEmGrana,
      'produtosList': produtosList.map((e) => e.toJson()).toList(),
    };
  }
}

class ObjCategoria {
  final String idCategoria;
  final String nomeCategoria;

  ObjCategoria({required this.idCategoria, required this.nomeCategoria});

  factory ObjCategoria.fromJson(Map<String, dynamic> json) {
    return ObjCategoria(
      idCategoria: json['idCategoria']?.toString() ?? '',
      nomeCategoria: json['nomeCategoria']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'idCategoria': idCategoria,
    'nomeCategoria': nomeCategoria,
  };
}

class ObjAgrupamento {
  final String grupoDoProduto;

  final String? gradeId;
  final Map<String, String> atributos;
  ObjAgrupamento({required this.grupoDoProduto, this.gradeId, this.atributos = const {}});

  factory ObjAgrupamento.fromJson(Map<String, dynamic> json) => ObjAgrupamento(
    grupoDoProduto: json['grupoDoProduto'] ?? '',
    gradeId: json['gradeId'],
    atributos: {
      for (final par in (json['atributos'] as List? ?? const []).whereType<Map>())
        if (par['nome'] is String && par['valor'] is String)
          par['nome'] as String: par['valor'] as String,
    },
  );

  Map<String, dynamic> toJson() => {
    'grupoDoProduto': grupoDoProduto,
    if (gradeId != null) ...{
      'gradeId': gradeId,
      'atributos': [for (final par in atributos.entries) {'nome':par.key, 'valor':par.value}],
    },
  };
}

class ObjetoServico {
  final String tempoDaGarantia;
  final bool podeAlterarOValorNaHora;

  ObjetoServico({
    required this.tempoDaGarantia,
    required this.podeAlterarOValorNaHora,
  });

  factory ObjetoServico.fromJson(Map<String, dynamic> json) {
    return ObjetoServico(
      tempoDaGarantia: json['tempoDaGarantia'] ?? '',
      podeAlterarOValorNaHora: json['podeAlterarOValorNaHora'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'tempoDaGarantia': tempoDaGarantia,
    'podeAlterarOValorNaHora': podeAlterarOValorNaHora,
  };
}

class ObjComissao {
  final bool produtoTemComissaoEspecial;
  final double valorFixoDeComissaoParaEsseProduto;

  ObjComissao({
    required this.produtoTemComissaoEspecial,
    required this.valorFixoDeComissaoParaEsseProduto,
  });

  factory ObjComissao.fromJson(Map<String, dynamic> json) {
    return ObjComissao(
      produtoTemComissaoEspecial: json['produtoTemComissaoEspecial'] ?? false,
      valorFixoDeComissaoParaEsseProduto:
          (json['valorFixoDeComissaoParaEsseProduto'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'produtoTemComissaoEspecial': produtoTemComissaoEspecial,
    'valorFixoDeComissaoParaEsseProduto': valorFixoDeComissaoParaEsseProduto,
  };
}

class ObjEntradaSaidaProduto {
  final double quantidade;
  final double valorCusto;
  final double valorDaVenda;

  ObjEntradaSaidaProduto({
    required this.quantidade,
    required this.valorCusto,
    required this.valorDaVenda,
  });

  factory ObjEntradaSaidaProduto.fromJson(Map<String, dynamic> json) {
    return ObjEntradaSaidaProduto(
      quantidade: (json['quantidade'] ?? 0.0).toDouble(),
      valorCusto: (json['valorCusto'] ?? 0.0).toDouble(),
      valorDaVenda: (json['valorDaVenda'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'quantidade': quantidade,
    'valorCusto': valorCusto,
    'valorDaVenda': valorDaVenda,
  };
}
