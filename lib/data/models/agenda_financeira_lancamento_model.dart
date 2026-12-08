import 'agenda_financeira_origem.dart';
import 'agenda_financeira_baixa_model.dart';
import 'competencia_financeira.dart';
import 'agenda_financeira_recorrencia.dart';
import 'recebimento_forma_input.dart';

/// Dados cadastrais: este contrato não transporta valores nem a baixa financeira.
class AgendaFinanceiraEdicaoCadastroRequest {
  const AgendaFinanceiraEdicaoCadastroRequest({
    required this.descricao,
    required this.categoria,
    required this.alterarCentroCusto,
    this.centroCustoId,
    this.nomeContato,
    required this.nomeColaborador,
    required this.referenciaExterna,
    required this.documentoFiscal,
    required this.observacoes,
    required this.impostoRenda,
  });

  final String descricao,
      categoria,
      nomeColaborador,
      referenciaExterna,
      documentoFiscal,
      observacoes;
  final String? centroCustoId, nomeContato;
  final bool alterarCentroCusto;
  final Map<String, dynamic> impostoRenda;

  Map<String, dynamic> toJson() => {
    'descricao': descricao,
    'categoria': categoria,
    'alterarCentroCusto': alterarCentroCusto,
    if (alterarCentroCusto) 'centroCustoId': centroCustoId,
    if (nomeContato != null) 'nomeContato': nomeContato,
    'nomeColaborador': nomeColaborador,
    'referenciaExterna': referenciaExterna,
    'documentoFiscal': documentoFiscal,
    'observacoes': observacoes,
    'impostoRenda': {
      'separarImpostoRenda': impostoRenda['separarImpostoRenda'],
      'comprovantesImpostoRenda': impostoRenda['comprovantesImpostoRenda'],
    },
  };
}

class LancamentoAgendaFinanceiraRequest {
  final String? contaFinanceiraId;
  LancamentoAgendaFinanceiraRequest({
    this.contaFinanceiraId,
    required this.uuidOperacaoApp,
    required this.descricao,
    required this.tipoOperacao,
    required this.statusOperacao,
    required this.dataOperacao,
    required this.dataVencimento,
    required this.dataCompetencia,
    this.dataQuitacao,
    required this.statusQuitada,
    required this.operacaoFinalizadaProntaCaixa,
    required this.clientePediuParaApagar,
    required this.origem,
    required this.formaPagamento,
    required this.empresa,
    required this.categoria,
    required this.idColaborador,
    required this.nomeColaborador,
    this.idCliente,
    this.nomeCliente,
    this.idFornecedor,
    this.nomeFornecedor,
    this.referenciaExterna,
    this.documentoFiscal,
    this.centroDeCusto,
    this.centroCustoId,
    required this.valorTotalProdutos,
    required this.valorTotalServicos,
    required this.valorTotalOperacao,
    this.observacoes,
    this.configuracaoRecorrencia,
    this.recorrente = false,
    this.frequenciaRecorrencia = 'NAO_RECORRENTE',
    this.recorrenciaInicio,
    this.recorrenciaFim,
    this.quantidadeParcelas = 1,
    this.diaVencimentoRecorrencia,
    required this.payloadOriginalJson,
  });

  final String uuidOperacaoApp;
  final String descricao;
  final String tipoOperacao;
  final String statusOperacao;
  final DateTime dataOperacao;
  final DateTime dataVencimento;
  final DateTime dataCompetencia;
  final DateTime? dataQuitacao;
  final bool statusQuitada;
  final bool operacaoFinalizadaProntaCaixa;
  final bool clientePediuParaApagar;
  final String origem;
  final String formaPagamento;
  final String empresa;
  final String categoria;
  final String idColaborador;
  final String nomeColaborador;
  final String? idCliente;
  final String? nomeCliente;
  final String? idFornecedor;
  final String? nomeFornecedor;
  final String? referenciaExterna;
  final String? documentoFiscal;
  final String? centroDeCusto;
  final String? centroCustoId;
  final double valorTotalProdutos;
  final double valorTotalServicos;
  final double valorTotalOperacao;
  final String? observacoes;
  final AgendaFinanceiraRecorrencia? configuracaoRecorrencia;
  final bool recorrente;
  final String frequenciaRecorrencia;
  final DateTime? recorrenciaInicio;
  final DateTime? recorrenciaFim;
  final int? quantidadeParcelas;
  final int? diaVencimentoRecorrencia;
  final Map<String, dynamic> payloadOriginalJson;

