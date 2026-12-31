import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/services/notificacao_service.dart';

import '../core/enums/tipo_usuario_enum.dart';
import '../core/services/auth_service.dart';
import '../data/models/colaborador_autorizacoes_model.dart';
import '../data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import '../domain/services/etiqueta/etiqueta_service.dart';
import '../data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';
import '../data/services/compras/compra_api_client.dart';

class ColaboradorAutorizacoesProvider extends ChangeNotifier {
  ColaboradorAutorizacoesProvider({
    AuthService? authService,
    ColaboradorUsuarioApiClient? apiClient,
    EtiquetaService? etiquetaService,
    FornecedorUsuarioApiClient? fornecedorApiClient,
    CompraApiClient? compraApiClient,
  }) : _authService = authService ?? AuthService(),
       _apiClient = apiClient ?? HttpColaboradorUsuarioApiClient(),
       _etiquetaService = etiquetaService ?? EtiquetaService(),
       _fornecedorApiClient = fornecedorApiClient ?? HttpFornecedorUsuarioApiClient(),
       _compraApiClient = compraApiClient ?? CompraApiClient() {
    _avisos = NotificacaoService().mudancasDePermissoes.listen((inbox) {
      _inboxPendente = inbox;
      unawaited(_recarregarPorAviso());
    });
  }

  late final StreamSubscription<NotificationInbox> _avisos;
  NotificationInbox? _inboxPendente;
  bool _processandoAviso = false;

  Future<void> _recarregarPorAviso() async {
    if (_processandoAviso || _loading) return;
    _processandoAviso = true;
    try {
      while (_inboxPendente != null) {
        final inbox = _inboxPendente;
        _inboxPendente = null;
        if (identical(inbox, NotificacaoService().inbox)) {
          await carregarAutorizacoesDoUsuarioLogado(force: true);
        }
      }
    } finally {
      _processandoAviso = false;
    }
  }

  @override
  void dispose() {
    ++_cargaDePermissoes;
    _avisos.cancel();
    _inboxPendente = null;
    super.dispose();
  }

  final AuthService _authService;
  final ColaboradorUsuarioApiClient _apiClient;
  final EtiquetaService _etiquetaService;
  final FornecedorUsuarioApiClient _fornecedorApiClient;
  final CompraApiClient _compraApiClient;

  ColaboradorAutorizacoesModel? _autorizacoes;
  bool _loading = false;
  String? _erro;
  Object? _ultimaFalha;
  String? _idUnicoDoUsuarioCarregado;
  String _tipoPerfilUsuario = 'DESCONHECIDO';
  TipoUsuarioEnum? _tipoUsuario;
  bool _ehAdministrador = false;
  bool _ehSuperUsuario = false;
  bool _autorizacoesCarregadasComSucesso = false;
  bool _podeAcessarEtiquetas = false;
  bool _podeFazerDevolucao = false;
  FornecedorAcesso _fornecedorAcesso = FornecedorAcesso.negado;
  CompraAcesso _compraAcesso = CompraAcesso.negado;
  String? _empresaIdCarregada;
  int _consultaPdv = 0;
  int _cargaDePermissoes = 0;

  // Falha fechada: dados antigos ou nao carregados nao concedem acesso.
  ColaboradorAutorizacoesModel get autorizacoes =>
      _autorizacoesCarregadasComSucesso && _autorizacoes != null
          ? _autorizacoes!
          : ColaboradorAutorizacoesModel.negarTudo();

  String? _authorizationSnapshot;

  // Compare the full server policy as well as independently loaded grants.
  Object? get recoveryPolicy => !autorizacoesCarregadasComSucesso || loading ||
      _authorizationSnapshot == null ? null : (
    idUnicoDoUsuarioCarregado, empresaIdCarregada, tipoPerfilUsuario,
    ehAdministrador, ehSuperUsuario, _authorizationSnapshot,
    podeConsultarFornecedores, podeCadastrarFornecedores,
    podeEditarFornecedores, podeInativarFornecedores,
    podeConsultarCompras, podeCriarCompras, podeEditarCompras,
    podeConfirmarCompras, podeCancelarCompras, podeReceberCompras,
    podeAcessarEtiquetas, podeFazerDevolucao,
  );

