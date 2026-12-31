part of 'gestao_mobile_screen.dart';

class _AreaCards extends StatefulWidget {
  const _AreaCards({
    super.key,
    required this.area,
    required this.controller,
    required this.topInset,
    required this.navigate,
    this.assets,
    this.overview,
  });
  final ManagementOverviewProvider? overview;
  final GestaoMobileArea area;
  final ScrollController controller;
  final double topInset;
  final ManagementMobileNavigate navigate;
  final GestaoMobileAssetsContextController? assets;

  @override
  State<_AreaCards> createState() => _AreaCardsState();
}

class _AreaCardsState extends State<_AreaCards> {
  late final GestaoMobileAssetsContextController assets;
  MobileCardOrderPreferenceController<String>? order;
  bool get catalog => widget.area == GestaoMobileArea.catalogo;

  @override
  void initState() {
    super.initState();
    assets = widget.assets ?? GestaoMobileAssetsContextController();
    assets.initialize();
    if (widget.area == GestaoMobileArea.financeiro) return;
    order = MobileCardOrderPreferenceController<String>(
      nomeDaTela: widget.area.name,
      ordemPadrao:
          catalog
              ? PreferenciasIndividuaisDoUsuarioModel.padraoCatalogoMobile
              : PreferenciasIndividuaisDoUsuarioModel.padraoPessoasMobile,
      selecionarOrdem:
          (prefs) =>
              catalog
                  ? prefs.ordemCardsCatalogoMobile
                  : prefs.ordemCardsPessoasMobile,
      persistirOrdem:
          (value) => UsuarioService().atualizarPreferenciasIndividuais(
            ordemCardsCatalogoMobile: catalog ? value : null,
            ordemCardsPessoasMobile: catalog ? null : value,
          ),
    )..inicializar();
  }