  Map<String, dynamic> get dadosRecorrencia =>
      configuracaoRecorrencia?.toJson(dataVencimento) ??
      {
        'recorrente': recorrente,
        'frequenciaRecorrencia': frequenciaRecorrencia,
        'recorrenciaInicio': (recorrenciaInicio ?? dataVencimento)
            .toIso8601String(),
        'recorrenciaFim': recorrenciaFim?.toIso8601String(),
        'quantidadeParcelas': quantidadeParcelas,
        'diaVencimentoRecorrencia':
            diaVencimentoRecorrencia ?? dataVencimento.day,
      };

  /// Indicadores de vencimento não são estados financeiros persistidos.
  static String normalizarStatus(String status) {
    final codigo = status.trim().toUpperCase().replaceAll(' ', '_');
    return switch (codigo) {
      'VENCE_HOJE' || 'VENCIDO' || 'VENCIDA' => 'PENDENTE',
      'CANCELADA' => 'CANCELADO',
      _ => codigo,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'contaFinanceiraId': contaFinanceiraId,
      'atualizarContaFinanceira': true,
      'uuidOperacaoApp': uuidOperacaoApp,
      'descricao': descricao,
      'tipoOperacao': tipoOperacao,
      'statusOperacao': normalizarStatus(statusOperacao),
      'statusQuitada': statusQuitada,
      'operacaoFinalizadaProntaCaixa': operacaoFinalizadaProntaCaixa,
      'clientePediuParaApagar': clientePediuParaApagar,
      'dataOperacao': dataOperacao.toIso8601String(),
      'dataVencimento': dataVencimento.toIso8601String(),
      'dataCompetencia': CompetenciaFinanceira.normalizar(
        dataCompetencia
      ).toIso8601String(),
      'dataQuitacao': dataQuitacao?.toIso8601String(),
      'origem': origem,
      'formaPagamento': formaPagamento,
      'empresa': empresa,
      'categoria': categoria,
      'idCliente': idCliente,
      'nomeCliente': nomeCliente,
      'idFornecedor': idFornecedor,
      'nomeFornecedor': nomeFornecedor,
      'referenciaExterna': referenciaExterna,
      'documentoFiscal': documentoFiscal,
      'centroDeCusto': centroDeCusto,
      'centroCustoId': centroCustoId,
      'valorTotalProdutos': valorTotalProdutos,
      'valorTotalServicos': valorTotalServicos,
      'valorTotalOperacao': valorTotalOperacao,
      'idColaborador': idColaborador,
      'nomeColaborador': nomeColaborador,
      'observacoes': observacoes,
      ...dadosRecorrencia,
      'payloadOriginalJson': {
        ...payloadOriginalJson,
        'agendaFinanceira': {
          ...Map<String, dynamic>.from(
            payloadOriginalJson['agendaFinanceira'] as Map? ?? const {},
          ),
          'statusFiltro': normalizarStatus(statusOperacao),
        },
        'recorrencia': {
          'recorrente': dadosRecorrencia['recorrente'],
          'frequencia': dadosRecorrencia['frequenciaRecorrencia'],
          'inicio': dadosRecorrencia['recorrenciaInicio'],
          'fim': dadosRecorrencia['recorrenciaFim'],
          'quantidadeParcelas': dadosRecorrencia['quantidadeParcelas'],
        },
      },
    };
  }

