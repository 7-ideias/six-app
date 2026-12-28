import '../../core/utils/numero_publico.dart';
import '../../core/utils/company_time.dart';

class ConsultaVendasFiltro {
  const ConsultaVendasFiltro({
    required this.dataInicial,
    required this.dataFinal,
    this.busca,
    this.idCliente,
    this.idColaborador,
    this.idsColaboradores = const <String>[],
    this.idProduto,
    this.statusFinanceiro,
    this.statusDevolucao,
    this.valorMinimo,
    this.valorMaximo,
    this.origem = 'TODAS',
    this.ordenacao = 'MAIS_RECENTES',
    this.pagina = 0,
    this.tamanho = 25,
  });

  final DateTime dataInicial;
  final DateTime dataFinal;
  final String? busca;
  final String? idCliente;
  final String? idColaborador;
  final List<String> idsColaboradores;
  final String? idProduto;
  final String? statusFinanceiro;
  final String? statusDevolucao;
  final double? valorMinimo;
  final double? valorMaximo;
  final String ordenacao;
  final String origem;
  final int pagina;
  final int tamanho;

  Map<String, List<String>> toQueryParameters() {
    final Map<String, List<String>> query = <String, List<String>>{
      if (origem != 'TODAS') 'origem': <String>[origem],
      'incluirLicencas': <String>['true'],
      'dataInicial': <String>[_dateOnly(dataInicial)],
      'dataFinal': <String>[_dateOnly(dataFinal)],
      'ordenacao': <String>[ordenacao],
      'pagina': <String>[pagina.toString()],
      'tamanho': <String>[tamanho.toString()],
    };

    void addText(String key, String? value) {
      final String normalized = value?.trim() ?? '';
      if (normalized.isNotEmpty) query[key] = <String>[normalized];
    }

    final List<String> idsColaboradoresNormalizados = idsColaboradores
        .map((String id) => id.trim())
        .where((String id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);

    addText('busca', busca);
    addText('idCliente', idCliente);
    if (idsColaboradoresNormalizados.isNotEmpty) {
      query['idsColaboradores'] = idsColaboradoresNormalizados;
    } else {
      addText('idColaborador', idColaborador);
    }
    addText('idProduto', idProduto);
    addText('statusFinanceiro', statusFinanceiro);
    addText('statusDevolucao', statusDevolucao);
    if (valorMinimo != null) {
      query['valorMinimo'] = <String>[valorMinimo!.toString()];
    }
    if (valorMaximo != null) {
      query['valorMaximo'] = <String>[valorMaximo!.toString()];
    }
    return query;
  }

  ConsultaVendasFiltro copyWith({
    DateTime? dataInicial,
    DateTime? dataFinal,
    String? busca,
    String? idCliente,
    String? idColaborador,
    List<String>? idsColaboradores,
    String? idProduto,
    String? statusFinanceiro,
    String? statusDevolucao,
    double? valorMinimo,
    double? valorMaximo,
    String? ordenacao,
    int? pagina,
    int? tamanho,
    bool limparStatusFinanceiro = false,
    bool limparStatusDevolucao = false,
    bool limparIdsColaboradores = false,
    bool limparValorMinimo = false,
    bool limparValorMaximo = false,
  }) {
    return ConsultaVendasFiltro(
      dataInicial: dataInicial ?? this.dataInicial,
      dataFinal: dataFinal ?? this.dataFinal,
      busca: busca ?? this.busca,
      idCliente: idCliente ?? this.idCliente,
      idColaborador: idColaborador ?? this.idColaborador,
      idsColaboradores:
          limparIdsColaboradores
              ? const <String>[]
              : idsColaboradores ?? this.idsColaboradores,
      idProduto: idProduto ?? this.idProduto,
      statusFinanceiro:
          limparStatusFinanceiro
              ? null
              : statusFinanceiro ?? this.statusFinanceiro,
      statusDevolucao:
          limparStatusDevolucao
              ? null
              : statusDevolucao ?? this.statusDevolucao,
      valorMinimo: limparValorMinimo ? null : valorMinimo ?? this.valorMinimo,
      valorMaximo: limparValorMaximo ? null : valorMaximo ?? this.valorMaximo,
      origem: origem,
      ordenacao: ordenacao ?? this.ordenacao,
      pagina: pagina ?? this.pagina,
      tamanho: tamanho ?? this.tamanho,
    );
  }
}

class ConsultaVendasResponse {
  const ConsultaVendasResponse({
    required this.resumo,
    required this.paginaAtual,
    required this.tamanhoPagina,
    required this.totalElementos,
    required this.totalPaginas,
    this.totalLicencasPorMoeda = const {},
    this.consultaLicencasDisponivel = false,
    required this.vendas,
  });

