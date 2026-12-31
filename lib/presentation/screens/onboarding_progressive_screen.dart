import '../components/web/six_web_modal_route.dart';
import '../../data/models/colaborador_convite_model.dart';
import '../components/ai_assistant/ai_assistant_mobile_screen.dart';
import '../components/ai_assistant/ai_assistant_panel.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/perfil_negocio_service.dart';
import '../../core/utils/browser_location.dart';
import '../../core/utils/entrada_pessoa.dart';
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
class OnboardingProgressiveScreen extends StatefulWidget {
  const OnboardingProgressiveScreen({
    super.key,
    required this.estado,
    required this.web,
    required this.onCompleted,
  });
  final OnboardingInicialModel estado;
  final bool web;
  final VoidCallback onCompleted;

  @override
  State<OnboardingProgressiveScreen> createState() =>
      _OnboardingProgressiveScreenState();
}

class _OnboardingProgressiveScreenState
    extends State<OnboardingProgressiveScreen> {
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

  void _route() {
    if (widget.web) setOnboardingBrowserStep(etapas[_etapa]);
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
        (_nome.text.trim().isEmpty || !NomeDeGuerra.valido(_apelido.text))) {
      _apelidoKey.currentState?.validate();
      _erro = tr(
        'Confira seu nome e apelido.',
        'Check your name and display name.',
        'Revisa tu nombre y apodo.',
      );
      return false;
    }
    if (etapa == 2 && (_empresa.text.trim().isEmpty || _principal == null)) {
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
      provider.mostrarSucesso(false);
      if (mounted) {
        _erro = tr(
          'Não foi possível concluir. Tente novamente.',
          'Could not finish. Try again.',
          'No se pudo finalizar. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _abrirCida() {
    if (widget.web) {
      showSixWebDialog<void>(
        context: context,
        builder:
            (dialogContext) => Dialog(
              child: SizedBox(
                width: 520,
                height: 640,
                child: AiAssistantPanel(
                  modulo: 'onboarding',
                  telaAtual: 'onboarding/${etapas[_etapa]}',
                  onClose: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ),
      );
    } else {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder:
            (_) => AiAssistantMobileScreen(
              modulo: 'onboarding',
              telaAtual: 'onboarding/${etapas[_etapa]}',
            ),
      );
    }
  }

  void _exit() {
    if (widget.web) setOnboardingBrowserStep(null);
    final provider = context.read<OnboardingInicialProvider>();
    widget.onCompleted();
    provider.mostrarSucesso(false);
  }

  @override
  void dispose() {
    for (final c in [_nome, _apelido, _empresa, _busca, _pais, _moeda, _fuso]) {
      c.dispose();
    }
    _perfilService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface =
        widget.web
            ? WebThemeTokens.of(context).surfaceElevated
            : context.sixMobileColors.surface;
    final content = Material(
      color: surface,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: EdgeInsets.all(widget.web ? 28 : 18),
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
                  _content(),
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
            if (!_loaded)
              FilledButton(
                onPressed: _busy ? null : _carregar,
                child: Text(tr('Tentar novamente', 'Try again', 'Reintentar')),
              )
            else if (_etapa == 6)
              FilledButton(
                onPressed: _busy ? null : _exit,
                child: Text(
                  tr('Acessar o SIXOAPP', 'Open SIXOAPP', 'Abrir SIXOAPP'),
                ),
              )
            else ...[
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
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xff0a1754),
        body: SafeArea(
          child:
              widget.web
                  ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 760,
                        maxHeight: 820,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: content,
                      ),
                    ),
                  )
                  : Padding(padding: const EdgeInsets.all(12), child: content),
        ),
      ),
    );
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
          if (widget.web)
            SixWebSelectField(
              label: tr('Idioma', 'Language', 'Idioma'),
              value: _idioma,
              items: idiomas.keys.toList(),
              itemLabel: (v) => idiomas[v]!,
              onSelected: _changeLanguage,
            )
          else
            SixMobileSelectionField(
              label: tr('Idioma', 'Language', 'Idioma'),
              value: idiomas[_idioma],
              icon: Icons.language,
              onTap: () async {
                final v = await showSixMobileSelectionSheet<String>(
                  context: context,
                  title: tr('Idioma', 'Language', 'Idioma'),
                  options:
                      idiomas.entries
                          .map(
                            (e) => SixMobileSelectionOption(
                              value: e.key,
                              title: e.value,
                            ),
                          )
                          .toList(),
                  selectedValue: _idioma,
                  emptyTitle: tr('Sem opções', 'No options', 'Sin opciones'),
                );
                if (v != null && mounted) _changeLanguage(v);
              },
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
    int max = 150,
  }) => TextField(
    controller: c,
    maxLength: max,
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
  );
  Widget _select(
    String label,
    String value,
    List<String> values,
    ValueChanged<String> changed, {
    String Function(String)? itemLabel,
  }) {
    final options = {...values, value}.toList();
    if (widget.web) {
      return SixWebSelectField(
        label: label,
        value: value,
        items: options,
        itemLabel: itemLabel,
        onSelected: changed,
      );
    }
    return SixMobileSelectionField(
      label: label,
      value: itemLabel?.call(value) ?? value,
      icon: Icons.tune,
      onTap: () async {
        final v = await showSixMobileSelectionSheet<String>(
          context: context,
          title: label,
          options:
              options
                  .map(
                    (x) => SixMobileSelectionOption(
                      value: x,
                      title: itemLabel?.call(x) ?? x,
                    ),
                  )
                  .toList(),
          selectedValue: value,
          emptyTitle: label,
        );
        if (v != null && mounted) changed(v);
      },
    );
  }

  String _segmentName(String code) {
    final items = _catalogo!.segmentos.where((s) => s.codigo == code);
    return items.isEmpty
        ? code
        : items.first.traducoes[_locale.languageCode] ??
            perfilNegocioText(context, 'segment.$code');
  }

  Future<void> _copiarConfiguracao() async {
    final options =
        _origens
            .map(
              (e) => SixMobileSelectionOption(
                value: e.idUnicoDaEmpresa,
                title: e.nomeFantasia,
              ),
            )
            .toList();
    String? origem;
    if (widget.web) {
      origem = await showSixWebDialog<String>(
        context: context,
        builder:
            (ctx) => SimpleDialog(
              title: Text(
                tr(
                  'Copiar configuração',
                  'Copy settings',
                  'Copiar configuración',
                ),
              ),
              children:
                  _origens
                      .map(
                        (e) => SimpleDialogOption(
                          onPressed:
                              () => Navigator.pop(ctx, e.idUnicoDaEmpresa),
                          child: Text(e.nomeFantasia),
                        ),
                      )
                      .toList(),
            ),
      );
    } else {
      origem = await showSixMobileSelectionSheet<String>(
        context: context,
        title: tr(
          'Copiar configuração',
          'Copy settings',
          'Copiar configuración',
        ),
        options: options,
        selectedValue: null,
        emptyTitle: tr('Nenhuma empresa', 'No businesses', 'Ninguna empresa'),
      );
    }
    if (origem == null || !mounted) return;
    final confirmar = await showSixWebDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              tr(
                'Copiar perfil e região?',
                'Copy profile and region?',
                '¿Copiar perfil y región?',
              ),
            ),
            content: Text(
              tr(
                'Substitui as escolhas do rascunho. Não copia clientes, vendas, produtos ou permissões.',
                'Replaces the draft choices. Does not copy customers, sales, products or permissions.',
                'Reemplaza las selecciones del borrador. No copia clientes, ventas, productos ni permisos.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('Cancelar', 'Cancel', 'Cancelar')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(tr('Copiar', 'Copy', 'Copiar')),
              ),
            ],
          ),
    );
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
            maxLength: 120,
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
