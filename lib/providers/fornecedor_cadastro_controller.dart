import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:flutter/widgets.dart';
import '../data/models/fornecedor_usuario_model.dart';
import '../data/services/fornecedor_usuario/cep_service.dart';
import '../data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';

class FornecedorCadastroController extends ChangeNotifier {
  FornecedorCadastroController(
    this.atual,
    List<FornecedorUsuario> existentes,
    this.regiao, {
    this.buscarCep = consultarCep,
  }) {
    final a = atual;
    ativo = a?.ativo ?? true;
    tipo = a?.tipoPessoa == 'PF' ? 'PF' : 'PJ';
    completo = a != null;
    documentos =
        existentes
            .where((f) => f.id != a?.id)
            .map((f) => normalizar(f.documento))
            .toSet()
          ..remove('');
    inicial = {
      'nome': a?.nome ?? '',
      'documento': a?.documento ?? '',
      'telefone': a?.telefone ?? '',
      'email': a?.email ?? '',
      'cep': a?.cep ?? '',
      'logradouro': a?.logradouro ?? '',
      'numero': a?.numero ?? '',
      'complemento': a?.complemento ?? '',
      'bairro': a?.bairro ?? '',
      'cidade': a?.cidade ?? '',
      'uf': a?.uf ?? '',
      'pais': a?.pais ?? '',
      'contatoResponsavel': a?.contatoResponsavel ?? '',
      'condicoesPagamento': a?.condicoesPagamento ?? '',
      'observacoes': a?.observacoes ?? '',
    };
    final nacional = _brasil(inicial['pais']!);
    for (final id in ['documento', 'cep', 'telefone']) {
      inicial[id] = EntradaPessoa(
        CampoPessoa.values.byName(id),
        brasil: nacional,
        pj: tipo == 'PJ' && id == 'documento',
      ).inicial(inicial[id]!);
    }
    campos = inicial.map((k, v) => MapEntry(k, TextEditingController(text: v)));
  }
  final FornecedorUsuario? atual;
  final String regiao;
  final Future<Map<String, String>> Function(String) buscarCep;
  late final Map<String, String> inicial;
  late final Map<String, TextEditingController> campos;
  late final Set<String> documentos;
  late bool ativo, completo;
  late String tipo;
  String? foto, erro, _conflito;
  int etapa = 0;
  bool salvando = false, consultando = false, falhaCep = false;
  int _versao = 0;
  final _automaticos = <String, String>{};
  static const etapas = ['essentials', 'address', 'terms'];
  String valor(String chave) => campos[chave]!.text.trim();
  bool tem(String chave) => valor(chave).isNotEmpty;
  bool get alterado =>
      foto != null ||
      ativo != (atual?.ativo ?? true) ||
      tipo != (atual?.tipoPessoa == 'PF' ? 'PF' : 'PJ') ||
      inicial.entries.any((e) => e.value != campos[e.key]!.text);
  bool get brasil => _brasil(valor('pais'));
  bool _brasil(String pais) => {
    'BR',
    'BRA',
    'BRASIL',
    'BRAZIL',
  }.contains((pais.trim().isEmpty ? regiao : pais.trim()).toUpperCase());
  bool get ultimo => !completo || etapa == etapas.length - 1;
  String normalizar(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
  bool get duplicado {
    final doc = normalizar(valor('documento'));
    return doc.isNotEmpty && (documentos.contains(doc) || doc == _conflito);
  }

  bool get emailInvalido =>
      tem('email') && !emailCadastroValido(valor('email'));
  bool get valido => tem('nome') && !duplicado && !emailInvalido;
  bool get contato => tem('telefone') || (tem('email') && !emailInvalido);
  bool get endereco => ['logradouro', 'cidade', 'pais'].every(tem);
  String get qualidade {
    if (!tem('nome')) return 'start';
    if (contato && endereco && tem('documento') && valido) return 'ready';
    return contato || tem('documento') || endereco ? 'partial' : 'basic';
  }

  String? get sugestao =>
      !tem('nome')
          ? null
          : !contato
          ? 'contactHint'
          : !tem('documento')
          ? 'docHint'
          : !endereco
          ? 'addressHint'
          : null;
  String situacao(int i) {
    if (i == 0) {
      return !tem('nome')
          ? 'empty'
          : contato && tem('documento') && valido
          ? 'filled'
          : 'some';
    }
    if (i == 1) {
      return endereco
          ? 'filled'
          : [
            'logradouro',
            'cidade',
            'pais',
            'cep',
            'uf',
            'bairro',
            'numero',
            'complemento',
          ].any(tem)
          ? 'some'
          : 'empty';
    }
    return ['observacoes', 'condicoesPagamento'].any(tem) ? 'filled' : 'empty';
  }

  void mudar(void Function() acao) {
    if (salvando) return;
    acao();
    erro = null;
    notifyListeners();
  }

  void digitou(String chave) {
    if (chave == 'pais' || chave == 'cep') {
      _versao++;
      consultando = false;
      falhaCep = false;
      if (chave == 'cep') {
        for (final e in _automaticos.entries) {
          if (e.key != 'pais' && valor(e.key) == e.value) {
            campos[e.key]!.clear();
          }
        }
      }
    }
    _automaticos.remove(chave);
    mudar(() {});
    if (chave == 'cep' &&
        brasil &&
        RegExp(r'^\d{5}-?\d{3}$').hasMatch(valor('cep'))) {
      preencherCep();
    }
  }

  Future<void> preencherCep() async {
    if (!brasil || salvando || consultando) return;
    final codigo = valor('cep').replaceAll('-', '');
    final versao = ++_versao;
    consultando = true;
    falhaCep = false;
    notifyListeners();
    try {
      final dados = await buscarCep(codigo);
      if (versao != _versao) return;
      for (final e in dados.entries) {
        if (!tem(e.key)) {
          campos[e.key]!.text = e.value;
          _automaticos[e.key] = e.value;
        }
      }
    } catch (_) {
      if (versao == _versao) falhaCep = true;
    } finally {
      if (versao == _versao) {
        consultando = false;
        notifyListeners();
      }
    }
  }

  FornecedorUsuarioDraft get draft => FornecedorUsuarioDraft(
    foto: foto,
    ativo: ativo,
    tipoPessoa: tipo,
    nome: valor('nome'),
    documento: EntradaPessoa(
      CampoPessoa.documento,
      brasil: brasil,
      pj: tipo == 'PJ',
    ).paraApi(valor('documento'), original: atual?.documento),
    telefone: EntradaPessoa(
      CampoPessoa.telefone,
      brasil: brasil,
      pj: tipo == 'PJ',
    ).paraApi(valor('telefone'), original: atual?.telefone),
    email: valor('email'),
    cep: EntradaPessoa(
      CampoPessoa.cep,
      brasil: brasil,
      pj: tipo == 'PJ',
    ).paraApi(valor('cep'), original: atual?.cep),
    logradouro: valor('logradouro'),
    numero: valor('numero'),
    complemento: valor('complemento'),
    bairro: valor('bairro'),
    cidade: valor('cidade'),
    uf: valor('uf'),
    pais: valor('pais'),
    contatoResponsavel:
        tipo == 'PF' && (atual?.contatoResponsavel.isEmpty ?? true)
            ? ''
            : valor('contatoResponsavel'),
    condicoesPagamento: valor('condicoesPagamento'),
    observacoes: valor('observacoes'),
  );
  Future<FornecedorUsuario?> salvar(
    Future<FornecedorUsuario> Function(FornecedorUsuarioDraft) enviar,
  ) async {
    if (salvando || !valido) return null;
    _versao++;
    consultando = false;
    salvando = true;
    erro = null;
    notifyListeners();
    try {
      return await enviar(draft);
    } catch (e) {
      final status = e is FornecedorUsuarioApiException ? e.statusCode : null;
      if (status == 409) {
        _conflito = normalizar(valor('documento'));
        etapa = 0;
      }
      erro =
          status == 409
              ? 'duplicate'
              : status == 403
              ? 'denied'
              : 'error';
      return null;
    } finally {
      salvando = false;
      if (!_encerrado) notifyListeners();
    }
  }

  bool _encerrado = false;
  @override
  void dispose() {
    _encerrado = true;
    _versao++;
    for (final c in campos.values) {
      c.dispose();
    }
    super.dispose();
  }
}
