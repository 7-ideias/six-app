import '../../../core/services/alteracoes_pessoas.dart';
import 'dart:convert';
import '../../../core/services/auth_service.dart';
import '../../../core/services/recent_request.dart';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/colaborador_convite_model.dart';
import '../../../data/models/usuario_model.dart';
import '../../../data/services/usuario/usuario_api_client.dart';
import '../../../providers/usuario_provider.dart';

class UsuarioService {
  static final UsuarioService _instance = UsuarioService._internal();
  factory UsuarioService() => _instance;
  UsuarioService._internal();

  final UsuarioApiClient _apiClient = HttpUsuarioApiClient();
  static const String _preferenciasCacheKey =
      'sixapp.preferenciasIndividuaisDoUsuario';

  final _memberships = RecentRequest<(int, String), List<EmpresaVinculoWebModel>>(
    const Duration(seconds: 30),
  );
  final _profile = RecentRequest<(int, String, String), String?>(
    const Duration(seconds: 30),
  );

  Future<String?> buscarDadosDoUsuario_atualizaProviders({bool reuse = false}) async {
    final revision = AuthService.sessionRevision;
    final user = await AuthService().getUserId();
    final company = await AuthService().getEmpresaId();
    if (user == null || company == null) return _loadProfile(revision);
    return _profile.run((revision, user, company), () => _loadProfile(revision),
        force: !reuse || UsuarioProvider().usuario == null);
  }

  Future<String?> _loadProfile(int revision) async {
    try {
      final UsuarioModel usuario = await _apiClient.buscarDadosPessoais();
      if (revision != AuthService.sessionRevision) throw StateError('Session changed');
      UsuarioProvider().setUsuario(usuario);
      await salvarPreferenciasIndividuaisNoCache(
        usuario.preferenciasIndividuaisDoUsuario,
      );
      return usuario.preferenciasIndividuaisDoUsuario.idiomaDePreferencia;
    } catch (e) {
      debugPrint('Erro na requisição de dados do usuário: $e');
      rethrow;
    }
  }

