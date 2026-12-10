import '../../core/utils/numero_publico.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';

class InformacoesBasicasCaixaResponse {
  final bool possuiSessaoAberta;
  final bool podeEditarTiposRecebimento;
  final List<TiposRecebimento> tiposRecebimento;
  final Set<String> idsGuichesOcupados;
  final Map<String, String> ocupacaoPorCaixa;
  final Map<String, String> responsaveisDisponiveis;
  final CaixaSessao? minhaSessao;
  final List<String> caixas;
  final List<CaixaOuGuiche> caixaOuGuiche;
  final List<FormaMovimento> formas;
  final ConfiguracaoRegionalizacaoResponse? regionalizacao;

  InformacoesBasicasCaixaResponse({
    required this.possuiSessaoAberta,
    required this.tiposRecebimento,
    this.idsGuichesOcupados = const {},
    this.ocupacaoPorCaixa = const {},
    this.responsaveisDisponiveis = const {},
    this.minhaSessao,
    required this.caixas,
    required this.caixaOuGuiche,
    required this.formas,
    this.regionalizacao,
    this.podeEditarTiposRecebimento = false,
  });

  factory InformacoesBasicasCaixaResponse.fromJson(Map<String, dynamic> json) {
    return InformacoesBasicasCaixaResponse(
      possuiSessaoAberta: json['possuiSessaoAberta'] ?? false,
      podeEditarTiposRecebimento: json['podeEditarTiposRecebimento'] == true,
      tiposRecebimento:
          (json['tiposRecebimento'] as List? ?? [])
              .map((item) => TiposRecebimento.fromJson(item))
              .toList(),
      minhaSessao: json['sessaoAtual'] is Map<String, dynamic> ? CaixaSessao.fromJson(json['sessaoAtual']) : null,
      ocupacaoPorCaixa: Map<String, String>.from(json['ocupacaoPorCaixa'] ?? {}),
      responsaveisDisponiveis: Map<String, String>.from(json['responsaveisDisponiveis'] ?? {}),
      idsGuichesOcupados: (json['idsGuichesOcupados'] as List? ?? []).whereType<String>().toSet(),
      caixas: List<String>.from(json['caixas'] ?? []),
      caixaOuGuiche: _parseCaixaOuGuiche(json['caixaOuGuiche']),
      formas:
          (json['formas'] as List? ?? [])
              .map((item) => FormaMovimento.fromJson(item))
              .toList(),
      regionalizacao:
          json['regionalizacao'] is Map<String, dynamic>
              ? ConfiguracaoRegionalizacaoResponse.fromJson(
                json['regionalizacao'] as Map<String, dynamic>,
              )
              : null,
    );
  }

  List<CaixaOuGuiche> get caixasOuGuichesMesclados {
    final List<CaixaOuGuiche> resultado = <CaixaOuGuiche>[];
    final Set<String> chaves = <String>{};

    for (final CaixaOuGuiche item in caixaOuGuiche) {
      final String nomeNormalizado = item.nome.trim();
      final String idNormalizado = item.id.trim();
      final String chave =
          idNormalizado.isNotEmpty
              ? 'id:$idNormalizado'
              : 'nome:${nomeNormalizado.toLowerCase()}';

      if (chaves.add(chave)) {
        resultado.add(item);
      }
    }

    for (final String nome in caixas) {
      final String nomeNormalizado = nome.trim();
      if (nomeNormalizado.isEmpty) continue;

      final String chavePorNome = 'nome:${nomeNormalizado.toLowerCase()}';
      final bool jaExiste = chaves.contains(chavePorNome);
      if (jaExiste) continue;

      chaves.add(chavePorNome);
      resultado.add(CaixaOuGuiche(id: nomeNormalizado, nome: nomeNormalizado));
    }

    return List<CaixaOuGuiche>.unmodifiable(resultado);
  }

