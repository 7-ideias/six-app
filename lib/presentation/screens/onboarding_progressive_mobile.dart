part of 'onboarding_progressive_screen.dart';

class OnboardingProgressiveMobile extends OnboardingProgressiveScreen {
  const OnboardingProgressiveMobile({
    super.key,
    required super.estado,
    required super.onCompleted,
  });
  @override
  State<OnboardingProgressiveScreen> createState() =>
      _OnboardingProgressiveMobileState();
}

class _OnboardingProgressiveMobileState
    extends _OnboardingProgressiveScreenState {
  @override
  String get platform => 'MOBILE';
  @override
  double get illustrationHeight => 100;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      backgroundColor: context.sixMobileColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: _buildCard(context.sixMobileColors.surface, 18),
        ),
      ),
    ),
  );
  @override
  void _plans() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubscriptionMobileScreen(companyId: _empresaId),
      ),
    );
  }

  @override
  void _route() {}
  @override
  void _clearRoute() {}
  @override
  void _abrirCida() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => AiAssistantMobileScreen(
            modulo: 'onboarding',
            telaAtual:
                'onboarding/${_OnboardingProgressiveScreenState.etapas[_etapa]}',
          ),
    );
  }

  @override
  Widget _select(
    String label,
    String value,
    List<String> values,
    ValueChanged<String> changed, {
    String Function(String)? itemLabel,
  }) => SixMobileSelectionField(
    label: label,
    value: itemLabel?.call(value) ?? value,
    icon: Icons.tune,
    onTap: () async {
      final v = await showSixMobileSelectionSheet<String>(
        context: context,
        title: label,
        options:
            {...values, value}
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
  @override
  Future<String?> _escolherOrigem() => showSixMobileSelectionSheet<String>(
    context: context,
    title: tr('Copiar configuração', 'Copy settings', 'Copiar configuración'),
    options:
        _origens
            .map(
              (e) => SixMobileSelectionOption(
                value: e.idUnicoDaEmpresa,
                title: e.nomeFantasia,
              ),
            )
            .toList(),
    selectedValue: null,
    emptyTitle: tr('Nenhuma empresa', 'No businesses', 'Ninguna empresa'),
  );
  @override
  Future<bool?> _confirmarCopia() => showDialog<bool>(
    context: context,
    builder: (ctx) {
      final dialog = AlertDialog(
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
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr('Cancelar', 'Cancel', 'Cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr('Copiar', 'Copy', 'Copiar')),
          ),
        ],
      );
      return dialog;
    },
  );
}
