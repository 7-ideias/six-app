import 'atendimento_tecnico_models.dart';
import 'venda_nao_liquidada_models.dart';

typedef LinhaHistorico =
    ({
      DateTime? data,
      double valor,
      String forma,
      String? nota,
      String? operador,
    });

class ContextoRecebimento {
  final String numero, responsavel;
  final double original;
  final DateTime? data;
  final List<({String nome, num qtd, double unitario})> itens;
  final List<LinhaHistorico> historico;

  ContextoRecebimento.venda(VendaNaoLiquidadaModel v)
    : numero = v.codigoOperacao.isEmpty ? v.idOperacaoApp : v.codigoOperacao,
      responsavel = v.nomeColaboradorCriacao,
      original = v.valorOriginal,
      data = v.dataCompetencia,
      itens = [
        for (final i in v.itens)
          (nome: i.nome, qtd: i.quantidade, unitario: i.valorUnitario),
      ],
      historico = [
        for (final r in v.recebimentos)
          (
            data: r.registradoEm ?? r.dataLiquidacao,
            valor: r.valorLiquidado,
            forma: r.descricaoTipoRecebimento,
            nota: r.observacoes,
            operador: r.idOperador,
          ),
      ];

  ContextoRecebimento.os(AtendimentoTecnicoModel a)
    : numero = a.referencia,
      responsavel = a.nomeTecnicoResponsavelSnapshot ?? '',
      original = a.valorTotalAtendimento,
      data = a.dataCadastro,
      itens = [
        for (final i in a.itens)
          (
            nome: i.descricaoSnapshot,
            qtd: i.quantidade,
            unitario: i.valorUnitario,
          ),
      ],
      historico = [
        for (final r in a.recebimentos)
          (
            data: r.dataHora,
            valor: r.valor,
            forma: r.nomeFormaRecebimento,
            nota: r.observacao,
            operador: r.idUsuario,
          ),
      ];
}

class PlanoRecebimento {
  PlanoRecebimento(int saldo) : _saldo = saldo, _alvo = saldo, dividido = false;
  PlanoRecebimento.direto(int saldo)
    : _saldo = saldo,
      _alvo = saldo,
      dividido = true;
  int _saldo;
  int get saldo => _saldo;

  void atualizarSaldoAjustado(int novo, {required bool total}) {
    _saldo = novo;
    if (total || _alvo > novo) _alvo = novo;
    _recalcular();
  }

  int _alvo;
  int get alvo => _alvo;
  int get agora => dividido ? distribuido : _alvo;
  final _invalidas = <String>{};
  bool get temErro => _invalidas.isNotEmpty;
  bool podeConfirmar(bool permiteParcial) =>
      valido && (permiteParcial || restante == 0);
  bool podeCompletar(String codigo) =>
      dividido && !temErro && falta > 0 && !formas.containsKey(codigo);
  void completar(String codigo) {
    if (podeCompletar(codigo)) digitar(codigo, falta);
  }

  // O campo mostra o bruto. Somente o líquido participa da baixa e do rateio.
  int? entregue;
  int get bruto => entregue ?? dinheiro;
  bool get temDinheiro => formas.containsKey('tipo1');
  void informarDinheiro(int? valor) {
    if (dividido) {
      digitar('tipo1', valor);
      return;
    }
    if (!temDinheiro) return;
    entregue = valor ?? 0;
    if (valor == null) {
      _invalidas.add('tipo1');
    } else {
      _invalidas.remove('tipo1');
    }
  }

  void _recalcular() {
    if (!dividido || !temDinheiro) return;
    final recebido = bruto;
    final outros = distribuido - dinheiro;
    // Não permitir que Pix ou cartão sejam convertidos em espécie.
    final liquido = (_alvo - outros).clamp(0, recebido);
    formas['tipo1'] = liquido;
    entregue = recebido == liquido ? null : recebido;
  }

  int get excesso => dividido ? distribuido - alvo : 0;
  bool get dinheiroSemUso => dividido && temDinheiro && dinheiro == 0;

  bool publicar = false;
  final formas = <String, int>{};
  bool dividido;
  int get distribuido => formas.values.fold(0, (s, v) => s + v);
  int get falta => _alvo - distribuido;
  bool get podeAdicionar => falta > 0 && formas.values.every((v) => v > 0);

  void mudarModo(bool dividir) {
    if (dividido == dividir) return;
    dividido = dividir;
    if (dividir) {
      if (temDinheiro && bruto <= 0) remover('tipo1');
      _recalcular();
    } else {
      formas.clear();
      _invalidas.clear();
      entregue = null;
    }
  }