  static List<CaixaOuGuiche> _parseCaixaOuGuiche(dynamic value) {
    if (value is! Map) return [];

    return value.entries
        .where((entry) => entry.key != null && entry.value != null)
        .map(
          (entry) => CaixaOuGuiche(
            id: entry.key.toString(),
            nome: entry.value.toString(),
          ),
        )
        .toList();
  }
}

class CaixaOuGuiche {
  final String id;
  final String nome;

  CaixaOuGuiche({required this.id, required this.nome});

  factory CaixaOuGuiche.fromJson(Map<String, dynamic> json) {
    final dynamic idRaw =
        json['id'] ?? json['idCaixaOuGuiche'] ?? json['uuid'] ?? '';
    final dynamic nomeRaw = json['nome'] ?? json['descricao'] ?? '';

    return CaixaOuGuiche(id: idRaw.toString(), nome: nomeRaw.toString());
  }
}

/// Resolve sessões de versões antigas que gravavam apenas o nome do caixa.
List<CaixaSessao> sessoesDoFiltroCaixa(
  List<CaixaSessao> sessoes,
  Set<String> ids,
  List<CaixaOuGuiche> caixas,
) {
  if (ids.isEmpty) return sessoes;
  final nomes = {for (final c in caixas) if (ids.contains(c.id)) c.nome.trim().toLowerCase()};
  return sessoes.where((s) {
    final id = s.idCaixaOuGuiche.trim();
    return id.isNotEmpty ? ids.contains(id) : nomes.contains(s.nomeCaixa.trim().toLowerCase());
  }).toList(growable: false);
}

class TiposRecebimento {
  final String codigoTipo;
  final String descricaoExibicao;
  final String naturezaRecebimento;
  final bool aceitaParcelamento;
  final bool ativo;
  final bool exigeCliente;
  final int ordemExibicao;
  final String corHex;
  final String icone;

  TiposRecebimento({
    required this.codigoTipo,
    required this.descricaoExibicao,
    required this.naturezaRecebimento,
    required this.aceitaParcelamento,
    required this.ativo,
    required this.exigeCliente,
    required this.ordemExibicao,
    required this.corHex,
    required this.icone,
  });

  factory TiposRecebimento.fromJson(Map<String, dynamic> json) {
    return TiposRecebimento(
      codigoTipo: json['codigoTipo'] ?? '',
      descricaoExibicao: json['descricaoExibicao'] ?? '',
      naturezaRecebimento: json['naturezaRecebimento'] ?? '',
      aceitaParcelamento: json['aceitaParcelamento'] ?? false,
      ativo: json['ativo'] ?? false,
      exigeCliente: json['exigeCliente'] ?? false,
      ordemExibicao: (json['ordemExibicao'] as num? ?? 0).toInt(),
      corHex: json['corHex'] ?? '',
      icone: json['icone'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'codigoTipo': codigoTipo,
      'descricaoExibicao': descricaoExibicao,
      'naturezaRecebimento': naturezaRecebimento,
      'aceitaParcelamento': aceitaParcelamento,
      'ativo': ativo,
      'exigeCliente': exigeCliente,
      'ordemExibicao': ordemExibicao,
      'corHex': corHex,
      'icone': icone,
    };
  }

  TiposRecebimento copyWith({
    String? codigoTipo,
    String? descricaoExibicao,
    String? naturezaRecebimento,
    bool? aceitaParcelamento,
    bool? ativo,
    bool? exigeCliente,
    int? ordemExibicao,
    String? corHex,
    String? icone,
  }) {
    return TiposRecebimento(
      codigoTipo: codigoTipo ?? this.codigoTipo,
      descricaoExibicao: descricaoExibicao ?? this.descricaoExibicao,
      naturezaRecebimento: naturezaRecebimento ?? this.naturezaRecebimento,
      aceitaParcelamento: aceitaParcelamento ?? this.aceitaParcelamento,
      ativo: ativo ?? this.ativo,
      exigeCliente: exigeCliente ?? this.exigeCliente,
      ordemExibicao: ordemExibicao ?? this.ordemExibicao,
      corHex: corHex ?? this.corHex,
      icone: icone ?? this.icone,
    );
  }
}

class SessaoAtual {
  final String idSessaoCaixa;
  final String nomeCaixa;
  final String idColaboradorAbertura;
  final String nomeColaboradorAbertura;
  final String dataHoraAbertura;
  final double valorAbertura;
  final bool status;

