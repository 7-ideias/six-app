import '../../l10n/directory_text.dart';
import '../controllers/sixo_directory.dart';
import '../components/directory_controls.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../components/web/directory_table.dart';
import '../components/web/six_web_modal_route.dart';
import 'package:sixpos/core/services/admin_portal_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/data/models/web_header_assets_model.dart';
import 'package:sixpos/presentation/components/web/six_managed_web_hero.dart';
import 'package:sixpos/presentation/components/web_dashboard_widgets.dart';
import 'package:sixpos/presentation/layouts/six_web_page_shell.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

import 'usuario_sixo_detalhe_web_page.dart';

class UsuariosSixoWebPage extends StatefulWidget {
  const UsuariosSixoWebPage({super.key, this.service});

  final AdminPortalService? service;

  @override
  State<UsuariosSixoWebPage> createState() => _UsuariosSixoWebPageState();
}

class _UsuariosSixoWebPageState extends State<UsuariosSixoWebPage> {
  late final AdminPortalService _service =
      widget.service ?? AdminPortalService();
  final TextEditingController _searchController = TextEditingController();

  final directory = SixoDirectory();
  void changed() {
    if (mounted) setState(() {});
  }

  bool _requestStarted = false;
  bool _loading = false;

  bool _loadFailed = false;
  List<AdminUsuarioEmpresaAtiva> _users = const <AdminUsuarioEmpresaAtiva>[];
  AdminUsuarioEmpresaAtiva? _selectedUser;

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
    directory.restore('web', changed);
    _requestStarted = true;
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    if (!context.read<ColaboradorAutorizacoesProvider>().ehSuperUsuario) {
      return;
    }
    setState(() {
      _loading = true;
      _loadFailed = false;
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
        _loadFailed = true;
        _loading = false;
      });
    }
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
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    if (isSuper && _selectedUser != null) {
      return UsuarioSixoDetalheWebPage(
        usuario: _selectedUser!,
        service: _service,
        onBack: () {
          setState(() => _selectedUser = null);
          _loadUsers();
        },
        onChanged: (_) {
          _loadUsers();
        },
      );
    }

    return Material(
      color: tokens.workspaceBackground,
      child: SixWebPageShell.scrollable(
        child: Column(
          children: <Widget>[
            SixWebPageInset(
              child: SixManagedWebHero(
                page: WebHeaderAssetPage.usuariosSixo,
                icon: Icons.hub_outlined,
                title: context.t(
                  'usuariosSixo.title',
                  fallback: 'Usuários do Sixo',
                ),
                subtitle: context.t(
                  'usuariosSixo.subtitle',
                  fallback:
                      'Consulte os usuários cadastrados com acesso exclusivo para o perfil SUPER.',
                ),
                actions: <Widget>[
                  if (isSuper)
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _loadUsers,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(
                        context.t('common.refresh', fallback: 'Atualizar'),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SixWebPageBody(
                child:
                    isSuper
                        ? _buildAllowedContent(context)
                        : SixWebPageInset(
                          child: _WebMessageState(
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
                          ),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllowedContent(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Padding(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * .55,
                ),
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    children: [
                      SixWebPageInset(
                        child: _buildToolbar(
                          context,
                          SixWebPageInsets.contentWidth(context, constraints) <
                              720,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SixWebPageInset(child: filters()),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _buildContent(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildToolbar(BuildContext context, bool compact) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Widget total = SixWebKpiCard(
      icon: Icons.groups_2_outlined,
      label: context.t(
        'usuariosSixo.totalRegistered',
        fallback: 'Usuários cadastrados',
      ),
      value: _users.length.toDouble(),
      formatter: (double value) => value.round().toString(),
      highlight: true,
    );
    final Widget search = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: TextField(
        inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
        controller: _searchController,
        decoration: InputDecoration(
          hintText: context.t(
            'usuariosSixo.searchHint',
            fallback: 'Buscar por nome, e-mail, celular ou perfil',
          ),
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon:
              _searchController.text.isEmpty
                  ? null
                  : IconButton(
                    onPressed: _searchController.clear,
                    tooltip: context.t('common.clear', fallback: 'Limpar'),
                    icon: const Icon(Icons.close_rounded),
                  ),
          filled: true,
          fillColor: tokens.inputBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: tokens.cardBorder),
          ),
        ),
      ),
    );

    final filter = OutlinedButton.icon(
      icon: const Icon(Icons.view_column_outlined),
      label: Text(directoryText(context, 'columns')),
      onPressed: () async {
        final keys = await showSixWebDialog<Set<String>>(
          context: context,
          builder:
              (_) => Dialog(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                    maxHeight: 620,
                  ),
                  child: DirectoryColumns(directory),
                ),
              ),
        );
        if (keys != null && mounted) setState(() => directory.columns(keys));
      },
    );
    if (compact) {
      return Column(
        children: <Widget>[
          SizedBox(height: 108, child: total),
          SixWebPageShell.sectionGap,
          search,
          Align(alignment: Alignment.centerLeft, child: filter),
        ],
      );
    }
    return Row(
      children: <Widget>[
        SizedBox(width: 280, height: 108, child: total),
        SixWebPageShell.columnGap,
        Expanded(child: search),
        SixWebPageShell.columnGap,
        filter,
      ],
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_loading) {
      return Semantics(
        container: true,
        liveRegion: true,
        label: context.t(
          'usuariosSixo.loading',
          fallback: 'Carregando usuários do Sixo',
        ),
        child: SixWebPageScrollArea(
          child: ListView.separated(
            key: const ValueKey<String>('sixo-users-web-loading'),
            itemCount: 5,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, _) => const SixWebLoadingBlock(height: 112),
          ),
        ),
      );
    }
    if (_loadFailed) {
      return SixWebPageInset(
        child: _WebMessageState(
          key: const ValueKey<String>('sixo-users-web-error'),
          icon: Icons.cloud_off_outlined,
          title: context.t(
            'usuariosSixo.loadErrorTitle',
            fallback: 'Não foi possível carregar os usuários',
          ),
          message: context.t(
            'usuariosSixo.loadError',
            fallback: 'Verifique sua conexão e tente novamente.',
          ),
          actionLabel: context.t(
            'common.tryAgain',
            fallback: 'Tentar novamente',
          ),
          onAction: _loadUsers,
        ),
      );
    }

    final List<AdminUsuarioEmpresaAtiva> users = _filteredUsers;
    if (users.isEmpty) {
      return SixWebPageInset(
        child: _WebMessageState(
          key: const ValueKey<String>('sixo-users-web-empty'),
          icon: Icons.person_search_outlined,
          title: context.t(
            'usuariosSixo.emptyTitle',
            fallback: 'Nenhum usuário encontrado',
          ),
          message: context.t(
            'usuariosSixo.emptyMessage',
            fallback: 'Ajuste a busca para consultar outros usuários.',
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey<String>('sixo-users-web-list'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SixWebPageInset(
          child: Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 10),
            child: Text(
              '${users.length} ${context.t('usuariosSixo.resultsLabel', fallback: 'encontrados')}',
              style: TextStyle(
                color: WebThemeTokens.of(context).secondaryText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        Expanded(
          child: SixWebPageInset(
            child: DirectoryTable(
              users,
              directory,
              (u) => setState(() => _selectedUser = u),
              changed,
            ),
          ),
        ),
      ],
    );
  }
}

class _WebMessageState extends StatelessWidget {
  const _WebMessageState({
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
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: tokens.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 40, color: tokens.mutedText),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.secondaryText, height: 1.45),
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
