import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/services/auth_service.dart';
import '../core/services/websocket_service.dart';
import '../data/models/chat_suporte_models.dart';
import '../data/services/chat_suporte/chat_suporte_api_client.dart';

enum ChatSuporteFiltro { todas, aguardando, minhas, emCurso, encerradas }

class ChatSuporteProvider extends ChangeNotifier {
  static const Duration _intervaloSincronizacaoDeSeguranca = Duration(
    seconds: 5,
  );

  ChatSuporteProvider({
    required bool ehSuper,
    this.abrirCentral = false,
    this.assumirInicial = false,
    this.idConversaInicial,
    this.idEmpresaInicial,
    ChatSuporteApiClient? apiClient,
    AuthService? authService,
  }) : _modoAtendente = ehSuper,
       _apiClient = apiClient ?? ChatSuporteApiClient(),
       _authService = authService ?? AuthService();

  final bool assumirInicial;
  bool _tentouAssumir = false;
  bool _modoAtendente;
  bool get ehSuper => _modoAtendente;
  final bool abrirCentral;
  bool podeAbrirCentral = false;
  final String? idConversaInicial;
  final String? idEmpresaInicial;
  final ChatSuporteApiClient _apiClient;
  final AuthService _authService;

  final Map<String, Future<Uint8List>> _arquivos =
      <String, Future<Uint8List>>{};
  StreamSubscription<Map<String, dynamic>>? _eventSubscription;
  Timer? _refreshDebounce;
  Timer? _syncFallbackTimer;

  List<ChatSuporteConversaModel> _conversas =
      const <ChatSuporteConversaModel>[];
  List<ChatSuporteMensagemModel> _mensagens =
      const <ChatSuporteMensagemModel>[];
  ChatSuporteConversaModel? _conversaSelecionada;
  ChatSuporteFiltro _filtro = ChatSuporteFiltro.todas;
  DateTime? _proximoAntesDe;
  bool _possuiMais = false;
  bool _carregando = true;
  bool _carregandoMensagens = false;
  bool _carregandoAnteriores = false;
  bool _enviando = false;
  bool _executandoAcao = false;
  bool _atualizando = false;
  bool _disposed = false;
  String? _erro;
  String? _idUsuarioAtual;

  Map<String, dynamic> central = {}, detalhe = {};
  String? get usuario => _idUsuarioAtual;
  bool get gestor => central['gestor'] == true;
  List<int> get minutos =>
      (central['minutos'] as List?)?.cast<int>() ?? const [5, 10, 15, 30, 60];
  List<Map<String, dynamic>> get equipe =>
      (central['equipe'] as List?)?.cast<Map<String, dynamic>>() ?? [];
  String nome(String? id) =>
      equipe.where((e) => e['id'] == id).firstOrNull?['nome'] ?? '—';
  String get language => _apiClient.idioma ?? "pt";
  void idioma(String valor, [String? pais, String? zona]) {
    _apiClient.zona = zona;
    _apiClient.idioma = valor;
    _apiClient.pais = pais;
  }

  Future<void> refreshTeam() async {
    central = await _apiClient.equipe();
    if (!_disposed) notifyListeners();
  }

  Future<void> configurar(Map<String, dynamic> dados) async {
    central = await _apiClient.equipe(dados);
    if (!_disposed) notifyListeners();
  }

  Future<List<Map<String, dynamic>>> painel(int dias, String? id) =>
      _apiClient.painel(dias, id);
  Future<bool> transferir(String? id, String nota) {
    final c = _conversaSelecionada;
    if (c == null) return Future.value(false);
    return _executarAcao((_) => _apiClient.transferir(c, id, nota));
  }

  int get atrasados =>
      _conversas
          .where(
            (c) =>
                c.esperaDesde != null &&
                c.minutos(DateTime.now()) >= minutos[2],
          )
          .length;
  String busca = '';
  void pesquisar(String valor) {
    busca = valor.trim().toLowerCase();
    notifyListeners();
  }