  final ResumoConsultaVendas resumo;
  final int paginaAtual;
  final int tamanhoPagina;
  final int totalElementos;
  final int totalPaginas;
  final Map<String, double> totalLicencasPorMoeda;
  final bool consultaLicencasDisponivel;
  final List<VendaConsultaResumo> vendas;

  factory ConsultaVendasResponse.fromJson(Map<String, dynamic> json) {
    final licencas = _asMap(json['licencas']);
    return ConsultaVendasResponse(
      consultaLicencasDisponivel: json['consultaLicencasDisponivel'] == true,
      totalLicencasPorMoeda: _asMap(json['totalLicencasPorMoeda']).map((key, value) => MapEntry(key, _asDouble(value))),
      resumo: ResumoConsultaVendas.fromJson(_asMap(json['resumo'])),
      paginaAtual: _asInt(json['paginaAtual']),
      tamanhoPagina: _asInt(json['tamanhoPagina'], fallback: 25),
      totalElementos: _asInt(json['totalElementos']),
      totalPaginas: _asInt(json['totalPaginas']),
      vendas: _asList(json['vendas'])
          .whereType<Map>()
          .map(
            (Map item) =>
                VendaConsultaResumo.fromJson(item.cast<String, dynamic>(), licenca: licencas[item['idOperacao']]),
          )
          .toList(growable: false),
    );
  }
}

class ResumoConsultaVendas {
  const ResumoConsultaVendas({
    required this.quantidadeVendas,
    required this.valorTotalVendido,
    required this.valorTotalRecebido,
    required this.valorTotalEmAberto,
    required this.valorTotalDevolvido,
  });

  final int quantidadeVendas;
  final double valorTotalVendido;
  final double valorTotalRecebido;
  final double valorTotalEmAberto;
  final double valorTotalDevolvido;

  double get ticketMedio =>
      quantidadeVendas == 0 ? 0 : valorTotalVendido / quantidadeVendas;

  factory ResumoConsultaVendas.fromJson(Map<String, dynamic> json) {
    return ResumoConsultaVendas(
      quantidadeVendas: _asInt(json['quantidadeVendas']),
      valorTotalVendido: _asDouble(json['valorTotalVendido']),
      valorTotalRecebido: _asDouble(json['valorTotalRecebido']),
      valorTotalEmAberto: _asDouble(json['valorTotalEmAberto']),
      valorTotalDevolvido: _asDouble(json['valorTotalDevolvido']),
    );
  }
}

class LicencaVendida {
  LicencaVendida(Map<String, dynamic> json)
      : moeda = json['currency'] as String,
        plano = json['plan'] as String,
        intervalo = json['interval'] as String? ?? '',
        motivo = json['reason'] as String? ?? '',
        inicio = _asDateTime(json['periodStart']),
        fim = _asDateTime(json['periodEnd']);
  final String moeda;
  final String plano;
  final String intervalo;
  final String motivo;
  final DateTime? inicio;
  final DateTime? fim;
}

class VendaConsultaResumo {
  const VendaConsultaResumo({
    required this.idOperacao,
    required this.codigoOperacao,
    required this.dataOperacao,
    required this.idCliente,
    required this.nomeCliente,
    required this.documentoCliente,
    required this.idColaborador,
    required this.nomeColaborador,
    required this.quantidadeLinhas,
    required this.quantidadeItens,
    required this.valorTotal,
    required this.valorRecebido,
    required this.valorEmAberto,
    required this.valorDevolvido,
    required this.statusFinanceiro,
    required this.statusDevolucao,
    required this.permiteDevolucao,
    this.licenca,
  });

  final String idOperacao;
  final String codigoOperacao;
  final DateTime? dataOperacao;
  final String idCliente;
  final String nomeCliente;
  final String documentoCliente;
  final String idColaborador;
  final String nomeColaborador;
  final int quantidadeLinhas;
  final double quantidadeItens;
  final double valorTotal;
  final double valorRecebido;
  final double valorEmAberto;
  final double valorDevolvido;
  final String statusFinanceiro;
  final String statusDevolucao;
  final bool permiteDevolucao;
  final LicencaVendida? licenca;