  bool get loading => _loading;
  String? get erro => _erro;
  Object? get ultimaFalha => _ultimaFalha;
  String? get idUnicoDoUsuarioCarregado => _idUnicoDoUsuarioCarregado;
  String? get empresaIdCarregada => _empresaIdCarregada;
  String get tipoPerfilUsuario => _tipoPerfilUsuario;
  TipoUsuarioEnum? get tipoUsuario => _tipoUsuario;
  String get tipoPerfilUnificado {
    switch (_tipoUsuario) {
      case TipoUsuarioEnum.SUPER:
        return 'SUPER';
      case TipoUsuarioEnum.ADMINISTRADOR:
        return 'ADMIN';
      case TipoUsuarioEnum.COLABORADOR:
        return 'COLABORADOR';
      case TipoUsuarioEnum.CLIENTE:
        return 'CLIENTE';
      case null:
        return _tipoPerfilUsuario;
    }
  }

  bool get ehAdministrador => _ehAdministrador;
  bool get ehSuperUsuario => _ehSuperUsuario;
  bool get podeVerMeuDia => ehAdministrador || ehSuperUsuario;
  // Use the authenticated profile, independent of legacy UI permission defaults.
  bool get podeConsultarPlanoEConsumo => ehAdministrador || ehSuperUsuario;
  bool get ehColaborador => _tipoUsuario == TipoUsuarioEnum.COLABORADOR;
  bool get autorizacoesCarregadasComSucesso =>
      _autorizacoesCarregadasComSucesso;
  bool get podeAcessarEtiquetas => _ehAdministrador || _podeAcessarEtiquetas;
  bool get podeConsultarFornecedores => _ehAdministrador || _fornecedorAcesso.consultar;
  bool get podeCadastrarFornecedores => _ehAdministrador || _fornecedorAcesso.cadastrar;
  bool get podeEditarFornecedores => _ehAdministrador || _fornecedorAcesso.editar;
  bool get podeInativarFornecedores => _ehAdministrador || _fornecedorAcesso.inativar;
  bool get podeConsultarCompras => _ehAdministrador || _compraAcesso.consultar;
  bool get podeCriarCompras => _ehAdministrador || _compraAcesso.criar;
  bool get podeEditarCompras => _ehAdministrador || _compraAcesso.editar;
  bool get podeConfirmarCompras => _ehAdministrador || _compraAcesso.confirmar;
  bool get podeCancelarCompras => _ehAdministrador || _compraAcesso.cancelar;
  bool get podeReceberCompras => _ehAdministrador || _compraAcesso.receber;

  bool get podeConsultarVendas => ehAdministrador || podeVerQuantoVendeu;
  bool _inclui(String restricao, String? autor) => ehAdministrador ||
      !autorizacoes.permissoesAdicionais.contains(restricao) ||
      (autor != null && autor.isNotEmpty && autor == idUnicoDoUsuarioCarregado);

  bool podeEstornarDe(String? operador) =>
      podeEstornarRecebimentos && _inclui('CAIXA_ESTORNAR_PROPRIOS', operador);
  bool podeGerenciarPerdaDe(String? vendedor) =>
      podeGerenciarPerdas && _inclui('VENDAS_PERDAS_PROPRIAS', vendedor);
  bool podeReceberDe(String? vendedor) =>
      podeReceberVendaPdv && _inclui('CAIXA_RECEBER_PROPRIAS', vendedor);
  bool get recebeTodas => podeReceberDe(null);

  bool get podeGerenciarPerdas => ehAdministrador || autorizacoes.permissoesAdicionais.contains('VENDAS_GERENCIAR_PERDAS');
  bool get podeEstornarRecebimentos => ehAdministrador || autorizacoes.permissoesAdicionais.contains('CAIXA_ESTORNAR_RECEBIMENTOS');
  bool get podeAcessarFrenteCaixa => podeRegistrarVendaPdv || podeReceberVendaPdv || podeLancarAssistenciaTecnica || podeAcessarRecebiveisOs;
  bool get podeAcessarRecebiveisOs => podeReceberOs || temAcaoOs('ENTREGAR');
  bool get podeRegistrarVendaPdv => ehAdministrador || podeFazerVenda;
  bool get podeReceberVendaPdv => ehAdministrador || podeReceberNoCaixa;