  Map<String, dynamic> toAgendaItem({String? idFallback}) {
    final tipoRecebimento = tipoOperacao.toLowerCase() == 'receber';

    return {
      'id': idFallback ?? uuidOperacaoApp,
      'tipo': tipoRecebimento ? 'receber' : 'pagar',
      'descricao': descricao,
      'contato': nomeCliente ?? nomeFornecedor ?? 'Não informado',
      'valor': valorTotalOperacao,
      'vencimento': _formatarDataBr(dataVencimento),
      'status': statusOperacao,
      'origem': origem,
      'formaPagamento': formaPagamento,
      'empresa': empresa,
      'categoria': categoria,
      'responsavel': nomeColaborador,
      'observacoes': observacoes ?? '',
      'uuidOperacaoApp': uuidOperacaoApp,
      'idContato': idCliente ?? idFornecedor,
      'referenciaExterna': referenciaExterna,
      'documentoFiscal': documentoFiscal,
      'centroDeCusto': centroDeCusto,
      'centroCustoId': centroCustoId,
      'dataOperacao': dataOperacao.toIso8601String(),
      'dataCompetencia': CompetenciaFinanceira.normalizar(
        dataCompetencia
      ).toIso8601String(),
      ...dadosRecorrencia,
      'serieRecorrenciaId': configuracaoRecorrencia?.serieId,
      'historico': ['Lançamento criado'
      ],
      'acoes': tipoRecebimento
          ? ['Receber', 'Enviar cobrança', 'Detalhes']
          : ['Pagar', 'Reagendar', 'Detalhes'],
    };
  }

  static String _formatarDataBr(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }
}

class LancamentoAgendaFinanceiraResponse {
  LancamentoAgendaFinanceiraResponse({
    required this.id,
    required this.status,
    this.mensagem,
  });

  final String id;
  final String status;
  final String? mensagem;

  factory LancamentoAgendaFinanceiraResponse.fromJson(
    Map<String, dynamic> json,
  ) {
    return LancamentoAgendaFinanceiraResponse(
      id: (json['idLancamento'] ?? json['id'])?.toString().trim() ?? '',
      status: json['status']?.toString() ?? 'CRIADO',
      mensagem: json['mensagem']?.toString(),
    );
  }
}

class AgendaFinanceiraLancamentoDetalhe {
  AgendaFinanceiraLancamentoDetalhe._({
    required this.idLancamento,
    required this.codigoOperacao,
    required this.dados,
  });

  final String idLancamento;
  final String? codigoOperacao;
  final Map<String, dynamic> dados;

  factory AgendaFinanceiraLancamentoDetalhe.fromJson(
    Map<String, dynamic> json,
  ) {
    final String idLancamento = json['idLancamento']?.toString().trim() ?? '';
    final String codigo = json['codigoOperacao']?.toString().trim() ?? '';
    return AgendaFinanceiraLancamentoDetalhe._(
      idLancamento: idLancamento,
      codigoOperacao: codigo.isEmpty ? null : codigo,
      dados: Map<String, dynamic>.from(json),
    );
  }

  // O detalhe é autoritativo, inclusive quando a previsão foi removida.
  // dadosEdicao mantém compatibilidade com respostas que encapsulam os campos.
  DateTime? _dataPersistida(String key, {String? alias}) {
    final edicao = dados['dadosEdicao'];
    final campos = edicao is Map ? edicao : const <String, dynamic>{};
    final value = dados.containsKey(key)
        ? dados[key]
        : campos.containsKey(key)
        ? campos[key]
        : alias == null
        ? null
        : dados[alias] ?? campos[alias];
    return value is DateTime
        ? value
        : DateTime.tryParse(value?.toString() ?? '');
  }

  DateTime? get dataPrevisaoPagamento =>
      _dataPersistida('dataPrevisaoPagamento');
  DateTime? get dataLiquidacao =>
      _dataPersistida('dataLiquidacao', alias: 'dataQuitacao');