  SessaoAtual({
    required this.idSessaoCaixa,
    required this.nomeCaixa,
    required this.idColaboradorAbertura,
    required this.nomeColaboradorAbertura,
    required this.dataHoraAbertura,
    required this.valorAbertura,
    required this.status,
  });

  factory SessaoAtual.fromJson(Map<String, dynamic> json) {
    return SessaoAtual(
      idSessaoCaixa: json['idSessaoCaixa']?.toString() ?? '',
      nomeCaixa: json['nomeCaixa'] ?? '',
      idColaboradorAbertura: json['idColaboradorAbertura'] ?? '',
      nomeColaboradorAbertura: json['nomeColaboradorAbertura'] ?? '',
      dataHoraAbertura: json['dataHoraAbertura'] ?? '',
      valorAbertura: (json['valorAbertura'] as num? ?? 0).toDouble(),
      status: json['status'] ?? false,
    );
  }
}

class FormaMovimento {
  final String codigo;
  final String descricao;
  final String natureza; // imediato, futuro

  FormaMovimento({
    required this.codigo,
    required this.descricao,
    required this.natureza,
  });

  factory FormaMovimento.fromJson(Map<String, dynamic> json) {
    return FormaMovimento(
      codigo: json['codigo'] ?? '',
      descricao: json['descricao'] ?? '',
      natureza: json['natureza'] ?? '',
    );
  }
}

class CaixaSessao {
  final String idSessaoCaixa;
  final String nomeCaixa;
  final String idCaixaOuGuiche;
  final String idColaboradorAbertura;
  final String nomeColaboradorAbertura;
  final String dataHoraAbertura;
  final double valorAbertura;
  final String status; // aberta, fechada

  CaixaSessao({
    required this.idSessaoCaixa,
    required this.nomeCaixa,
    required this.idCaixaOuGuiche,
    required this.idColaboradorAbertura,
    required this.nomeColaboradorAbertura,
    required this.dataHoraAbertura,
    required this.valorAbertura,
    required this.status,
  });

  factory CaixaSessao.fromJson(Map<String, dynamic> json) {
    return CaixaSessao(
      idSessaoCaixa: json['idSessaoCaixa']?.toString() ?? '',
      nomeCaixa: json['nomeCaixa'] ?? '',
      idCaixaOuGuiche: json['idCaixaOuGuiche']?.toString() ?? '',
      idColaboradorAbertura: json['idColaboradorAbertura'] ?? '',
      nomeColaboradorAbertura: json['nomeColaboradorAbertura'] ?? '',
      dataHoraAbertura: json['dataHoraAbertura'] ?? '',
      valorAbertura: (json['valorAbertura'] as num? ?? 0).toDouble(),
      status: json['status'] ?? '',
    );
  }

  CaixaSessao copyWith({
    String? id,
    String? caixaNome,
    String? idCaixaOuGuiche,
    String? colaborador,
    String? nomeColaboradorAbertura,
    String? dataAbertura,
    double? valorAbertura,
    String? status,
  }) {
    return CaixaSessao(
      idSessaoCaixa: id ?? idSessaoCaixa,
      nomeCaixa: caixaNome ?? nomeCaixa,
      idCaixaOuGuiche: idCaixaOuGuiche ?? this.idCaixaOuGuiche,
      idColaboradorAbertura: colaborador ?? idColaboradorAbertura,
      nomeColaboradorAbertura:
          nomeColaboradorAbertura ?? this.nomeColaboradorAbertura,
      dataHoraAbertura: dataAbertura ?? dataHoraAbertura,
      valorAbertura: valorAbertura ?? this.valorAbertura,
      status: status ?? this.status,
    );
  }
}

class MovimentoCaixa {
  final bool estornoDisponivel;
  final String idMovimento;
  final String idSessaoCaixa;
  final String tipoMovimento;
  final String natureza;
  final String codigoTipoRecebimento;
  final String descricaoTipoRecebimento;
  final double valor;
  final String descricao;
  final String observacao;
  final String referencia;
  final String codigoOperacao;
  final String idColaborador;
  final String nomeColaborador;
  final String dataHoraMovimento;
  final String status;