  bool get podeFazerVenda => autorizacoes.objVendasPode.fazVenda;
  bool get podeFazerDevolucao => _ehAdministrador || _podeFazerDevolucao;
  bool get podeLancarAssistenciaTecnica =>
      ehAdministrador || (podeAcompanharAssistenciaTecnica && autorizacoes.objAssistenciaTecnicaPode.lancaServico);
  bool get podeAcompanharAssistenciaTecnica =>
      ehAdministrador || autorizacoes.permissoesAdicionais.contains('ASSISTENCIA_TECNICA_ACESSAR');
  bool temAcaoOs(String acao) => ehAdministrador ||
      (podeAcompanharAssistenciaTecnica &&
          autorizacoes.permissoesAdicionais.contains('ASSISTENCIA_TECNICA_$acao'));

  bool podeAtualizarOs(String? tecnico) => temAcaoOs('ATUALIZAR_TODAS') ||
      (temAcaoOs('ATUALIZAR') && tecnico != null && tecnico.isNotEmpty &&
          (tecnico == idUnicoDoUsuarioCarregado || tecnico == autorizacoes.idTecnicoDoVinculo));

  bool get podeReceberOs => podeReceberVendaPdv && temAcaoOs('RECEBER');

  bool podeAlterarStatusOs(String? tecnico, String codigo) {
    switch (codigo.trim().toUpperCase()) {
      case 'ENTREGUE':
      case 'DELIVERED':
        return temAcaoOs('ENTREGAR');
      case 'CANCELED':
      case 'CANCELADA':
      case 'CANCELADO':
        return false; // Cancelamento tem confirmação e permissão próprias.
      default:
        return podeAtualizarOs(tecnico);
    }
  }

  bool get podeAcessarClientes => ehAdministrador || podeEditarCliente ||
      autorizacoes.permissoesAdicionais.contains('CLIENTES_REVISAO_SOLICITAR') ||
      autorizacoes.permissoesAdicionais.contains('CLIENTES_REVISAO_APROVAR');
  bool get podeEditarCliente => autorizacoes.objClientesPode.podeEditarCliente;
  bool get podeCadastrarServico => autorizacoes.podeCadastrarServico;
  bool podeCadastrarTipo(String tipo) =>
      tipo == 'SERVICO' ? podeCadastrarServico : podeCadastrarProduto;
  bool get podeCadastrarProduto => autorizacoes.podeCadastrarProduto;
  bool get podeEditarProduto => autorizacoes.objProdutosPode.podeEditarProduto;
  bool get podeVerEstoqueDeProduto =>
      autorizacoes.objProdutosPode.podeVerEstoqueDeProduto;
  bool get podeAcessarCatalogo =>
      podeCadastrarProduto ||
      podeCadastrarServico ||
      podeEditarProduto ||
      podeAcessarEtiquetas;
  bool get podeGerarRelatorio =>
      autorizacoes.objRelatoriosPode.geraRelatorioDeVendas;
  bool get podeReceberNoCaixa =>
      autorizacoes.objLancamentosFinanceirosPode.podeReceberNoCaixa;
  bool get podeVerQuantoVendeu =>
      autorizacoes.objLancamentosFinanceirosPode.podeVerQuantoVendeu;
  bool get podeAcessarAgendaPessoal => ehAdministrador ||
      (autorizacoesCarregadasComSucesso &&
       !autorizacoes.permissoesAdicionais.contains('AGENDA_PESSOAL_DESABILITADA'));

  List<String> get espacosFinanceiros => [
    if (podeAcessarFinanceiro) 'EMPRESA',
    if (podeAcessarAgendaPessoal) 'PESSOAL',
  ];

  List<String> get espacosFinanceirosWeb => espacosFinanceiros;

  bool get podeAcessarFinanceiro =>
      ehAdministrador || autorizacoes.permissoesAdicionais.contains('FINANCEIRO_EMPRESA') ||
      (autorizacoes.objLancamentosFinanceirosPode.podeReceberNoCaixa &&
          !autorizacoes.permissoesAdicionais.contains('CAIXA_RECEBER'));