  bool get somenteCadastro {
    final edicao = dados['dadosEdicao'];
    if (edicao is Map && edicao['somenteCadastro'] is bool) {
      return edicao['somenteCadastro'] as bool;
    }
    return dados['somenteCadastro'] == true ||
        const {
          'PAGO',
          'RECEBIDO',
          'PARCIAL',
        }.contains(dados['status']?.toString().toUpperCase()) ||
        (num.tryParse(
                  '${dados['valorPagoRecebido'] ?? dados['valorConfirmado'] ?? 0}',
                ) ??
                0) >
            0;
  }

  /// Combina dados persistidos com os labels da consulta sem trocar IDs por textos.
  Map<String, dynamic> paraEdicao(Map<String, dynamic> item) {
    final contato = dados['contato'];
    final categoria = dados['categoria'];
    final responsavel = dados['responsavel'];
    final edicao = dados['dadosEdicao'];
    return {
      ...item,
      if (edicao is Map) ...Map<String, dynamic>.from(edicao),
      'somenteCadastro': somenteCadastro,
      for (final key in [
        'tipo',
        'status',
        'dataCriacao',
        'dataOperacao',
        'dataCompetencia',
        'dataLiquidacao',
        'dataPrevisaoPagamento',
        'descricao',
        'observacoes',
        'codigoOperacao',
        'uuidOperacaoApp',
        'recorrente',
        'frequenciaRecorrencia',
        'recorrenciaInicio',
        'recorrenciaFim',
        'quantidadeParcelas',
        'diaVencimentoRecorrencia',
        'serieRecorrenciaId',
        'numeroOcorrencia',
      ])
        if (dados.containsKey(key)) key: dados[key],
      if (dados['dataVencimento'] != null)
        'vencimento': dados['dataVencimento'],
      if (dados['valorOriginal'] != null)
        'valorOriginal': dados['valorOriginal'],
      if (dados['valorPagoRecebido'] != null)
        'valorConfirmado': dados['valorPagoRecebido'],
      if (dados['valorAberto'] != null) 'valorRestante': dados['valorAberto'],
      if (dados['origem'] is Map) 'origem': dados['origem']['tipo'],
      if (dados['contato'] == null && dados.containsKey('contato')) ...{
        'idContato': null,
        'contato': '',
      },
      if (contato is Map) ...{
        'idContato': contato['id'],
        'contato': contato['nome'],
      },
      if (categoria is Map) 'categoria': categoria['nome'],
      if (responsavel is Map) 'responsavel': responsavel['nome'],
    };
  }

  /// Creation seed only. Identity, settlement history and series never cross over.
  Map<String, dynamic> paraDuplicacao(
    Map<String, dynamic> item, {
    required String descricaoModelo,
    required DateTime hoje,
  }) {
    final origem = paraEdicao(item);
    final origemDetalhe = AgendaFinanceiraOrigem.codigo(dados['origem']);
    final origemItem = AgendaFinanceiraOrigem.codigo(item['origem']);
    if ((origemDetalhe.isEmpty && origemItem.isEmpty) ||
        (origemDetalhe.isNotEmpty && !AgendaFinanceiraOrigem.permiteDuplicar(dados)) ||
        (origemItem.isNotEmpty && !AgendaFinanceiraOrigem.permiteDuplicar(item)) ||
        dados['faturaCartaoId'] != null || item['faturaCartaoId'] != null) {
      throw const FormatException('Only manual entries can be duplicated');
    }
    final data = DateTime(hoje.year, hoje.month, hoje.day);
    final valor = origem['valorOriginal'];
    if (valor == null || (num.tryParse('$valor') ?? 0) <= 0) {
      throw const FormatException('Invalid original amount');
    }
    return {
      for (final key in [
        'tipo', 'contato', 'idContato', 'categoria', 'centroCustoId',
        'centroDeCusto', 'responsavel', 'observacoes', 'contaFinanceiraId',
        'formaPagamento', 'codigoTipoRecebimento',
      ]) key: origem[key],
      'descricao': descricaoModelo.replaceAll('{description}', origem['descricao']?.toString() ?? ''),
      'valorOriginal': valor,
      'valor': valor,
      'valorRestante': valor,
      'valorConfirmado': 0,
      'status': 'PENDENTE',
      'recorrente': false,
      'vencimento': data.toIso8601String(),
      'dataOperacao': data.toIso8601String(),
      'dataCompetencia': DateTime(data.year, data.month).toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    ...dados,
    'idLancamento': idLancamento,
    'codigoOperacao': codigoOperacao,
  };
}

class AgendaFinanceiraLiquidacaoRequest {
  final String? contaFinanceiraId;
  AgendaFinanceiraLiquidacaoRequest({
    this.contaFinanceiraId,
    this.classificacao,
    this.desconto = 0,
    this.acrescimo = 0,
    required this.tipoLiquidacao,
    required this.dataLiquidacao,
    required this.valorLiquidado,
    required this.formaPagamentoRealizada,
    this.observacoes,
    this.referenciaExterna,
    this.anexarComprovante = false,
    this.idSessaoCaixa,
    this.recebimentos,
  });