  MovimentoCaixa({
    this.estornoDisponivel = false,
    required this.idMovimento,
    required this.idSessaoCaixa,
    required this.tipoMovimento,
    required this.natureza,
    required this.codigoTipoRecebimento,
    required this.descricaoTipoRecebimento,
    required this.valor,
    required this.descricao,
    required this.observacao,
    required this.referencia,
    required this.codigoOperacao,
    required this.idColaborador,
    required this.nomeColaborador,
    required this.dataHoraMovimento,
    required this.status,
  });

  String? nomeDoCaixa(Iterable<CaixaSessao> sessoes, Iterable<CaixaOuGuiche> caixas) {
    if (idSessaoCaixa.isEmpty) return null;
    final sessao = sessoes.where((s) => s.idSessaoCaixa == idSessaoCaixa).firstOrNull;
    if (sessao == null) return null;
    final nome = sessao.nomeCaixa.trim();
    if (nome.isNotEmpty) return nome;
    return caixas.where((c) => c.id == sessao.idCaixaOuGuiche).firstOrNull?.nome;
  }

  bool get ehRecebimento {
    final tipo = tipoMovimento.trim().toUpperCase();
    return tipo == 'ATENDIMENTO_TECNICO' || tipo == 'VENDA' || tipo.startsWith('VENDA_') || tipo.startsWith('RECEBIMENTO');
  }

  bool get recebimentoVinculadoAoFinanceiro =>
      tipoMovimento.trim().toUpperCase() == 'ATENDIMENTO_TECNICO' ||
      (tipoMovimento.trim().toUpperCase() == 'RECEBIMENTO_FINANCEIRO' &&
          codigoOperacao.trim().isNotEmpty);

  String? get identificadorVendaVinculada {
    final tipo = tipoMovimento.trim().toUpperCase();
    final venda = tipo == 'VENDA' || tipo.startsWith('VENDA_');
    if (!venda && tipo != 'RECEBIMENTO_FINANCEIRO') return null;
    if (codigoOperacao.trim().isNotEmpty) return codigoOperacao.trim();
    final ref = referencia.trim();
    if (!venda || ref.isEmpty || {'sem referência', 'sem referencia'}.contains(ref.toLowerCase())) return null;
    return ref;
  }

  MovimentoCaixa copyWith({
    String? id,
    String? tipo,
    String? natureza,
    double? valor,
    FormaMovimento? forma,
    String? caixaNome,
    String? colaborador,
    String? observacao,
    String? referencia,
    String? codigoOperacao,
    String? dataHora,
    String? status,
    bool? vinculadoVenda,
  }) {
    return MovimentoCaixa(
      estornoDisponivel: estornoDisponivel,
      idMovimento: id ?? idMovimento,
      idSessaoCaixa: idSessaoCaixa,
      tipoMovimento: tipo ?? tipoMovimento,
      natureza: natureza ?? this.natureza,
      codigoTipoRecebimento: codigoTipoRecebimento,
      descricaoTipoRecebimento: descricaoTipoRecebimento,
      valor: valor ?? this.valor,
      descricao: descricao,
      observacao: observacao ?? this.observacao,
      referencia: referencia ?? this.referencia,
      codigoOperacao: codigoOperacao ?? this.codigoOperacao,
      idColaborador: idColaborador,
      nomeColaborador: colaborador ?? nomeColaborador,
      dataHoraMovimento: dataHora ?? dataHoraMovimento,
      status: status ?? this.status,
    );
  }

