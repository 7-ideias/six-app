import '../../l10n/directory_text.dart';
import '../controllers/sixo_directory.dart';
import '../components/directory_controls.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/components/ultimo_login_pill.dart';
import 'package:sixpos/core/services/admin_portal_service.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

import '../components/mobile/agenda_email_reenvio_mobile_button.dart';
import 'usuario_sixo_detalhe_mobile_screen.dart';

class UsuariosSixoMobileScreen extends StatefulWidget {
  const UsuariosSixoMobileScreen({super.key, this.service});

  final AdminPortalService? service;

  @override
  State<UsuariosSixoMobileScreen> createState() =>
      _UsuariosSixoMobileScreenState();
}

class _UsuariosSixoMobileScreenState extends State<UsuariosSixoMobileScreen> {
  late final AdminPortalService _service =
      widget.service ?? AdminPortalService();
  final TextEditingController _searchController = TextEditingController();

  final directory = SixoDirectory();
  void changed() {
    if (mounted) setState(() {});
  }

  bool _requestStarted = false;
  bool _loading = false;
  String? _error;
  List<AdminUsuarioEmpresaAtiva> _users = const <AdminUsuarioEmpresaAtiva>[];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startRequestIfAllowed();
    });
  }

  @override
  void dispose() {
    directory.dispose();
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _onSearchChanged() => setState(() {});

  void _startRequestIfAllowed() {
    final bool isSuper =
        context.read<ColaboradorAutorizacoesProvider>().ehSuperUsuario;
    if (!isSuper || _requestStarted) return;
    directory.restore('mobile', changed);
    _requestStarted = true;
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    if (!context.read<ColaboradorAutorizacoesProvider>().ehSuperUsuario) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<AdminUsuarioEmpresaAtiva> users =
          await _service.listarUsuariosSixo();
      if (!mounted) return;
      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'usuariosSixo.loadError';
        _loading = false;
      });
    }
  }

  Future<void> _openUser(AdminUsuarioEmpresaAtiva user) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder:
            (_) => UsuarioSixoDetalheMobileScreen(
              usuario: user,
              service: _service,
            ),
      ),
    );
    if (mounted) await _loadUsers();
  }

  List<AdminUsuarioEmpresaAtiva> get _filteredUsers =>
      directory.results(_users, _searchController.text);
  Widget filters() => DirectoryFilters(
    directory,
    directory.results(_users, _searchController.text, filtered: false),
    changed,
  );

  @override
  Widget build(BuildContext context) {
    final bool isSuper =
        context.watch<ColaboradorAutorizacoesProvider>().ehSuperUsuario;
    if (isSuper && !_requestStarted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startRequestIfAllowed();
      });
    }

    return SixMobilePageShell(
      title: context.t('usuariosSixo.title', fallback: 'Usuários do Sixo'),
      backgroundColor: SixMobilePalette.backgroundLight,
      primaryColor: SixMobilePalette.primaryLight,
      secondaryColor: SixMobilePalette.secondaryLight,
      accentColor: SixMobilePalette.accentLight,
      actions: <Widget>[
        if (isSuper)
          IconButton(
            onPressed: _loading ? null : _loadUsers,
            tooltip: context.t('common.refresh', fallback: 'Atualizar'),
            icon: const Icon(Icons.refresh_rounded),
          ),
      ],
      bodyBuilder: (
        BuildContext context,
        ScrollController scrollController,
        double topInset,
      ) {
        return ListView(
          controller: scrollController,
          padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 32),
          children: <Widget>[
            if (!isSuper)
              _MobileMessageCard(
                icon: Icons.lock_outline_rounded,
                title: context.t(
                  'usuariosSixo.forbiddenTitle',
                  fallback: 'Acesso exclusivo para SUPER',
                ),
                message: context.t(
                  'usuariosSixo.forbiddenMessage',
                  fallback:
                      'Seu perfil não possui permissão para consultar os usuários do Sixo.',
                ),
              )
            else ...<Widget>[
              _buildSummary(context),
              const SizedBox(height: 14),
              _buildSearch(context),
              const SizedBox(height: 10),
              filters(),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.view_column_outlined),
                    label: Text(directoryText(context, 'columns')),
                    onPressed: () async {
                      final keys = await showModalBottomSheet<Set<String>>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        builder:
                            (_) => FractionallySizedBox(
                              heightFactor: .8,
                              child: SafeArea(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: DirectoryColumns(directory),
                                ),
                              ),
                            ),
                      );
                      if (keys != null && mounted) {
                        setState(() => directory.columns(keys));
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    icon: Icon(
                      directory.desc
                          ? Icons.arrow_downward
                          : Icons.arrow_upward,
                    ),
                    label: Text(directoryText(context, directory.sort)),
                    onPressed: () async {
                      final key = await showModalBottomSheet<String>(
                        context: context,
                        useSafeArea: true,
                        showDragHandle: true,
                        builder:
                            (ctx) => SafeArea(
                              child: ListView(
                                shrinkWrap: true,
                                children: [
                                  for (final f in fields.where(
                                    directory.visible.contains,
                                  ))
                                    ListTile(
                                      title: Text(directoryText(context, f)),
                                      selected: directory.sort == f,
                                      trailing:
                                          directory.sort == f
                                              ? Icon(
                                                directory.desc
                                                    ? Icons.arrow_downward
                                                    : Icons.arrow_upward,
                                              )
                                              : null,
                                      onTap: () => Navigator.pop(ctx, f),
                                    ),
                                ],
                              ),
                            ),
                      );
                      if (key != null && mounted) {
                        setState(() => directory.order(key));
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _buildContent(context),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSummary(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Semantics(
      container: true,
      label: context.t(
        'usuariosSixo.summarySemantics',
        fallback: 'Resumo dos usuários cadastrados no Sixo',
      ),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: colors.border),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.navigationShadow,
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: colors.softAccentSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.hub_outlined, color: colors.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.t(
                      'usuariosSixo.summaryTitle',
                      fallback: 'Base global de usuários',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.titleText,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.t(
                      'usuariosSixo.summarySubtitle',
                      fallback:
                          'Consulta protegida pelo perfil SUPER do token.',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.mutedText,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                SixAnimatedNumberText(
                  value: _users.length.toString(),
                  style: TextStyle(
                    color: colors.accent,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  context.t('usuariosSixo.totalLabel', fallback: 'usuários'),
                  style: TextStyle(
                    color: colors.mutedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return TextField(
      inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: context.t(
          'usuariosSixo.searchHint',
          fallback: 'Buscar por nome, e-mail, celular ou perfil',
        ),
        prefixIcon: Icon(Icons.search_rounded, color: colors.mutedText),
        suffixIcon:
            _searchController.text.isEmpty
                ? null
                : IconButton(
                  onPressed: _searchController.clear,
                  tooltip: context.t('common.clear', fallback: 'Limpar'),
                  icon: const Icon(Icons.close_rounded),
                ),
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: colors.border),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_loading) {
      return const _MobileUsersLoading(
        key: ValueKey<String>('sixo-users-loading'),
      );
    }
    if (_error != null) {
      return _MobileMessageCard(
        key: const ValueKey<String>('sixo-users-error'),
        icon: Icons.cloud_off_outlined,
        title: context.t(
          'usuariosSixo.loadErrorTitle',
          fallback: 'Não foi possível carregar os usuários',
        ),
        message: context.t(
          'usuariosSixo.loadError',
          fallback: 'Verifique sua conexão e tente novamente.',
        ),
        actionLabel: context.t('common.tryAgain', fallback: 'Tentar novamente'),
        onAction: _loadUsers,
      );
    }

    final List<AdminUsuarioEmpresaAtiva> users = _filteredUsers;
    if (users.isEmpty) {
      return _MobileMessageCard(
        key: const ValueKey<String>('sixo-users-empty'),
        icon: Icons.person_search_outlined,
        title: context.t(
          'usuariosSixo.emptyTitle',
          fallback: 'Nenhum usuário encontrado',
        ),
        message: context.t(
          'usuariosSixo.emptyMessage',
          fallback: 'Ajuste a busca para consultar outros usuários.',
        ),
      );
    }

    return Column(
      key: const ValueKey<String>('sixo-users-list'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
          child: Text(
            '${users.length} ${context.t('usuariosSixo.resultsLabel', fallback: 'encontrados')}',
            style: TextStyle(
              color: context.sixMobileColors.mutedText,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        for (int index = 0; index < users.length; index++)
          SixStaggeredEntry(
            delay: Duration(milliseconds: index.clamp(0, 8).toInt() * 28),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MobileSixoUserCard(
                user: users[index],
                service: _service,
                visible: directory.visible,
                onTap: () => _openUser(users[index]),
              ),
            ),
          ),
      ],
    );
  }
}

class _MobileSixoUserCard extends StatelessWidget {
  const _MobileSixoUserCard({
    required this.user,
    required this.visible,
    required this.service,
    required this.onTap,
  });

  final AdminUsuarioEmpresaAtiva user;
  final Set<String> visible;
  final AdminPortalService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    final String name =
        user.nomeExibicao.trim().isEmpty
            ? context.t(
              'usuariosSixo.userFallback',
              fallback: 'Usuário do Sixo',
            )
            : user.nomeExibicao.trim();
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _details(context, colors, name),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: AgendaEmailReenvioMobileButton(
              service: service,
              idUsuario: user.identificador,
            ),
          ),
        ],
      ),
    );
  }

  Widget _details(
    BuildContext context,
    SixMobileColorScheme colors,
    String name,
  ) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final success =
        dark ? SixMobilePalette.successDark : SixMobilePalette.successLight;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: colors.titleText,
                    ),
                  ),
                ),
                if (visible.contains('role'))
                  DirectoryBadge(
                    directoryText(context, user.isAdmin ? 'admin' : 'other'),
                    colors.accent,
                  ),
                const Icon(Icons.chevron_right),
              ],
            ),
            for (final key in ['email', 'phone', 'id'].where(visible.contains))
              if (user.value(key).toString().isNotEmpty)
                SelectableText(
                  user.value(key).toString(),
                  style: TextStyle(color: colors.mutedText),
                ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final key in [
                  'total',
                  'admins',
                  'staff',
                  'paid',
                  'unpaid',
                  'manual',
                  'trial',
                ].where(visible.contains))
                  DirectoryBadge(
                    '${directoryText(context, key)} · ${user.value(key)}',
                    user.value(key) == 0
                        ? colors.mutedText
                        : key == 'paid'
                        ? success
                        : key == 'unpaid'
                        ? colors.error
                        : colors.accent,
                  ),
                if (visible.contains('last'))
                  UltimoLoginPill(
                    ultimoLoginEm: user.ultimoLoginEm,
                    hojeColor: success,
                    recenteColor: colors.accent,
                    antigoColor:
                        dark
                            ? SixMobilePalette.warningDark
                            : SixMobilePalette.warningLight,
                    semRegistroColor: colors.mutedText,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileUsersLoading extends StatelessWidget {
  const _MobileUsersLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Semantics(
      container: true,
      liveRegion: true,
      label: context.t(
        'usuariosSixo.loading',
        fallback: 'Carregando usuários do Sixo',
      ),
      child: Column(
        children: List<Widget>.generate(4, (int index) {
          return Container(
            height: 112,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  CircleAvatar(radius: 23, backgroundColor: colors.iconSurface),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _MobileLoadingLine(widthFactor: 0.56),
                        const SizedBox(height: 12),
                        _MobileLoadingLine(widthFactor: 0.84),
                        const SizedBox(height: 8),
                        _MobileLoadingLine(widthFactor: 0.68),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MobileLoadingLine extends StatelessWidget {
  const _MobileLoadingLine({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: context.sixMobileColors.iconSurface,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _MobileMessageCard extends StatelessWidget {
  const _MobileMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 34, color: colors.mutedText),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.titleText,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.mutedText, height: 1.4),
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