  @override
  void dispose() {
    order?.dispose();
    if (widget.assets == null) assets.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ColaboradorAutorizacoesProvider>();
    void open(Widget page) => widget.navigate(context, page);
    final finance = widget.area == GestaoMobileArea.financeiro;
    final cards = <GestaoMobileAssetSlot, (String, VoidCallback?)>{
      if (finance) ...{
        for (final space in auth.espacosFinanceiros)
          GestaoMobileAssetSlot.fromBackend(space)!: (
            context.t('space.$space'),
            () => open(
              FinanceiroResumoMobileScreen(
                espacoInicial: space,
                overviewProvider: widget.overview,
                onNavigate: widget.navigate,
              ),
            ),
          ),
      } else if (catalog) ...{
        if (auth.podeAcessarCatalogo)
          GestaoMobileAssetSlot.produtosServicos: (
            context.t(
              'gestao.catalog.productsServices',
              fallback: 'Produtos e Serviços',
            ),
            () => open(CatalogHealthMobileScreen()),
          ),
        if (auth.podeVerEstoqueDeProduto)
          GestaoMobileAssetSlot.estoque: (
            context.t('gestao.catalog.inventory', fallback: 'Estoque'),
            () => open(EstoqueMobileScreen()),
          ),
        if (auth.podeAcessarCatalogo) ...{
          GestaoMobileAssetSlot.catalogoVirtual: (
            context.t('catalog.publicPage.title', fallback: 'Catálogo virtual'),
            () => open(const CatalogoVirtualMobileScreen()),
          ),
          GestaoMobileAssetSlot.reservas: (
            context.t(
              'web.navigation.catalog.reservations',
              fallback: 'Reservas',
            ),
            null,
          ),
        },
      } else ...{
        GestaoMobileAssetSlot.clientes: (
          context.t('gestao.people.clients', fallback: 'Clientes'),
          () => open(ClientesUsuarioMobileScreen()),
        ),
        if (auth.podeConsultarFornecedores)
          GestaoMobileAssetSlot.fornecedores: (
            context.t('gestao.people.suppliers', fallback: 'Fornecedores'),
            () => open(const FornecedoresMobileScreen()),
          ),
        GestaoMobileAssetSlot.colaboradores: (
          context.t('gestao.people.collaborators', fallback: 'Colaboradores'),
          () => open(ColaboradoresUsuarioMobileScreen()),
        ),
        if (!auth.ehColaborador)
          GestaoMobileAssetSlot.desempenho: (
            context.t(
              'gestao.people.performance',
              fallback: 'Desempenho do colaborador',
            ),
            () => open(const DesempenhoColaboradorMobileScreen()),
          ),
      },
    };
    final showUsers =
        widget.area == GestaoMobileArea.pessoas && auth.ehSuperUsuario;
    final empresa = auth.empresaIdCarregada;
    return OnboardingModuleVisibility(
      empresa: empresa,
      builder: (context, hidden, showAll, toggle) {
        final hasHidden = cards.keys.any(
          (slot) => hidden.contains(
            OnboardingFeatureCatalog.mobileManagement[slot.backendCode],
          ),
        );
        void Function()? actionFor(GestaoMobileAssetSlot slot) {
          final action = cards[slot]?.$2;
          if (action == null) return null;
          return () {
            final code =
                OnboardingFeatureCatalog.mobileManagement[slot.backendCode];
            if (code != null) OnboardingShortcuts.registrar(empresa, code);
            action();
          };
        }

        return SafeArea(
          top: false,
          child: LayoutBuilder(
            builder:
                (context, viewport) => ListView(
                  controller: widget.controller,
                  padding: EdgeInsets.fromLTRB(16, widget.topInset + 8, 16, 24),
                  children: [
                    if (hasHidden)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: toggle,
                          icon: Icon(
                            showAll
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          label: Text(moduleToggleLabel(context, showAll)),
                        ),
                      ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final halfWidth = (constraints.maxWidth - 12) / 2;
                        final scale = MediaQuery.textScalerOf(context).scale(1);
                        final extra = (scale - 1).clamp(0.0, 2.0) * 48;
                        final minimum =
                            finance
                                ? 180.0 + extra * 2
                                : halfWidth * 1.12 + extra;
                        final rows =
                            finance ? cards.length : (cards.length + 1) ~/ 2;
                        final bannerHeight =
                            showUsers
                                ? constraints.maxWidth * 0.34 + extra
                                : 0.0;
                        final reserved = showUsers ? bannerHeight + 12 : 0.0;
                        final available =
                            viewport.maxHeight -
                            widget.topInset -
                            8 -
                            24 -
                            reserved;
                        final perRow =
                            rows > 0 && viewport.hasBoundedHeight
                                ? (available - 12 * (rows - 1)) / rows
                                : minimum;
                        final height = perRow > minimum ? perRow : minimum;
                        return ListenableBuilder(
                          listenable: Listenable.merge([order, assets]),
                          builder: (context, _) {
                            final visible = (order?.ordem ??
                                    cards.keys.map((s) => s.backendCode))
                                .map(GestaoMobileAssetSlot.fromBackend)
                                .whereType<GestaoMobileAssetSlot>()
                                .where(cards.containsKey)
                                .where(
                                  (slot) =>
                                      showAll ||
                                      !hidden.contains(
                                        OnboardingFeatureCatalog
                                            .mobileManagement[slot.backendCode],
                                      ),
                                )
                                .toList(growable: false);
                            double widthFor(GestaoMobileAssetSlot slot) {
                              final single =
                                  finance ||
                                  visible.length == 1 ||
                                  (widget.area == GestaoMobileArea.pessoas &&
                                      visible.length.isOdd &&
                                      slot == visible.last);
                              return single ? constraints.maxWidth : halfWidth;
                            }

                            return Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final slot in visible)
                                  SizedBox(
                                    key: ValueKey(slot),
                                    width: widthFor(slot),
                                    height: height,
                                    child:
                                        order == null
                                            ? SixMobileActionCard(
                                              id: slot.backendCode,
                                              title: cards[slot]!.$1,
                                              subtitle: context.t(
                                                'finance.mobile.${slot.backendCode}.description',
                                              ),
                                              onTap: actionFor(slot),
                                              url:
                                                  assets.assets
                                                      ?.asset(slot)
                                                      ?.imagemUrl,
                                            )
                                            : SixMobileReorderableCard<String>(
                                              value: slot.backendCode,
                                              onReorder: order!.reordenar,
                                              feedbackWidth: widthFor(slot),
                                              feedbackHeight: height,
                                              showHandle: false,
                                              handleColor:
                                                  context
                                                      .sixMobileColors
                                                      .mutedText,
                                              cardBuilder:
                                                  () => SixMobileActionCard(
                                                    id: slot.backendCode,
                                                    title: cards[slot]!.$1,
                                                    onTap: actionFor(slot),
                                                    url:
                                                        assets.assets
                                                            ?.asset(slot)
                                                            ?.imagemUrl,
                                                    permissao: switch (slot) {
                                                      GestaoMobileAssetSlot
                                                          .empresa =>
                                                        PermissaoColaborador
                                                            .financeiroEmpresa,
                                                      GestaoMobileAssetSlot
                                                          .pessoal =>
                                                        PermissaoColaborador
                                                            .agendaPessoal,
                                                      GestaoMobileAssetSlot
                                                          .fornecedores =>
                                                        PermissaoColaborador
                                                            .fornecedoresRead,
                                                      _ => null,
                                                    },
                                                  ),
                                            ),
                                  ),
                                if (showUsers)
                                  SizedBox(
                                    width: constraints.maxWidth,
                                    height: bannerHeight,
                                    child: SixMobileActionCard(
                                      id:
                                          GestaoMobileAssetSlot
                                              .usuariosSixo
                                              .backendCode,
                                      title: context.t(
                                        'gestao.people.sixoUsers',
                                      ),
                                      onTap:
                                          () => open(
                                            const UsuariosSixoMobileScreen(),
                                          ),
                                      url:
                                          assets.assets
                                              ?.asset(
                                                GestaoMobileAssetSlot
                                                    .usuariosSixo,
                                              )
                                              ?.imagemUrl,
                                      horizontal: true,
                                      fallbackIcon:
                                          Icons.manage_accounts_outlined,
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
          ),
        );
      },
    );
  }
}
