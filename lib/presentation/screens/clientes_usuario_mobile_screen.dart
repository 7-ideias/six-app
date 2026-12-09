import '../components/user_profile_avatar_image.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/cliente_usuario_model.dart';
import 'package:sixpos/data/services/cliente_usuario/cliente_usuario_api_client.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';
import 'package:sixpos/presentation/screens/cliente_auto_cadastro_link_section.dart';
import 'package:sixpos/presentation/screens/cliente_usuario_cadastro_mobile_screen.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class ClientesUsuarioMobileScreen extends StatefulWidget {
  const ClientesUsuarioMobileScreen({super.key, this.apiClient});

  final ClienteUsuarioApiClient? apiClient;

  @override
  State<ClientesUsuarioMobileScreen> createState() =>
      _ClientesUsuarioMobileScreenState();
}

enum _ClienteStatusFilter { todos, ativos, inativos }

class _ClientesUsuarioMobileScreenState
    extends State<ClientesUsuarioMobileScreen> {
  SixMobileColorScheme get _colors => context.sixMobileColors;
  Color get _backgroundColor => _colors.background;
  Color get _primaryColor => _colors.primary;
  Color get _secondaryColor => _colors.secondary;
  Color get _accentColor => _colors.accent;
  Color get _surfaceColor => _colors.surface;
  Color get _surfaceElevatedColor => _colors.surfaceElevated;
  Color get _softSurfaceColor => _colors.softSurface;
  Color get _softAccentColor => _colors.softAccentSurface;
  Color get _borderColor => _colors.border;
  Color get _strongBorderColor => _colors.strongBorder;
  Color get _mutedTextColor => _colors.mutedText;
  Color get _titleTextColor => _colors.titleText;
  Color get _heroShadowColor => _colors.heroShadow;
  Color get _navigationShadowColor => _colors.navigationShadow;
  Color get _errorColor => _colors.error;
  Color get _errorBorderColor => _colors.errorBorder;
  static const Color _successColor = Color(0xFF16A34A);

  late final ClienteUsuarioApiClient _api;
  final TextEditingController _search = TextEditingController();

  bool _loading = false;
  String? _erro;
  ClienteUsuarioListResponse? _response;
  String _filter = '';
  _ClienteStatusFilter _statusFilter = _ClienteStatusFilter.todos;

  List<ClienteUsuario> get _clientes =>
      _response?.clientes ?? <ClienteUsuario>[];

  String _t(String key, String fallback) => context.t(key, fallback: fallback);

  List<ClienteUsuario> get _items {
    final String term = _filter.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    return _clientes
        .where((ClienteUsuario cliente) {
          if (_statusFilter == _ClienteStatusFilter.ativos && !cliente.ativo) {
            return false;
          }
          if (_statusFilter == _ClienteStatusFilter.inativos && cliente.ativo) {
            return false;
          }
          if (term.isEmpty) {
            return true;
          }
          final String source =
              '${cliente.nome} ${cliente.documento} ${cliente.telefone} ${cliente.email} ${cliente.cidade} ${cliente.uf}'
                  .toLowerCase()
                  .replaceAll(RegExp(r'[^a-z0-9]'), '');
          return source.contains(term);
        })
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _api = widget.apiClient ?? HttpClienteUsuarioApiClient();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _erro = null;
    });

    try {
      final ClienteUsuarioListResponse data =
          await _api.listarClientesUsuario();
      if (!mounted) return;
      setState(() {
        _response = data;
        _loading = false;
      });
    } on ClienteUsuarioApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _erro = _message(error.statusCode);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _erro = 'Não foi possível carregar a lista de clientes.';
      });
    }
  }

  String _message(int code) {
    switch (code) {
      case 400:
        return 'Dados inválidos ou empresa não informada.';
      case 401:
        return 'Sessão expirada. Faça login novamente.';
      case 403:
        return 'Usuário sem vínculo com a empresa.';
      case 409:
        return 'Já existe cliente com documento ou e-mail informado.';
      default:
        return 'Erro ao carregar clientes (HTTP $code).';
    }
  }

  Future<void> _openForm({ClienteUsuario? cliente}) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder:
            (_) => ClienteUsuarioCadastroMobileScreen(
              cliente: cliente,
              apiClient: _api,
            ),
      ),
    );

    if (saved == true && mounted) {
      _reload();
    }
  }

  Future<void> _openCreateOptions() async {
    final String? action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x47000000),
      builder: (BuildContext bottomSheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: EdgeInsets.fromLTRB(18, 12, 18, 18),
              decoration: BoxDecoration(
                color: _surfaceColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _borderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  SizedBox(height: 18),
                  Text(
                    'Novo cliente',
                    style: TextStyle(
                      color: _titleTextColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Escolha como deseja iniciar o cadastro.',
                    style: TextStyle(color: _mutedTextColor, height: 1.25),
                  ),
                  SizedBox(height: 18),
                  _createOptionTile(
                    icon: Icons.person_add_alt_1_rounded,
                    title: 'Fazer cadastro',
                    subtitle: 'Abrir o formulário para cadastrar agora.',
                    onTap:
                        () => Navigator.of(
                          bottomSheetContext,
                        ).pop('manual-registration'),
                  ),
                  SizedBox(height: 10),
                  _createOptionTile(
                    icon: Icons.link_outlined,
                    title: 'Enviar ao cliente',
                    subtitle: 'Gerar, copiar ou compartilhar o link.',
                    onTap:
                        () => Navigator.of(
                          bottomSheetContext,
                        ).pop('send-to-client'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) {
      return;
    }

    if (action == 'manual-registration') {
      await _openForm();
      return;
    }

    if (action == 'send-to-client') {
      _openAutoCadastro();
    }
  }

  void _openAutoCadastro() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x47000000),
      builder: (BuildContext bottomSheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: EdgeInsets.fromLTRB(18, 12, 18, 18),
              decoration: BoxDecoration(
                color: _surfaceColor,
                border: Border.all(color: _borderColor),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: _navigationShadowColor,
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: _borderColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _softAccentColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.link_outlined, color: _accentColor),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Auto cadastro',
                              style: TextStyle(
                                color: _titleTextColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Gere, copie ou compartilhe o link.',
                              style: TextStyle(
                                color: _mutedTextColor,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(bottomSheetContext).pop(),
                        color: _mutedTextColor,
                        icon: Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _surfaceElevatedColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _strongBorderColor),
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        outlinedButtonTheme: OutlinedButtonThemeData(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _accentColor,
                            foregroundColor: _colors.onAccent,
                            disabledBackgroundColor: _softAccentColor,
                            disabledForegroundColor: _mutedTextColor,
                            side: BorderSide.none,
                            minimumSize: Size(double.infinity, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        filledButtonTheme: FilledButtonThemeData(
                          style: FilledButton.styleFrom(
                            backgroundColor: _accentColor,
                            foregroundColor: _colors.onAccent,
                            disabledBackgroundColor: _softAccentColor,
                            disabledForegroundColor: _mutedTextColor,
                            minimumSize: Size(double.infinity, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      child: ClienteAutoCadastroLinkSection(
                        showAsCard: false,
                        actionsOnly: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openStatusFilter() async {
    final _ClienteStatusFilter? selected =
        await showModalBottomSheet<_ClienteStatusFilter>(
          context: context,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          barrierColor: Color(0x47000000),
          builder: (BuildContext bottomSheetContext) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  padding: EdgeInsets.fromLTRB(18, 12, 18, 18),
                  decoration: BoxDecoration(
                    color: _surfaceColor,
                    border: Border.all(color: _borderColor),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: _navigationShadowColor,
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: _borderColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      SizedBox(height: 18),
                      Text(
                        _t('clientes.statusFilterTitle', 'Filtrar clientes'),
                        style: TextStyle(
                          color: _titleTextColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _t(
                          'clientes.statusFilterSubtitle',
                          'Escolha quais cadastros deseja visualizar.',
                        ),
                        style: TextStyle(color: _mutedTextColor, height: 1.25),
                      ),
                      SizedBox(height: 18),
                      _statusFilterOption(
                        bottomSheetContext: bottomSheetContext,
                        value: _ClienteStatusFilter.todos,
                        icon: Icons.groups_2_outlined,
                        title: _t('common.all', 'Todos'),
                        subtitle: _t(
                          'clientes.statusFilterAllSubtitle',
                          'Exibe clientes ativos e inativos.',
                        ),
                      ),
                      SizedBox(height: 10),
                      _statusFilterOption(
                        bottomSheetContext: bottomSheetContext,
                        value: _ClienteStatusFilter.ativos,
                        icon: Icons.check_circle_outline_rounded,
                        title: _t('common.activePlural', 'Ativos'),
                        subtitle: _t(
                          'clientes.statusFilterActiveSubtitle',
                          'Mostra apenas clientes ativos.',
                        ),
                      ),
                      SizedBox(height: 10),
                      _statusFilterOption(
                        bottomSheetContext: bottomSheetContext,
                        value: _ClienteStatusFilter.inativos,
                        icon: Icons.remove_circle_outline_rounded,
                        title: _t('common.inactivePlural', 'Inativos'),
                        subtitle: _t(
                          'clientes.statusFilterInactiveSubtitle',
                          'Mostra apenas clientes inativos.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );

    if (selected == null || selected == _statusFilter || !mounted) {
      return;
    }

    setState(() => _statusFilter = selected);
  }

  Widget _statusFilterOption({
    required BuildContext bottomSheetContext,
    required _ClienteStatusFilter value,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final bool selected = _statusFilter == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(bottomSheetContext).pop(value),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 180),
          padding: EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? _softAccentColor : _softSurfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? _strongBorderColor : _borderColor,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? _accentColor.withValues(alpha: 0.14) : null,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: _accentColor),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _titleTextColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _mutedTextColor,
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                color: selected ? _accentColor : _mutedTextColor,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.select<LocaleSettingsProvider, String>(
      (LocaleSettingsProvider provider) =>
          '${provider.thousandSeparator}|${provider.decimalSeparator}|${provider.currencyCode}',
    );

    return SixMobilePageShell(
      title: 'Clientes',
      backgroundColor: _backgroundColor,
      primaryColor: _primaryColor,
      secondaryColor: _secondaryColor,
      accentColor: _accentColor,
      toolbarHeight: 48,
      initialContentSpacing: 8,
      scrollEffectOffset: 28,
      scrolledSurfaceOpacity: 0.70,
      actions: <Widget>[
        IconButton(
          tooltip: _statusFilterTooltip(),
          onPressed: _loading ? null : _openStatusFilter,
          icon: Icon(
            _statusFilter == _ClienteStatusFilter.todos
                ? Icons.filter_alt_outlined
                : Icons.filter_alt_rounded,
          ),
        ),
        IconButton(
          tooltip: 'Novo cliente',
          onPressed: _loading ? null : _openCreateOptions,
          icon: Icon(Icons.add_rounded),
        ),
      ],
      bodyBuilder: (
        BuildContext context,
        ScrollController scrollController,
        double topInset,
      ) {
        return SafeArea(top: false, child: _body(scrollController, topInset));
      },
    );
  }

  Widget _body(ScrollController scrollController, double topInset) {
    if (_loading && _response == null) {
      return _MobileClientesLoading(
        controller: scrollController,
        topPadding: topInset + 12,
      );
    }

    if (_erro != null && _response == null) {
      return _errorState(scrollController, topInset);
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        controller: scrollController,
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 96),
        children: <Widget>[
          SixStaggeredEntry(child: _headerCard()),
          SizedBox(height: 14),
          SixStaggeredEntry(
            delay: Duration(milliseconds: 60),
            child: _searchBox(),
          ),
          if (_erro != null) ...<Widget>[
            SizedBox(height: 12),
            _inlineError(_erro!),
          ],
          SizedBox(height: 16),
          SixStaggeredEntry(
            delay: Duration(milliseconds: 100),
            child: _listTitle(),
          ),
          SizedBox(height: 12),
          if (_items.isEmpty)
            _emptyState()
          else
            ..._items.asMap().entries.map(
              (MapEntry<int, ClienteUsuario> entry) => SixStaggeredEntry(
                delay: Duration(
                  milliseconds: 180 + ((entry.key * 24).clamp(0, 160)).toInt(),
                ),
                child: _clientCard(entry.value),
              ),
            ),
        ],
      ),
    );
  }

  Widget _listTitle() {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Clientes encontrados',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: _surfaceElevatedColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _strongBorderColor),
          ),
          child: Text(
            _formatInt(_items.length),
            style: TextStyle(fontWeight: FontWeight.w900, color: _accentColor),
          ),
        ),
      ],
    );
  }

  Widget _headerCard() {
    final int total = _clientes.length;
    final int comDocumento =
        _clientes
            .where((ClienteUsuario item) => item.documento.trim().isNotEmpty)
            .length;
    final int comTelefone =
        _clientes
            .where((ClienteUsuario item) => item.telefone.trim().isNotEmpty)
            .length;
    final int incompletos =
        _clientes
            .where((ClienteUsuario item) => _clientNeedsAttention(item))
            .length;
    final int percentage =
        total == 0 ? 0 : (((total - incompletos) / total) * 100).round();
    final bool reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final Color ringColor = _healthAccentColor(
      percentage: percentage,
      total: total,
      attentionCount: incompletos,
    );
    final String statusLabel = _healthStatusLabel(
      percentage: percentage,
      total: total,
      attentionCount: incompletos,
    );
    final String subtitle = _healthSubtitle(
      total: total,
      attentionCount: incompletos,
    );
    final String attentionLabel = _healthAttentionLabel(
      total: total,
      attentionCount: incompletos,
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[_primaryColor, _secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _heroShadowColor,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _t('clientes.registrationHealthTitle', 'Saúde do cadastro'),
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              height: 1.25,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 16),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool useStackedLayout = constraints.maxWidth < 340;
              final Widget ring = _healthScoreRing(
                percentage: percentage,
                statusLabel: statusLabel,
                accentColor: ringColor,
                reduceMotion: reduceMotion,
                size: useStackedLayout ? 136 : 122,
              );
              final Widget metrics = _healthMetrics(
                total: total,
                withDocument: comDocumento,
                withPhone: comTelefone,
                incomplete: incompletos,
              );

              if (useStackedLayout) {
                return Column(
                  children: <Widget>[
                    Center(child: ring),
                    SizedBox(height: 14),
                    metrics,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(child: metrics),
                  SizedBox(width: 14),
                  ring,
                ],
              );
            },
          ),
          SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.priority_high_rounded, color: ringColor, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    attentionLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _healthMetrics({
    required int total,
    required int withDocument,
    required int withPhone,
    required int incomplete,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double itemWidth =
            constraints.maxWidth >= 280
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;

        return Wrap(
          spacing: 12,
          runSpacing: 10,
          children: <Widget>[
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.groups_2_outlined,
                _t('clientes.base', 'Clientes'),
                _formatInt(total),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.badge_outlined,
                _t('clientes.withDocument', 'Com documento'),
                _formatInt(withDocument),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.phone_iphone_rounded,
                _t('clientes.withPhone', 'Com telefone'),
                _formatInt(withPhone),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.manage_accounts_outlined,
                _t('clientes.incomplete', 'Incompleto'),
                _formatInt(incomplete),
                highlight: incomplete > 0,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _healthMetricItem(
    IconData icon,
    String label,
    String value, {
    bool highlight = false,
  }) {
    final Color iconColor = highlight ? _errorColor : Colors.white;
    final Color iconSurface =
        highlight
            ? _errorColor.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.12);

    return Row(
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconSurface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color:
                  highlight
                      ? _errorBorderColor.withValues(alpha: 0.55)
                      : Colors.white.withValues(alpha: 0.10),
            ),
          ),
          child: Icon(icon, color: iconColor, size: 17),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.74),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _clientNeedsAttention(ClienteUsuario cliente) {
    return cliente.nome.trim().isEmpty ||
        cliente.documento.trim().isEmpty ||
        cliente.telefone.trim().isEmpty;
  }

  Color _healthAccentColor({
    required int percentage,
    required int total,
    required int attentionCount,
  }) {
    if (total == 0) {
      return _accentColor;
    }
    if (attentionCount == 0 || percentage >= 85) {
      return _accentColor;
    }
    if (percentage >= 60) {
      return Color.lerp(_accentColor, _errorColor, 0.42) ?? _accentColor;
    }
    return _errorColor;
  }

  String _healthStatusLabel({
    required int percentage,
    required int total,
    required int attentionCount,
  }) {
    if (total == 0) {
      return _t('clientes.registrationHealthStart', 'Comece aqui');
    }
    if (attentionCount == 0 || percentage >= 85) {
      return _t('clientes.registrationHealthHealthy', 'Saudável');
    }
    if (percentage >= 60) {
      return _t('clientes.registrationHealthWarning', 'Atenção');
    }
    return _t('clientes.registrationHealthCritical', 'Crítico');
  }

  String _healthSubtitle({required int total, required int attentionCount}) {
    if (total == 0) {
      return _t(
        'clientes.registrationHealthEmptySubtitle',
        'Cadastre clientes para acompanhar os dados essenciais de contato e identificação.',
      );
    }
    if (attentionCount == 0) {
      return _t(
        'clientes.registrationHealthOkSubtitle',
        'Todos os clientes têm os dados principais preenchidos.',
      );
    }
    return _t(
      'clientes.registrationHealthPendingSubtitle',
      '{count} cadastros precisam de atenção para manter a base pronta para atendimento.',
    ).replaceAll('{count}', _formatInt(attentionCount));
  }

  String _healthAttentionLabel({
    required int total,
    required int attentionCount,
  }) {
    if (total == 0) {
      return _t(
        'clientes.registrationHealthEmptyLabel',
        'Adicione o primeiro cliente para iniciar o acompanhamento.',
      );
    }
    if (attentionCount == 0) {
      return _t(
        'clientes.registrationHealthOkLabel',
        'Nenhum cadastro com pendência essencial.',
      );
    }
    return _t(
      'clientes.registrationHealthPendingLabel',
      '{count} cadastros precisam de atenção',
    ).replaceAll('{count}', _formatInt(attentionCount));
  }

  Widget _healthScoreRing({
    required int percentage,
    required String statusLabel,
    required Color accentColor,
    required bool reduceMotion,
    required double size,
  }) {
    final Duration duration =
        reduceMotion ? Duration.zero : Duration(milliseconds: 760);
    final double progressSize = size - 24;
    final double innerSize = size - 44;

    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('clients-health-$percentage'),
      tween: Tween<double>(
        begin: reduceMotion ? percentage / 100 : 0,
        end: percentage / 100,
      ),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double progress, _) {
        final int displayedPercentage = (progress * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              SizedBox(
                width: progressSize,
                height: progressSize,
                child: CircularProgressIndicator(
                  value: progress.clamp(0, 1),
                  strokeWidth: 10,
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              ),
              Container(
                width: innerSize,
                height: innerSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      '$displayedPercentage%',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: size >= 136 ? 24 : 21,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(
                        statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _searchBox() {
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor),
      ),
      child: TextField(
        controller: _search,
        onChanged: (String value) => setState(() => _filter = value),
        decoration: InputDecoration(
          hintText: 'Buscar cliente...',
          prefixIcon: Icon(Icons.search_rounded),
          suffixIcon:
              _search.text.isEmpty
                  ? null
                  : IconButton(
                    icon: Icon(Icons.close_rounded),
                    onPressed: () {
                      _search.clear();
                      setState(() => _filter = '');
                    },
                  ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: _softSurfaceColor,
        ),
      ),
    );
  }

  Widget _clientCard(ClienteUsuario cliente) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _history(cliente),
        child: Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 23,
                backgroundColor: _softAccentColor,
                child:
                    cliente.foto.isEmpty
                        ? Text(
                            _initials(cliente.nome),
                            style: TextStyle(
                              color: _accentColor,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                        : UserProfileAvatarImage(
                            imageValue: cliente.foto,
                            size: 46,
                            circle: true,
                            fallbackIcon: Icons.person_outline,
                            fallbackIconSize: 24,
                            fallbackColor: _accentColor,
                          ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      cliente.nome.isEmpty ? 'Cliente sem nome' : cliente.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _titleTextColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      _clientCardSubtitle(cliente),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _mutedTextColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _status(cliente.ativo),
                  SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: _mutedTextColor,
                    size: 22,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _clientCardSubtitle(ClienteUsuario cliente) {
    final String email = cliente.email.trim();
    if (email.isNotEmpty) {
      return email;
    }

    final String telefone = cliente.telefone.trim();
    if (telefone.isNotEmpty) {
      return telefone;
    }

    final String documento = cliente.documento.trim();
    if (documento.isNotEmpty) {
      return '${cliente.tipoPessoa.isEmpty ? 'PF' : cliente.tipoPessoa} • $documento';
    }

    return 'Cadastro sem contato principal';
  }

  Widget _status(bool ativo) {
    final Color color = ativo ? _successColor : _errorColor;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 70),
        child: Text(
          ativo ? 'Ativo' : 'Inativo',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _softAccentColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(Icons.person_add_alt_1_rounded, color: _accentColor),
          ),
          SizedBox(height: 12),
          Text(
            'Nenhum cliente encontrado',
            style: TextStyle(
              color: _titleTextColor,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Cadastre clientes para vender, atender e controlar fiado.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedTextColor),
          ),
        ],
      ),
    );
  }

  Widget _errorState(ScrollController scrollController, double topInset) {
    return ListView(
      controller: scrollController,
      physics: AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(24, topInset + 40, 24, 96),
      children: <Widget>[
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.cloud_off_rounded, size: 44, color: _accentColor),
              SizedBox(height: 12),
              Text(
                _erro ?? 'Não foi possível carregar os clientes.',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _reload,
                icon: Icon(Icons.refresh_rounded),
                label: Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inlineError(String message) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Theme.of(
          context,
        ).colorScheme.errorContainer.withValues(alpha: 0.35),
      ),
      child: Text(message),
    );
  }

  void _history(ClienteUsuario cliente) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x47000000),
      builder: (BuildContext bottomSheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.82,
            minChildSize: 0.58,
            maxChildSize: 0.94,
            builder: (BuildContext context, ScrollController controller) {
              return Container(
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: _navigationShadowColor,
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: ListView(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _strongBorderColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: _softAccentColor,
                          child:
                              cliente.foto.isEmpty
                                  ? Text(
                                      _initials(cliente.nome),
                                      style: TextStyle(
                                        color: _accentColor,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    )
                                  : UserProfileAvatarImage(
                                      imageValue: cliente.foto,
                                      size: 50,
                                      circle: true,
                                      fallbackIcon: Icons.person_outline,
                                      fallbackIconSize: 24,
                                      fallbackColor: _accentColor,
                                    ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                cliente.nome.isEmpty ? 'Cliente' : cliente.nome,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              SizedBox(height: 8),
                              _status(cliente.ativo),
                            ],
                          ),
                        ),
                        NovoAcesso(PermissaoColaborador.clientes, child: IconButton(
                          tooltip: 'Editar cliente',
                          onPressed: () {
                            Navigator.of(bottomSheetContext).pop();
                            _openForm(cliente: cliente);
                          },
                          icon: Icon(Icons.edit_outlined),
                        )),
                      ],
                    ),
                    SizedBox(height: 18),
                    _detailSection(
                      title: 'Contato e identificação',
                      children: <Widget>[
                        _historyRow(
                          'Documento',
                          _valueOrDash(cliente.documento),
                        ),
                        _historyRow('Telefone', _valueOrDash(cliente.telefone)),
                        _historyRow('E-mail', _valueOrDash(cliente.email)),
                        _historyRow(
                          'Qualidade',
                          '${_formatInt(cliente.percentualQualidadeCadastro)}%',
                        ),
                        _historyRow(
                          'Foto',
                          cliente.foto.trim().isNotEmpty
                              ? 'Foto cadastrada'
                              : 'Sem foto',
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _detailSection(
                      title: 'Endereço',
                      children: <Widget>[
                        _historyRow('CEP', _valueOrDash(cliente.cep)),
                        _historyRow(
                          'Logradouro',
                          _valueOrDash(cliente.logradouro),
                        ),
                        _historyRow('Número', _valueOrDash(cliente.numero)),
                        _historyRow(
                          'Complemento',
                          _valueOrDash(cliente.complemento),
                        ),
                        _historyRow('Bairro', _valueOrDash(cliente.bairro)),
                        _historyRow('Cidade', _valueOrDash(cliente.cidade)),
                        _historyRow('UF', _valueOrDash(cliente.uf)),
                        _historyRow('Completo', _address(cliente)),
                      ],
                    ),
                    SizedBox(height: 12),
                    _detailSection(
                      title: 'Fiado',
                      children: <Widget>[
                        _historyRow(
                          'Liberado',
                          _boolLabel(cliente.permiteCompraFiado),
                        ),
                        _historyRow(
                          'Limite',
                          _formatMoney(cliente.limiteFiado),
                        ),
                        _historyRow(
                          'Em aberto',
                          _formatMoney(cliente.saldoFiado),
                        ),
                        _historyRow(
                          'Prazo',
                          '${_formatInt(cliente.prazoPagamentoDias)} dias',
                        ),
                        _historyRow(
                          'Bloqueado',
                          _boolLabel(cliente.bloqueadoFiado),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _detailSection(
                      title: 'Cadastro',
                      children: <Widget>[
                        _historyRow(
                          'Origem',
                          _registrationOriginLabel(cliente.origemAutoCadastro),
                        ),
                        _historyRow(
                          'Criado em',
                          _formatDateTime(cliente.criadoEm),
                        ),
                        _historyRow(
                          'Atualizado em',
                          _formatDateTime(cliente.atualizadoEm),
                        ),
                        _historyRow(
                          'Enviado em',
                          _formatDateTime(cliente.enviadoEm),
                        ),
                        _historyRow(
                          'Observações',
                          _valueOrDash(cliente.observacoes),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _detailSection({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _softSurfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: _titleTextColor,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _createOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _softSurfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _softAccentColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: _accentColor),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _titleTextColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _mutedTextColor,
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: _mutedTextColor,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _historyRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: TextStyle(
                color: _mutedTextColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w800, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  String _valueOrDash(String value) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? '-' : trimmed;
  }

  String _boolLabel(bool value) => value ? 'Sim' : 'Não';

  String _registrationOriginLabel(String origemAutoCadastro) {
    final String normalized = origemAutoCadastro.trim().toLowerCase();
    if (normalized.isEmpty) {
      return 'Manual';
    }
    if (normalized == 'true' || normalized == '1' || normalized == 'sim') {
      return 'Auto cadastro';
    }
    return origemAutoCadastro;
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) {
      return '-';
    }
    final LocaleSettingsProvider locale =
        context.read<LocaleSettingsProvider>();
    return '${locale.formatDate(value)} ${locale.formatTime(value)}';
  }

  String _address(ClienteUsuario cliente) {
    final String value = <String>[
      cliente.logradouro,
      cliente.numero,
      cliente.bairro,
      cliente.cidade,
      cliente.uf,
      cliente.cep,
    ].where((String item) => item.trim().isNotEmpty).join(', ');
    return value.isEmpty ? 'Endereço não informado.' : value;
  }

  String _initials(String name) {
    final List<String> parts =
        name.trim().split(' ').where((String item) => item.isNotEmpty).toList();
    if (parts.isEmpty) return 'CL';
    return parts.length == 1
        ? parts.first[0].toUpperCase()
        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatMoney(num value) {
    return context.read<LocaleSettingsProvider>().formatCurrency(value);
  }

  String _formatInt(int value) {
    final LocaleSettingsProvider localeSettings =
        context.read<LocaleSettingsProvider>();
    final String sign = value < 0 ? '-' : '';
    final String digits = value.abs().toString();
    final StringBuffer buffer = StringBuffer();

    for (int index = 0; index < digits.length; index += 1) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        buffer.write(localeSettings.thousandSeparator);
      }
      buffer.write(digits[index]);
    }

    return '$sign$buffer';
  }

  String _statusFilterTooltip() {
    switch (_statusFilter) {
      case _ClienteStatusFilter.ativos:
        return _t('clientes.filterActiveTooltip', 'Filtrar: ativos');
      case _ClienteStatusFilter.inativos:
        return _t('clientes.filterInactiveTooltip', 'Filtrar: inativos');
      case _ClienteStatusFilter.todos:
        return _t('clientes.filterAllTooltip', 'Filtrar clientes');
    }
  }
}

class _MobileClientesLoading extends StatelessWidget {
  const _MobileClientesLoading({
    required this.controller,
    required this.topPadding,
  });

  final ScrollController controller;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: controller,
      physics: AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, topPadding, 16, 96),
      children: List<Widget>.generate(
        5,
        (int index) => Container(
          height:
              index == 0
                  ? 252
                  : index == 1
                  ? 82
                  : 132,
          margin: EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: context.sixMobileColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.sixMobileColors.border),
          ),
        ),
      ),
    );
  }
}
