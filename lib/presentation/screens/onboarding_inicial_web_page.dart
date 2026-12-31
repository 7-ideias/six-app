import 'onboarding_progressive_screen.dart';
import 'package:sixpos/presentation/components/campo_nome_de_guerra.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/empresa_service.dart';
import '../../core/services/perfil_negocio_service.dart';
import '../../data/models/onboarding_inicial_model.dart';
import '../../data/models/perfil_negocio_model.dart';
import '../../domain/services/usuario/usuario_service.dart';
import '../../l10n/perfil_negocio_texts.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/onboarding_inicial_provider.dart';
import '../../providers/perfil_negocio_editor_controller.dart';
import '../../core/utils/onboarding_input.dart';
import '../components/web/six_web_select_field.dart';
import '../components/web/perfil_negocio_web_form.dart';
import '../theme/web_theme_tokens.dart';

class OnboardingInicialWebPage extends StatefulWidget {
  const OnboardingInicialWebPage({
    super.key,
    required this.onCompleted,
    this.createPerfilService = PerfilNegocioService.new,
  });

  final VoidCallback onCompleted;
  final PerfilNegocioService Function() createPerfilService;

  @override
  State<OnboardingInicialWebPage> createState() =>
      _OnboardingInicialWebPageState();
}

class _OnboardingInicialWebPageState extends State<OnboardingInicialWebPage> {
  final _apelidoKey = GlobalKey<FormFieldState<String>>();
  final _apelido = TextEditingController();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _empresaController = TextEditingController();

  bool _initialized = false;
  bool _progressive = false;
  bool _perfilBootstrapStarted = false;
  int _step = -1; // Language precedes the numbered profile steps.
  String? _errorKey;
  PerfilNegocioEditorController? _perfilController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final OnboardingInicialModel? estado =
        context.read<OnboardingInicialProvider>().estado;
    if (estado == null) return;

    _initialized = true;
    if (estado.novoFluxo) return;
    _nomeController.text = estado.nomeUsuario;
    _apelido.text = estado.nomeDeGuerra;
    if (estado.corrigirNomeDeGuerra) _step = 0;
    _empresaController.text = estado.nomeEmpresa;