  bool _inclui(ChatSuporteConversaModel c, ChatSuporteFiltro f) => switch (f) {
    ChatSuporteFiltro.todas => true,
    ChatSuporteFiltro.aguardando =>
      c.status == ChatSuporteStatus.aguardandoSuporte,
    ChatSuporteFiltro.minhas =>
      c.status == ChatSuporteStatus.emAtendimento &&
          c.idSuperResponsavel == usuario,
    ChatSuporteFiltro.emCurso => c.status == ChatSuporteStatus.emAtendimento,
    ChatSuporteFiltro.encerradas => c.status == ChatSuporteStatus.encerrada,
  };
  int total(ChatSuporteFiltro f) =>
      _conversas.where((c) => _inclui(c, f)).length;
  List<ChatSuporteConversaModel> get todas => _conversas;
  List<ChatSuporteConversaModel> get conversas =>
      _conversas
          .where(
            (c) =>
                _inclui(c, _filtro) &&
                '${c.nomeEmpresa} ${c.nomeSolicitante}'.toLowerCase().contains(
                  busca,
                ),
          )
          .toList()
        ..sort(prioridade);
  static int prioridade(
    ChatSuporteConversaModel a,
    ChatSuporteConversaModel b,
  ) {
    final x = a.esperaDesde, y = b.esperaDesde;
    if (x != null && y != null) return x.compareTo(y);
    if (x != null) return -1;
    if (y != null) return 1;
    return b.atualizadaEm.compareTo(a.atualizadaEm);
  }

  DateTime? _ultimoDetalhe;
  Future<void> atualizarDetalhe(
    ChatSuporteConversaModel c, {
    bool force = false,
  }) async {
    if (!force &&
        _ultimoDetalhe != null &&
        DateTime.now().difference(_ultimoDetalhe!).inSeconds < 60) {
      return;
    }
    _ultimoDetalhe = DateTime.now();
    try {
      final dados = await _apiClient.detalhe(c, ehSuper);
      if (!_disposed &&
          _conversaSelecionada?.id == c.id &&
          _conversaSelecionada?.idSuperResponsavel == c.idSuperResponsavel) {
        detalhe = dados;
        notifyListeners();
      }
    } catch (_) {
      /* Optional during a rolling deployment. */
    }
  }

  List<ChatSuporteMensagemModel> get mensagens => _mensagens;
  ChatSuporteConversaModel? get conversaSelecionada => _conversaSelecionada;
  ChatSuporteFiltro get filtro => _filtro;
  bool get possuiMais => _possuiMais;
  bool get carregando => _carregando;
  bool get carregandoMensagens => _carregandoMensagens;
  bool get carregandoAnteriores => _carregandoAnteriores;
  bool get enviando => _enviando;
  bool get executandoAcao => _executandoAcao;
  String? get erro => _erro;
  bool get conversaAtribuidaAMim {
    final ChatSuporteConversaModel? conversa = _conversaSelecionada;
    return conversa != null &&
        conversa.idSuperResponsavel != null &&
        conversa.idSuperResponsavel == _idUsuarioAtual;
  }