  factory MovimentoCaixa.fromJson(Map<String, dynamic> json) {
    return MovimentoCaixa(
      estornoDisponivel: json['estornoDisponivel'] == true,
      idMovimento: json['idMovimento']?.toString() ?? '',
      idSessaoCaixa: json['idSessaoCaixa']?.toString() ?? '',
      tipoMovimento: json['tipoMovimento'] ?? '',
      natureza: json['natureza'] ?? '',
      codigoTipoRecebimento: json['codigoTipoRecebimento'] ?? '',
      descricaoTipoRecebimento: json['descricaoTipoRecebimento'] ?? '',
      valor: (json['valor'] as num? ?? 0).toDouble(),
      descricao: descricaoSemHashAssistencia(json['descricao'] ?? '', json['codigoOperacao']),
      observacao: descricaoSemHashAssistencia(json['observacao'] ?? '', json['codigoOperacao']),
      referencia: descricaoSemHashAssistencia(json['referencia'] ?? '', json['codigoOperacao']),
      codigoOperacao: json['codigoOperacao']?.toString() ?? '',
      idColaborador: json['idColaborador'] ?? '',
      nomeColaborador: json['nomeColaborador'] ?? '',
      dataHoraMovimento: json['dataHoraMovimento'] ?? '',
      status: json['status'] ?? '',
    );
  }
}

class ResumoCaixa {
  final double trocoInicial;
  final double totalEntradas;
  final double totalSaidas;
  final double saldoEsperado;
  final int quantidadeMovimentos;
  final double totalDinheiro;
  final double totalPix;
  final double totalCartao;
  final double totalCartaoCredito;
  final double totalCartaoDebito;
  final double totalBoleto;
  final double totalFiado;
  final double totalCrediario;
  final double totalConvenio;
  final double totalVale;
  final double totalOutros;

  ResumoCaixa({
    required this.trocoInicial,
    required this.totalEntradas,
    required this.totalSaidas,
    required this.saldoEsperado,
    required this.quantidadeMovimentos,
    required this.totalDinheiro,
    required this.totalPix,
    required this.totalCartao,
    required this.totalCartaoCredito,
    required this.totalCartaoDebito,
    required this.totalBoleto,
    required this.totalFiado,
    required this.totalCrediario,
    required this.totalConvenio,
    required this.totalVale,
    required this.totalOutros,
  });

  factory ResumoCaixa.fromJson(Map<String, dynamic> json) {
    final totalCartaoJson = (json['totalCartao'] as num? ?? 0).toDouble();
    final totalCartaoCreditoJson =
        (json['totalCartaoCredito'] as num?)?.toDouble();
    final totalCartaoDebitoJson =
        (json['totalCartaoDebito'] as num?)?.toDouble();

    return ResumoCaixa(
      trocoInicial: (json['trocoInicial'] as num? ?? 0).toDouble(),
      totalEntradas: (json['totalEntradas'] as num? ?? 0).toDouble(),
      totalSaidas: (json['totalSaidas'] as num? ?? 0).toDouble(),
      saldoEsperado: (json['saldoEsperado'] as num? ?? 0).toDouble(),
      quantidadeMovimentos: (json['quantidadeMovimentos'] as num? ?? 0).toInt(),
      totalDinheiro: (json['totalDinheiro'] as num? ?? 0).toDouble(),
      totalPix: (json['totalPix'] as num? ?? 0).toDouble(),
      totalCartao: totalCartaoJson,
      totalCartaoCredito: totalCartaoCreditoJson ?? totalCartaoJson,
      totalCartaoDebito: totalCartaoDebitoJson ?? 0,
      totalBoleto: (json['totalBoleto'] as num? ?? 0).toDouble(),
      totalFiado: (json['totalFiado'] as num? ?? 0).toDouble(),
      totalCrediario: (json['totalCrediario'] as num? ?? 0).toDouble(),
      totalConvenio: (json['totalConvenio'] as num? ?? 0).toDouble(),
      totalVale: (json['totalVale'] as num? ?? 0).toDouble(),
      totalOutros: (json['totalOutros'] as num? ?? 0).toDouble(),
    );
  }
}

enum OperacaoCaixaTipo {
  aberturaCaixa,
  fechamentoCaixa,
  suprimento,
  sangria,
  retiradaDespesa,
  ajuste,
  estorno,
  recebimentoAvulso,
  pagamentoAvulso;