    if (estado.configurarEmpresa) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _inicializarPerfil());
    }
  }

  Future<void> _inicializarPerfil() async {
    if (!mounted || _perfilBootstrapStarted) return;
    _perfilBootstrapStarted = true;
    final PerfilNegocioService service = widget.createPerfilService();
    try {
      final String empresaId = await service.empresaAtual();
      if (!mounted) {
        service.dispose();
        return;
      }
      final PerfilNegocioEditorController controller =
          PerfilNegocioEditorController(
            empresaId: empresaId,
            service: service,
            permitirMultiplo: true,
          );
      controller.addListener(_onPerfilChanged);
      setState(() => _perfilController = controller);
      await controller.carregar();
      if (controller.podeEditar) controller.ativarSelecaoMultipla();
    } catch (_) {
      service.dispose();
      if (mounted) {
        setState(() => _errorKey = 'initialOnboarding.saveError');
      }
    }
  }

  void _onPerfilChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _apelido.dispose();
    _nomeController.dispose();
    _empresaController.dispose();
    _perfilController?.removeListener(_onPerfilChanged);
    _perfilController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final OnboardingInicialProvider provider =
        context.watch<OnboardingInicialProvider>();
    final OnboardingInicialModel? estado = provider.estado;
    if (estado == null) return const SizedBox.shrink();
    if (estado.novoFluxo || (_progressive && provider.mostrandoSucesso)) {
      _progressive = true;
      return OnboardingProgressiveWeb(
        key: ValueKey(provider.revisaoRascunho),
        estado: estado,
        onCompleted: widget.onCompleted,
      );
    }

    final int totalSteps = estado.configurarEmpresa ? 4 : 1;
    final bool finalStep = _step == totalSteps - 1;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xff0a1754),
          image: DecorationImage(
            image: AssetImage('assets/images/first_access/ribbon.webp'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 920;
              final inset = wide ? 32.0 : 16.0;
              return Padding(
                padding: EdgeInsets.all(inset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/sixoapp_splash_symbol.png',
                          width: 38,
                          height: 38,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'SixoApp',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Align(
                        alignment:
                            wide ? Alignment.centerRight : Alignment.center,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: wide ? constraints.maxWidth * .45 : 560,
                          ),
                          child: Material(
                            borderRadius: BorderRadius.circular(20),
                            color: Color.alphaBlend(
                              const Color(0x18709dff),
                              tokens.surfaceElevated,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Padding(
                              padding: EdgeInsets.all(wide ? 28 : 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Flexible(
                                    child: SingleChildScrollView(
                                      key: ValueKey(_step),
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween(begin: 0.0, end: 1.0),
                                        duration: Duration(
                                          milliseconds:
                                              MediaQuery.disableAnimationsOf(
                                                    context,
                                                  )
                                                  ? 0
                                                  : 180,
                                        ),
                                        builder:
                                            (_, value, child) => Opacity(
                                              opacity: value,
                                              child: child,
                                            ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            if (_step < 0)
                                              _languageStep(context)
                                            else ...[
                                              _header(context, totalSteps),
                                              const SizedBox(height: 18),
                                              if (_step == 0)
                                                _identityStep(context, estado)
                                              else if (_perfilController ==
                                                  null)
                                                const Center(
                                                  child:
                                                      CircularProgressIndicator(),
                                                )
                                              else
                                                PerfilNegocioWebForm(
                                                  controller:
                                                      _perfilController!,
                                                  etapa: _step - 1,
                                                ),
                                            ],
                                            if (_errorKey != null) ...[
                                              const SizedBox(height: 12),
                                              _error(context),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  if (_step < 0)
                                    FilledButton.icon(
                                      onPressed:
                                          () => setState(() => _step = 0),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xff123df1,
                                        ),
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(0, 52),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.arrow_forward_rounded,
                                      ),
                                      label: Text(
                                        perfilNegocioText(context, 'continue'),
                                      ),
                                    )
                                  else
                                    _actions(
                                      context,
                                      estado,
                                      finalStep,
                                      provider.salvando,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, int totalSteps) {
    final tokens = WebThemeTokens.of(context);
    final label =
        "${context.t('initialOnboarding.step')} ${_step + 1} "
        "${context.t('initialOnboarding.of')} $totalSteps";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: tokens.secondaryText)),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (_step + 1) / totalSteps,
          color: tokens.info,
          semanticsLabel: label,
        ),
      ],
    );
  }

  Widget _identityStep(BuildContext context, OnboardingInicialModel estado) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.t(
            estado.corrigirNomeDeGuerra
                ? 'nickname.update'
                : 'initialOnboarding.identityTitle',
          ),
          style: TextStyle(
            color: tokens.primaryText,
            fontSize: 29,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('initialOnboarding.identitySubtitle'),
          style: TextStyle(color: tokens.secondaryText, height: 1.45),
        ),
        const SizedBox(height: 22),
        if (!estado.corrigirNomeDeGuerra)
          _field(
            controller: _nomeController,
            label: context.t('initialOnboarding.userName'),
            icon: Icons.person_outline_rounded,
          ),
        const SizedBox(height: 13),
        CampoNomeDeGuerra(
          controller: _apelido,
          fieldKey: _apelidoKey,
          decoration: _decoration(
            context.t('nickname.label'),
            Icons.badge_outlined,
          ),
        ),
        if (estado.configurarEmpresa) ...<Widget>[
          const SizedBox(height: 13),
          _field(
            controller: _empresaController,
            label: context.t('initialOnboarding.companyName'),
            icon: Icons.storefront_outlined,
          ),
          const SizedBox(height: 16),
          Text(
            perfilNegocioText(context, 'notice'),
            style: TextStyle(color: tokens.secondaryText, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _languageStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t('initialOnboarding.languageTitle'),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('initialOnboarding.languagePrompt'),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        SixWebSelectField(
          key: const Key('onboarding-language'),
          showInlineLabel: false,
          label: 'Idioma / Language',
          value:
              context
                  .watch<LocaleSettingsProvider>()
                  .currentLocale
                  .languageCode,
          items: const ['pt', 'en', 'es'],
          itemLabel:
              (v) =>
                  const {
                    'pt': 'Português',
                    'en': 'English',
                    'es': 'Español',
                  }[v]!,
          onSelected:
              (v) => _changeLanguage(
                const {
                  'pt': Locale('pt', 'BR'),
                  'en': Locale('en', 'US'),
                  'es': Locale('es', 'ES'),
                }[v]!,
              ),
        ),
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return TextField(
      maxLength: OnboardingInput.nome,
      maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
      inputFormatters: [OnboardingInput.formatter(OnboardingInput.nome)],
      buildCounter: EntradaPessoa.contador,
      controller: controller,
      style: TextStyle(color: tokens.primaryText, fontWeight: FontWeight.w600),
      decoration: _decoration(label, icon),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: tokens.secondaryText),
      filled: true,
      fillColor: tokens.inputBackground,
      prefixIcon: Icon(icon, color: tokens.info),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: tokens.info, width: 1.6),
      ),
    );
  }

  Widget _error(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.danger.withValues(alpha: 0.28)),
      ),
      child: Text(
        context.t(_errorKey!),
        style: TextStyle(color: tokens.primaryText, fontSize: 13),
      ),
    );
  }

  Widget _actions(
    BuildContext context,
    OnboardingInicialModel estado,
    bool finalStep,
    bool saving,
  ) {
    final tokens = WebThemeTokens.of(context);
    final bool profileLoading =
        _step > 0 &&
        (_perfilController == null ||
            _perfilController!.carregando ||
            _perfilController!.catalogo == null);

    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.end,
      spacing: 10,
      overflowSpacing: 8,
      children: <Widget>[
        if (!estado.corrigirNomeDeGuerra)
          OutlinedButton.icon(
            onPressed: saving ? null : () => setState(() => _step--),
            icon: const Icon(Icons.arrow_back_rounded),
            label: Text(perfilNegocioText(context, 'back')),
          ),
        FilledButton.icon(
          onPressed:
              saving || profileLoading
                  ? null
                  : finalStep
                  ? () => _finish(estado)
                  : () => _next(estado),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.info,
            foregroundColor: tokens.onInfo,
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 16),
          ),
          icon:
              saving
                  ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.onInfo,
                    ),
                  )
                  : Icon(
                    finalStep
                        ? Icons.auto_awesome_rounded
                        : Icons.arrow_forward_rounded,
                  ),
          label: Text(
            finalStep
                ? context.t('initialOnboarding.start')
                : perfilNegocioText(context, 'continue'),
          ),
        ),
      ],
    );
  }

  void _next(OnboardingInicialModel estado) {
    if (_step == 0) {
      if (!_validateIdentity(estado)) return;
      setState(() {
        _step = 1;
        _errorKey = null;
      });
      return;
    }
    final PerfilNegocioEditorController? controller = _perfilController;
    if (controller == null || !controller.validarEtapa(_step - 1)) return;
    setState(() {
      _step++;
      _errorKey = null;
    });
  }

  Future<void> _finish(OnboardingInicialModel estado) async {
    if (!_validateIdentity(estado)) return;

    AtualizarPerfilNegocioRequest? perfilRequest;
    if (estado.configurarEmpresa) {
      final PerfilNegocioEditorController? controller = _perfilController;
      if (controller == null || !controller.validarEtapa(2)) return;
      perfilRequest = controller.preparar();
      if (perfilRequest == null) return;
    }

    final Set<String> atividades =
        perfilRequest?.perfil.atividades ?? const <String>{};
    try {
      await context.read<OnboardingInicialProvider>().concluir(
        ConcluirOnboardingInicialRequest(
          idiomaPreferencial:
              context
                  .read<LocaleSettingsProvider>()
                  .currentLocale
                  .toLanguageTag(),
          nomeUsuario:
              _nomeController.text.trim().isEmpty
                  ? _apelido.text.trim()
                  : _nomeController.text.trim(),
          corrigirNomeDeGuerra: estado.corrigirNomeDeGuerra,
          nomeDeGuerra: NomeDeGuerra.normalizar(_apelido.text),
          nomeEmpresa: _empresaController.text.trim(),
          realizaVendas:
              perfilRequest == null
                  ? estado.realizaVendas
                  : atividades.contains('VENDA_PRODUTOS'),
          prestaServicosTecnicos:
              perfilRequest == null
                  ? estado.prestaServicosTecnicos
                  : atividades.contains('REPAROS_MANUTENCAO'),
          perfilNegocio: perfilRequest,
        ),
      );
      await Future.wait<void>(<Future<void>>[
        UsuarioService().buscarDadosDoUsuario_atualizaProviders().then((_) {}),
        EmpresaService().buscarDadosDaEmpresa().then((_) {}),
      ]);
      if (!mounted) return;
      if (estado.podeConfigurarEmpresa && !estado.corrigirNomeDeGuerra) {
        await context.read<LocaleSettingsProvider>().refreshCompanyConfig();
      }
      if (!mounted) return;
      widget.onCompleted();
    } catch (_) {
      if (mounted) {
        setState(() => _errorKey = 'initialOnboarding.saveError');
      }
    }
  }

  bool _validateIdentity(OnboardingInicialModel estado) {
    if (!estado.corrigirNomeDeGuerra &&
        (_nomeController.text.trim().isEmpty ||
            !OnboardingInput.cabe(
              _nomeController.text,
              OnboardingInput.nome,
            ))) {
      setState(() => _errorKey = 'initialOnboarding.userNameRequired');
      return false;
    }
    if (!NomeDeGuerra.valido(_apelido.text)) {
      _apelidoKey.currentState?.validate();
      setState(() => _errorKey = null);
      return false;
    }
    if (estado.configurarEmpresa &&
        (_empresaController.text.trim().isEmpty ||
            !OnboardingInput.cabe(
              _empresaController.text,
              OnboardingInput.nome,
            ))) {
      setState(() => _errorKey = 'initialOnboarding.companyNameRequired');
      return false;
    }
    return true;
  }

  Future<void> _changeLanguage(Locale locale) async {
    final settings = context.read<LocaleSettingsProvider>();
    if (settings.currentLocale == locale) return;
    setState(() => _errorKey = null);
    await settings.previewOnboardingLocale(locale);
  }
}
