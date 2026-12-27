import 'package:sixpos/core/utils/limite_entrada.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../components/mobile/six_mobile_selection_sheet.dart';
import '../components/mobile_motion.dart';
import '../../providers/fornecedor_cadastro_controller.dart';
import '../components/fornecedor_campo.dart';
import '../../design_system/themes/six_mobile_palette.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import '../components/mobile/six_mobile_page_shell.dart';
import '../components/user_profile_avatar_image.dart';
import '../components/pessoa_foto_campo.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/empresa_model.dart';
import 'package:sixpos/data/models/fornecedor_usuario_model.dart';
import 'package:sixpos/data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/empresa_provider.dart';

import 'fornecedores_permissoes_page.dart';

Widget _entrada(BuildContext context, int delay, Widget child) {
  if (MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context)) {
    return child;
  }
  return SixStaggeredEntry(delay: Duration(milliseconds: delay), child: child);
}

/// Composição mobile independente, usando o contrato compartilhado de fornecedores.
class FornecedoresMobileScreen extends StatefulWidget {
  const FornecedoresMobileScreen({super.key, this.apiClient});
  final FornecedorUsuarioApiClient? apiClient;

  @override
  State<FornecedoresMobileScreen> createState() =>
      _FornecedoresMobileScreenState();
}