  Future<PreferenciasIndividuaisDoUsuarioModel?>
  carregarPreferenciasIndividuaisDoCache() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_preferenciasCacheKey);
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      final dynamic decoded = jsonDecode(raw);
      return PreferenciasIndividuaisDoUsuarioModel.fromJson(decoded);
    } catch (error, stackTrace) {
      debugPrint(
        'Erro ao carregar cache de preferencias individuais: $error\n$stackTrace',
      );
      return null;
    }
  }

  Future<void> salvarPreferenciasIndividuaisNoCache(
    PreferenciasIndividuaisDoUsuarioModel preferencias,
  ) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _preferenciasCacheKey,
        jsonEncode(preferencias.toJson()),
      );
    } catch (error, stackTrace) {
      debugPrint(
        'Erro ao salvar cache de preferencias individuais: $error\n$stackTrace',
      );
    }
  }

  Future<void> atualizarPreferenciasIndividuais({
    String? idiomaDePreferencia,
    String? modoDeExibicaoProdutos,
    String? modoDeExibicaoServicos,
    String? modoDeExibicaoProdutosWeb,
    String? modoDeExibicaoProdutosMobile,
    String? modoDeExibicaoServicosWeb,
    String? modoDeExibicaoServicosMobile,
    bool? ocultarValoresFinanceirosWeb,
    String? agendaFinanceiraPeriodoWeb,
    String? agendaFinanceiraTipoWeb,
    String? agendaFinanceiraStatusWeb,
    List<String>? agendaFinanceiraTipoDePagamentoWeb,
    Map<String, dynamic>? agendaFinanceiraFiltrosWeb,
    Map<String, dynamic>? agendaFinanceiraFiltrosMobile,
    Map<String, dynamic>? estoqueFiltrosWeb,
    Map<String, dynamic>? estoqueFiltrosMobile,
    Map<String, dynamic>? catalogoReservasFiltrosWeb,
    Map<String, dynamic>? consultaVendasFiltrosWeb,
    Map<String, dynamic>? consultaVendasFiltrosMobile,
    Map<String, dynamic>? vendasNaoLiquidadasFiltrosMobile,
    Map<String, dynamic>? atendimentosCriadosFiltrosWeb,
    Map<String, dynamic>? atendimentosCriadosFiltrosMobile,
    Map<String, dynamic>? servicosEmAndamentoFiltrosMobile,
    Map<String, dynamic>? desempenhoInicioFiltrosWeb,
    Map<String, dynamic>? desempenhoInicioFiltrosMobile,
    List<String>? ordemCardsCatalogoMobile,
    List<String>? ordemCardsPessoasMobile,
    List<String>? ordemCardsGestaoMobile,
    List<String>? ordemCardsAtendimentoMobile,
    List<String>? ordemCardsVendasMobile,
    List<String>? ordemCardsServicosMobile,
    List<String>? ordemCardsReceberMobile,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};
    if (idiomaDePreferencia != null) {
      body['idiomaDePreferencia'] = idiomaDePreferencia;
    }
    if (modoDeExibicaoProdutos != null) {
      final String campo = kIsWeb
          ? 'modoDeExibicaoProdutosWeb'
          : 'modoDeExibicaoProdutosMobile';
      body[campo] = modoDeExibicaoProdutos;
    }
    if (modoDeExibicaoServicos != null) {
      final String campo = kIsWeb
          ? 'modoDeExibicaoServicosWeb'
          : 'modoDeExibicaoServicosMobile';
      body[campo] = modoDeExibicaoServicos;
    }
    if (modoDeExibicaoProdutosWeb != null) {
      body['modoDeExibicaoProdutosWeb'] = modoDeExibicaoProdutosWeb;
    }
    if (modoDeExibicaoProdutosMobile != null) {
      body['modoDeExibicaoProdutosMobile'] = modoDeExibicaoProdutosMobile;
    }
    if (modoDeExibicaoServicosWeb != null) {
      body['modoDeExibicaoServicosWeb'] = modoDeExibicaoServicosWeb;
    }
    if (modoDeExibicaoServicosMobile != null) {
      body['modoDeExibicaoServicosMobile'] = modoDeExibicaoServicosMobile;
    }
    if (ocultarValoresFinanceirosWeb != null) {
      body['ocultarValoresFinanceirosWeb'] = ocultarValoresFinanceirosWeb;
    }
    if (agendaFinanceiraPeriodoWeb != null) {
      body['agendaFinanceiraPeriodoWeb'] = agendaFinanceiraPeriodoWeb;
    }
    if (agendaFinanceiraTipoWeb != null) {
      body['agendaFinanceiraTipoWeb'] = agendaFinanceiraTipoWeb;
    }
    if (agendaFinanceiraStatusWeb != null) {
      body['agendaFinanceiraStatusWeb'] = agendaFinanceiraStatusWeb;
    }
    if (agendaFinanceiraTipoDePagamentoWeb != null) {
      body['agendaFinanceiraTipoDePagamentoWeb'] =
          agendaFinanceiraTipoDePagamentoWeb;
    }
    if (agendaFinanceiraFiltrosWeb != null) {
      body['agendaFinanceiraFiltrosWeb'] = agendaFinanceiraFiltrosWeb;
    }
    if (agendaFinanceiraFiltrosMobile != null) {
      body['agendaFinanceiraFiltrosMobile'] = agendaFinanceiraFiltrosMobile;
    }
    if (estoqueFiltrosWeb != null) {
      body['estoqueFiltrosWeb'] = estoqueFiltrosWeb;
    }
    if (estoqueFiltrosMobile != null) {
      body['estoqueFiltrosMobile'] = estoqueFiltrosMobile;
    }
    if (catalogoReservasFiltrosWeb != null) {
      body['catalogoReservasFiltrosWeb'] = catalogoReservasFiltrosWeb;
    }
    if (consultaVendasFiltrosWeb != null) {
      body['consultaVendasFiltrosWeb'] = consultaVendasFiltrosWeb;
    }
    if (consultaVendasFiltrosMobile != null) {
      body['consultaVendasFiltrosMobile'] = consultaVendasFiltrosMobile;
    }
    if (vendasNaoLiquidadasFiltrosMobile != null) {
      body['vendasNaoLiquidadasFiltrosMobile'] =
          vendasNaoLiquidadasFiltrosMobile;
    }
    if (atendimentosCriadosFiltrosWeb != null) {
      body['atendimentosCriadosFiltrosWeb'] = atendimentosCriadosFiltrosWeb;
    }
    if (atendimentosCriadosFiltrosMobile != null) {
      body['atendimentosCriadosFiltrosMobile'] =
          atendimentosCriadosFiltrosMobile;
    }
    if (servicosEmAndamentoFiltrosMobile != null) {
      body['servicosEmAndamentoFiltrosMobile'] =
          servicosEmAndamentoFiltrosMobile;
    }
    if (desempenhoInicioFiltrosWeb != null) {
      body['desempenhoInicioFiltrosWeb'] = desempenhoInicioFiltrosWeb;
    }
    if (desempenhoInicioFiltrosMobile != null) {
      body['desempenhoInicioFiltrosMobile'] = desempenhoInicioFiltrosMobile;
    }
    if (ordemCardsCatalogoMobile != null) body['ordemCardsCatalogoMobile'] = ordemCardsCatalogoMobile;
    if (ordemCardsPessoasMobile != null) body['ordemCardsPessoasMobile'] = ordemCardsPessoasMobile;
    if (ordemCardsGestaoMobile != null) {
      body['ordemCardsGestaoMobile'] = ordemCardsGestaoMobile;
    }
    if (ordemCardsAtendimentoMobile != null) {
      body['ordemCardsAtendimentoMobile'] = ordemCardsAtendimentoMobile;
    }
    if (ordemCardsVendasMobile != null) {
      body['ordemCardsVendasMobile'] = ordemCardsVendasMobile;
    }
    if (ordemCardsServicosMobile != null) {
      body['ordemCardsServicosMobile'] = ordemCardsServicosMobile;
    }
    if (ordemCardsReceberMobile != null) {
      body['ordemCardsReceberMobile'] = ordemCardsReceberMobile;
    }

    if (body.isEmpty) {
      return;
    }

    await _sincronizarPreferenciasLocais(body);
    await _apiClient.atualizarPreferenciasIndividuais(body);
  }

  Future<void> salvarCardDataVenda(bool exibir, String empresa) async {
    final revision = AuthService.sessionRevision;
    if (await AuthService().getEmpresaId() != empresa || revision != AuthService.sessionRevision) {
      throw StateError('sessao');
    }
    await _apiClient.atualizarPreferenciasIndividuais({'exibirCardDataVenda': exibir});
    if (revision != AuthService.sessionRevision) throw StateError('sessao');
    await sincronizarCardDataVenda(exibir);
  }

  Future<void> sincronizarCardDataVenda(bool exibir) async {
    final atual = UsuarioProvider().usuario;
    if (atual == null || atual.preferenciasIndividuaisDoUsuario.exibirCardDataVenda == exibir) return;
    final preferencias = atual.preferenciasIndividuaisDoUsuario.copyWith(exibirCardDataVenda: exibir);
    UsuarioProvider().setUsuario(atual.copyWith(preferenciasIndividuaisDoUsuario: preferencias));
    await salvarPreferenciasIndividuaisNoCache(preferencias);
  }

  Future<void> salvarModoTema(String email, String modo) async {
    final provider = UsuarioProvider();
    if (provider.usuario?.email != email) return;
    await _apiClient.atualizarPreferenciasIndividuais({'modoTema': modo});
    final atual = provider.usuario;
    if (atual == null || atual.email != email) return;
    final preferencias = atual.preferenciasIndividuaisDoUsuario.copyWith(modoTema: modo);
    provider.setUsuario(atual.copyWith(preferenciasIndividuaisDoUsuario: preferencias));
    await salvarPreferenciasIndividuaisNoCache(preferencias);
  }

  Future<void> atualizarDadosDoUsuario(UsuarioModel usuario) async {
    try {
      final anterior = UsuarioProvider().usuario;
      final revisao = AuthService.sessionRevision;
      final UsuarioModel? usuarioAtualizado = await _apiClient
          .atualizarDadosPessoais(usuario);
      final UsuarioModel usuarioSincronizado = usuarioAtualizado ?? usuario;
      if (revisao != AuthService.sessionRevision) return;
      UsuarioProvider().setUsuario(usuarioSincronizado);
      if (anterior?.nome != usuarioSincronizado.nome ||
          anterior?.sobrenome != usuarioSincronizado.sobrenome ||
          anterior?.nomeDeGuerra != usuarioSincronizado.nomeDeGuerra) {
        final empresa = await AuthService().getEmpresaId();
        if (revisao == AuthService.sessionRevision) {
          AlteracoesPessoas.informar(empresa, CadastroAlterado.colaborador);
        }
      }
      await salvarPreferenciasIndividuaisNoCache(
        usuarioSincronizado.preferenciasIndividuaisDoUsuario,
      );
    } catch (e) {
      debugPrint('Erro na atualização de dados do usuário: $e');
      rethrow;
    }
  }

  Future<List<EmpresaVinculoWebModel>> listarEmpresasVinculadas({
    bool incluirLogos = false,
    bool force = false,
  }) async {
    final revision = AuthService.sessionRevision;
    final user = await AuthService().getUserId();
    if (!incluirLogos || user == null || user.isEmpty) {
      return _apiClient.listarEmpresasVinculadas(incluirLogos: incluirLogos);
    }
    final result = await _memberships.run((revision, user),
        () => _apiClient.listarEmpresasVinculadas(incluirLogos: true)
            .timeout(const Duration(seconds: 10)), force: force);
    if (revision != AuthService.sessionRevision) throw StateError('Session changed');
    return result;
  }

  Future<void> atualizarFotoDoUsuario(String foto) async {
    UsuarioModel? usuarioAtual = UsuarioProvider().usuario;
    usuarioAtual ??= await _apiClient.buscarDadosPessoais();

    final UsuarioModel atualizado = usuarioAtual.copyWith(
      foto: foto,
      enviarPreferenciasIndividuaisDoUsuario: false,
    );
    final UsuarioModel? usuarioAtualizado = await _apiClient
        .atualizarDadosPessoais(atualizado);

    final UsuarioModel usuarioSincronizado = usuarioAtualizado ?? atualizado;
    UsuarioProvider().setUsuario(usuarioSincronizado);
    await salvarPreferenciasIndividuaisNoCache(
      usuarioSincronizado.preferenciasIndividuaisDoUsuario,
    );
  }

  Future<void> _sincronizarPreferenciasLocais(
    Map<String, dynamic> atualizacaoParcial,
  ) async {
    UsuarioModel? usuarioAtual = UsuarioProvider().usuario;
    final PreferenciasIndividuaisDoUsuarioModel? preferenciasCache =
        await carregarPreferenciasIndividuaisDoCache();
    final PreferenciasIndividuaisDoUsuarioModel preferenciasAtuais =
        usuarioAtual?.preferenciasIndividuaisDoUsuario ??
        preferenciasCache ??
        PreferenciasIndividuaisDoUsuarioModel.padrao();

    final Map<String, dynamic> preferenciasMescladas = <String, dynamic>{
      ...preferenciasAtuais.toJson(),
      ...atualizacaoParcial,
    };
    final PreferenciasIndividuaisDoUsuarioModel preferenciasAtualizadas =
        PreferenciasIndividuaisDoUsuarioModel.fromJson(preferenciasMescladas);

    await salvarPreferenciasIndividuaisNoCache(preferenciasAtualizadas);

    if (usuarioAtual == null) {
      return;
    }

    UsuarioProvider().setUsuario(
      usuarioAtual.copyWith(
        preferenciasIndividuaisDoUsuario: preferenciasAtualizadas,
        enviarPreferenciasIndividuaisDoUsuario: true,
      ),
    );
  }
}