  Future<void> initialize() async {
    _eventSubscription ??= stompMessages.listen(_onRealtimeEvent);
    unawaited(_garantirConexaoTempoReal());
    _idUsuarioAtual = await _authService.getUserId();
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      if (!ehSuper) {
        try {
          podeAbrirCentral = await _apiClient.podeAtender();
        } catch (_) {
          // Permite usar a conversa pessoal durante uma atualização do backend.
        }
        _modoAtendente = abrirCentral && podeAbrirCentral;
      }
      if (ehSuper) {
        if (idConversaInicial?.trim().isNotEmpty != true) {
          await _carregarConversas();
        }
        final String idInicial = idConversaInicial?.trim() ?? '';
        if (idInicial.isNotEmpty) {
          final ChatSuporteConversaModel conversa = await _apiClient
              .buscarConversa(idInicial);
          await selecionarConversa(conversa);
          unawaited(_filaAposAbertura());
        }
      } else {
        final String idInicial = idConversaInicial?.trim() ?? '';
        final ChatSuporteConversaModel conversa =
            idInicial.isEmpty
                ? await _apiClient.buscarMinhaConversa()
                : await _apiClient.buscarConversa(
                  idInicial,
                  idUnicoDaEmpresa: idEmpresaInicial,
                );
        if (podeAbrirCentral && conversa.idSolicitante != _idUsuarioAtual) {
          _modoAtendente = true;
          await _carregarConversas();
        }
        await selecionarConversa(conversa);
      }
      if (ehSuper &&
          assumirInicial &&
          !_tentouAssumir &&
          _conversaSelecionada?.id == idConversaInicial &&
          _conversaSelecionada?.status == ChatSuporteStatus.aguardandoSuporte) {
        _tentouAssumir = true;
        await assumir();
      }
    } on ChatSuporteApiException catch (exception) {
      _erro = exception.codigo;
    } catch (_) {
      _erro = 'CHAT_SUPORTE_ERRO_INESPERADO';
    } finally {
      _carregando = false;
      _iniciarSincronizacaoDeSeguranca();
      notifyListeners();
    }
  }

  Future<void> _filaAposAbertura() async {
    try {
      await _carregarConversas();
      if (!_disposed) notifyListeners();
    } catch (_) {
      /* Next scheduled sync retries. */
    }
  }

  Future<void> atualizar() async {
    if (_disposed ||
        _atualizando ||
        _carregando ||
        _carregandoAnteriores ||
        _enviando ||
        _executandoAcao) {
      return;
    }
    _atualizando = true;
    _erro = null;
    try {
      if (ehSuper) {
        await _carregarConversas();
      }
      final ChatSuporteConversaModel? selecionada = _conversaSelecionada;
      if (selecionada != null) {
        final ChatSuporteConversaModel conversa = await _apiClient
            .buscarConversa(
              selecionada.id,
              idUnicoDaEmpresa: selecionada.idUnicoDaEmpresa,
            );
        _substituirConversa(conversa);
        await _carregarMensagens(conversa, mesclar: true);
        if (_possuiMensagensNaoLidas(conversa)) {
          await _marcarComoLida(conversa);
        }
      }
    } on ChatSuporteApiException catch (exception) {
      if (ehSuper && exception.statusCode == 403 && podeAbrirCentral) {
        _conversas = [];
        _mensagens = [];
        _arquivos.clear();
        _conversaSelecionada = null;
        central = {};
        detalhe = {};
        _modoAtendente = false;
        podeAbrirCentral = false;
        try {
          await selecionarConversa(await _apiClient.buscarMinhaConversa());
        } on ChatSuporteApiException catch (erro) {
          _erro = erro.codigo;
        } catch (_) {
          _erro = 'CHAT_SUPORTE_ERRO_INESPERADO';
        }
        return;
      }
      _erro = exception.codigo;
    } catch (_) {
      _erro = 'CHAT_SUPORTE_ERRO_INESPERADO';
    } finally {
      _atualizando = false;
      notifyListeners();
    }
  }

  Future<void> selecionarConversa(ChatSuporteConversaModel conversa) async {
    final mudou =
        _conversaSelecionada?.id != conversa.id ||
        _conversaSelecionada?.idSuperResponsavel != conversa.idSuperResponsavel;
    _conversaSelecionada = conversa;
    if (mudou) detalhe = {};
    unawaited(atualizarDetalhe(conversa, force: mudou));
    _mensagens = const <ChatSuporteMensagemModel>[];
    _proximoAntesDe = null;
    _possuiMais = false;
    _erro = null;
    notifyListeners();
    await _carregarMensagens(conversa);
    await _marcarComoLida(conversa);
  }

  Future<void> limparSelecao() async {
    if (!ehSuper) return;
    _conversaSelecionada = null;
    _mensagens = const <ChatSuporteMensagemModel>[];
    _proximoAntesDe = null;
    _possuiMais = false;
    notifyListeners();
  }

  Future<void> alterarFiltro(ChatSuporteFiltro filtro) async {
    if (_filtro == filtro) return;
    _filtro = filtro;
    notifyListeners();
  }

  final _textosApagados = <String>{};

  bool textoApagado(ChatSuporteMensagemModel mensagem) =>
      mensagem.texto == null || _textosApagados.contains(mensagem.id);

  bool podeApagarTexto(ChatSuporteMensagemModel mensagem) =>
      mensagem.idRemetente == _idUsuarioAtual && !textoApagado(mensagem);

  Future<void> avaliar(
    ChatSuporteConversaModel conversa,
    int nota, [
    String comentario = "",
  ]) async {
    if (_executandoAcao ||
        ehSuper ||
        conversa.avaliacaoId == null ||
        conversa.notaAtendimento != null) {
      return;
    }
    _executandoAcao = true;
    notifyListeners();
    try {
      final atualizada = await _apiClient.avaliar(conversa, nota, comentario);
      if (_conversaSelecionada?.id == conversa.id) {
        _substituirConversa(atualizada);
      }
    } catch (_) {
      _erro = 'CHAT_SUPORTE_ERRO_INESPERADO';
    } finally {
      _executandoAcao = false;
      notifyListeners();
    }
  }

  Future<void> apagarTexto(ChatSuporteMensagemModel mensagem) async {
    final conversa = _conversaSelecionada;
    if (conversa?.id != mensagem.idConversa || !podeApagarTexto(mensagem)) {
      return;
    }
    await _apiClient.apagarTexto(mensagem, conversa!.idUnicoDaEmpresa);
    _textosApagados.add(mensagem.id);
    notifyListeners();
  }

  Future<bool> enviarMensagem({
    required String texto,
    List<ChatSuporteImagemUpload> imagens = const <ChatSuporteImagemUpload>[],
  }) async {
    final ChatSuporteConversaModel? conversa = _conversaSelecionada;
    if (conversa == null || _enviando) return false;
    _enviando = true;
    _erro = null;
    notifyListeners();
    try {
      final ChatSuporteEnvioMensagemModel response = await _apiClient
          .enviarMensagem(
            idConversa: conversa.id,
            idUnicoDaEmpresa: conversa.idUnicoDaEmpresa,
            texto: texto,
            imagens: imagens,
          );
      _substituirConversa(response.conversa);
      _mergeMensagens(<ChatSuporteMensagemModel>[response.mensagem]);
      return true;
    } on ChatSuporteApiException catch (exception) {
      _erro = exception.codigo;
      return false;
    } catch (_) {
      _erro = 'CHAT_SUPORTE_ERRO_INESPERADO';
      return false;
    } finally {
      _enviando = false;
      notifyListeners();
    }
  }

  Future<void> carregarAnteriores() async {
    final ChatSuporteConversaModel? conversa = _conversaSelecionada;
    if (conversa == null || !_possuiMais || _carregandoAnteriores) return;
    _carregandoAnteriores = true;
    notifyListeners();
    try {
      final ChatSuporteMensagensPageModel page = await _apiClient
          .listarMensagens(
            idConversa: conversa.id,
            idUnicoDaEmpresa: conversa.idUnicoDaEmpresa,
            antesDe: _proximoAntesDe,
          );
      _proximoAntesDe = page.proximoAntesDe;
      _possuiMais = page.possuiMais;
      _mergeMensagens(page.mensagens);
    } on ChatSuporteApiException catch (exception) {
      _erro = exception.codigo;
    } finally {
      _carregandoAnteriores = false;
      notifyListeners();
    }
  }

  Future<bool> assumir() => _executarAcao(_apiClient.assumir);

  Future<bool> liberar() => _executarAcao(_apiClient.liberar);

  Future<bool> encerrar() => _executarAcao(_apiClient.encerrar);

  Future<Uint8List> carregarArquivo(ChatSuporteArquivoModel arquivo) {
    final ChatSuporteConversaModel? conversa = _conversaSelecionada;
    return _arquivos.putIfAbsent(
      arquivo.id,
      () => _apiClient.buscarArquivo(
        idArquivo: arquivo.id,
        idUnicoDaEmpresa: conversa?.idUnicoDaEmpresa,
      ),
    );
  }

  Future<bool> _executarAcao(
    Future<ChatSuporteConversaModel> Function(String idConversa) action,
  ) async {
    final ChatSuporteConversaModel? conversa = _conversaSelecionada;
    if (conversa == null || _executandoAcao) return false;
    _executandoAcao = true;
    _erro = null;
    notifyListeners();
    try {
      final ChatSuporteConversaModel atualizada = await action(conversa.id);
      _substituirConversa(atualizada);
      if (ehSuper) {
        try {
          await _carregarConversas();
        } catch (_) {
          // A ação já foi confirmada pelo backend; a fila será sincronizada
          // pelo próximo evento em tempo real ou pela atualização manual.
        }
      }
      return true;
    } on ChatSuporteApiException catch (exception) {
      _erro = exception.codigo;
      return false;
    } catch (_) {
      _erro = 'CHAT_SUPORTE_ERRO_INESPERADO';
      return false;
    } finally {
      _executandoAcao = false;
      notifyListeners();
    }
  }

  Future<void> _carregarConversas() async {
    if (central.isEmpty) {
      try {
        central = await _apiClient.equipe({
          'idioma': _apiClient.idioma ?? 'pt',
        });
      } catch (_) {}
    }
    _conversas = await _apiClient.listarConversas();
    final ChatSuporteConversaModel? selecionada = _conversaSelecionada;
    if (selecionada != null) {
      for (final ChatSuporteConversaModel conversa in _conversas) {
        if (conversa.id == selecionada.id) {
          final mudou =
              _conversaSelecionada?.id != conversa.id ||
              _conversaSelecionada?.idSuperResponsavel !=
                  conversa.idSuperResponsavel;
          _conversaSelecionada = conversa;
          if (mudou) detalhe = {};
          unawaited(atualizarDetalhe(conversa, force: mudou));
          break;
        }
      }
    }
  }

  Future<void> _carregarMensagens(
    ChatSuporteConversaModel conversa, {
    bool mesclar = false,
  }) async {
    _carregandoMensagens = true;
    notifyListeners();
    try {
      final ChatSuporteMensagensPageModel page = await _apiClient
          .listarMensagens(
            idConversa: conversa.id,
            idUnicoDaEmpresa: conversa.idUnicoDaEmpresa,
          );
      _proximoAntesDe = page.proximoAntesDe;
      _possuiMais = page.possuiMais;
      if (mesclar) {
        _mergeMensagens(page.mensagens);
      } else {
        _mensagens = page.mensagens;
      }
    } on ChatSuporteApiException catch (exception) {
      _erro = exception.codigo;
    } finally {
      _carregandoMensagens = false;
      notifyListeners();
    }
  }

  bool leituraAtiva = true;
  Future<void> _marcarComoLida(ChatSuporteConversaModel conversa) async {
    if (!leituraAtiva || _disposed) return;
    try {
      await _apiClient.marcarComoLida(
        idConversa: conversa.id,
        idUnicoDaEmpresa: conversa.idUnicoDaEmpresa,
      );
      final ChatSuporteConversaModel atualizada = await _apiClient
          .buscarConversa(
            conversa.id,
            idUnicoDaEmpresa: conversa.idUnicoDaEmpresa,
          );
      _substituirConversa(atualizada);
      notifyListeners();
    } catch (_) {
      return;
    }
  }

  void _mergeMensagens(List<ChatSuporteMensagemModel> novas) {
    final Map<String, ChatSuporteMensagemModel> porId =
        <String, ChatSuporteMensagemModel>{
          for (final ChatSuporteMensagemModel mensagem in _mensagens)
            mensagem.id: mensagem,
          for (final ChatSuporteMensagemModel mensagem in novas)
            mensagem.id: mensagem,
        };
    _mensagens = porId.values.toList(growable: false)..sort(
      (ChatSuporteMensagemModel a, ChatSuporteMensagemModel b) =>
          a.criadaEm.compareTo(b.criadaEm),
    );
  }

  void _substituirConversa(ChatSuporteConversaModel conversa) {
    final mudou =
        _conversaSelecionada?.id != conversa.id ||
        _conversaSelecionada?.idSuperResponsavel != conversa.idSuperResponsavel;
    _conversaSelecionada = conversa;
    if (mudou) detalhe = {};
    unawaited(atualizarDetalhe(conversa, force: mudou));
    final List<ChatSuporteConversaModel> atualizadas =
        List<ChatSuporteConversaModel>.from(_conversas);
    final int index = atualizadas.indexWhere((item) => item.id == conversa.id);
    if (index >= 0) {
      atualizadas[index] = conversa;
    } else if (ehSuper) {
      atualizadas.insert(0, conversa);
    }
    _conversas = atualizadas;
  }

  bool _possuiMensagensNaoLidas(ChatSuporteConversaModel conversa) {
    return ehSuper
        ? conversa.naoLidasPeloSuporte > 0
        : conversa.naoLidasPeloSolicitante > 0;
  }

  Future<void> _garantirConexaoTempoReal() async {
    if (isStompConnected()) return;
    try {
      await reconnectStomp();
    } catch (_) {
      // A sincronizacao HTTP mantem o chat atualizado enquanto o STOMP
      // estiver temporariamente indisponivel.
    }
  }

  void _iniciarSincronizacaoDeSeguranca() {
    _syncFallbackTimer?.cancel();
    _syncFallbackTimer = Timer.periodic(
      _intervaloSincronizacaoDeSeguranca,
      (_) => unawaited(atualizar()),
    );
  }

  void _onRealtimeEvent(Map<String, dynamic> payload) {
    if (payload['destination']?.toString() != 'support.chat') return;
    final String idConversa = payload['conversationId']?.toString() ?? '';
    if (idConversa.isEmpty) return;
    final ChatSuporteConversaModel? selecionada = _conversaSelecionada;
    if (!ehSuper && selecionada != null && selecionada.id != idConversa) {
      return;
    }
    if (payload['tipoDeEvento'] == 'CHAT_SUPORTE_TEXTO_APAGADO') {
      final id = payload['messageId']?.toString();
      if (id != null) _textosApagados.add(id);
      notifyListeners();
      return;
    }
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 220), () {
      unawaited(atualizar());
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _refreshDebounce?.cancel();
    _syncFallbackTimer?.cancel();
    _eventSubscription?.cancel();
    _apiClient.dispose();
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
}
