import 'recebimento_forma_input.dart';

class DetalhesPagamentoPdv {
  const DetalhesPagamentoPdv({this.nota,this.publicar = false,this.troco = 0});
  final String? nota;
  final bool publicar;
  final double troco;

  Map<String,dynamic> toJson() => {
    if (nota?.trim().isNotEmpty == true) ...{
      'notaRecebimento': nota!.trim(),
      'publicarNotaRecebimento': publicar,
    },
    if (troco > 0) 'troco': troco,
  };

  factory DetalhesPagamentoPdv.fromJson(Map dados) => DetalhesPagamentoPdv(
    nota: dados['notaRecebimento'] as String?,
    publicar: dados['publicarNotaRecebimento'] == true,
    troco: (dados['troco'] as num?)?.toDouble() ?? 0,
  );
}

class OperacaoInserirRequest {
  OperacaoInserirRequest({
    this.dataEfetivaVenda,
    this.vendaLocal,
    this.idCliente,
    this.detalhesPagamento = const DetalhesPagamentoPdv(),
    required this.descricao,
    required this.dataOperacao,
    required this.tipoDeOperacaoEnum,
    required this.statusQuitada,
    required this.operacaoFinalizadaEProntaParaOCaixa,
    required this.clientePediuParaApagar,
    required this.vendaList,
    required this.servicoList,
    required this.objRecebimentosList,
    required this.objLogsList,
    this.recebimentosFinanceiros,
  });

  final String? dataEfetivaVenda;
  final String? vendaLocal;
  final String? idCliente;
  final DetalhesPagamentoPdv detalhesPagamento;
  final String descricao;
  final String dataOperacao;
  final String tipoDeOperacaoEnum;
  final bool statusQuitada;
  final bool operacaoFinalizadaEProntaParaOCaixa;
  final bool clientePediuParaApagar;
  final List<VendaItemRequest> vendaList;
  final List<ServicoItemRequest> servicoList;
  final List<RecebimentoRequest> objRecebimentosList;
  final List<OperacaoLogRequest> objLogsList;
  final List<RecebimentoFormaInput>? recebimentosFinanceiros;

  Map<String, dynamic> toJson() {
    return {
      ...detalhesPagamento.toJson(),
      if(vendaLocal!=null) 'vendaLocal': vendaLocal,
      if (idCliente?.trim().isNotEmpty == true) 'idCliente': idCliente!.trim(),
      'descricao': descricao,
      if (recebimentosFinanceiros != null)
        'recebimentosFinanceiros':
            recebimentosFinanceiros!.map((f) => f.toJson()).toList(),
      if (dataEfetivaVenda != null) 'dataEfetivaVenda': dataEfetivaVenda,
      'dataOperacao': dataOperacao,
      'tipoDeOperacaoEnum': tipoDeOperacaoEnum,
      'statusQuitada': statusQuitada,
      'operacaoFinalizadaEProntaParaOCaixa':
          operacaoFinalizadaEProntaParaOCaixa,
      'clientePediuParaApagar': clientePediuParaApagar,
      'vendaList': vendaList.map((item) => item.toJson()).toList(),
      'servicoList': servicoList.map((item) => item.toJson()).toList(),
      'objRecebimentosList':
          objRecebimentosList.map((item) => item.toJson()).toList(),
      'objLogsList': objLogsList.map((item) => item.toJson()).toList(),
    };
  }
}

class VendaItemRequest {
  VendaItemRequest({
    required this.idSKU,
    required this.descricaoProduto,
    required this.qt,
    required this.vlUnitario,
    required this.idColaboradorResponsavelPeloServico,
    required this.nomeColaboradorResponsavel,
  });

  final String idSKU;
  final String descricaoProduto;
  final int qt;
  final double vlUnitario;
  final String idColaboradorResponsavelPeloServico;
  final String nomeColaboradorResponsavel;

  Map<String, dynamic> toJson() {
    return {
      'idSKU': idSKU,
      'descricaoProduto': descricaoProduto,
      'qt': qt,
      'vlUnitario': vlUnitario,
      'idColaboradorResponsavelPeloServico':
          idColaboradorResponsavelPeloServico,
      'nomeColaboradorResponsavel': nomeColaboradorResponsavel,
    };
  }
}

class ServicoItemRequest {
  ServicoItemRequest({
    required this.idCodigoUnicoDoProduto,
    required this.descricaoProduto,
    required this.qt,
    required this.vlUnitario,
    required this.idColaboradorResponsavelPeloServico,
    required this.nomeColaboradorResponsavel,
  });

  final String idCodigoUnicoDoProduto;
  final String descricaoProduto;
  final int qt;
  final double vlUnitario;
  final String idColaboradorResponsavelPeloServico;
  final String nomeColaboradorResponsavel;