  String get identificadorPreferencial =>
      numeroPublico(codigoOperacao, idOperacao);

  factory VendaConsultaResumo.fromJson(Map<String, dynamic> json, {dynamic licenca}) {
    return VendaConsultaResumo(
      licenca: licenca is Map ? LicencaVendida(_asMap(licenca)) : null,
      idOperacao: json['idOperacao']?.toString() ?? '',
      codigoOperacao: json['codigoOperacao']?.toString() ?? '',
      dataOperacao: _asDateTime(
        json['dataOperacaoUtc'] ?? json['dataOperacao'],
      ),
      idCliente: json['idCliente']?.toString() ?? '',
      nomeCliente: json['nomeCliente']?.toString() ?? '',
      documentoCliente: json['documentoCliente']?.toString() ?? '',
      idColaborador: json['idColaborador']?.toString() ?? '',
      nomeColaborador: json['nomeColaborador']?.toString() ?? '',
      quantidadeLinhas: _asInt(json['quantidadeLinhas']),
      quantidadeItens: _asDouble(json['quantidadeItens']),
      valorTotal: _asDouble(json['valorTotal']),
      valorRecebido: _asDouble(json['valorRecebido']),
      valorEmAberto: _asDouble(json['valorEmAberto']),
      valorDevolvido: _asDouble(json['valorDevolvido']),
      statusFinanceiro: json['statusFinanceiro']?.toString() ?? '',
      statusDevolucao: json['statusDevolucao']?.toString() ?? '',
      permiteDevolucao: json['permiteDevolucao'] == true,
    );
  }
}

class VendaDetalheResponse {
  const VendaDetalheResponse({
    required this.resumo,
    required this.descricao,
    required this.itens,
    required this.recebimentos,
    required this.devolucoes,
    required this.historico,
    this.idRecebimento,
    this.saldoPerda = 0,
  });

  final VendaConsultaResumo resumo;
  final String descricao;
  final List<ItemVendaDetalhe> itens;
  final List<RecebimentoVendaDetalhe> recebimentos;
  final List<DevolucaoVendaDetalhe> devolucoes;
  final List<EventoVendaDetalhe> historico;
  final String? idRecebimento;
  final double saldoPerda;

  factory VendaDetalheResponse.fromJson(Map<String, dynamic> json) {
    return VendaDetalheResponse(
      idRecebimento: json['idRecebimento']?.toString(),
      saldoPerda: _asDouble(json['saldoPerda']),
      resumo: VendaConsultaResumo.fromJson(_asMap(json['resumo'])),
      descricao: json['descricao']?.toString() ?? '',
      itens: _asList(json['itens'])
          .whereType<Map>()
          .map(
            (Map item) =>
                ItemVendaDetalhe.fromJson(item.cast<String, dynamic>()),
          )
          .toList(growable: false),
      recebimentos: _asList(json['recebimentos'])
          .whereType<Map>()
          .map(
            (Map item) =>
                RecebimentoVendaDetalhe.fromJson(item.cast<String, dynamic>()),
          )
          .toList(growable: false),
      devolucoes: _asList(json['devolucoes'])
          .whereType<Map>()
          .map(
            (Map item) =>
                DevolucaoVendaDetalhe.fromJson(item.cast<String, dynamic>()),
          )
          .toList(growable: false),
      historico: _asList(json['historico'])
          .whereType<Map>()
          .map(
            (Map item) =>
                EventoVendaDetalhe.fromJson(item.cast<String, dynamic>()),
          )
          .toList(growable: false),
    );
  }
}

class ItemVendaDetalhe {
  const ItemVendaDetalhe({
    required this.idItemVenda,
    required this.idProduto,
    required this.codigoProduto,
    required this.nomeProduto,
    required this.quantidade,
    required this.valorUnitario,
    required this.valorTotal,
    required this.quantidadeDevolvida,
    this.unidadeMedida = '',
    required this.quantidadeDisponivel,
  });

