import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import '../components/pessoa_foto_campo.dart';
import 'package:sixpos/l10n/acesso_colaborador_text.dart';
import '../components/delegacao_suporte_switch.dart';
import '../components/confirmar_exclusao_convite.dart';
import 'package:sixpos/domain/services/etiqueta/edicao_permissoes_colaborador.dart';
import 'package:sixpos/domain/services/etiqueta/etiqueta_service.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/presentation/components/mobile/permissoes_colaborador_mobile.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/colaborador_usuario_model.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';
import 'package:sixpos/presentation/components/user_profile_avatar_image.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

import 'colaborador_cadastro_mobile_screen.dart';
import 'desempenho_colaborador_mobile_screen.dart';

class ColaboradoresUsuarioMobileScreen extends StatefulWidget {
  const ColaboradoresUsuarioMobileScreen({
    super.key,
    this.apiClient,
    this.etiquetaService,
  });

  final ColaboradorUsuarioApiClient? apiClient;
  final EtiquetaService? etiquetaService;

  @override
  State<ColaboradoresUsuarioMobileScreen> createState() =>
      _ColaboradoresUsuarioMobileScreenState();
}

class _ColaboradoresUsuarioMobileScreenState
    extends State<ColaboradoresUsuarioMobileScreen> with NomesAtuais<ColaboradoresUsuarioMobileScreen> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (tipo == CadastroAlterado.ambos) await _reload();
  }

  SixMobileColorScheme get _colors => context.sixMobileColors;
  Color get _backgroundColor => _colors.background;
  Color get _surfaceColor => _colors.surface;
  Color get _surfaceElevatedColor => _colors.surfaceElevated;
  Color get _primaryColor => _colors.primary;
  Color get _secondaryColor => _colors.secondary;
  Color get _accentColor => _colors.accent;
  Color get _softSurfaceColor => _colors.softSurface;
  Color get _softAccentColor => _colors.softAccentSurface;
  Color get _mutedTextColor => _colors.mutedText;
  Color get _titleTextColor => _colors.titleText;
  Color get _borderColor => _colors.border;
  Color get _strongBorderColor => _colors.strongBorder;
  Color get _errorColor => _colors.error;
  Color get _errorBorderColor => _colors.errorBorder;

  late final ColaboradorUsuarioApiClient _api;
  late final EtiquetaService _etiquetaService =
      widget.etiquetaService ?? EtiquetaService();
  final TextEditingController _search = TextEditingController();

  bool _loading = false;
  String? _erro;
  final Set<String> _excluindo = {};
  String _filter = '';
  bool get _showSearch => _colaboradores.length >= 3;
  List<ConviteColaboradorPendente> _pendentes = const [];
  bool _falhaConvites = false;
  List<ColaboradorUsuarioResumo> _colaboradores = <ColaboradorUsuarioResumo>[];

  List<ColaboradorUsuarioResumo> get _items {
    final String term = _filter.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );

    if (term.isEmpty) {
      return _colaboradores;
    }

    return _colaboradores
        .where((ColaboradorUsuarioResumo colaborador) {
          final String source =
              '${colaborador.nome} ${colaborador.nomeDeGuerra} ${colaborador.email} ${colaborador.celularDeAcesso}'
                  .toLowerCase()
                  .replaceAll(RegExp(r'[^a-z0-9]'), '');
          return source.contains(term);
        })
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _api = widget.apiClient ?? HttpColaboradorUsuarioApiClient();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _excluirConvite(ConviteColaboradorPendente convite) async {
    if (!_excluindo.add(convite.id)) return;
    try {
      final atualizar = await confirmarExclusaoConvite(
        context: context,
        convite: convite,
        api: _api,
        abrirDialogo: showDialog<bool>,
      );
      if (mounted && atualizar) await _reload();
    } finally {
      _excluindo.remove(convite.id);
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _erro = null;
    });

    try {
      final List<ColaboradorUsuarioResumo> data =
          await _api.listarColaboradores();
      List<ConviteColaboradorPendente> pendentes = const [];
      bool falhaConvites = false;
      try {
        pendentes = await _api.listarConvitesPendentes();
      } on ColaboradorUsuarioApiException catch (error) {
        falhaConvites = error.statusCode != 403;
      } catch (_) {
        falhaConvites = true;
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _colaboradores = data;
        _pendentes = pendentes;
        _falhaConvites = falhaConvites;
        if (!_showSearch && _filter.isNotEmpty) {
          _search.clear();
          _filter = '';
        }
        _loading = false;
      });
    } on ColaboradorUsuarioApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _erro = _message(error.statusCode);
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _erro = _t(
          'colaboradores.loadListError',
          'Não foi possível carregar a lista de colaboradores.',
        );
      });
    }
  }

  String _message(int code) {
    switch (code) {
      case 400:
        return _t(
          'colaboradores.invalidCompanyData',
          'Dados inválidos ou empresa não informada.',
        );
      case 401:
        return _t(
          'auth.sessionExpiredLoginAgain',
          'Sessão expirada. Faça login novamente.',
        );
      case 403:
        return _t(
          'colaboradores.userWithoutCompanyLink',
          'Usuário sem vínculo com a empresa.',
        );
      default:
        return _t(
          'colaboradores.loadHttpError',
          'Erro ao carregar colaboradores (HTTP $code).',
        );
    }
  }

  String _t(String key, String fallback) => context.t(key, fallback: fallback);

  String _formatCount(num value) {
    final String separator =
        context.read<LocaleSettingsProvider>().thousandSeparator;
    final int rounded = value.round();
    final String digits = rounded.abs().toString();
    if (separator.isEmpty || digits.length <= 3) {
      return '${rounded < 0 ? '-' : ''}$digits';
    }

    final StringBuffer buffer = StringBuffer();
    for (int index = 0; index < digits.length; index += 1) {
      final int remaining = digits.length - index;
      buffer.write(digits[index]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(separator);
      }
    }

    return '${rounded < 0 ? '-' : ''}$buffer';
  }


  Future<void> _openNovoColaborador() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const ColaboradorCadastroMobileScreen(),
      ),
    );

    if (mounted) {
      _reload();
    }
  }

  Future<void> _openEditar(ColaboradorUsuarioResumo resumo) async {
    try {
      final ColaboradorUsuarioDetalhe detalhe = await _api.buscarColaborador(
        resumo.idUnicoPessoal,
      );
      if (!mounted) {
        return;
      }

      var atualizado = false;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        useSafeArea: true,
        barrierColor: Colors.black.withValues(alpha: 0.36),
        backgroundColor: Colors.transparent,
        builder: (BuildContext bottomSheetContext) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(bottomSheetContext).bottom,
            ),
            child: _EditarColaboradorMobileSheet(
              salvar: (dados) async {
                await _api.editarColaborador(dados);
                atualizado = true;
              },
              resumo: resumo,
              detalhe: detalhe,
              etiquetaService: _etiquetaService,
            ),
          );
        },
      );

      if (mounted && atualizado) _reload();
    } on PermissoesNaoConfirmadas {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('staff.permissionsNotSaved')), behavior: SnackBarBehavior.floating),
      );
    } on ColaboradorUsuarioApiException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_message(error.statusCode)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceAll('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openDesempenhoColaborador() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const DesempenhoColaboradorMobileScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleSettingsProvider>();
    final bool podeAcessarDesempenho =
        !context.watch<ColaboradorAutorizacoesProvider>().ehColaborador &&
        _colaboradores.isNotEmpty;

    return SixMobilePageShell(
      title: _t('colaboradores.title', 'Colaboradores'),
      backgroundColor: _backgroundColor,
      primaryColor: _primaryColor,
      secondaryColor: _secondaryColor,
      accentColor: _accentColor,
      enableAnimatedBackground: false,
      toolbarHeight: 48,
      initialContentSpacing: 4,
      actions: <Widget>[
        if (podeAcessarDesempenho)
          IconButton(
            tooltip: _t('performance.mobile.title', 'Desempenho'),
            onPressed: _loading ? null : _openDesempenhoColaborador,
            icon: Icon(Icons.flag_outlined),
          ),
        IconButton(
          tooltip: _t('colaboradores.newCollaborator', 'Novo colaborador'),
          onPressed: _loading ? null : _openNovoColaborador,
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

  List<Widget> _convitesPendentes() {
    if (_falhaConvites) {
      return [_inlineError(context.t('colaborador.invite.pendingLoadError'))];
    }
    final itens = _pendentes.where((convite) => convite.corresponde(_filter));
    if (itens.isEmpty) {
      if (_colaboradores.isEmpty && _filter.trim().isNotEmpty) {
        return [_emptyState(searchResult: true)];
      }
      return const [];
    }
    return [
      const SizedBox(height: 16),
      Semantics(
        header: true,
        child: Text(
          context.t('colaborador.invite.awaitingAcceptance'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      for (final convite in itens)
        Card(
          color: _surfaceColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: _borderColor),
          ),
          child: ListTile(
            leading: SizedBox.square(
              dimension: 40,
              child: UserProfileAvatarImage(
                imageValue: convite.foto,
                size: 40,
                circle: true,
                fallbackIcon: Icons.mark_email_unread_outlined,
                fallbackIconSize: 24,
                fallbackColor: Theme.of(context).colorScheme.primary,
              ),
            ),
            title: Text(convite.nome.isEmpty ? convite.email : convite.nome),
            subtitle: convite.nome.isEmpty ? null : Text(convite.email),
            trailing: convite.id.isEmpty ? null : IconButton(
              tooltip: context.t('colaborador.invite.delete'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _excluirConvite(convite),
            ),
          ),
        ),
    ];
  }

  Widget _body(ScrollController scrollController, double topInset) {
    final bool exibirAtalhoDesempenho = !context
        .watch<ColaboradorAutorizacoesProvider>()
        .ehColaborador;

    if (_loading && _colaboradores.isEmpty) {
      return _MobileColaboradoresLoading(topInset: topInset);
    }

    if (_erro != null && _colaboradores.isEmpty) {
      return _errorState();
    }

    if (_colaboradores.isEmpty && _pendentes.isEmpty && !_falhaConvites) {
      return RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          controller: scrollController,
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, topInset, 16, 24),
          children: <Widget>[
            _entry(order: 0, child: _emptyState(firstCollaborator: true)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        controller: scrollController,
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, topInset, 16, 24),
        children: <Widget>[
          if (_colaboradores.isNotEmpty)
            _entry(
              order: 0,
              child: _headerCard(
                showPerformanceShortcut: exibirAtalhoDesempenho,
              ),
            ),
          if (_showSearch) ...[
            const SizedBox(height: 14),
            _entry(order: 1, child: _searchBox()),
          ],
          ..._convitesPendentes(),
          if (_erro != null) ...<Widget>[
            SizedBox(height: 12),
            _inlineError(_erro!),
          ],
          if (_colaboradores.isNotEmpty) ...[
            SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _t(
                      'colaboradores.foundCollaborators',
                      'Colaboradores encontrados',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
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
                    _formatCount(_items.length),
                    style: TextStyle(
                      color: _accentColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            if (_items.isEmpty)
              _emptyState(searchResult: true)
            else
              ..._items.toList().asMap().entries.map(
                (MapEntry<int, ColaboradorUsuarioResumo> entry) => _entry(
                  order: entry.key + 2,
                  child: _colaboradorCard(entry.value),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _entry({required int order, required Widget child}) {
    final bool reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (reduceMotion) return child;
    return SixStaggeredEntry(
      delay: Duration(milliseconds: 45 * order.clamp(0, 8)),
      beginOffset: Offset(0, 0.035),
      child: child,
    );
  }

  Widget _headerCard({required bool showPerformanceShortcut}) {
    final int total = _colaboradores.length;
    final int comEmail =
        _colaboradores
            .where(
              (ColaboradorUsuarioResumo item) => item.email.trim().isNotEmpty,
            )
            .length;
    final int comCelular =
        _colaboradores
            .where(
              (ColaboradorUsuarioResumo item) =>
                  item.celularDeAcesso.trim().isNotEmpty,
            )
            .length;
    final int incompletos =
        _colaboradores
            .where((ColaboradorUsuarioResumo item) => item.nome.trim().isEmpty)
            .length;
    final int attentionCount =
        _colaboradores
            .where(
              (ColaboradorUsuarioResumo item) =>
                  _collaboratorNeedsAttention(item),
            )
            .length;
    final int percentage =
        total == 0 ? 0 : (((total - attentionCount) / total) * 100).round();
    final bool reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final Color ringColor = _healthAccentColor(
      percentage: percentage,
      total: total,
      attentionCount: attentionCount,
    );
    final String statusLabel = _healthStatusLabel(
      percentage: percentage,
      total: total,
      attentionCount: attentionCount,
    );
    final String subtitle = _healthSubtitle(
      total: total,
      attentionCount: attentionCount,
    );
    final String attentionLabel = _healthAttentionLabel(
      total: total,
      attentionCount: attentionCount,
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        18,
        18,
        18,
        showPerformanceShortcut ? 12 : 18,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[_primaryColor, _secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: SixMobilePalette.heroShadow,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _t('colaboradores.registrationHealthTitle', 'Saúde do cadastro'),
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
                withEmail: comEmail,
                withPhone: comCelular,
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
          if (showPerformanceShortcut) ...<Widget>[
            SizedBox(height: 12),
            Divider(
              height: 1,
              thickness: 1,
              color: Colors.white.withValues(alpha: 0.08),
            ),
            SizedBox(height: 4),
            _healthPerformanceShortcut(),
          ],
        ],
      ),
    );
  }

  Widget _healthMetrics({
    required int total,
    required int withEmail,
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
                _t('colaboradores.team', 'Equipe'),
                _formatCount(total),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.alternate_email_rounded,
                _t('colaboradores.withEmail', 'Com e-mail'),
                _formatCount(withEmail),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.phone_iphone_rounded,
                _t('colaboradores.withPhone', 'Com celular'),
                _formatCount(withPhone),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _healthMetricItem(
                Icons.manage_accounts_outlined,
                _t('colaboradores.incomplete', 'Incompleto'),
                _formatCount(incomplete),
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

  bool _collaboratorNeedsAttention(ColaboradorUsuarioResumo colaborador) {
    return colaborador.nome.trim().isEmpty ||
        colaborador.email.trim().isEmpty ||
        colaborador.celularDeAcesso.trim().isEmpty ||
        colaborador.foto.trim().isEmpty;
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
      return _t('colaboradores.registrationHealthStart', 'Comece aqui');
    }
    if (attentionCount == 0 || percentage >= 85) {
      return _t('colaboradores.registrationHealthHealthy', 'Saudável');
    }
    if (percentage >= 60) {
      return _t('colaboradores.registrationHealthWarning', 'Atenção');
    }
    return _t('colaboradores.registrationHealthCritical', 'Crítico');
  }

  String _healthSubtitle({required int total, required int attentionCount}) {
    if (total == 0) {
      return _t(
        'colaboradores.registrationHealthEmptySubtitle',
        'Cadastre colaboradores para acompanhar os dados essenciais de acesso.',
      );
    }
    if (attentionCount == 0) {
      return _t(
        'colaboradores.registrationHealthOkSubtitle',
        'Todos os cadastros estão com os dados principais preenchidos.',
      );
    }
    return _t(
      'colaboradores.registrationHealthPendingSubtitle',
      '{count} cadastros precisam de atenção para manter a equipe pronta para acesso.',
    ).replaceAll('{count}', _formatCount(attentionCount));
  }

  String _healthAttentionLabel({
    required int total,
    required int attentionCount,
  }) {
    if (total == 0) {
      return _t(
        'colaboradores.registrationHealthEmptyLabel',
        'Adicione o primeiro colaborador para iniciar o acompanhamento.',
      );
    }
    if (attentionCount == 0) {
      return _t(
        'colaboradores.registrationHealthOkLabel',
        'Nenhum cadastro com pendência essencial.',
      );
    }
    return _t(
      'colaboradores.registrationHealthPendingLabel',
      '{count} cadastros precisam de atenção',
    ).replaceAll('{count}', _formatCount(attentionCount));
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
      key: ValueKey<String>('collaborators-health-$percentage'),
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

  Widget _healthPerformanceShortcut() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey<String>('colaboradores-performance-card'),
        borderRadius: BorderRadius.circular(18),
        onTap: _openDesempenhoColaborador,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.trending_up_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _t(
                        'gestao.people.performance',
                        'Desempenho do colaborador',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      _t(
                        'gestao.people.performanceDesc',
                        'Metas, vendas, serviços e evolução da equipe',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.74),
                        fontSize: 11.5,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: Colors.white, size: 21),
            ],
          ),
        ),
      ),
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
        inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
        controller: _search,
        onChanged: (String value) => setState(() => _filter = value),
        decoration: InputDecoration(
          hintText: _t(
            'colaboradores.searchCollaborator',
            'Buscar colaborador...',
          ),
          prefixIcon: Icon(Icons.search_rounded),
          suffixIcon:
              _search.text.isEmpty
                  ? null
                  : IconButton(
                    tooltip: _t('common.clear', 'Limpar'),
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

  Widget _colaboradorCard(ColaboradorUsuarioResumo colaborador) {
    final String nome =
        colaborador.nome.isEmpty
            ? _t('colaboradores.unnamedCollaborator', 'Colaborador sem nome')
            : colaborador.nome;
    final String email =
        colaborador.email.isEmpty
            ? _t('colaboradores.noEmail', 'Sem e-mail')
            : colaborador.email;

    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openEditar(colaborador),
          child: Ink(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _borderColor),
            ),
            child: Row(
              children: <Widget>[
                _collaboratorAvatar(colaborador, radius: 23),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _titleTextColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          _statusBadge(colaborador),
                        ],
                      ),
                      SizedBox(height: 4),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _mutedTextColor,
                          fontSize: 12,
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
      ),
    );
  }

  Widget _statusBadge(ColaboradorUsuarioResumo colaborador) {
    final bool ativo = colaborador.ativo;
    final Color color = ativo ? Colors.green.shade700 : _mutedTextColor;
    final String label =
        ativo
            ? _t('common.active', 'Ativo')
            : _colaboradorStatusLabel(colaborador.status);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: ativo ? 0.10 : 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _collaboratorAvatar(
    ColaboradorUsuarioResumo colaborador, {
    double radius = 23,
  }) {
    final double size = radius * 2;
    final String foto = colaborador.foto.trim();

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _softAccentColor,
        shape: BoxShape.circle,
        border: Border.all(color: _strongBorderColor.withValues(alpha: 0.58)),
      ),
      child:
          foto.isEmpty
              ? Center(
                child: Text(
                  _initials(colaborador.nome),
                  style: TextStyle(
                    color: _primaryColor,
                    fontSize: radius * 0.72,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              )
              : UserProfileAvatarImage(
                imageValue: foto,
                fallbackIcon: Icons.person_outline_rounded,
                fallbackColor: _primaryColor,
                size: size,
                fallbackIconSize: radius,
                circle: true,
              ),
    );
  }

  Widget _emptyState({
    bool firstCollaborator = false,
    bool searchResult = false,
  }) {
    final String title =
        firstCollaborator
            ? _t(
              'colaboradores.firstCollaboratorTitle',
              'Cadastre seu primeiro colaborador',
            )
            : searchResult
            ? _t(
              'colaboradores.noCollaboratorFound',
              'Nenhum colaborador encontrado',
            )
            : _t(
              'colaboradores.noCollaboratorRegistered',
              'Nenhum colaborador cadastrado',
            );
    final String subtitle =
        firstCollaborator
            ? _t(
              'colaboradores.firstCollaboratorSubtitle',
              'Comece adicionando quem vai ajudar nas vendas, atendimentos ou gestão do comércio.',
            )
            : searchResult
            ? _t(
              'colaboradores.noCollaboratorFoundSubtitle',
              'Tente buscar por outro nome, e-mail, celular ou apelido.',
            )
            : _t(
              'colaboradores.emptySubtitle',
              'Convide colaboradores para vendas, atendimento e gestão diária.',
            );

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
            child: Icon(Icons.group_add_outlined, color: _primaryColor),
          ),
          SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _titleTextColor,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedTextColor),
          ),
          SizedBox(height: 14),
          if (!searchResult)
            FilledButton.icon(
              onPressed: _openNovoColaborador,
              icon: Icon(Icons.add_rounded),
              label: Text(
                _t('colaboradores.newCollaborator', 'Novo colaborador'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.cloud_off_rounded, size: 44, color: _primaryColor),
            SizedBox(height: 12),
            Text(
              _erro ??
                  _t(
                    'colaboradores.unableToLoadCollaborators',
                    'Não foi possível carregar os colaboradores.',
                  ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _reload,
              icon: Icon(Icons.refresh_rounded),
              label: Text(_t('common.tryAgain', 'Tentar novamente')),
            ),
          ],
        ),
      ),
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

  String _initials(String name) {
    final List<String> parts =
        name.trim().split(' ').where((String item) => item.isNotEmpty).toList();
    if (parts.isEmpty) {
      return 'CO';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _colaboradorStatusLabel(String status) {
    switch (status.trim().toUpperCase()) {
      case 'INATIVO':
        return _t('common.inactive', 'Inativo');
      case 'BLOQUEADO':
        return _t('colaboradores.blocked', 'Bloqueado');
      case 'PENDENTE':
        return _t('colaboradores.pending', 'Pendente');
      case 'ATIVO':
        return _t('common.active', 'Ativo');
      default:
        return status.trim().isEmpty
            ? _t('colaboradores.notActive', 'Não ativo')
            : status;
    }
  }
}



class _EditarColaboradorMobileSheet extends StatefulWidget {
  const _EditarColaboradorMobileSheet({
    required this.resumo,
    required this.detalhe,
    required this.etiquetaService,
    required this.salvar,
  });

  final Future<void> Function(Map<String, dynamic>) salvar;
  final EtiquetaService etiquetaService;
  final ColaboradorUsuarioResumo resumo;
  final ColaboradorUsuarioDetalhe detalhe;

  @override
  State<_EditarColaboradorMobileSheet> createState() =>
      _EditarColaboradorMobileSheetState();
}

class _EditarColaboradorMobileSheetState
    extends State<_EditarColaboradorMobileSheet> {
  SixMobileColorScheme get _colors => context.sixMobileColors;
  Color get _accentColor => _colors.accent;
  Color get _surfaceColor => _colors.surface;
  Color get _softSurfaceColor => _colors.softSurface;
  Color get _softAccentColor => _colors.softAccentSurface;
  Color get _mutedTextColor => _colors.mutedText;
  Color get _titleTextColor => _colors.titleText;
  Color get _strongBorderColor => _colors.strongBorder;

  String? _novaFoto;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _nomeDeGuerra;
  late final TextEditingController _email;
  late final String _celularOriginal;
  EntradaPessoa get _fone => EntradaPessoa(
    CampoPessoa.celular,
    brasil: EntradaPessoa.noBrasil(context),
  );
  late final TextEditingController _celular;

  final _buscaPermissao = TextEditingController();
  bool _editando = false;
  late bool _ativo;
  late final EdicaoPermissoesColaborador _permissoes;

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(
      text:
          widget.detalhe.nome.isNotEmpty
              ? widget.detalhe.nome
              : widget.resumo.nome,
    );
    _nomeDeGuerra = TextEditingController(
      text:
          widget.detalhe.nomeDeGuerra.isNotEmpty
              ? widget.detalhe.nomeDeGuerra
              : widget.resumo.nomeDeGuerra,
    );
    _email = TextEditingController(
      text:
          widget.detalhe.email.isNotEmpty
              ? widget.detalhe.email
              : widget.resumo.email,
    );
    _celular = TextEditingController(
      text:
          widget.detalhe.celularDeAcesso.isNotEmpty
              ? widget.detalhe.celularDeAcesso
              : widget.resumo.celularDeAcesso,
    );
    _celularOriginal = _celular.text;
    _celular.text = _fone.inicial(_celularOriginal);

    final Map<String, dynamic> json = widget.detalhe.toJson();
    final Map<String, dynamic> autorizacoes = _ensureMap(
      json['objAutorizacoes'],
    );
    _ativo = widget.resumo.ativo;
    _permissoes = EdicaoPermissoesColaborador(autorizacoes);
    _ativoSalvo = _ativo;
    _salvo = _estado;
    for (final campo in [_nome, _nomeDeGuerra, _celular]) {
      campo.addListener(_alterouTexto);
    }
    _permissoes.carregarEtiquetas(widget.etiquetaService, widget.resumo.idUnicoPessoal)
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  @override
  void dispose() {
    _nome.dispose();
    _buscaPermissao.dispose();
    _nomeDeGuerra.dispose();
    _email.dispose();
    _celular.dispose();
    super.dispose();
  }

  late bool _ativoSalvo;
  late (String, String, String, String?, bool, String) _salvo;
  bool _salvando = false;
  bool _confirmando = false;
  String? _aviso;
  bool _erroAoSalvar = false;

  (String, String, String, String?, bool, String) get _estado => (
    _nome.text.trim(), _nomeDeGuerra.text.trim(), _celular.text.trim(),
    _novaFoto, _ativo,
    PermissaoColaborador.values
        .where((p) => p != PermissaoColaborador.etiquetas && _permissoes.marcadas.contains(p))
        .map((p) => p.name).join(','),
  );

  bool get _pendente => _salvo != _estado || _permissoes.novoAcessoEtiquetas != null;
  bool get _podeSalvar => !_salvando && _pendente;

  void _alterouTexto() => setState(() => _aviso = null);

  Future<void> _cancelar() async {
    if (_salvando || _confirmando) return;
    if (_pendente) {
      _confirmando = true;
      final descartar = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded),
          title: Text(context.t('staff.edit.discardTitle')),
          content: Text(context.t('staff.edit.discardHint')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(context.t('staff.edit.continue')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(context.t('staff.edit.discard')),
            ),
          ],
        ),
      );
      _confirmando = false;
      if (!mounted || descartar != true) return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _salvar({required bool fechar}) async {
    if (!_podeSalvar || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _salvando = true;
      _aviso = null;
    });
    try {
      final etiquetas = _permissoes.novoAcessoEtiquetas;
      final enviado = _estado;
      await widget.salvar({
        ..._payload(),
        if (etiquetas != null) 'etiquetasPermitidas': etiquetas,
      });
      if (!mounted) return;
      setState(() {
        _salvo = enviado;
        _ativoSalvo = enviado.$5;
        _permissoes.confirmarEtiquetas(etiquetas);
        _erroAoSalvar = false;
        _aviso = 'staff.edit.saved';
      });
      if (fechar && !_pendente) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
        if (mounted) Navigator.of(context).pop();
      }
    } catch (erro) {
      if (mounted) {
        setState(() {
          _erroAoSalvar = true;
          _aviso = erro is PermissoesNaoConfirmadas
              ? 'staff.permissionsNotSaved'
              : 'staff.edit.retry';
        });
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _feedback() {
    if (_salvando && _aviso == null) return const LinearProgressIndicator();
    if (_aviso == null || (!_erroAoSalvar && _pendente)) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Text(context.t(_aviso!), style: TextStyle(
        color: _erroAoSalvar ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary,
      )),
    );
  }

  Map<String, dynamic> _payload() {
    final Map<String, dynamic> json = widget.detalhe.toJson();
    final Map<String, dynamic> info = _ensureMap(
      json['objInformacoesDoCadastro'],
    );
    info['idUnicoDoUsuario'] = widget.resumo.idUnicoPessoal;
    json['objInformacoesDoCadastro'] = info;
    json['celularDeAcesso'] = _fone.paraApi(_celular.text.trim(), original: _celularOriginal);
    json['senhaParaPermitirOAcessoDoColaborador'] = null;

    final Map<String, dynamic> pessoa = _ensureMap(json['objPessoa']);
    pessoa['nome'] = _nome.text.trim();
    pessoa['nomeDeGuerra'] = _nomeDeGuerra.text.trim();
    pessoa.remove('email');
    json.remove('ativo');
    if (_ativo != _ativoSalvo) json['ativo'] = _ativo;
    pessoa['celular'] = _fone.paraApi(_celular.text.trim(), original: _celularOriginal);
    pessoa['senha'] = null;
    json['objPessoa'] = pessoa;

    final Map<String, dynamic> autorizacoes = _ensureMap(
      json['objAutorizacoes'],
    );
    PermissaoColaborador.aplicar(autorizacoes, _permissoes.marcadas);
    json['objAutorizacoes'] = autorizacoes;
    json.remove('foto');
    if (_novaFoto != null) json['fotoCadastro'] = _novaFoto;
    return json;
  }

  String _t(String key, String fallback) => context.t(key, fallback: fallback);

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _cancelar();
      },
      child: AbsorbPointer(
        absorbing: _salvando,
        child: DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      maxChildSize: 0.92,
      minChildSize: 0.25,
      shouldCloseOnMinExtent: false,
      builder: (context, scrollController) => Container(
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(18, 12, 18, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _strongBorderColor.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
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
                    child: Icon(Icons.edit_outlined, color: _accentColor),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          !_editando ? _t('colaboradores.collaborator', 'Colaborador') : _t(
                            'colaboradores.editCollaborator',
                            'Editar colaborador',
                          ),
                          style: TextStyle(
                            color: _titleTextColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (_editando) ...[
                        SizedBox(height: 3),
                        Text(
                          _t(
                            'colaboradores.editCollaboratorSubtitle',
                            'Atualize dados de acesso e permissões.',
                          ),
                          style: TextStyle(
                            color: _mutedTextColor,
                            height: 1.25,
                          ),
                        ),
                        ],
                      ],
                    ),
                  ),
                  if (!_editando)
                    TextButton.icon(
                      onPressed: () => setState(() => _editando = true),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(_t('common.edit', 'Editar')),
                    ),
                  IconButton(
                    tooltip: _t('common.close', 'Fechar'),
                    onPressed: _cancelar,
                    icon: Icon(Icons.close_rounded),
                  ),
                ],
              ),
              SizedBox(height: 18),
              if (!_editando) ...[
                Text('${_t('colaboradores.identifier', 'Identificador')}: ${widget.resumo.idUnicoPessoal}'),
                if (widget.resumo.dataCadastro != null)
                  Text('${_t('colaboradores.createdAt', 'Cadastro')}: ${context.read<LocaleSettingsProvider>().formatDate(widget.resumo.dataCadastro!)}'),
                const SizedBox(height: 12),
              ],
              PessoaFotoCampo(
                foto: _novaFoto ?? widget.resumo.foto,
                onChanged: !_editando
                    ? null
                    : (foto) => setState(() => _novaFoto = foto),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nome,
                maxLength: CampoPessoa.nome.limite,
                buildCounter: EntradaPessoa.contador,
                readOnly: !_editando,
                decoration: _input(
                  _t('colaboradores.name', 'Nome'),
                  Icons.person_outline,
                ),
                validator:
                    (String? value) =>
                        value == null || value.trim().isEmpty
                            ? _t(
                              'colaboradores.nameRequired',
                              'Informe o nome.',
                            )
                            : null,
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: _nomeDeGuerra,
                maxLength: CampoPessoa.nomeDeGuerra.limite,
                buildCounter: EntradaPessoa.contador,
                readOnly: !_editando,
                decoration: _input(
                  _t('colaboradores.nickname', 'Nome de guerra'),
                  Icons.badge_outlined,
                ),
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: _email,
                        readOnly: true,
                decoration: _input(
                  _t('colaboradores.email', 'E-mail'),
                  Icons.lock_outline,
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: _celular,
                maxLength: CampoPessoa.celular.limite,
                buildCounter: EntradaPessoa.contador,
                inputFormatters: [_fone],
                readOnly: !_editando,
                decoration: _input(
                  _t('colaboradores.phone', 'Celular'),
                  Icons.phone_outlined,
                ),
                keyboardType: TextInputType.phone,
              ),
              SizedBox(height: 18),
              Text(
                context.t('staff.permissions'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              SizedBox(height: 10),
              if (widget.resumo.possuiVinculo)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(acessoColaboradorText(context, 'access')),
                    subtitle: Text(acessoColaboradorText(context, 'hint')),
                    value: _ativo,
                    onChanged: !_editando ? null : (value) => setState(() => _ativo = value),
                  ),
                TextField(
                  inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
                  controller: _buscaPermissao,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: acessoColaboradorText(context, 'search'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _buscaPermissao.text.isEmpty ? null : IconButton(
                      tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_buscaPermissao.clear),
                    ),
                  ),
                ),
                if (context.read<ColaboradorAutorizacoesProvider?>()?.ehSuperUsuario == true &&
                    (_buscaPermissao.text.trim().isEmpty || PermissaoColaborador.normalizarBusca(context.t('chatSupport.delegate.title')).contains(PermissaoColaborador.normalizarBusca(_buscaPermissao.text))))
                AbsorbPointer(absorbing: !_editando, child: ExcludeFocus(excluding: !_editando, child: DelegacaoSuporteSwitch(pessoa: widget.resumo.idUnicoPessoal))),
              PermissoesColaboradorMobile(
                filtro: _buscaPermissao.text,
                marcadas: _permissoes.marcadas,
                indisponiveis: _permissoes.indisponiveis,
                onChanged: !_editando ? null :
                    (p, valor) => setState(() {
                      if (valor) {
                        _permissoes.marcadas.add(p);
                      } else {
                        _permissoes.marcadas.remove(p);
                      }
                    }),
              ),
              SizedBox(height: 18),
              if (_editando) ...[
                _feedback(),
                TextButton(
                  onPressed: _salvando ? null : _cancelar,
                  child: Text(context.t('common.cancel')),
                ),
                OutlinedButton(
                  onPressed: _podeSalvar ? () => _salvar(fechar: false) : null,
                  child: Text(context.t('staff.edit.save')),
                ),
                FilledButton.icon(
                  onPressed: _podeSalvar ? () => _salvar(fechar: true) : null,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(context.t('staff.edit.saveClose')),
                ),
              ],
            ],
          ),
        ),
      ),
      ),
        ),
      ),
    );
  }

  InputDecoration _input(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      filled: true,
      fillColor: _softSurfaceColor,
    );
  }

  static Map<String, dynamic> _ensureMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return Map<String, dynamic>.from(value);
    }
    return <String, dynamic>{};
  }
}

class _MobileColaboradoresLoading extends StatelessWidget {
  const _MobileColaboradoresLoading({required this.topInset});

  final double topInset;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      label: context.t('common.loading', fallback: 'Carregando...'),
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, topInset, 16, 24),
        children: <Widget>[
          _LoadingBlock(height: 130),
          SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(child: _LoadingBlock(height: 104)),
              SizedBox(width: 10),
              Expanded(child: _LoadingBlock(height: 104)),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(child: _LoadingBlock(height: 104)),
              SizedBox(width: 10),
              Expanded(child: _LoadingBlock(height: 104)),
            ],
          ),
          SizedBox(height: 14),
          _LoadingBlock(height: 76),
          SizedBox(height: 16),
          _LoadingBlock(height: 190),
          SizedBox(height: 12),
          _LoadingBlock(height: 190),
        ],
      ),
    );
  }
}

class _LoadingBlock extends StatelessWidget {
  const _LoadingBlock({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: SixMobilePalette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SixMobilePalette.border),
      ),
    );
  }
}
