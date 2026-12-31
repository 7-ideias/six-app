part of 'onboarding_progressive_screen.dart';

class OnboardingProgressiveWeb extends OnboardingProgressiveScreen {
  const OnboardingProgressiveWeb({
    super.key,
    required super.estado,
    required super.onCompleted,
  });
  @override
  State<OnboardingProgressiveScreen> createState() =>
      _OnboardingProgressiveWebState();
}

class _OnboardingProgressiveWebState extends _OnboardingProgressiveScreenState {
  @override
  String get platform => 'WEB';
  @override
  double get illustrationHeight => 150;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      backgroundColor: const Color(0xff0a1754),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760, maxHeight: 820),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _buildCard(WebThemeTokens.of(context).surfaceElevated, 28),
            ),
          ),
        ),
      ),
    ),
  );
  @override
  void _plans() {
    showSubscriptionWebDialog(context);
  }

  @override
  void _route() {
    setOnboardingBrowserStep(_OnboardingProgressiveScreenState.etapas[_etapa]);
  }

  @override
  void _clearRoute() {
    setOnboardingBrowserStep(null);
  }

  @override
  void _abrirCida() {
    showSixWebDialog<void>(
      context: context,
      builder:
          (ctx) => Dialog(
            child: SizedBox(
              width: 520,
              height: 640,
              child: AiAssistantPanel(
                modulo: 'onboarding',
                telaAtual:
                    'onboarding/${_OnboardingProgressiveScreenState.etapas[_etapa]}',
                onClose: () => Navigator.of(ctx).pop(),
              ),
            ),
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
  }) => SixWebSelectField(
    label: label,
    value: value,
    items: {...values, value}.toList(),
    itemLabel: itemLabel,
    onSelected: changed,
  );
  @override
  Future<String?> _escolherOrigem() => showSixWebDialog<String>(
    context: context,
    builder:
        (ctx) => SimpleDialog(
          title: Text(
            tr('Copiar configuração', 'Copy settings', 'Copiar configuración'),
          ),
          children:
              _origens
                  .map(
                    (e) => SimpleDialogOption(
                      onPressed: () => Navigator.pop(ctx, e.idUnicoDaEmpresa),
                      child: Text(e.nomeFantasia),
                    ),
                  )
                  .toList(),
        ),
  );
  @override
  Future<bool?> _confirmarCopia() => showSixWebDialog<bool>(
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