  // Um campo vazio ou inválido nunca deve enviar o valor anterior.
  void digitar(String codigo, int? centavos) {
    if (!dividido) return;
    if (centavos == null || centavos < 0) {
      _invalidas.add(codigo);
    } else {
      _invalidas.remove(codigo);
    }
    if (centavos == null || centavos <= 0) {
      formas.remove(codigo);
    } else {
      formas[codigo] = centavos;
    }
    if (codigo == 'tipo1') entregue = null;
    _recalcular();
  }

  int get restante => saldo - agora;
  int get dinheiro => formas['tipo1'] ?? 0;
  int get troco => (entregue ?? dinheiro) - dinheiro;
  bool get valido =>
      agora > 0 &&
      restante >= 0 &&
      excesso <= 0 &&
      !temErro &&
      (dividido || falta == 0) &&
      troco >= 0 &&
      formas.values.every((v) => v > 0);
  bool get revisar =>
      dividido || restante > 0 || formas.length > 1 || troco > 0;
  bool get alterado => temErro || alvo != saldo || formas.isNotEmpty;
  void valor(int novo) {
    if (novo <= 0 || novo > saldo) throw ArgumentError.value(novo);
    _alvo = novo;
    if (!dividido && formas.length == 1) formas[formas.keys.first] = novo;
    // Recalcule sobre o dinheiro já digitado ao alternar entre parcial e total.
    _recalcular();
  }

  void escolher(String codigo) {
    if (formas.containsKey(codigo) || !podeAdicionar) return;
    if (dividido) {
      completar(codigo);
      return;
    }
    formas[codigo] = falta;
  }

  void ajustar(String codigo, int valor) {
    if (valor <= 0 ||
        !formas.containsKey(codigo) ||
        valor > formas[codigo]! + falta)
      throw ArgumentError.value(valor);
    formas[codigo] = valor;
    if (codigo == 'tipo1') entregue = null;
    _recalcular();
  }

  void remover(String codigo) {
    formas.remove(codigo);
    _invalidas.remove(codigo);
    if (codigo == 'tipo1') entregue = null;
    _recalcular();
  }
}

/// Mantém valores em centavos e nunca usa o nome como chave de cliente.
class LoteVendas {
  LoteVendas(this.inicial, Iterable<VendaNaoLiquidadaModel> disponiveis) {
    final cliente = inicial.idCliente.trim();
    vendas = [
      inicial,
      if (cliente.isNotEmpty &&
          !{'CLIENTE_NAO_INFORMADO', 'null', '0'}.contains(cliente))
        ...disponiveis.where(
          (v) =>
              v.idCliente == cliente &&
              v.valorAberto > 0 &&
              v.idRecebimento != inicial.idRecebimento,
        ),
    ];
    vendas.sort((a, b) {
      final fim = DateTime(9999);
      final venc = (a.dataVencimento ?? fim).compareTo(b.dataVencimento ?? fim);
      if (venc != 0) return venc;
      final criacao = (a.dataCompetencia ?? fim).compareTo(
        b.dataCompetencia ?? fim,
      );
      return criacao == 0
          ? a.idRecebimento.compareTo(b.idRecebimento)
          : criacao;
    });
    selecionar({inicial.idRecebimento});
  }
  final VendaNaoLiquidadaModel inicial;
  late final List<VendaNaoLiquidadaModel> vendas;
  final selecionadas = <String>{};
  final fixadas = <String, int>{};
  String? protocolo;
  int aberto(VendaNaoLiquidadaModel v) => (v.valorAberto * 100).round();
  Iterable<VendaNaoLiquidadaModel> get itens =>
      vendas.where((v) => selecionadas.contains(v.idRecebimento));
  int get saldo => itens.fold(0, (a, v) => a + aberto(v));
  bool get agrupado => selecionadas.length > 1;
  String rotulo(VendaNaoLiquidadaModel v) {
    final codigo = v.codigoOperacao.trim();
    if (codigo.startsWith('#') || v.idRecebimento.startsWith('OS:'))
      return codigo;
    return '#${codigo.isEmpty ? v.idRecebimento : codigo}';
  }

  void selecionar(Set<String> ids) {
    if (!ids.contains(inicial.idRecebimento))
      throw ArgumentError('VENDA_ORIGEM');
    selecionadas
      ..clear()
      ..addAll(ids);
    fixadas.clear();
  }

  Map<String, int> distribuir(int valor) {
    var falta = valor - fixadas.values.fold<int>(0, (a, v) => a + v);
    final partes = <String, int>{};
    for (final v in itens) {
      final id = v.idRecebimento;
      if (fixadas.containsKey(id)) {
        partes[id] = fixadas[id]!;
        continue;
      }
      final parcela = falta.clamp(0, aberto(v));
      partes[id] = parcela;
      falta -= parcela;
    }
    return partes;
  }

  int diferenca(int valor) =>
      valor - distribuir(valor).values.fold<int>(0, (a, v) => a + v);
}