  Future<void> carregarAutorizacoesDoUsuarioLogado({bool force = false}) async {
    final carga = ++_cargaDePermissoes;
    final String? idUnicoDoUsuario = await _authService.getUserId();
    String? empresaAtual;
    try {
      empresaAtual = await _authService.getEmpresaId();
    } catch (_) {
      // Sem contexto de comercio, acesso a fornecedores falha fechado.
      empresaAtual = null;
    }
    final String tipoPerfilUsuario = await _authService.getUserProfileType();
    final bool perfilSuperUsuario = await _authService.hasRealmRole(
      'SUPER_USER',
    );
    if (carga != _cargaDePermissoes) return;
    if (idUnicoDoUsuario == null || idUnicoDoUsuario.trim().isEmpty) {
      _atualizarPerfilDeAcesso(tipoPerfilUsuario: tipoPerfilUsuario,
          ehAdministrador: false, ehSuperUsuario: perfilSuperUsuario);
      _autorizacoes = ColaboradorAutorizacoesModel.negarTudo();
      _loading = false;
      _idUnicoDoUsuarioCarregado = null;
      _erro = null;
      _ultimaFalha = null;
      _podeAcessarEtiquetas = false;
      _podeFazerDevolucao = false;
      _autorizacoesCarregadasComSucesso = false;
      _fornecedorAcesso = FornecedorAcesso.negado;
      _compraAcesso = CompraAcesso.negado;
      _empresaIdCarregada = empresaAtual;
      notifyListeners();
      return;
    }

    if (!_loading && !force &&
        _idUnicoDoUsuarioCarregado == idUnicoDoUsuario &&
        _empresaIdCarregada == empresaAtual &&
        _autorizacoes != null) {
      return;
    }

    _atualizarPerfilDeAcesso(tipoPerfilUsuario: tipoPerfilUsuario,
        ehAdministrador: false, ehSuperUsuario: perfilSuperUsuario);
    _fornecedorAcesso = FornecedorAcesso.negado;
    _compraAcesso = CompraAcesso.negado;
    _podeFazerDevolucao = false;
    _podeAcessarEtiquetas = false;
    ++_consultaPdv;
    _loading = true;
    _erro = null;
    _ultimaFalha = null;
    _autorizacoesCarregadasComSucesso = false;
    _autorizacoes = null;
    notifyListeners();

    try {
      final autorizacoesJson = await _apiClient.buscarAutorizacoes(idUnicoDoUsuario);
      if (carga != _cargaDePermissoes) return;
      final ColaboradorAutorizacoesModel carregadas =
          ColaboradorAutorizacoesModel.fromJson(autorizacoesJson);

      final papelNoComercio = autorizacoesJson['administradorDaEmpresa'];
      final bool ehAdministrador = papelNoComercio == true;
      _atualizarPerfilDeAcesso(
        tipoPerfilUsuario: ehAdministrador ? 'ADMIN'
            : tipoPerfilUsuario == 'CLIENTE' ? 'CLIENTE' : 'COLABORADOR',
        ehAdministrador: ehAdministrador,
        ehSuperUsuario: perfilSuperUsuario,
      );
      _autorizacoes =
          _ehAdministrador
              ? ColaboradorAutorizacoesModel.permitirTudo()
              : carregadas;
      _idUnicoDoUsuarioCarregado = idUnicoDoUsuario;
      _empresaIdCarregada = empresaAtual;
      if (_ehAdministrador) {
        _fornecedorAcesso = const FornecedorAcesso(
          consultar: true, cadastrar: true, editar: true, inativar: true);
        _compraAcesso = const CompraAcesso(
          consultar: true, criar: true, editar: true,
          confirmar: true, cancelar: true, receber: true);
      } else {
        Future<T> grantedOrDenied<T>(Future<T> Function() read, T denied) async {
          try {
            return await read().timeout(const Duration(seconds: 4));
          } catch (_) {
            return denied;
          }
        }

        final (fornecedor, compras, etiquetas) = await (
          grantedOrDenied(() => _fornecedorApiClient.consultarAcesso(), FornecedorAcesso.negado),
          grantedOrDenied(() => _compraApiClient.consultarAcesso(), CompraAcesso.negado),
          kIsWeb ? grantedOrDenied(() => _etiquetaService.buscarAcesso(), false) : Future.value(false),
        ).wait;
        if (carga != _cargaDePermissoes) return;
        _fornecedorAcesso = fornecedor;
        _compraAcesso = compras;
        _podeAcessarEtiquetas = etiquetas;
      }
      if (_ehAdministrador) _podeAcessarEtiquetas = kIsWeb;
      _podeFazerDevolucao = _ehAdministrador || carregadas.podeFazerDevolucao;
      _authorizationSnapshot = jsonEncode(autorizacoesJson);
      _autorizacoesCarregadasComSucesso = true;
    } catch (e) {
      if (carga != _cargaDePermissoes) return;
      _erro = e.toString();
      _ultimaFalha = e;
      _autorizacoesCarregadasComSucesso = false;
      _autorizacoes = null;
      _podeAcessarEtiquetas = kIsWeb && _ehAdministrador;
      _podeFazerDevolucao = _ehAdministrador;
      _fornecedorAcesso = FornecedorAcesso.negado;
      _compraAcesso = CompraAcesso.negado;
    } finally {
      if (carga == _cargaDePermissoes) {
        _loading = false;
        notifyListeners();
        if (_inboxPendente != null) unawaited(_recarregarPorAviso());
      }
    }
  }