class _FornecedoresMobileScreenState extends State<FornecedoresMobileScreen> {
  late final FornecedorUsuarioApiClient _api;
  late final EmpresaProvider _empresaProvider;
  EmpresaModel? _empresaAnterior;
  int _versaoConsulta = 0;
  final _busca = TextEditingController();
  List<FornecedorUsuario> _fornecedores = <FornecedorUsuario>[];
  FornecedorAcesso _acesso = FornecedorAcesso.negado;
  String _filtro = 'all';
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _api = widget.apiClient ?? HttpFornecedorUsuarioApiClient();
    _empresaProvider = EmpresaProvider();
    _empresaAnterior = _empresaProvider.empresa;
    _empresaProvider.addListener(_empresaMudou);
    _busca.addListener(_atualizarBusca);
    _recarregar();
  }

  void _atualizarBusca() {
    if (mounted) setState(() {});
  }

  void _empresaMudou() {
    final atual = _empresaProvider.empresa;
    if (identical(atual, _empresaAnterior)) return;
    _empresaAnterior = atual;
    _recarregar(limpar: true);
  }

  @override
  void dispose() {
    _empresaProvider.removeListener(_empresaMudou);
    _busca.removeListener(_atualizarBusca);
    _busca.dispose();
    super.dispose();
  }

  Future<void> _recarregar({bool limpar = false}) async {
    final versao = ++_versaoConsulta;
    setState(() {
      _carregando = true;
      _erro = null;
      if (limpar) {
        _fornecedores = <FornecedorUsuario>[];
        _acesso = FornecedorAcesso.negado;
      }
    });
    try {
      final acesso = await _api.consultarAcesso();
      if (!mounted || versao != _versaoConsulta) return;
      if (!acesso.consultar) {
        setState(() {
          _acesso = acesso;
          _fornecedores = <FornecedorUsuario>[];
          _carregando = false;
          _erro = t('forbidden');
        });
        return;
      }
      final itens = await _api.listar();
      if (!mounted || versao != _versaoConsulta) return;
      setState(() {
        _acesso = acesso;
        _fornecedores = itens;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted || versao != _versaoConsulta) return;
      setState(() {
        _erro = t('loadError');
        _carregando = false;
      });
    }
  }

  List<FornecedorUsuario> get _filtrados {
    final query = _busca.text.trim().toLowerCase();
    return _fornecedores.where((f) {
      if (_filtro == 'enabled' && !f.ativo) return false;
      if (_filtro == 'disabled' && f.ativo) return false;
      if (query.isEmpty) return true;
      return [
        f.nome,
        f.documento,
        f.telefone,
        f.email,
        f.contatoResponsavel,
      ].any((campo) => campo.toLowerCase().contains(query));
    }).toList();
  }

  Future<void> _editar([FornecedorUsuario? atual]) async {
    if (atual == null && !_acesso.cadastrar) return;
    final empresa = _empresaProvider.empresa;
    Future<FornecedorUsuario> salvar(FornecedorUsuarioDraft draft) async {
      if (!identical(empresa, _empresaProvider.empresa)) {
        throw const FornecedorUsuarioApiException(403, '');
      }
      return atual == null
          ? _api.cadastrar(draft)
          : _api.atualizar(atual.id, draft);
    }

    final form = _FornecedorEditor(
      existentes: _fornecedores,
      regiao:
          context.read<LocaleSettingsProvider?>()?.countryCode ??
          Localizations.localeOf(context).countryCode ??
          '',
      atual: atual,
      onSave: salvar,
      podeEditar: atual == null || _acesso.editar,
      podeAlterarAtivo: atual == null || (_acesso.editar && _acesso.inativar),
    );
    final salvo = await Navigator.of(
      context,
    ).push<FornecedorUsuario>(MaterialPageRoute(builder: (_) => form));
    if (salvo != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(atual == null ? 'supplier.created' : 'supplier.updated'),
          ),
        ),
      );
      await _recarregar();
    }
  }

  Future<void> _gerenciarPermissoes() async {
    final mobile = MediaQuery.sizeOf(context).width < 700;
    final editor = FornecedoresPermissoesPage(api: _api);
    if (mobile) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => FractionallySizedBox(heightFactor: .90, child: editor),
      );
    } else {
      await showDialog<void>(
        context: context,
        builder:
            (_) => Dialog(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 700,
                  maxHeight: 650,
                ),
                child: editor,
              ),
            ),
      );
    }
  }

  SixMobileColorScheme get _colors => context.sixMobileColors;
  String t(String key) => context.t('supplier.$key');
  String _formatInt(int n) =>
      context.read<LocaleSettingsProvider?>()?.formatInteger(n) ?? n.toString();
  Future<void> _filtrar() async {
    final selecionado = await showSixMobileSelectionSheet<String>(
      context: context,
      title: t('filter'),
      selectedValue: _filtro,
      emptyTitle: t('emptyList'),
      options: [
        for (final id in ['all', 'enabled', 'disabled'])
          SixMobileSelectionOption(
            value: id,
            title: t(id),
            icon: switch (id) {
              'all' => Icons.groups_outlined,
              'enabled' => Icons.check_circle_outline,
              _ => Icons.pause_circle_outline,
            },
          ),
      ],
    );
    if (mounted && selecionado != null) setState(() => _filtro = selecionado);
  }

  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(
      context,
      _acesso.consultar ? PermissaoColaborador.fornecedoresRead : null,
    );
    final admin =
        context.watch<ColaboradorAutorizacoesProvider?>()?.ehAdministrador ==
        true;
    final itens = _filtrados;
    return SixMobilePageShell(
      title: t('list'),
      backgroundColor: _colors.background,
      primaryColor: _colors.primary,
      secondaryColor: _colors.secondary,
      accentColor: _colors.accent,
      toolbarHeight: 48,
      initialContentSpacing: 8,
      scrollEffectOffset: 28,
      scrolledSurfaceOpacity: .70,
      actions: [
        if (admin)
          IconButton(
            tooltip: t('permissions'),
            onPressed: _carregando ? null : _gerenciarPermissoes,
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
        IconButton(
          key: const Key('fornecedor-filtro'),
          tooltip: '${t('filter')} · ${t(_filtro)}',
          onPressed: _carregando ? null : _filtrar,
          icon: Icon(
            _filtro == 'all'
                ? Icons.filter_alt_outlined
                : Icons.filter_alt_rounded,
          ),
        ),
        if (_acesso.cadastrar)
          NovoAcesso(
            PermissaoColaborador.fornecedoresCreate,
            child: IconButton(
              key: const Key('fornecedor-novo'),
              tooltip: t('new'),
              onPressed: _carregando ? null : () => _editar(),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
      ],
      bodyBuilder:
          (context, controller, top) => SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: _recarregar,
              child: ListView(
                controller: controller,
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(16, top + 12, 16, 96),
                children: [
                  if (_carregando && _fornecedores.isEmpty)
                    for (final altura in [252.0, 82.0, 96.0, 96.0])
                      Container(
                        height: altura,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: _colors.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: _colors.border),
                        ),
                      )
                  else ...[
                    if (_erro != null)
                      Material(
                        color: _colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        child: ListTile(
                          title: Text(
                            _erro!,
                            style: TextStyle(color: _colors.error),
                          ),
                          trailing: IconButton(
                            tooltip: t('refresh'),
                            onPressed: _recarregar,
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ),
                      ),
                    if (_acesso.consultar) ...[
                      _entrada(context, 0, _headerCard()),
                      const SizedBox(height: 14),
                      _entrada(context, 60, _searchBox()),
                      const SizedBox(height: 16),
                      _entrada(context, 100, _listTitle(itens.length)),
                      const SizedBox(height: 12),
                      if (itens.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: _colors.surface,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: _colors.border),
                          ),
                          child: Text(
                            t('emptyList'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _colors.mutedText),
                          ),
                        ),
                      for (final (i, item) in itens.indexed)
                        _entrada(
                          context,
                          180 + (i * 24).clamp(0, 160),
                          _card(item),
                        ),
                    ],
                  ],
                ],
              ),
            ),
          ),
    );
  }

  String _initials(String nome) {
    final partes = nome.trim().split(RegExp(r'\s+'));
    if (partes.first.isEmpty) return '—';
    return (partes.first.characters.first +
            (partes.length > 1 ? partes.last.characters.first : ''))
        .toUpperCase();
  }

  Widget _listTitle(int count) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            _filtro == 'all' ? t('found') : '${t('list')} · ${t(_filtro)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        IconButton(
          tooltip: t('refresh'),
          onPressed: _carregando ? null : _recarregar,
          icon: Icon(Icons.refresh_rounded, color: _colors.accent),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: _colors.surfaceElevated,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _colors.strongBorder),
          ),
          child: Text(
            _formatInt(count),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: _colors.accent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerCard() {
    final int total = _fornecedores.length;
    final int comDocumento =
        _fornecedores
            .where((FornecedorUsuario item) => item.documento.trim().isNotEmpty)
            .length;
    final int comTelefone =
        _fornecedores
            .where((FornecedorUsuario item) => item.telefone.trim().isNotEmpty)
            .length;
    final int incompletos =
        _fornecedores
            .where((FornecedorUsuario item) => _needsAttention(item))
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

    final statusLabel = t(
      total == 0
          ? 'startHere'
          : percentage >= 85
          ? 'healthy'
          : percentage >= 60
          ? 'attention'
          : 'critical',
    );
    final subtitle = t(
      total == 0
          ? 'first'
          : incompletos == 0
          ? 'ok'
          : 'healthHint',
    );
    final ativos = _fornecedores.where((f) => f.ativo).length;
    final attentionLabel =
        "${t('enabled')} · ${_formatInt(ativos)}    ${t('disabled')} · ${_formatInt(total - ativos)}";
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[_colors.primary, _colors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _colors.heroShadow,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            t('health'),
            style: TextStyle(
              color: _colors.onPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              color: _colors.onPrimary.withValues(alpha: 0.82),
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
              color: _colors.onPrimary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _colors.onPrimary.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.storefront_outlined,
                  color: _colors.onPrimary,
                  size: 16,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    attentionLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _colors.onPrimary,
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
                t('list'),
                _formatInt(total),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.badge_outlined,
                t('withDoc'),
                _formatInt(withDocument),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.phone_iphone_rounded,
                t('withPhone'),
                _formatInt(withPhone),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.manage_accounts_outlined,
                t('incomplete'),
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
    final Color iconColor = highlight ? _colors.error : _colors.onPrimary;
    final Color iconSurface =
        highlight
            ? _colors.error.withValues(alpha: 0.18)
            : _colors.onPrimary.withValues(alpha: 0.12);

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
                      ? _colors.errorBorder.withValues(alpha: 0.55)
                      : _colors.onPrimary.withValues(alpha: 0.10),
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
                  color: _colors.onPrimary.withValues(alpha: 0.74),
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
                  color: _colors.onPrimary,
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

  bool _needsAttention(FornecedorUsuario fornecedor) {
    return fornecedor.nome.trim().isEmpty ||
        fornecedor.documento.trim().isEmpty ||
        fornecedor.telefone.trim().isEmpty;
  }

  Color _healthAccentColor({
    required int percentage,
    required int total,
    required int attentionCount,
  }) {
    if (total == 0) {
      return _colors.accent;
    }
    if (attentionCount == 0 || percentage >= 85) {
      return _colors.accent;
    }
    if (percentage >= 60) {
      return Color.lerp(_colors.accent, _colors.error, 0.42) ?? _colors.accent;
    }
    return _colors.error;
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
      key: ValueKey<String>('suppliers-health-$percentage'),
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
                  backgroundColor: _colors.onPrimary.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              ),
              Container(
                width: innerSize,
                height: innerSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _colors.primary.withValues(alpha: 0.10),
                  border: Border.all(
                    color: _colors.onPrimary.withValues(alpha: 0.06),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      '$displayedPercentage%',
                      style: TextStyle(
                        color: _colors.onPrimary,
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
        color: _colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _colors.border),
      ),
      child: TextField(
        inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
        key: const Key('fornecedor-busca'),
        controller: _busca,

        decoration: InputDecoration(
          hintText: t('search'),
          prefixIcon: Icon(Icons.search_rounded),
          suffixIcon:
              _busca.text.isEmpty
                  ? null
                  : IconButton(
                    icon: Icon(Icons.close_rounded),
                    onPressed: () {
                      _busca.clear();
                    },
                  ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: _colors.softSurface,
        ),
      ),
    );
  }

  Widget _card(FornecedorUsuario fornecedor) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _editar(fornecedor),
        child: Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: _colors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _colors.border),
          ),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 23,
                backgroundColor: _colors.softAccentSurface,
                child:
                    (fornecedor.foto ?? '').isEmpty
                        ? Text(
                          _initials(fornecedor.nome),
                          style: TextStyle(
                            color: _colors.accent,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        )
                        : UserProfileAvatarImage(
                          imageValue: fornecedor.foto!,
                          size: 46,
                          circle: true,
                          fallbackIcon: Icons.storefront_outlined,
                          fallbackIconSize: 24,
                          fallbackColor: _colors.accent,
                        ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      fornecedor.nome.isEmpty ? t('unnamed') : fornecedor.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _colors.titleText,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      _subtitle(fornecedor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _colors.mutedText,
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
                  _status(fornecedor.ativo),
                  SizedBox(width: 8),
                  NovoAcesso(
                    _acesso.editar
                        ? PermissaoColaborador.fornecedoresEdit
                        : null,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: _colors.mutedText,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle(FornecedorUsuario fornecedor) {
    final String email = fornecedor.email.trim();
    if (email.isNotEmpty) {
      return email;
    }

    final String telefone = fornecedor.telefone.trim();
    if (telefone.isNotEmpty) {
      return telefone;
    }

    final String documento = fornecedor.documento.trim();
    if (documento.isNotEmpty) {
      return '${fornecedor.tipoPessoa.isEmpty ? 'PF' : fornecedor.tipoPessoa} • $documento';
    }

    return t('noContact');
  }

  Widget _status(bool ativo) {
    final Color color =
        ativo
            ? (Theme.of(context).brightness == Brightness.dark
                ? SixMobilePalette.successDark
                : SixMobilePalette.successLight)
            : _colors.error;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 70),
        child: Text(
          ativo ? t('activeLabel') : t('inactiveLabel'),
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
}

class _FornecedorEditor extends StatefulWidget {
  final List<FornecedorUsuario> existentes;
  final String regiao;
  const _FornecedorEditor({
    required this.existentes,
    required this.regiao,
    this.atual,
    required this.onSave,
    required this.podeEditar,
    required this.podeAlterarAtivo,
  });
  final FornecedorUsuario? atual;
  final Future<FornecedorUsuario> Function(FornecedorUsuarioDraft draft) onSave;
  final bool podeEditar, podeAlterarAtivo;
  @override
  State<_FornecedorEditor> createState() => _FornecedorEditorState();
}

class _FornecedorEditorState extends State<_FornecedorEditor> {
  late final c = FornecedorCadastroController(
    widget.atual,
    widget.existentes,
    widget.regiao,
  );
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  String t(String k) => context.t('supplier.$k');
  String get titulo => t(
    widget.atual == null
        ? 'create'
        : widget.podeEditar
        ? 'edit'
        : 'view',
  );
  @override
  void dispose() {
    scroll.dispose();
    c.dispose();
    super.dispose();
  }

  void ir(int i) {
    FocusScope.of(context).unfocus();
    _mostrarEtapa();
    c.mudar(() => c.etapa = i);
  }

  Future<void> avancar() async {
    if (c.salvando || !widget.podeEditar) return;
    if (!c.valido) {
      ir(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) form.currentState?.validate();
      });
      return;
    }
    if (form.currentState?.validate() != true) return;
    if (!c.ultimo) {
      ir(c.etapa + 1);
      return;
    }
    final salvo = await c.salvar(widget.onSave);
    if (!mounted) return;
    if (salvo != null) {
      Navigator.pop(context, salvo);
    } else if (scroll.hasClients) {
      _mostrarEtapa();
    }
  }

  Future<void> fechar() async {
    if (c.salvando) return;
    if (c.alterado) {
      final descartar = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(t('discard')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(t('stay')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(t('exit')),
                ),
              ],
            ),
      );
      if (descartar != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  SixMobileColorScheme get _colors => context.sixMobileColors;
  Widget campo(String id) {
    final icon = switch (id) {
      'nome' => c.tipo == 'PJ' ? Icons.business_outlined : Icons.person_outline,
      'documento' => Icons.badge_outlined,
      'contatoResponsavel' => Icons.person_outline,
      'telefone' => Icons.phone_outlined,
      'email' => Icons.mail_outline,
      'pais' => Icons.public,
      'cep' => Icons.pin_drop_outlined,
      'logradouro' => Icons.home_outlined,
      'numero' => Icons.tag,
      'complemento' => Icons.apartment_outlined,
      'bairro' => Icons.holiday_village_outlined,
      'cidade' => Icons.location_city_outlined,
      'uf' => Icons.map_outlined,
      'condicoesPagamento' => Icons.payments_outlined,
      _ => Icons.notes_rounded,
    };
    OutlineInputBorder borda(Color cor) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: cor),
    );
    return FornecedorCampo(
      c,
      id,
      key: _alvos[id],
      editavel: widget.podeEditar,
      decoracao: InputDecoration(
        prefixIcon: Icon(icon, size: 20, color: _colors.mutedText),
        filled: true,
        fillColor: _colors.surface,
        contentPadding: const EdgeInsets.all(16),
        enabledBorder: borda(_colors.strongBorder),
        disabledBorder: borda(_colors.border),
        focusedBorder: borda(_colors.accent),
        errorBorder: borda(_colors.errorBorder),
        focusedErrorBorder: borda(_colors.error),
        labelStyle: TextStyle(color: _colors.mutedText),
      ),
    );
  }

  Widget get pessoa => SixMobileSelectionField(
    key: const Key('fornecedor-tipo'),
    label: t('type'),
    value: t(c.tipo == 'PJ' ? 'company' : 'person'),
    icon: c.tipo == 'PJ' ? Icons.business_outlined : Icons.person_outline,
    enabled: widget.podeEditar && !c.salvando,
    onTap: () async {
      FocusScope.of(context).unfocus();
      final tipo = await showSixMobileSelectionSheet<String>(
        context: context,
        title: t('type'),
        emptyTitle: t('type'),
        selectedValue: c.tipo,
        options: [
          SixMobileSelectionOption(
            value: 'PJ',
            title: t('company'),
            icon: Icons.business_outlined,
          ),
          SixMobileSelectionOption(
            value: 'PF',
            title: t('person'),
            icon: Icons.person_outline,
          ),
        ],
      );
      if (mounted && tipo != null) c.mudar(() => c.tipo = tipo);
    },
  );
  Widget get ativo => SwitchListTile.adaptive(
    title: NovoAcesso(
      widget.atual != null && widget.podeAlterarAtivo
          ? PermissaoColaborador.fornecedoresDisable
          : null,
      child: Text(t('active')),
    ),
    subtitle: Text(t('history')),
    value: c.ativo,
    onChanged:
        widget.podeAlterarAtivo && !c.salvando
            ? (v) {
              c.mudar(() => c.ativo = v);
              if (widget.atual != null) {
                registrarAcessoAberto(
                  context,
                  PermissaoColaborador.fornecedoresDisable,
                );
              }
            }
            : null,
  );
  Widget get foto => PessoaFotoCampo(
    foto: c.foto ?? widget.atual?.foto,
    onChanged:
        widget.podeEditar && !c.salvando
            ? (v) => c.mudar(() => c.foto = v)
            : null,
  );
  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(
      context,
      widget.atual == null
          ? PermissaoColaborador.fornecedoresCreate
          : widget.podeEditar
          ? PermissaoColaborador.fornecedoresEdit
          : null,
    );
    return ListenableBuilder(
      listenable: c,
      builder:
          (context, _) => PopScope<FornecedorUsuario>(
            canPop: false,
            onPopInvokedWithResult: (ok, _) {
              if (!ok) fechar();
            },
            child: AbsorbPointer(absorbing: c.salvando, child: conteudo()),
          ),
    );
  }

  Widget _section({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    return Semantics(
      container: true,
      label: title,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _colors.strongBorder),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: _colors.navigationShadow,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _colors.softAccentSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _colors.strongBorder),
                  ),
                  child: Icon(icon, color: _colors.accent, size: 21),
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
                          color: _colors.titleText,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _colors.mutedText,
                          fontSize: 12,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _journeyOption({
    required bool full,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final bool selected = c.completo == full;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: selected ? _colors.softAccentSurface : _colors.softSurface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () {
            if (!selected) {
              FocusScope.of(context).unfocus();
              c.mudar(() {
                c.completo = full;
                c.etapa = 0;
              });
            }
          },
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: Duration(milliseconds: 180),
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? _colors.accent : _colors.strongBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _colors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: _colors.accent, size: 21),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: TextStyle(
                          color: _colors.titleText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: _colors.mutedText,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? _colors.accent : _colors.mutedText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _colors.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _colors.heroShadow,
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _colors.onPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _colors.onPrimary.withValues(alpha: 0.10),
              ),
            ),
            child: Icon(
              widget.atual != null
                  ? Icons.edit_outlined
                  : Icons.storefront_outlined,
              color: _colors.onPrimary,
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  widget.atual == null ? t('new') : titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _colors.onPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  widget.atual?.nome ?? t('subtitle'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _colors.heroSupportingText,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepProgress() {
    final etapas =
        FornecedorCadastroController.etapas.take(c.completo ? 3 : 1).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          "${t('step').replaceAll('{n}', '${c.etapa + 1}').replaceAll('{total}', '${etapas.length}')} · ${t(etapas[c.etapa])}",
          style: TextStyle(
            color: _colors.titleText,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 8),
        Row(
          children: List<Widget>.generate(etapas.length, (int index) {
            return Expanded(
              child: AnimatedContainer(
                duration: Duration(milliseconds: 180),
                margin: EdgeInsets.only(
                  right: index == etapas.length - 1 ? 0 : 6,
                ),
                height: 5,
                decoration: BoxDecoration(
                  color: index <= c.etapa ? _colors.accent : _colors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _quality() {
    final faltas = <String, int>{
      if (!c.tem('nome')) 'addName': c.completo ? 30 : 40,
      if (!c.contato || c.emailInvalido) 'addContact': c.completo ? 20 : 30,
      if (!c.tem('documento') || c.duplicado)
        'addDocument': c.completo ? 20 : 30,
      if (c.completo && !c.endereco) 'addAddress': 30,
    };
    final pontos = 100 - faltas.values.fold<int>(0, (a, b) => a + b);
    final locale = context.watch<LocaleSettingsProvider?>();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _colors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _colors.heroShadow,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      t('quality'),
                      style: TextStyle(
                        color: _colors.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      t(
                        pontos == 100
                            ? 'done'
                            : pontos >= 50
                            ? 'partial'
                            : 'essentialLevel',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: _colors.heroSupportingText,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                locale?.formatPercent(pontos) ?? '$pontos%',
                style: TextStyle(
                  color: _colors.onPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          TweenAnimationBuilder<double>(
            duration:
                MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
            tween: Tween(end: pontos / 100),
            builder:
                (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(12),
                  color: _colors.accent,
                  backgroundColor: _colors.onPrimary.withValues(alpha: .15),
                ),
          ),
          if (faltas.isNotEmpty)
            Text(
              faltas.entries
                  .take(2)
                  .map((e) => '+${e.value} ${t(e.key)}')
                  .join('  •  '),
              style: TextStyle(
                color: _colors.heroSupportingText,
                fontSize: 12,
                height: 1.3,
              ),
            ),
        ],
      ),
    );
  }

  Widget _campos(List<Widget> filhos) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: filhos,
  );
  Widget _jornada() => _section(
    title: t('choose'),
    subtitle: t('switchHint'),
    icon: Icons.route_outlined,
    child: Column(
      spacing: 10,
      children: [
        _journeyOption(
          full: false,
          title: t('simple'),
          subtitle: t('simpleDescription'),
          icon: Icons.bolt_rounded,
        ),
        _journeyOption(
          full: true,
          title: t('full'),
          subtitle: t('fullDescription'),
          icon: Icons.fact_check_outlined,
        ),
      ],
    ),
  );
  Widget _atalhos() => Column(
    children: [
      for (final (i, id) in FornecedorCadastroController.etapas.indexed)
        ListTile(
          selected: i == c.etapa,
          selectedTileColor: _colors.softAccentSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(t(id)),
          subtitle: Text(t(c.situacao(i))),
          trailing: Icon(
            i == c.etapa
                ? Icons.check_circle_rounded
                : Icons.arrow_forward_ios_rounded,
            size: 18,
          ),
          onTap: () => ir(i),
        ),
    ],
  );
  final _inicioEtapa = GlobalKey();
  final _alvos = {
    for (final id in ['nome', 'documento', 'email']) id: GlobalKey(),
  };
  void _mostrarEtapa() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      final campo =
          c.etapa != 0 || c.valido
              ? null
              : !c.tem('nome')
              ? 'nome'
              : c.duplicado
              ? 'documento'
              : 'email';
      final alvo = _alvos[campo]?.currentContext ?? _inicioEtapa.currentContext;
      if (alvo != null) {
        Scrollable.ensureVisible(alvo, alignment: campo == null ? .14 : .4);
      }
    });
  }

  Widget conteudo() => SixMobilePageShell(
    title: titulo,
    scrollController: scroll,
    toolbarHeight: 48,
    initialContentSpacing: 6,
    scrollEffectOffset: 28,
    scrolledSurfaceOpacity: .70,
    leading: BackButton(onPressed: fechar),
    backgroundColor: _colors.background,
    primaryColor: _colors.primary,
    secondaryColor: _colors.secondary,
    accentColor: _colors.accent,
    bodyBuilder:
        (context, controller, top) => SafeArea(
          top: false,
          child: Form(
            key: form,
            child: SingleChildScrollView(
              controller: controller,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(16, top + 10, 16, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  _entrada(context, 0, _buildHeaderCard()),
                  _entrada(
                    context,
                    55,
                    widget.atual == null
                        ? _jornada()
                        : Material(
                          color: _colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          clipBehavior: Clip.antiAlias,
                          child: _atalhos(),
                        ),
                  ),
                  _entrada(context, 110, _quality()),
                  KeyedSubtree(key: _inicioEtapa, child: _buildStepProgress()),
                  if (c.erro != null && c.erro != 'duplicate')
                    Text(t(c.erro!), style: TextStyle(color: _colors.error)),
                  if (c.etapa == 0) ...[
                    _section(
                      title: t('essentials'),
                      subtitle: t('essentialHint'),
                      icon: Icons.badge_outlined,
                      child: _campos([
                        foto,
                        campo('nome'),
                        pessoa,
                        campo('documento'),
                      ]),
                    ),
                    _section(
                      title: t('contact'),
                      subtitle: t('contactHint'),
                      icon: Icons.contact_phone_outlined,
                      child: _campos([
                        if (c.tipo == 'PJ' ||
                            widget.atual?.contatoResponsavel.isNotEmpty == true)
                          campo('contatoResponsavel'),
                        campo('telefone'),
                        campo('email'),
                      ]),
                    ),
                  ] else if (c.etapa == 1)
                    _section(
                      title: t('address'),
                      subtitle: t('locationHint'),
                      icon: Icons.location_on_outlined,
                      child: _campos([
                        for (final id in [
                          'pais',
                          'cep',
                          'uf',
                          'cidade',
                          'bairro',
                          'logradouro',
                          'numero',
                          'complemento',
                        ])
                          campo(id),
                      ]),
                    )
                  else
                    _section(
                      title: t('terms'),
                      subtitle: t('termsHint'),
                      icon: Icons.payments_outlined,
                      child: _campos([
                        campo('condicoesPagamento'),
                        campo('observacoes'),
                        ativo,
                      ]),
                    ),
                ],
              ),
            ),
          ),
        ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(
          color: _colors.surface,
          border: Border(top: BorderSide(color: _colors.strongBorder)),
          boxShadow: [
            BoxShadow(
              color: _colors.navigationShadow,
              blurRadius: 18,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed:
                    c.salvando
                        ? null
                        : c.etapa > 0
                        ? () => ir(c.etapa - 1)
                        : fechar,
                child: Text(t(c.etapa > 0 ? 'back' : 'cancel')),
              ),
            ),
            if (widget.podeEditar)
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: Key(
                    c.ultimo ? 'fornecedor-salvar' : 'fornecedor-continuar',
                  ),
                  onPressed: c.salvando ? null : avancar,
                  icon:
                      c.salvando
                          ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : Icon(
                            c.ultimo
                                ? Icons.save_outlined
                                : Icons.arrow_forward_rounded,
                          ),
                  label: Text(
                    t(
                      c.salvando
                          ? 'saving'
                          : c.ultimo
                          ? 'save'
                          : 'next',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