  final String tipoLiquidacao;
  final DateTime dataLiquidacao;
  final double valorLiquidado;
  final AgendaClassificacaoBaixa? classificacao;
  final double desconto;
  final double acrescimo;
  final String formaPagamentoRealizada;
  final String? observacoes;
  final String? referenciaExterna;
  final bool anexarComprovante;
  final String? idSessaoCaixa;
  final List<RecebimentoFormaInput>? recebimentos;

  Map<String, dynamic> toJson() {
    return {
      'contaFinanceiraId': contaFinanceiraId,
      'tipoLiquidacao': tipoLiquidacao,
      'dataLiquidacao': _toIsoDate(dataLiquidacao),
      'valorLiquidado': valorLiquidado,
      if (classificacao != null) 'classificacao': classificacao!.toJson(),
      'desconto': desconto,
      'acrescimo': acrescimo,
      'formaPagamentoRealizada': formaPagamentoRealizada,
      'observacoes': observacoes,
      'referenciaExterna': referenciaExterna,
      'anexarComprovante': anexarComprovante,
      'idSessaoCaixa': idSessaoCaixa,
      if (recebimentos != null && recebimentos!.isNotEmpty)
        'recebimentos': recebimentos!
            .map((item) => item.toJson())
            .toList(growable: false),
    };
  }
}

class AgendaFinanceiraParcialRequest {
  final String? contaFinanceiraId;
  AgendaFinanceiraParcialRequest({
    this.contaFinanceiraId,
    this.classificacao,
    this.desconto = 0,
    this.acrescimo = 0,
    required this.tipoLiquidacao,
    required this.dataLiquidacao,
    required this.valorLiquidado,
    required this.formaPagamentoRealizada,
    this.observacoes,
    this.idSessaoCaixa,
    this.recebimentos,
  });

  final String tipoLiquidacao;
  final DateTime dataLiquidacao;
  final double valorLiquidado;
  final AgendaClassificacaoBaixa? classificacao;
  final double desconto;
  final double acrescimo;
  final String formaPagamentoRealizada;
  final String? observacoes;
  final String? idSessaoCaixa;
  final List<RecebimentoFormaInput>? recebimentos;

  Map<String, dynamic> toJson() {
    return {
      'contaFinanceiraId': contaFinanceiraId,
      'tipoLiquidacao': tipoLiquidacao,
      'dataLiquidacao': _toIsoDate(dataLiquidacao),
      'valorLiquidado': valorLiquidado,
      if (classificacao != null) 'classificacao': classificacao!.toJson(),
      'desconto': desconto,
      'acrescimo': acrescimo,
      'formaPagamentoRealizada': formaPagamentoRealizada,
      'observacoes': observacoes,
      'idSessaoCaixa': idSessaoCaixa,
      if (recebimentos != null && recebimentos!.isNotEmpty)
        'recebimentos': recebimentos!
            .map((item) => item.toJson())
            .toList(growable: false),
    };
  }
}

class AgendaFinanceiraConsultaRequest {
  AgendaFinanceiraConsultaRequest({
    required this.periodo,
    required this.filtros,
    required this.visaoSelecionada,
  });