  final String idItemVenda;
  final String idProduto;
  final String codigoProduto;
  final String nomeProduto;
  final double quantidade;
  final double valorUnitario;
  final double valorTotal;
  final double quantidadeDevolvida;
  final String unidadeMedida;
  final double quantidadeDisponivel;

  factory ItemVendaDetalhe.fromJson(Map<String, dynamic> json) {
    return ItemVendaDetalhe(
      idItemVenda: json['idItemVenda']?.toString() ?? '',
      idProduto: json['idProduto']?.toString() ?? '',
      codigoProduto: json['codigoProduto']?.toString() ?? '',
      nomeProduto: json['nomeProduto']?.toString() ?? '',
      quantidade: _asDouble(json['quantidade']),
      valorUnitario: _asDouble(json['valorUnitario']),
      valorTotal: _asDouble(json['valorTotal']),
      quantidadeDevolvida: _asDouble(json['quantidadeDevolvida']),
      unidadeMedida: json['unidadeMedida']?.toString() ?? '',
      quantidadeDisponivel: _asDouble(json['quantidadeDisponivel']),
    );
  }
}

class RecebimentoVendaDetalhe {
  const RecebimentoVendaDetalhe({
    this.estornoDisponivel = false,
    required this.idRecebimento,
    required this.origem,
    required this.dataHora,
    required this.codigoTipoRecebimento,
    required this.descricaoTipoRecebimento,
    required this.valorOriginal,
    required this.valorRecebido,
    required this.valorEmAberto,
    required this.status,
    required this.idColaborador,
    required this.nomeColaborador,
    required this.idSessaoCaixa,
  });

  final bool estornoDisponivel;
  final String idRecebimento;
  final String origem;
  final DateTime? dataHora;
  final String codigoTipoRecebimento;
  final String descricaoTipoRecebimento;
  final double valorOriginal;
  final double valorRecebido;
  final double valorEmAberto;
  final String status;
  final String idColaborador;
  final String nomeColaborador;
  final String idSessaoCaixa;

  factory RecebimentoVendaDetalhe.fromJson(Map<String, dynamic> json) {
    return RecebimentoVendaDetalhe(
      estornoDisponivel: json['estornoDisponivel'] == true,
      idRecebimento: json['idRecebimento']?.toString() ?? '',
      origem: json['origem']?.toString() ?? '',
      dataHora: _asDateTime(json['dataHoraUtc'] ?? json['dataHora']),
      codigoTipoRecebimento: json['codigoTipoRecebimento']?.toString() ?? '',
      descricaoTipoRecebimento:
          json['descricaoTipoRecebimento']?.toString() ?? '',
      valorOriginal: _asDouble(json['valorOriginal']),
      valorRecebido: _asDouble(json['valorRecebido']),
      valorEmAberto: _asDouble(json['valorEmAberto']),
      status: json['status']?.toString() ?? '',
      idColaborador: json['idColaborador']?.toString() ?? '',
      nomeColaborador: json['nomeColaborador']?.toString() ?? '',
      idSessaoCaixa: json['idSessaoCaixa']?.toString() ?? '',
    );
  }
}

class DevolucaoVendaDetalhe {
  const DevolucaoVendaDetalhe({
    required this.idDevolucao,
    required this.codigoDevolucao,
    required this.dataHora,
    required this.tipo,
    required this.status,
    required this.idColaborador,
    required this.nomeColaborador,
    required this.valorTotalDevolvido,
    required this.valorTotalTroca,
    required this.saldoFinanceiro,
    required this.itensDevolvidos,
    required this.itensTroca,
  });

  final String idDevolucao;
  final String codigoDevolucao;
  final DateTime? dataHora;
  final String tipo;
  final String status;
  final String idColaborador;
  final String nomeColaborador;
  final double valorTotalDevolvido;
  final double valorTotalTroca;
  final double saldoFinanceiro;
  final List<ItemDevolucaoDetalhe> itensDevolvidos;
  final List<ItemTrocaDetalhe> itensTroca;

