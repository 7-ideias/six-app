import 'dart:async';
import '../../core/services/onboarding_inicial_service.dart';
import '../../core/services/visual_asset_sync_service.dart';
import '../../data/models/pdv_selecao_assets.dart';
import '../components/six_cached_network_image.dart';
import 'subscription_web_page.dart';
import 'subscription_mobile_screen.dart';
import '../components/web/six_web_modal_route.dart';
import '../../data/models/colaborador_convite_model.dart';
import '../components/ai_assistant/ai_assistant_mobile_screen.dart';
import '../components/ai_assistant/ai_assistant_panel.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/perfil_negocio_service.dart';
import '../../core/utils/browser_location.dart';
import '../../core/utils/entrada_pessoa.dart';
import '../../core/utils/onboarding_input.dart';
import '../../core/utils/limite_entrada.dart';
import '../../data/models/onboarding_inicial_model.dart';
import '../../data/models/perfil_negocio_model.dart';
import '../../domain/services/usuario/usuario_service.dart';
import '../../core/services/empresa_service.dart';
import '../../l10n/perfil_negocio_texts.dart';
import '../../mappers/configuracao_regionalizacao_mapper.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/onboarding_inicial_provider.dart';
import '../components/campo_nome_de_guerra.dart';
import '../components/mobile/six_mobile_selection_sheet.dart';
import '../components/web/six_web_select_field.dart';
import '../theme/web_theme_tokens.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';

/// A jornada nova é opt-in pelo servidor. O rascunho é a fonte de verdade
/// para retomada, e os códigos de domínio não dependem do idioma.
part 'onboarding_progressive_web.dart';
part 'onboarding_progressive_mobile.dart';

abstract class OnboardingProgressiveScreen extends StatefulWidget {
  const OnboardingProgressiveScreen({
    super.key,
    required this.estado,
    required this.onCompleted,
  });
  final OnboardingInicialModel estado;
  final VoidCallback onCompleted;
}