  String get codigoApi {
    switch (this) {
      case OperacaoCaixaTipo.aberturaCaixa:
        return 'ABERTURA_CAIXA';
      case OperacaoCaixaTipo.fechamentoCaixa:
        return 'FECHAMENTO_CAIXA';
      case OperacaoCaixaTipo.suprimento:
        return 'SUPRIMENTO';
      case OperacaoCaixaTipo.sangria:
        return 'SANGRIA';
      case OperacaoCaixaTipo.retiradaDespesa:
        return 'RETIRADA_DESPESA';
      case OperacaoCaixaTipo.ajuste:
        return 'AJUSTE';
      case OperacaoCaixaTipo.estorno:
        return 'ESTORNO';
      case OperacaoCaixaTipo.recebimentoAvulso:
        return 'RECEBIMENTO_AVULSO';
      case OperacaoCaixaTipo.pagamentoAvulso:
        return 'PAGAMENTO_AVULSO';
    }
  }
}

class AbrirCaixaRequest {
  final String? idResponsavel;
  final String idCaixaOuGuiche;
  final String nomeCaixa;
  final double valorAbertura;

  AbrirCaixaRequest({
    this.idResponsavel,
    required this.idCaixaOuGuiche,
    required this.nomeCaixa,
    required this.valorAbertura,
  });

  Map<String, dynamic> toJson() {
    return {
      'idCaixaOuGuiche': idCaixaOuGuiche,
      if (idResponsavel != null) 'idResponsavel': idResponsavel,
      'caixaNome': nomeCaixa,
      'valorAbertura': valorAbertura,
    };
  }
}

class RegistrarMovimentoRequest {
  final String idSessaoCaixa;
  final OperacaoCaixaTipo tipoMovimento;
  final String codigoTipoRecebimento;
  final double valor;
  final String observacao;
  final String referencia;
  final bool vinculadoVenda;

  RegistrarMovimentoRequest({
    required this.idSessaoCaixa,
    required this.tipoMovimento,
    required this.codigoTipoRecebimento,
    required this.valor,
    required this.observacao,
    required this.referencia,
    required this.vinculadoVenda,
  });

  Map<String, dynamic> toJson() {
    return {
      'idSessaoCaixa': idSessaoCaixa,
      'tipoMovimento': tipoMovimento.codigoApi,
      'codigoTipoRecebimento': codigoTipoRecebimento,
      'valor': valor,
      'observacao': observacao,
      'referencia': referencia,
      'vinculadoVenda': vinculadoVenda,
    };
  }
}

class FecharCaixaRequest {
  final String idSessaoCaixa;
  final double valorDinheiroApurado;
  final double valorPixApurado;
  final double valorCartaoApurado;
  final String observacaoFechamento;

  FecharCaixaRequest({
    required this.idSessaoCaixa,
    required this.valorDinheiroApurado,
    required this.valorPixApurado,
    required this.valorCartaoApurado,
    required this.observacaoFechamento,
  });

  Map<String, dynamic> toJson() {
    return {
      'idSessaoCaixa': idSessaoCaixa,
      'valorDinheiroApurado': valorDinheiroApurado,
      'valorPixApurado': valorPixApurado,
      'valorCartaoApurado': valorCartaoApurado,
      'observacaoFechamento': observacaoFechamento,
    };
  }
}
