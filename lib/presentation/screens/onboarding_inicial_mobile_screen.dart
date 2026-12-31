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
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../design_system/themes/six_mobile_palette.dart';
import '../../domain/services/usuario/usuario_service.dart';
import '../../l10n/perfil_negocio_texts.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/onboarding_inicial_provider.dart';
import '../../providers/perfil_negocio_editor_controller.dart';
import '../../core/utils/onboarding_input.dart';
import '../components/mobile/six_mobile_selection_sheet.dart';
import '../components/mobile/perfil_negocio_mobile_form.dart';

class OnboardingInicialMobileScreen extends StatefulWidget {
  const OnboardingInicialMobileScreen({super.key, required this.onCompleted});

  final ValueChanged<BuildContext> onCompleted;

  @override
  State<OnboardingInicialMobileScreen> createState() =>
      _OnboardingInicialMobileScreenState();
}

class _OnboardingInicialMobileScreenState
    extends State<OnboardingInicialMobileScreen> {
  final _apelidoKey = GlobalKey<FormFieldState<String>>();
  final _apelido = TextEditingController();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _empresaController = TextEditingController();

  bool _initialized = false;
  bool _progressive = false;
  bool _perfilBootstrapStarted = false;
  int _step = 0;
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
    if (estado.corrigirNomeDeGuerra) _step = 1;
    _empresaController.text = estado.nomeEmpresa;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (estado.configurarEmpresa) _inicializarPerfil();
    });
  }

  Future<void> _inicializarPerfil() async {
    if (_perfilBootstrapStarted) return;
    _perfilBootstrapStarted = true;
    final PerfilNegocioService service = PerfilNegocioService();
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
    final SixMobileColorScheme colors = context.sixMobileColors;
    final OnboardingInicialProvider provider =
        context.watch<OnboardingInicialProvider>();
    final OnboardingInicialModel? estado = provider.estado;
    if (estado == null) return const SizedBox.shrink();
    if (estado.novoFluxo || (_progressive && provider.mostrandoSucesso)) {
      _progressive = true;
      return OnboardingProgressiveMobile(
        key: ValueKey(provider.revisaoRascunho),
        estado: estado,
        onCompleted: () => widget.onCompleted(context),
      );
    }

    final int totalSteps = estado.configurarEmpresa ? 5 : 2;
    final bool finalStep = _step == totalSteps - 1;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: SixMobilePalette.brandNavyDeep,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/first_access/ribbon.webp'),
              fit: BoxFit.cover,
            ),
          ),
          child: SafeArea(
            bottom: true,
            child: Column(
              children: <Widget>[
                _header(context, totalSteps),
                Expanded(
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      constraints: const BoxConstraints(maxWidth: 520),
                      decoration: BoxDecoration(
                        color: Color.alphaBlend(
                          const Color(0x18709dff),
                          colors.surface,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Flexible(
                            child: ListView(
                              shrinkWrap: true,
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                25,
                                20,
                                28,
                              ),
                              children: <Widget>[
                                TweenAnimationBuilder<double>(
                                  key: ValueKey(_step),
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  duration: Duration(
                                    milliseconds:
                                        MediaQuery.disableAnimationsOf(context)
                                            ? 0
                                            : 180,
                                  ),
                                  builder:
                                      (_, value, child) =>
                                          Opacity(opacity: value, child: child),
                                  child: _content(context, estado),
                                ),
                                if (_errorKey != null) ...<Widget>[
                                  const SizedBox(height: 16),
                                  _error(context),
                                ],
                              ],
                            ),
                          ),
                          SafeArea(
                            top: false,
                            child: _actions(
                              context,
                              estado,
                              finalStep,
                              provider.salvando,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, int totalSteps) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 22),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset('assets/images/sixoapp_splash_symbol.png'),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'SixoApp',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (_step > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$_step/${totalSteps - 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_step > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                minHeight: 4,
                value: _step / (totalSteps - 1),
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  SixMobilePalette.brandCyan,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, OnboardingInicialModel estado) {
    if (_step == 0) return _languageStep(context);
    if (_step == 1) return _identityStep(context, estado);

    final PerfilNegocioEditorController? controller = _perfilController;
    if (controller == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: CircularProgressIndicator(
            color: context.sixMobileColors.accent,
          ),
        ),
      );
    }
    return PerfilNegocioMobileForm(controller: controller, etapa: _step - 2);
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
        SixMobileSelectionField(
          key: const Key('onboarding-language'),
          label: 'Idioma / Language',
          value:
              const {
                'pt': 'Português',
                'en': 'English',
                'es': 'Español',
              }[context
                  .watch<LocaleSettingsProvider>()
                  .currentLocale
                  .languageCode] ??
              'Português',
          icon: Icons.language,
          onTap: () async {
            final selected = await showSixMobileSelectionSheet<Locale>(
              context: context,
              title: context.t('initialOnboarding.languageTitle'),
              options: const [
                SixMobileSelectionOption(
                  value: Locale('pt', 'BR'),
                  title: 'Português',
                ),
                SixMobileSelectionOption(
                  value: Locale('en', 'US'),
                  title: 'English',
                ),
                SixMobileSelectionOption(
                  value: Locale('es', 'ES'),
                  title: 'Español',
                ),
              ],
              selectedValue:
                  context.read<LocaleSettingsProvider>().currentLocale,
              emptyTitle: context.t('initialOnboarding.languageTitle'),
            );
            if (mounted && selected != null) await _changeLanguage(selected);
          },
        ),
      ],
    );
  }

  Widget _identityStep(BuildContext context, OnboardingInicialModel estado) {
    final SixMobileColorScheme colors = context.sixMobileColors;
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
            color: colors.titleText,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('initialOnboarding.identitySubtitle'),
          style: TextStyle(color: colors.mutedText, fontSize: 14, height: 1.45),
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
        ],
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return TextField(
      maxLength: OnboardingInput.nome,
      maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
      inputFormatters: [OnboardingInput.formatter(OnboardingInput.nome)],
      buildCounter: EntradaPessoa.contador,
      controller: controller,
      style: TextStyle(color: colors.titleText, fontWeight: FontWeight.w700),
      decoration: _decoration(label, icon),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: colors.mutedText),
      filled: true,
      fillColor: colors.softSurface,
      prefixIcon: Icon(icon, color: colors.accent),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.accent, width: 1.5),
      ),
    );
  }

  Widget _error(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.errorBorder),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.error_outline_rounded, color: colors.error, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              context.t(_errorKey!),
              style: TextStyle(color: colors.titleText, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actions(
    BuildContext context,
    OnboardingInicialModel estado,
    bool finalStep,
    bool saving,
  ) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    final bool profileLoading =
        _step >= 2 &&
        (_perfilController == null ||
            _perfilController!.carregando ||
            _perfilController!.catalogo == null);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: <Widget>[
          if (_step > 0 && !estado.corrigirNomeDeGuerra) ...<Widget>[
            OutlinedButton(
              onPressed: saving ? null : () => setState(() => _step--),
              child: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FilledButton.icon(
              onPressed:
                  saving || profileLoading
                      ? null
                      : finalStep
                      ? () => _finish(estado)
                      : () => _next(estado),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xff123df1),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              icon:
                  saving
                      ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onAccent,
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
          ),
        ],
      ),
    );
  }

  void _next(OnboardingInicialModel estado) {
    if (_step == 0) {
      setState(() {
        _step = 1;
        _errorKey = null;
      });
      return;
    }
    if (_step == 1) {
      if (!_validateIdentity(estado)) return;
      setState(() {
        _step = 2;
        _errorKey = null;
      });
      return;
    }

    final PerfilNegocioEditorController? controller = _perfilController;
    if (controller == null || !controller.validarEtapa(_step - 2)) return;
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
      widget.onCompleted(context);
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