abstract class _OnboardingProgressiveScreenState
    extends State<OnboardingProgressiveScreen> {
  String get platform;
  double get illustrationHeight;
  void _plans();
  void _route();
  void _clearRoute();
  void _abrirCida();
  Widget _select(
    String label,
    String value,
    List<String> values,
    ValueChanged<String> changed, {
    String Function(String)? itemLabel,
  });
  Future<String?> _escolherOrigem();
  Future<bool?> _confirmarCopia();
  static const etapas = [
    'language',
    'identity',
    'business',
    'activities',
    'region',
    'review',
    'success',
  ];
  static const idiomas = {
    'pt-BR': 'Português',
    'en-US': 'English',
    'es-ES': 'Español',
  };
  final _nome = TextEditingController();
  final _apelido = TextEditingController();
  final _empresa = TextEditingController();
  final _busca = TextEditingController();
  final _pais = TextEditingController();
  final _moeda = TextEditingController();
  final _fuso = TextEditingController();
  final _apelidoKey = GlobalKey<FormFieldState<String>>();
  final _perfilService = PerfilNegocioService();
  final _extraService = OnboardingInicialService();
  StreamSubscription<void>? _assetUpdates;
  Map<String, String> _imagens = {};
  int _assetRequest = 0;
  bool? _reminderOff;
  bool _reminderBusy = false;

  Future<void> _loadExtras() async {
    final id = _empresaId;
    if (id == null) return;
    final request = ++_assetRequest;
    try {
      final result = await _extraService.extra(
        id,
        'imagens',
        query: {'plataforma': platform},
      );
      if (mounted && request == _assetRequest && id == _empresaId) {
        setState(
          () =>
              _imagens = pdvSelecaoUrls(
                result,
                keys: etapas.map((e) => e.toUpperCase()).toList(),
              ),
        );
      }
    } catch (_) {}
    if (_reminderOff == null) {
      try {
        final result = await _extraService.extra(id, 'lembretes');
        if (mounted && id == _empresaId)
          setState(() => _reminderOff = result['desativado'] == true);
      } catch (_) {}
    }
  }

  Future<void> _setReminder(bool off) async {
    final id = _empresaId;
    if (id == null) return;
    setState(() => _reminderBusy = true);
    try {
      final result = await _extraService.extra(
        id,
        'lembretes',
        body: {'desativado': off},
      );
      if (mounted && id == _empresaId)
        setState(() => _reminderOff = result['desativado'] == true);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Não foi possível salvar a preferência.',
                'Could not save preference.',
                'No se pudo guardar la preferencia.',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _reminderBusy = false);
    }
  }

  final Map<String, Set<String>> _especialidades = {};
  final Map<String, Set<String>> _personalizadas = {};
  final Set<String> _atividades = {};
  String? _principal;
  String _idioma = 'pt-BR';
  String _data = 'dd/MM/yyyy';
  String _hora = '24h';
  String _decimal = ',';
  String _milhar = '.';
  int _etapa = 0;
  int? _versao;
  int? _perfilVersao;
  bool _busy = false;
  bool _loaded = false;
  bool _suggested = false;
  bool _nicknameEdited = false;
  bool _suggestingNickname = false;
  String? _erro;
  CatalogoPerfilNegocioModel? _catalogo;
  String? _empresaId;
  List<EmpresaVinculoWebModel> _origens = const [];

  String tr(String pt, String en, String es) =>
      _idioma.startsWith('en')
          ? en
          : _idioma.startsWith('es')
          ? es
          : pt;
  Locale get _locale =>
      Locale(_idioma.split('-').first, _idioma.split('-').last);
  String get _titulo => switch (etapas[_etapa]) {
    'language' => tr(
      'Escolha o idioma',
      'Choose your language',
      'Elige tu idioma',
    ),
    'identity' => tr(
      'Vamos nos conhecer',
      'Let’s get to know you',
      'Vamos a conocerte',
    ),
    'business' => tr(
      'Sobre sua empresa',
      'About your business',
      'Sobre tu empresa',
    ),
    'activities' => tr(
      'O que sua empresa faz?',
      'What does your business do?',
      '¿Qué hace tu empresa?',
    ),
    'region' => tr(
      'Configuração regional',
      'Regional settings',
      'Configuración regional',
    ),
    'review' => tr('Tudo pronto?', 'Ready to go?', '¿Todo listo?'),
    _ => tr('Tudo pronto!', 'All set!', '¡Todo listo!'),
  };

  @override
  void initState() {
    super.initState();
    _assetUpdates = VisualAssetSyncService.instance.changes.listen(
      (_) => unawaited(_loadExtras()),
    );
    unawaited(
      VisualAssetSyncService.instance.initialize().then<void>(
        (_) {},
        onError: (Object _) {},
      ),
    );
    final estado = widget.estado;
    final draft = estado.rascunho;
    final dados = (draft?['dados'] as Map?)?.cast<String, dynamic>();
    final device =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    _idioma =
        dados?['idiomaPreferencial'] as String? ??
        (device == 'en'
            ? 'en-US'
            : device == 'es'
            ? 'es-ES'
            : 'pt-BR');
    if (!idiomas.containsKey(_idioma)) _idioma = 'pt-BR';
    _nome.text = dados?['nomeUsuario'] as String? ?? estado.nomeUsuario;
    _apelido.text = dados?['nomeDeGuerra'] as String? ?? estado.nomeDeGuerra;
    _nicknameEdited = NomeDeGuerra.valido(_apelido.text);
    _sugerirApelido();
    _apelido.addListener(() {
      if (!_suggestingNickname) _nicknameEdited = true;
    });
    final empresa = dados?['nomeEmpresa'] as String? ?? estado.nomeEmpresa;
    _empresa.text = empresa.toUpperCase() == 'NOME DA EMPRESA' ? '' : empresa;
    _versao = (draft?['versao'] as num?)?.toInt();
    final etapa = etapas.indexOf(draft?['etapa']?.toString() ?? '');
    if (etapa >= 0 && etapa < 6) _etapa = etapa;
    if (estado.identificacaoConcluida && _etapa == 1) _etapa = 2;
    if (estado.fezOnboardingInicial && !estado.corrigirNomeDeGuerra) {
      _etapa = 6;
      _loaded = true;
      _empresaId = estado.empresaId;
    }
    final req = dados?['perfilNegocio'] as Map?;
    if (req?['perfil'] is Map) {
      final perfil = PerfilNegocioModel.fromJson(
        Map<String, dynamic>.from(req!['perfil'] as Map),
      );
      _principal = perfil.segmentoPrincipal;
      for (final s in perfil.segmentos ?? []) {
        _especialidades[s.codigo] = s.especialidades.toSet();
        _personalizadas[s.codigo] = s.personalizadas.toSet();
      }
      _atividades.addAll(perfil.atividades);
      _perfilVersao = (req['versao'] as num?)?.toInt();
      _suggested = _etapa >= 3;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final config = context.read<LocaleSettingsProvider>().companyConfig;
      final r = (dados?['regionalizacao'] as Map?)?.cast<String, dynamic>();
      _pais.text = r?['countryCode'] as String? ?? config.countryCode;
      _moeda.text =
          r?['currencyCode'] as String? ?? config.formatting.currencyCode;
      _fuso.text = r?['timeZone'] as String? ?? config.formatting.timeZone;
      _data = r?['dateFormat'] as String? ?? config.formatting.dateFormat;
      _hora = r?['timeFormat'] as String? ?? config.formatting.timeFormat;
      _decimal =
          r?['decimalSeparator'] as String? ??
          config.formatting.decimalSeparator;
      _milhar =
          r?['thousandSeparator'] as String? ??
          config.formatting.thousandSeparator;
      _route();
      if (_etapa == 6) return;
      context.read<LocaleSettingsProvider>().previewOnboardingLocale(_locale);
      _carregar();
    });
  }

  void _sugerirApelido() {
    if (_nicknameEdited) return;
    final first = _nome.text.trim().split(RegExp(r'\s+')).first;
    _suggestingNickname = true;
    _apelido.text = NomeDeGuerra.valido(first) ? first : '';
    _suggestingNickname = false;
  }

  Future<void> _carregar() async {
    setState(() {
      _busy = true;
      _erro = null;
    });
    try {
      final id = await _perfilService.empresaAtual();
      if (widget.estado.empresaId != null && widget.estado.empresaId != id) {
        throw StateError('CONTEXTO_EMPRESA_ALTERADO');
      }
      _empresaId = id;
      unawaited(_loadExtras());
      final perfil = await _perfilService.buscar(id);
      final catalogo = await _perfilService.catalogo(id);
      if (!mounted) return;
      _catalogo = catalogo;
      // Uma alteração concorrente não é sobrescrita silenciosamente.
      if (_versao == null) _perfilVersao = perfil.versao;
      _loaded = true;
      if (widget.estado.identificacaoConcluida) {
        try {
          final empresas = await UsuarioService().listarEmpresasVinculadas();
          if (mounted) {
            _origens =
                empresas
                    .where(
                      (e) =>
                          e.administrador &&
                          e.ativo &&
                          e.idUnicoDaEmpresa != id,
                    )
                    .toList();
          }
        } catch (_) {}
      }
    } catch (_) {
      if (mounted) {
        _erro = tr(
          'Não foi possível carregar. Tente novamente.',
          'Could not load. Try again.',
          'No se pudo cargar. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Map<String, dynamic> _region() {
    final config = context.read<LocaleSettingsProvider>().companyConfig;
    return ConfiguracaoRegionalizacaoMapper.toRequest(
      config.copyWith(
        languageCode: _locale.languageCode,
        countryCode: _pais.text.trim().toUpperCase(),
        formatting: config.formatting.copyWith(
          currencyCode: _moeda.text.trim().toUpperCase(),
          timeZone: _fuso.text.trim(),
          dateFormat: _data,
          timeFormat: _hora,
          decimalSeparator: _decimal,
          thousandSeparator: _milhar,
        ),
      ),
    ).toJson();
  }

  ConcluirOnboardingInicialRequest _request() =>
      ConcluirOnboardingInicialRequest(
        idiomaPreferencial: _idioma,
        nomeUsuario: _nome.text.trim(),
        nomeDeGuerra: NomeDeGuerra.normalizar(_apelido.text),
        nomeEmpresa: _empresa.text.trim(),
        realizaVendas: _atividades.contains('VENDA_PRODUTOS'),
        prestaServicosTecnicos: _atividades.contains('REPAROS_MANUTENCAO'),
        regionalizacao: _region(),
        versaoRascunho: _versao,
        perfilNegocio:
            _principal == null
                ? null
                : AtualizarPerfilNegocioRequest(
                  versao: _perfilVersao,
                  perfil: PerfilNegocioModel(
                    segmentoPrincipal: _principal!,
                    objetivoPrincipal: 'GERAL',
                    atividades: _atividades,
                    segmentos:
                        _especialidades.entries
                            .map(
                              (e) => SelecaoSegmentoModel(
                                e.key,
                                e.value.toList(),
                                (_personalizadas[e.key] ?? {}).toList(),
                              ),
                            )
                            .toList(),
                  ),
                ),
      );

  bool _validar(int etapa) {
    if (!widget.estado.identificacaoConcluida &&
        etapa == 1 &&
        (_nome.text.trim().isEmpty ||
            !OnboardingInput.cabe(_nome.text, OnboardingInput.nome) ||
            !NomeDeGuerra.valido(_apelido.text))) {
      _apelidoKey.currentState?.validate();
      _erro = tr(
        'Confira seu nome e apelido.',
        'Check your name and display name.',
        'Revisa tu nombre y apodo.',
      );
      return false;
    }
    if (etapa == 2 &&
        (_empresa.text.trim().isEmpty ||
            !OnboardingInput.cabe(_empresa.text, OnboardingInput.nome) ||
            _principal == null)) {
      _erro = tr(
        'Informe o nome da empresa e ao menos um segmento.',
        'Enter the business name and at least one sector.',
        'Indica el nombre de la empresa y al menos un sector.',
      );
      return false;
    }
    if (etapa == 3 &&
        !_atividades.contains('VENDA_PRODUTOS') &&
        !_atividades.contains('PRESTACAO_SERVICOS')) {
      _erro = tr(
        'Confirme ao menos uma atividade principal.',
        'Confirm at least one main activity.',
        'Confirma al menos una actividad principal.',
      );
      return false;
    }
    if (etapa == 4 &&
        (!RegExp(r'^[A-Za-z]{2}$').hasMatch(_pais.text.trim()) ||
            !RegExp(r'^[A-Za-z]{3}$').hasMatch(_moeda.text.trim()) ||
            _fuso.text.trim().isEmpty ||
            _decimal == _milhar)) {
      _erro = tr(
        'Confira os dados regionais.',
        'Check your regional settings.',
        'Revisa los datos regionales.',
      );
      return false;
    }
    return true;
  }

  Future<void> _mover(int destino) async {
    if (widget.estado.identificacaoConcluida && destino == 1) {
      destino = _etapa == 0 ? 2 : 0;
    }
    if (_busy || !_loaded) return;
    setState(() => _erro = null);
    if (destino > _etapa && !_validar(_etapa)) {
      setState(() {});
      return;
    }
    if (destino == 3 && !_suggested) {
      for (final s in _catalogo!.segmentos.where(
        (s) => _especialidades.containsKey(s.codigo),
      )) {
        _atividades.addAll(s.atividadesSugeridas);
      }
      _suggested = true;
    }
    setState(() => _busy = true);
    try {
      final r = await context.read<OnboardingInicialProvider>().salvarRascunho(
        etapas[destino],
        _versao,
        _request(),
        empresa: _empresaId!,
      );
      if (!mounted) return;
      _versao = (r['versao'] as num?)?.toInt();
      setState(() => _etapa = destino);
      _route();
    } catch (_) {
      if (mounted) {
        _erro = tr(
          'Não foi possível salvar o progresso. Tente novamente.',
          'Could not save progress. Try again.',
          'No se pudo guardar el progreso. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish() async {
    if (_busy) return;
    for (var i = 1; i <= 4; i++) {
      if (!_validar(i)) {
        setState(() => _etapa = i);
        _route();
        return;
      }
    }
    final provider = context.read<OnboardingInicialProvider>();
    final locale = context.read<LocaleSettingsProvider>();
    setState(() {
      _busy = true;
      _erro = null;
    });
    provider.mostrarSucesso(true);
    try {
      final saved = await provider.salvarRascunho(
        etapas[_etapa],
        _versao,
        _request(),
        empresa: _empresaId!,
      );
      _versao = (saved['versao'] as num?)?.toInt();
      if (!mounted) return;
      await provider.concluirProgressivo(_empresaId!, _request());
      if (!mounted) return;
      setState(() => _etapa = 6);
      _route();
      // A conclusão no servidor é definitiva; falhas de atualização da sessão
      // não devem fazer o usuário repetir o cadastro.
      try {
        await locale.carregarRegionalizacaoDaEmpresa();
        await Future.wait<void>([
          UsuarioService().buscarDadosDoUsuario_atualizaProviders().then(
            (_) {},
          ),
          EmpresaService().buscarDadosDaEmpresa().then((_) {}),
        ]);
      } catch (_) {}
    } catch (_) {
      // A response can be lost after the final write. Read the same tenant,
      // rather than retrying a write against an already concluded draft.
      var completed = false;
      try {
        completed = await provider.reconciliarConclusao(_empresaId!);
      } catch (_) {}
      if (mounted && completed) {
        setState(() => _etapa = 6);
        _route();
        try {
          await locale.carregarRegionalizacaoDaEmpresa();
        } catch (_) {}
      } else {
        provider.mostrarSucesso(false);
        if (mounted) {
          _erro = tr(
            'Não foi possível concluir. Tente novamente ou recarregue o progresso salvo.',
            'Could not finish. Try again or reload saved progress.',
            'No se pudo finalizar. Reintenta o recarga el progreso guardado.',
          );
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reloadSaved() async {
    final empresa = _empresaId;
    if (_busy || empresa == null) return;
    setState(() => _busy = true);
    try {
      await context.read<OnboardingInicialProvider>().recarregarProgressivo(
        empresa,
      );
    } catch (_) {
      if (mounted)
        setState(
          () =>
              _erro = tr(
                'Não foi possível recarregar.',
                'Could not reload.',
                'No se pudo recargar.',
              ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _exit() {
    _clearRoute();
    final provider = context.read<OnboardingInicialProvider>();
    widget.onCompleted();
    provider.mostrarSucesso(false);
  }

  @override
  void dispose() {
    for (final c in [_nome, _apelido, _empresa, _busca, _pais, _moeda, _fuso]) {
      c.dispose();
    }
    _assetUpdates?.cancel();
    _extraService.dispose();
    _perfilService.dispose();
    super.dispose();
  }

  Widget _buildCard(Color surface, double padding) {
    final content = Material(
      color: surface,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_etapa < 6) LinearProgressIndicator(value: (_etapa + 1) / 6),
            const SizedBox(height: 18),
            Text(
              _titulo,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            if (_etapa < 6)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _busy ? null : _abrirCida,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: Text(
                    tr('Ajuda da CIDA', 'CIDA help', 'Ayuda de CIDA'),
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                key: ValueKey(_etapa),
                children: [
                  if (_imagens[etapas[_etapa].toUpperCase()]
                      case final String url)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SixCachedNetworkImage(
                          key: ValueKey(url),
                          imageUrl: url,
                          height: illustrationHeight,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  _content(),
                  if (_etapa < 6 && _reminderOff != null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: !_reminderOff!,
                      onChanged: _reminderBusy ? null : (v) => _setReminder(!v),
                      title: Text(
                        tr(
                          'Lembretes da CIDA',
                          'CIDA reminders',
                          'Recordatorios de CIDA',
                        ),
                      ),
                      subtitle: Text(
                        tr(
                          'Somente para retomar esta configuração.',
                          'Only to resume this setup.',
                          'Solo para retomar esta configuración.',
                        ),
                      ),
                    ),
                  if (_erro != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _erro!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_busy) const LinearProgressIndicator(),
            if (_erro != null && _loaded && _etapa < 6)
              TextButton(
                onPressed: _busy ? null : _reloadSaved,
                child: Text(
                  tr(
                    'Recarregar progresso salvo (descarta alterações locais)',
                    'Reload saved progress (discards local changes)',
                    'Recargar progreso guardado (descarta cambios locales)',
                  ),
                ),
              ),
            if (!_loaded)
              FilledButton(
                onPressed: _busy ? null : _carregar,
                child: Text(tr('Tentar novamente', 'Try again', 'Reintentar')),
              )
            else if (_etapa == 6) ...[
              TextButton(
                onPressed: _busy ? null : _plans,
                child: Text(
                  tr('Conhecer planos', 'Explore plans', 'Ver planes'),
                ),
              ),
              FilledButton(
                onPressed: _busy ? null : _exit,
                child: Text(
                  tr('Acessar o SIXOAPP', 'Open SIXOAPP', 'Abrir SIXOAPP'),
                ),
              ),
            ] else ...[
              if (_etapa == 4)
                TextButton(
                  onPressed: _busy ? null : _finish,
                  child: Text(
                    tr(
                      'Concluir sem revisar',
                      'Finish without review',
                      'Finalizar sin revisar',
                    ),
                  ),
                ),
              Row(
                children: [
                  if (_etapa > 0)
                    OutlinedButton(
                      onPressed: _busy ? null : () => _mover(_etapa - 1),
                      child: Text(tr('Voltar', 'Back', 'Atrás')),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed:
                        _busy
                            ? null
                            : _etapa == 5
                            ? _finish
                            : () => _mover(_etapa + 1),
                    child: Text(
                      _etapa == 5
                          ? tr('Concluir', 'Finish', 'Finalizar')
                          : tr('Continuar', 'Continue', 'Continuar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
    return content;
  }

  Widget _content() {
    if (!_loaded) return const SizedBox.shrink();
    return switch (_etapa) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr(
              'Você pode alterar o idioma da empresa depois nas Configurações.',
              'You can change the company language later in Settings.',
              'Puedes cambiar el idioma de la empresa después en Configuración.',
            ),
          ),
          const SizedBox(height: 16),
          _select(
            tr('Idioma', 'Language', 'Idioma'),
            _idioma,
            idiomas.keys.toList(),
            _changeLanguage,
            itemLabel: (v) => idiomas[v]!,
          ),
        ],
      ),
      1 => Column(
        children: [
          _field(
            _nome,
            tr('Seu nome', 'Your name', 'Tu nombre'),
            onChanged: (_) => _sugerirApelido(),
          ),
          const SizedBox(height: 14),
          Listener(
            onPointerDown: (_) => _nicknameEdited = true,
            child: CampoNomeDeGuerra(
              controller: _apelido,
              fieldKey: _apelidoKey,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ),
        ],
      ),
      2 => _business(),
      3 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'Confira as atividades sugeridas e marque as que você realiza.',
              'Review the suggested activities and select yours.',
              'Revisa las actividades sugeridas y marca las que realizas.',
            ),
          ),
          ..._catalogo!.atividades.map(
            (v) => CheckboxListTile(
              value: _atividades.contains(v),
              title: Text(perfilNegocioText(context, 'activity.$v')),
              onChanged:
                  (_) => setState(() {
                    if (!_atividades.add(v)) _atividades.remove(v);
                    if (v == 'REPAROS_MANUTENCAO' && _atividades.contains(v)) {
                      _atividades.add('PRESTACAO_SERVICOS');
                    }
                    if (v == 'PRESTACAO_SERVICOS' && !_atividades.contains(v)) {
                      _atividades.remove('REPAROS_MANUTENCAO');
                    }
                  }),
            ),
          ),
        ],
      ),
      4 => Column(
        children: [
          Text(
            tr(
              'Confirme os dados da empresa; são independentes do idioma.',
              'Confirm your company settings; they are independent of the language.',
              'Confirma los datos de tu empresa; son independientes del idioma.',
            ),
          ),
          const SizedBox(height: 12),
          _field(
            _pais,
            tr('País (ISO)', 'Country (ISO)', 'País (ISO)'),
            max: 2,
          ),
          const SizedBox(height: 10),
          _field(
            _moeda,
            tr('Moeda (ISO)', 'Currency (ISO)', 'Moneda (ISO)'),
            max: 3,
          ),
          const SizedBox(height: 10),
          _field(
            _fuso,
            tr(
              'Fuso horário (IANA)',
              'Time zone (IANA)',
              'Zona horaria (IANA)',
            ),
            max: 80,
          ),
          const SizedBox(height: 10),
          _select(
            tr('Formato da data', 'Date format', 'Formato de fecha'),
            _data,
            ['dd/MM/yyyy', 'MM/dd/yyyy', 'yyyy-MM-dd'],
            (v) => setState(() => _data = v),
          ),
          _select(
            tr('Formato da hora', 'Time format', 'Formato de hora'),
            _hora,
            ['24h', '12h'],
            (v) => setState(() => _hora = v),
          ),
          _select(
            tr('Separador decimal', 'Decimal separator', 'Separador decimal'),
            _decimal,
            [',', '.'],
            (v) => setState(() {
              _decimal = v;
              _milhar = v == ',' ? '.' : ',';
            }),
          ),
        ],
      ),
      5 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_nome.text),
          Text(_apelido.text),
          const Divider(),
          Text(_empresa.text),
          Text(_especialidades.keys.map(_segmentName).join(' • ')),
          const Divider(),
          Text(
            _atividades
                .map((v) => perfilNegocioText(context, 'activity.$v'))
                .join(' • '),
          ),
          const Divider(),
          Text(
            '${idiomas[_idioma]} · ${_pais.text} · ${_moeda.text} · ${_fuso.text}',
          ),
        ],
      ),
      _ => Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration:
                MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
            builder: (_, v, child) => Opacity(opacity: v, child: child),
            child: const Icon(
              Icons.check_circle,
              size: 88,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr(
              'Sua empresa está configurada. Você pode ajustar o restante quando quiser.',
              'Your business is configured. You can adjust the rest whenever you want.',
              'Tu empresa está configurada. Puedes ajustar lo demás cuando quieras.',
            ),
          ),
        ],
      ),
    };
  }

  void _changeLanguage(String v) {
    setState(() => _idioma = v);
    context.read<LocaleSettingsProvider>().previewOnboardingLocale(_locale);
  }

  Widget _field(
    TextEditingController c,
    String label, {
    ValueChanged<String>? onChanged,
    int max = OnboardingInput.nome,
  }) => TextField(
    controller: c,
    maxLength: max,
    maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
    inputFormatters: [OnboardingInput.formatter(max)],
    buildCounter: EntradaPessoa.contador,
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
  );
  String _segmentName(String code) {
    final items = _catalogo!.segmentos.where((s) => s.codigo == code);
    return items.isEmpty
        ? code
        : items.first.traducoes[_locale.languageCode] ??
            perfilNegocioText(context, 'segment.$code');
  }

  Future<void> _copiarConfiguracao() async {
    final origem = await _escolherOrigem();
    if (origem == null || !mounted) return;
    final confirmar = await _confirmarCopia();
    if (confirmar != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final dados = await context
          .read<OnboardingInicialProvider>()
          .buscarConfiguracaoOrigem(_empresaId!, origem);
      if (!mounted) return;
      final raw = dados['perfil'];
      if (raw is Map) {
        final perfil = PerfilNegocioModel.fromJson(
          Map<String, dynamic>.from(raw),
        );
        final selections =
            perfil.segmentos ??
            [
              SelecaoSegmentoModel(
                perfil.segmentoPrincipal,
                [if (perfil.subsegmento != null) perfil.subsegmento!],
                [if (perfil.descricaoOutro != null) perfil.descricaoOutro!],
              ),
            ];
        _especialidades.clear();
        _personalizadas.clear();
        for (final s in selections) {
          _especialidades[s.codigo] = s.especialidades.toSet();
          _personalizadas[s.codigo] = s.personalizadas.toSet();
        }
        _principal = perfil.segmentoPrincipal;
        _atividades
          ..clear()
          ..addAll(perfil.atividades);
        _suggested = true;
      }
      final r = dados['regionalizacao'];
      if (r is Map) {
        _pais.text = r['countryCode']?.toString() ?? _pais.text;
        _moeda.text = r['currencyCode']?.toString() ?? _moeda.text;
        _fuso.text = r['timeZone']?.toString() ?? _fuso.text;
        _data = r['dateFormat']?.toString() ?? _data;
        _hora = r['timeFormat']?.toString() ?? _hora;
        _decimal = r['decimalSeparator']?.toString() ?? _decimal;
        _milhar = r['thousandSeparator']?.toString() ?? _milhar;
      }
    } catch (_) {
      if (mounted) {
        _erro = tr(
          'Não foi possível copiar a configuração.',
          'Could not copy settings.',
          'No se pudo copiar la configuración.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _business() {
    final segments =
        _catalogo!.segmentos
            .where((s) => s.ativo || _especialidades.containsKey(s.codigo))
            .toList();
    segments.sort((a, b) => (b.destaque ? 1 : 0).compareTo(a.destaque ? 1 : 0));
    final query = _busca.text.toLowerCase().trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_origens.isNotEmpty)
          OutlinedButton.icon(
            onPressed: _busy ? null : _copiarConfiguracao,
            icon: const Icon(Icons.copy),
            label: Text(
              tr(
                'Usar configurações de outro comércio',
                'Use settings from another business',
                'Usar configuración de otro comercio',
              ),
            ),
          ),
        _field(
          _empresa,
          tr('Nome da empresa', 'Business name', 'Nombre de la empresa'),
        ),
        const SizedBox(height: 10),
        Text(
          tr(
            'Selecione um ou mais segmentos. O primeiro será o principal.',
            'Select one or more sectors. The first is the primary sector.',
            'Selecciona uno o más sectores. El primero será el principal.',
          ),
        ),
        const SizedBox(height: 10),
        _field(
          _busca,
          tr('Buscar segmento', 'Find sector', 'Buscar sector'),
          max: OnboardingInput.busca,
          onChanged: (_) => setState(() {}),
        ),
        ...segments
            .where((s) => _segmentName(s.codigo).toLowerCase().contains(query))
            .map(
              (s) => CheckboxListTile(
                title: Text(_segmentName(s.codigo)),
                value: _especialidades.containsKey(s.codigo),
                onChanged:
                    (v) => setState(() {
                      if (v == true && _especialidades.length < 40) {
                        _especialidades[s.codigo] = {};
                        _principal ??= s.codigo;
                      } else if (v == false) {
                        _especialidades.remove(s.codigo);
                        _personalizadas.remove(s.codigo);
                        if (_principal == s.codigo) {
                          _principal = _especialidades.keys.firstOrNull;
                        }
                      }
                    }),
              ),
            ),
        if (_principal != null)
          _select(
            tr('Segmento principal', 'Primary sector', 'Sector principal'),
            _principal!,
            _especialidades.keys.toList(),
            (v) => setState(() => _principal = v),
            itemLabel: _segmentName,
          ),
        for (final s in segments.where(
          (s) => _especialidades.containsKey(s.codigo),
        )) ...[
          const SizedBox(height: 12),
          Text(
            '${_segmentName(s.codigo)} — ${tr('Especialidades (opcional)', 'Specialties (optional)', 'Especialidades (opcional)')}',
          ),
          Wrap(
            spacing: 8,
            children:
                s.subsegmentos
                    .map(
                      (v) => FilterChip(
                        label: Text(
                          s.traducoesEspecialidades[v]?[_locale.languageCode] ??
                              perfilNegocioText(context, 'sub.$v'),
                        ),
                        selected: _especialidades[s.codigo]!.contains(v),
                        onSelected:
                            (selected) => setState(() {
                              if (selected &&
                                  _especialidades[s.codigo]!.length < 40) {
                                _especialidades[s.codigo]!.add(v);
                              } else if (!selected) {
                                _especialidades[s.codigo]!.remove(v);
                              }
                            }),
                      ),
                    )
                    .toList(),
          ),
          Wrap(
            spacing: 8,
            children:
                (_personalizadas[s.codigo] ?? {})
                    .map(
                      (v) => InputChip(
                        label: Text(v),
                        onDeleted:
                            () => setState(
                              () => _personalizadas[s.codigo]!.remove(v),
                            ),
                      ),
                    )
                    .toList(),
          ),
          TextFormField(
            key: ValueKey('custom-${s.codigo}'),
            maxLength: OnboardingInput.especialidade,
            maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
            inputFormatters: [
              OnboardingInput.formatter(OnboardingInput.especialidade),
            ],
            buildCounter: EntradaPessoa.contador,
            decoration: InputDecoration(
              labelText: tr(
                'Adicionar especialidade',
                'Add specialty',
                'Agregar especialidad',
              ),
            ),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (v) {
              if (v.trim().isNotEmpty &&
                  (_personalizadas[s.codigo]?.length ?? 0) < 10) {
                setState(
                  () => _personalizadas
                      .putIfAbsent(s.codigo, () => {})
                      .add(v.trim()),
                );
              }
            },
          ),
        ],
      ],
    );
  }
}