  Future<bool> atualizarAutorizacoesDoPdv() async {
    final usuario = _idUnicoDoUsuarioCarregado;
    final empresa = _empresaIdCarregada;
    if (usuario == null || empresa == null || _loading) return false;
    final consulta = ++_consultaPdv;
    try {
      final dados = await _apiClient.buscarAutorizacoes(usuario);
      final empresaAtual = await _authService.getEmpresaId();
      final usuarioAtual = await _authService.getUserId();
      if (consulta != _consultaPdv ||
          _loading ||
          usuario != _idUnicoDoUsuarioCarregado ||
          usuario != usuarioAtual ||
          empresa != _empresaIdCarregada ||
          empresa != empresaAtual) {
        return false;
      }
      if (dados.isEmpty) {
        return _ehAdministrador && _autorizacoesCarregadasComSucesso;
      }
      final admin = dados['administradorDaEmpresa'];
      if (!_autorizacoesCarregadasComSucesso ||
          (admin is bool && admin != _ehAdministrador)) {
        await carregarAutorizacoesDoUsuarioLogado(force: true);
        return _autorizacoesCarregadasComSucesso;
      }
      _autorizacoes = _ehAdministrador
          ? ColaboradorAutorizacoesModel.permitirTudo()
          : ColaboradorAutorizacoesModel.fromJson(dados);
      _podeFazerDevolucao = _ehAdministrador || autorizacoes.podeFazerDevolucao;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void limpar() {
    ++_cargaDePermissoes;
    ++_consultaPdv;
    _autorizacoes = null;
    _loading = false;
    _erro = null;
    _ultimaFalha = null;
    _idUnicoDoUsuarioCarregado = null;
    _tipoPerfilUsuario = 'DESCONHECIDO';
    _tipoUsuario = null;
    _ehAdministrador = false;
    _ehSuperUsuario = false;
    _autorizacoesCarregadasComSucesso = false;
    _podeAcessarEtiquetas = false;
    _podeFazerDevolucao = false;
    _fornecedorAcesso = FornecedorAcesso.negado;
    _compraAcesso = CompraAcesso.negado;
    _empresaIdCarregada = null;
    notifyListeners();
  }

  void _atualizarPerfilDeAcesso({
    required String tipoPerfilUsuario,
    required bool ehAdministrador,
    required bool ehSuperUsuario,
  }) {
    _tipoPerfilUsuario = tipoPerfilUsuario;
    _ehAdministrador = ehAdministrador;
    _ehSuperUsuario = ehSuperUsuario;
    _tipoUsuario = _resolverTipoUsuario(
      tipoPerfilUsuario: tipoPerfilUsuario,
      ehAdministrador: ehAdministrador,
      ehSuperUsuario: ehSuperUsuario,
    );
  }

  TipoUsuarioEnum? _resolverTipoUsuario({
    required String tipoPerfilUsuario,
    required bool ehAdministrador,
    required bool ehSuperUsuario,
  }) {
    if (ehSuperUsuario) {
      return TipoUsuarioEnum.SUPER;
    }
    if (ehAdministrador) {
      return TipoUsuarioEnum.ADMINISTRADOR;
    }
    if (tipoPerfilUsuario == 'COLABORADOR') {
      return TipoUsuarioEnum.COLABORADOR;
    }
    if (tipoPerfilUsuario == 'CLIENTE') {
      return TipoUsuarioEnum.CLIENTE;
    }
    return null;
  }
}