  Map<String, dynamic> toJson() {
    return {
      'idCodigoUnicoDoProduto': idCodigoUnicoDoProduto,
      'idSKU': idCodigoUnicoDoProduto,
      'codigoDeBarras': idCodigoUnicoDoProduto,
      'descricaoProduto': descricaoProduto,
      'qt': qt,
      'vlUnitario': vlUnitario,
      'idColaboradorResponsavelPeloServico':
          idColaboradorResponsavelPeloServico,
      'nomeColaboradorResponsavel': nomeColaboradorResponsavel,
    };
  }
}

class RecebimentoRequest {
  RecebimentoRequest({
    required this.localDateTimeDoRecebimento,
    required this.idUnicoDoColaborador,
    required this.objGrana,
  });

  final String? localDateTimeDoRecebimento;
  final String idUnicoDoColaborador;
  final GranaRequest objGrana;

  Map<String, dynamic> toJson() {
    return {
      'localDateTimeDoRecebimento': localDateTimeDoRecebimento,
      'idUnicoDoColaborador': idUnicoDoColaborador,
      'objGrana': objGrana.toJson(),
    };
  }
}

class GranaRequest {
  //TODO ALTERAR ESSE NOME PRA FICAR IGUAL AO BACKEND
  GranaRequest({
    required this.tipo1,
    required this.tipo2,
    required this.tipo3,
    required this.tipo4,
    required this.tipo5,
    required this.tipo6,
    required this.tipo7,
    required this.tipo8,
    required this.tipo9,
    required this.tipo10,
  });

  final double tipo1;
  final double tipo2;
  final double tipo3;
  final double tipo4;
  final double tipo5;
  final double tipo6;
  final double tipo7;
  final double tipo8;
  final double tipo9;
  final double tipo10;

  Map<String, dynamic> toJson() {
    return {
      'tipo1': tipo1,
      'tipo2': tipo2,
      'tipo3': tipo3,
      'tipo4': tipo4,
      'tipo5': tipo5,
      'tipo6': tipo6,
      'tipo7': tipo7,
      'tipo8': tipo8,
      'tipo9': tipo9,
      'tipo10': tipo10,
    };
  }
}

class OperacaoLogRequest {
  OperacaoLogRequest({
    required this.objInformacoesDoCadastro,
    required this.ocorrencia,
  });

  final InformacoesCadastroRequest objInformacoesDoCadastro;
  final String ocorrencia;

  Map<String, dynamic> toJson() {
    return {
      'objInformacoesDoCadastro': objInformacoesDoCadastro.toJson(),
      'ocorrencia': ocorrencia,
    };
  }
}

class InformacoesCadastroRequest {
  InformacoesCadastroRequest({
    required this.idDeQuemCadastrou,
    required this.dataCadastro,
  });

  final String idDeQuemCadastrou;
  final String? dataCadastro;

  Map<String, dynamic> toJson() {
    return {
      'idDeQuemCadastrou': idDeQuemCadastrou,
      'dataCadastro': dataCadastro,
    };
  }
}

class OperacaoInserirResponse {
  OperacaoInserirResponse({required this.uuid});

  final String uuid;

  factory OperacaoInserirResponse.fromJson(Map<String, dynamic> json) {
    return OperacaoInserirResponse(uuid: (json['uuid'] ?? '').toString());
  }
}

class FormaPagamentoSelecionada {
  FormaPagamentoSelecionada({
    required this.codigo,
    required this.valor,
    this.financeiro,
  });

  final RecebimentoFormaInput? financeiro;

  final String codigo;
  final double valor;
}

class ItemVendaAtual {
  ItemVendaAtual({
    required this.idProduto,
    required this.nome,
    required this.quantidade,
    required this.valorUnitario,
    this.ehServico = false,
  });

  final String idProduto;
  final String nome;
  final int quantidade;
  final double valorUnitario;
  final bool ehServico;
}

class OperacaoVendaInput {
  OperacaoVendaInput({
    this.dataEfetivaVenda,
    this.vendaLocal,
    this.idCliente,
    this.detalhesPagamento = const DetalhesPagamentoPdv(),
    required this.descricao,
    required this.idColaborador,
    required this.nomeColaborador,
    required this.itens,
    required this.formasPagamento,
    this.dataOperacao,
    this.receberDepois = false,
  });

  final String? dataEfetivaVenda;
  final String? vendaLocal;
  final String? idCliente;
  final DetalhesPagamentoPdv detalhesPagamento;
  final String descricao;
  final String idColaborador;
  final String nomeColaborador;
  final List<ItemVendaAtual> itens;
  final List<FormaPagamentoSelecionada> formasPagamento;
  final DateTime? dataOperacao;
  final bool receberDepois;
}

enum FormatoImpressaoOperacao {
  a4('A4'),
  cupomTermico('CUPOM_TERMICO');

  const FormatoImpressaoOperacao(this.apiValue);

  final String apiValue;
}