  factory DevolucaoVendaDetalhe.fromJson(Map<String, dynamic> json) {
    return DevolucaoVendaDetalhe(
      idDevolucao: json['idDevolucao']?.toString() ?? '',
      codigoDevolucao: json['codigoDevolucao']?.toString() ?? '',
      dataHora: _asDateTime(json['dataHoraUtc'] ?? json['dataHora']),
      tipo: json['tipo']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      idColaborador: json['idColaborador']?.toString() ?? '',
      nomeColaborador: json['nomeColaborador']?.toString() ?? '',
      valorTotalDevolvido: _asDouble(json['valorTotalDevolvido']),
      valorTotalTroca: _asDouble(json['valorTotalTroca']),
      saldoFinanceiro: _asDouble(json['saldoFinanceiro']),
      itensDevolvidos: _asList(json['itensDevolvidos'])
          .whereType<Map>()
          .map(
            (Map item) =>
                ItemDevolucaoDetalhe.fromJson(item.cast<String, dynamic>()),
          )
          .toList(growable: false),
      itensTroca: _asList(json['itensTroca'])
          .whereType<Map>()
          .map(
            (Map item) =>
                ItemTrocaDetalhe.fromJson(item.cast<String, dynamic>()),
          )
          .toList(growable: false),
    );
  }
}

class ItemDevolucaoDetalhe {
  const ItemDevolucaoDetalhe({
    required this.idProduto,
    required this.nomeProduto,
    this.unidadeMedida = '',
    required this.quantidade,
    required this.valorTotal,
    required this.motivo,
    required this.condicao,
    required this.retornouAoEstoque,
  });

  final String idProduto;
  final String nomeProduto;
  final String unidadeMedida;
  final double quantidade;
  final double valorTotal;
  final String motivo;
  final String condicao;
  final bool retornouAoEstoque;

  factory ItemDevolucaoDetalhe.fromJson(Map<String, dynamic> json) {
    return ItemDevolucaoDetalhe(
      idProduto: json['idProduto']?.toString() ?? '',
      unidadeMedida: json['unidadeMedida']?.toString() ?? '',
      nomeProduto: json['nomeProduto']?.toString() ?? '',
      quantidade: _asDouble(json['quantidade']),
      valorTotal: _asDouble(json['valorTotal']),
      motivo: json['motivo']?.toString() ?? '',
      condicao: json['condicao']?.toString() ?? '',
      retornouAoEstoque: json['retornouAoEstoque'] == true,
    );
  }
}

class ItemTrocaDetalhe {
  const ItemTrocaDetalhe({
    required this.idProduto,
    required this.nomeProduto,
    this.unidadeMedida = '',
    required this.quantidade,
    required this.valorTotal,
  });

  final String idProduto;
  final String nomeProduto;
  final String unidadeMedida;
  final double quantidade;
  final double valorTotal;

  factory ItemTrocaDetalhe.fromJson(Map<String, dynamic> json) {
    return ItemTrocaDetalhe(
      idProduto: json['idProduto']?.toString() ?? '',
      unidadeMedida: json['unidadeMedida']?.toString() ?? '',
      nomeProduto: json['nomeProduto']?.toString() ?? '',
      quantidade: _asDouble(json['quantidade']),
      valorTotal: _asDouble(json['valorTotal']),
    );
  }
}

class EventoVendaDetalhe {
  String? get chaveDeTraducao => switch (tipo) {
    'DATA_VENDA_ALTERADA' => 'saleDate.changed',
    'REGISTRAR_PERDA' => 'loss.registered',
    'REABRIR_COBRANCA' => 'loss.reopened',
    'RECUPERAR_PERDA' => 'loss.recovered',
    'RECEBIMENTO_ESTORNADO' => 'receipt.reversed',
    _ => null,
  };

  const EventoVendaDetalhe({
    required this.dataHora,
    required this.tipo,
    required this.referencia,
    required this.valor,
  });

  final DateTime? dataHora;
  final String tipo;
  final String referencia;
  final double valor;

  factory EventoVendaDetalhe.fromJson(Map<String, dynamic> json) {
    return EventoVendaDetalhe(
      dataHora: _asDateTime(json['dataHoraUtc'] ?? json['dataHora']),
      tipo: json['tipo']?.toString() ?? '',
      referencia: json['referencia']?.toString() ?? '',
      valor: _asDouble(json['valor']),
    );
  }
}

String _dateOnly(DateTime value) {
  final String month = value.month.toString().padLeft(2, '0');
  final String day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, dynamic>();
  return <String, dynamic>{};
}

List<dynamic> _asList(dynamic value) =>
    value is List ? value : const <dynamic>[];

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _asDateTime(dynamic value) {
  return CompanyTime.tryParse(value);
}