  final AgendaFinanceiraPeriodoRequest periodo;
  final AgendaFinanceiraFiltrosRequest filtros;
  final String visaoSelecionada;

  Map<String, dynamic> toJson() {
    return {
      'periodo': periodo.toJson(),
      'filtros': filtros.toJson(),
      'visaoSelecionada': visaoSelecionada,
    };
  }
}

class AgendaFinanceiraPeriodoRequest {
  AgendaFinanceiraPeriodoRequest({
    required this.modo,
    required this.dataInicio,
    required this.dataFim,
  });

  final String modo;
  final DateTime dataInicio;
  final DateTime dataFim;

  Map<String, dynamic> toJson() {
    return {
      'modo': modo,
      'dataInicio': _toIsoDate(dataInicio),
      'dataFim': _toIsoDate(dataFim),
    };
  }
}

class AgendaFinanceiraFiltrosRequest {
  AgendaFinanceiraFiltrosRequest({
    required this.tipo,
    required this.status,
    required this.origens,
    required this.categorias,
    required this.formasPagamento,
    required this.codigosTipoRecebimento,
    required this.centrosCusto,
    this.clienteFornecedor,
    required this.somenteCriticos,
    this.somenteImpostoRenda = false,
  });

  final String tipo;
  final List<String> status;
  final List<String> origens;
  final List<String> categorias;
  final List<String> formasPagamento;
  final List<String> codigosTipoRecebimento;
  final List<String> centrosCusto;
  final String? clienteFornecedor;
  final bool somenteCriticos;
  final bool somenteImpostoRenda;

  Map<String, dynamic> toJson() {
    return {
      'tipo': tipo,
      'status': status,
      'origens': origens,
      'categorias': categorias,
      'formasPagamento': formasPagamento,
      'codigosTipoRecebimento': codigosTipoRecebimento,
      'centrosCusto': centrosCusto,
      'clienteFornecedor': clienteFornecedor,
      'somenteCriticos': somenteCriticos,
      'somenteImpostoRenda': somenteImpostoRenda,
    };
  }
}

class CentroCustoModel {
  const CentroCustoModel({
    required this.id,
    required this.codigo,
    required this.nome,
    required this.tipo,
    required this.ativo,
    this.centroPaiId,
  });

  final String id;
  final String codigo;
  final String nome;
  final String tipo;
  final bool ativo;
  final String? centroPaiId;

  String get descricao {
    final String nomeLimpo = nome.trim();
    final String codigoLimpo = codigo.trim();
    if (codigoLimpo.isEmpty ||
        codigoLimpo.toUpperCase() == nomeLimpo.toUpperCase()) {
      return nomeLimpo;
    }
    return '$nomeLimpo • $codigoLimpo';
  }

  factory CentroCustoModel.fromJson(Map<String, dynamic> json) {
    return CentroCustoModel(
      id: json['id']?.toString() ?? '',
      codigo: json['codigo']?.toString() ?? '',
      nome: json['nome']?.toString() ?? '',
      tipo: json['tipo']?.toString() ?? 'AMBOS',
      ativo: json['ativo'] != false,
      centroPaiId: json['centroPaiId']?.toString(),
    );
  }
}

String _toIsoDate(DateTime data) {
  final ano = data.year.toString().padLeft(4, '0');
  final mes = data.month.toString().padLeft(2, '0');
  final dia = data.day.toString().padLeft(2, '0');
  return '$ano-$mes-$dia';
}
