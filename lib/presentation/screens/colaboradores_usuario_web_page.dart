import 'package:sixpos/core/utils/entrada_pessoa.dart';
import '../components/pessoa_foto_campo.dart';
import 'package:sixpos/l10n/acesso_colaborador_text.dart';
import '../components/delegacao_suporte_switch.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../components/confirmar_exclusao_convite.dart';
import '../components/web/six_web_empty_state_card.dart';
import 'package:sixpos/domain/services/etiqueta/edicao_permissoes_colaborador.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/presentation/components/web/permissoes_colaborador_web.dart';
import 'package:flutter/material.dart';
import '../theme/six_web_action_styles.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/models/colaborador_usuario_model.dart';
import '../../data/models/web_header_assets_model.dart';
import '../../data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import '../../domain/services/etiqueta/etiqueta_service.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import '../components/web/six_web_animated_dialog.dart';
import '../components/web/six_managed_web_hero.dart';
import '../components/web_dashboard_widgets.dart';
import '../components/user_profile_avatar_image.dart';
import '../layouts/six_web_page_shell.dart';
import '../theme/web_theme_tokens.dart';
import 'colaborador_convite_web_body.dart';

const double _larguraConteudoColaborador = 1320;

Future<void> showNovoColaboradorWebDialog(BuildContext context, String title) async {
  final sentTo = await showSixWebAnimatedDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      overlayColor: const Color(0xC20B1324),
      overlayBlurSigma: 12,
      transitionDuration: const Duration(milliseconds: 320),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      builder: (BuildContext dialogContext) {
        final WebThemeTokens tokens = WebThemeTokens.of(dialogContext);
        final Size size = MediaQuery.of(dialogContext).size;
        return _EscCloseScope(
          child: Semantics(
            namesRoute: true,
            label: title,
            child: Dialog(
              backgroundColor: tokens.surfaceElevated,
              surfaceTintColor: Colors.transparent,
              insetPadding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(color: tokens.cardBorder),
              ),
              child: SizedBox(
                width: _larguraConteudoColaborador + 48,
                height: size.height * 0.84,
                child: const ColaboradorConviteWebBody(),
              ),
            ),
          ),
        );
      },
    );
  if (!context.mounted || sentTo == null) return;

  await showSixWebAnimatedDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: context.t('colaborador.invite.emailSent'),
    builder: (dialogContext) {
      final tokens = WebThemeTokens.of(dialogContext);
      return AlertDialog(
        backgroundColor: tokens.surfaceElevated,
        icon: Icon(Icons.mark_email_read_outlined, color: tokens.success),
        title: Text(dialogContext.t('colaborador.invite.emailSent')),
        content: sentTo.isEmpty ? null : SelectableText(sentTo),
        actions: [
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.t('common.close')),
          ),
        ],
      );
    },
  );
}

class ColaboradoresUsuarioListPage extends StatefulWidget {
  const ColaboradoresUsuarioListPage({
    super.key,
    this.embedded = false,
    this.onBack,
    this.apiClient,
    this.etiquetaService,
  });

  final bool embedded;
  final VoidCallback? onBack;
  final ColaboradorUsuarioApiClient? apiClient;
  final EtiquetaService? etiquetaService;

  @override
  State<ColaboradoresUsuarioListPage> createState() =>
      _ColaboradoresUsuarioListPageState();
}

class _ColaboradoresUsuarioListPageState
    extends State<ColaboradoresUsuarioListPage> {
  late final ColaboradorUsuarioApiClient _api;
  late final EtiquetaService _etiquetaService;
  final TextEditingController _search = TextEditingController();

  bool _loading = false;
  String? _erro;
  List<ColaboradorUsuarioResumo> _colaboradores = <ColaboradorUsuarioResumo>[];
  final Set<String> _excluindo = {};
  String _filter = '';
  bool get _showSearch => _colaboradores.length >= 3;
  List<ConviteColaboradorPendente> _pendentes = const [];
  String? _erroConvitesKey;

  List<ColaboradorUsuarioResumo> get _items {
    final String term = _filter.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    if (term.isEmpty) return _colaboradores;
    return _colaboradores
        .where((ColaboradorUsuarioResumo c) {
          final String source =
              '${c.nome} ${c.nomeDeGuerra} ${c.email} ${c.celularDeAcesso}'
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
    _etiquetaService = widget.etiquetaService ?? EtiquetaService();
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
        abrirDialogo: showSixWebDialog<bool>,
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
      String? erroConvitesKey;
      try {
        pendentes = await _api.listarConvitesPendentes();
      } on ColaboradorUsuarioApiException catch (error) {
        erroConvitesKey = error.statusCode == 403
            ? 'colaborador.invite.pendingForbidden'
            : 'colaborador.invite.pendingLoadError';
      } catch (_) {
        erroConvitesKey = 'colaborador.invite.pendingLoadError';
      }
      if (!mounted) return;
      setState(() {
        _colaboradores = data;
        if (!_showSearch && _filter.isNotEmpty) {
          _search.clear();
          _filter = '';
        }
        _pendentes = pendentes;
        _erroConvitesKey = erroConvitesKey;
        _loading = false;
      });
    } on ColaboradorUsuarioApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _erro = _message(error.statusCode);
      });
    } catch (_) {
      if (!mounted) return;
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
    await showNovoColaboradorWebDialog(
      context, _t('colaboradores.newCollaborator', 'Novo colaborador'),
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
      if (!mounted) return;

      final WebThemeTokens pageTokens = WebThemeTokens.of(context);
      var atualizado = false;
      await showSixWebDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: pageTokens.workspaceBackground.withValues(
          alpha: Theme.of(context).brightness == Brightness.dark ? 0.70 : 0.42,
        ),
        builder: (BuildContext dialogContext) {
          return _EscCloseScope(
            child: _EditarColaboradorDialog(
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_message(error.statusCode)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceAll('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleSettingsProvider>();
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    final Widget content = SixWebPageShell.scrollable(
      child: Column(
        children: <Widget>[
          SixWebPageInset(child: _header()),
          Expanded(child: SixWebPageBody(child: _body())),
        ],
      ),
    );
    final Widget closeAwareContent =
        widget.onBack == null
            ? content
            : _EscCloseScope(onEscape: widget.onBack, child: content);

    if (widget.embedded) {
      return Material(
        color: tokens.workspaceBackground,
        child: closeAwareContent,
      );
    }

    return Scaffold(
      backgroundColor: tokens.workspaceBackground,
      body: SafeArea(child: closeAwareContent),
    );
  }

  bool get _semColaboradoresOuConvites =>
      !_loading &&
      _erro == null &&
      _colaboradores.isEmpty &&
      _pendentes.isEmpty &&
      _erroConvitesKey == null;

  Widget _header() {
    return SixManagedWebHero(
      page: WebHeaderAssetPage.colaboradores,
      icon: Icons.badge_outlined,
      title: _t('colaboradores.title', 'Colaboradores'),
      subtitle: _t(
        'colaboradores.webSubtitle',
        'Gestão de colaboradores, convites, contatos e permissões de acesso por comércio.',
      ),
      onBack: widget.onBack,
      actions: (_semColaboradoresOuConvites ||
          (_loading && _colaboradores.isEmpty && _pendentes.isEmpty)) ? const <Widget>[] : <Widget>[
        OutlinedButton.icon(
          onPressed: _loading ? null : _reload,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(_t('common.refresh', 'Atualizar')),
          style: _outlinedCtaStyle(),
        ),
        FilledButton.icon(
          onPressed: _loading ? null : _openNovoColaborador,
          icon: const Icon(Icons.group_add_outlined),
          label: Text(_t('colaboradores.newCollaborator', 'Novo colaborador')),
          style: _filledCtaStyle(),
        ),
      ],
    );
  }

  Future<void> _abrirConvitesPendentes() async {
    final erro = _erroConvitesKey;
    final convites = _pendentes;
    final selecionado = await showSixWebDialog<ConviteColaboradorPendente>(
      context: context,
      builder: (dialogContext) {
        final tokens = WebThemeTokens.of(dialogContext);
        return Dialog(
          backgroundColor: tokens.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: tokens.cardBorder),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SixWebModalBody(
              title: Text(dialogContext.t('colaborador.invite.awaitingAcceptance'),
                  style: Theme.of(dialogContext).textTheme.titleLarge),
              onClose: () => Navigator.of(dialogContext).pop(),
              body: erro != null || convites.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(dialogContext.t(erro ?? 'colaborador.invite.nonePending')),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: convites.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: tokens.cardBorder),
                      itemBuilder: (_, index) {
                        final convite = convites[index];
                        return ListTile(
                          leading: SizedBox.square(
                            dimension: 40,
                            child: UserProfileAvatarImage(
                              imageValue: convite.foto,
                              size: 40,
                              circle: true,
                              fallbackIcon: Icons.mark_email_unread_outlined,
                              fallbackIconSize: 24,
                              fallbackColor: tokens.info,
                            ),
                          ),
                          title: Text(convite.nome.isEmpty ? convite.email : convite.nome),
                          subtitle: convite.nome.isEmpty ? null : Text(convite.email),
                          trailing: convite.id.isEmpty ? null : IconButton(
                            tooltip: context.t('colaborador.invite.delete'),
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => Navigator.of(dialogContext).pop(convite),
                          ),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
    if (selecionado != null && mounted) await _excluirConvite(selecionado);
  }

  Widget _body() {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    if (_loading && _colaboradores.isEmpty) {
      return const _LoadingColaboradores();
    }

    if (_erro != null && _colaboradores.isEmpty) {
      return SixWebPageInset(child: _errorState());
    }

    if (_semColaboradoresOuConvites) {
      return SixWebPageInset(child: SixWebEmptyStateCard(
        icon: Icons.group_add_outlined,
        title: context.t('colaboradores.firstCollaboratorTitle'),
        description: context.t('colaboradores.firstCollaboratorSubtitle'),
        action: FilledButton.icon(
          onPressed: _openNovoColaborador,
          icon: const Icon(Icons.add_rounded),
          label: Text(context.t('colaboradores.newCollaborator')),
        ),
      ));
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final columns = (SixWebPageInsets.contentWidth(context, constraints) / 220).floor().clamp(1, 5);
          return SixWebPageScrollArea(child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: SixWebPageShell.scrollPadding,
            children: <Widget>[
              SixWebEntry(order: 0, child: _kpis(columns)),
              if (_showSearch) ...[
                SixWebPageShell.sectionGap,
                SixWebEntry(order: 4, child: _searchSection()),
              ],
              if (_erro != null) ...<Widget>[
                SixWebPageShell.sectionGap,
                _inlineError(_erro!),
              ],
              if (_colaboradores.isNotEmpty) ...[
                SixWebPageShell.sectionGap,
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _t(
                          'colaboradores.foundCollaborators',
                          'Colaboradores encontrados',
                        ),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: tokens.primaryText,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                    _countChip(_formatCount(_items.length)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_items.isEmpty)
                  _emptySearchResult()
                else
                  ..._items.map(_card),
              ],
            ],
          ));
        },
      ),
    );
  }

  Widget _kpis(int columns) {
    final int comEmail =
        _colaboradores
            .where((ColaboradorUsuarioResumo c) => c.email.trim().isNotEmpty)
            .length;
    final int comCelular =
        _colaboradores
            .where(
              (ColaboradorUsuarioResumo c) =>
                  c.celularDeAcesso.trim().isNotEmpty,
            )
            .length;
    final int semNome =
        _colaboradores
            .where((ColaboradorUsuarioResumo c) => c.nome.trim().isEmpty)
            .length;

    final List<_Metric> metrics = <_Metric>[
      _Metric(
        Icons.groups_2_outlined,
        _t(
          'colaboradores.registeredCollaborators',
          'Colaboradores cadastrados',
        ),
        _colaboradores.length.toDouble(),
      ),
      _Metric(
        Icons.alternate_email_rounded,
        _t('colaboradores.withEmail', 'Com e-mail'),
        comEmail.toDouble(),
      ),
      _Metric(
        Icons.phone_iphone_rounded,
        _t('colaboradores.withPhone', 'Com celular'),
        comCelular.toDouble(),
      ),
      _Metric(
        Icons.manage_accounts_outlined,
        _t('colaboradores.incompleteRegistration', 'Cadastro incompleto'),
        semNome.toDouble(),
        semNome > 0,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length + 1,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: SixWebPageShell.sectionSpacing,
        mainAxisSpacing: SixWebPageShell.sectionSpacing,
        mainAxisExtent: 118,
      ),
      itemBuilder: (_, int index) {
        if (index == metrics.length) {
          return SixWebKpiCard(
            icon: Icons.mark_email_unread_outlined,
            label: context.t('colaborador.invite.awaitingAcceptance'),
            value: _pendentes.length.toDouble(),
            formatter: (valor) => _erroConvitesKey == null ? _formatCount(valor.round()) : '—',
            highlight: _pendentes.isNotEmpty,
            onTap: _abrirConvitesPendentes,
          );
        }
        final _Metric metric = metrics[index];
        return SixWebKpiCard(
          icon: metric.icon,
          label: metric.label,
          value: metric.value,
          formatter: (double value) => _formatCount(value.round()),
          highlight: metric.highlight,
        );
      },
    );
  }

  Widget _searchSection() {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return SixWebSectionCard(
      title: _t('colaboradores.searchAndFilters', 'Busca e filtros'),
      subtitle: _t(
        'colaboradores.searchAndFiltersSubtitle',
        'Encontre rapidamente por nome, e-mail, celular ou apelido.',
      ),
      icon: Icons.search_rounded,
      child: TextField(
        controller: _search,
        onChanged: (String value) => setState(() => _filter = value),
        decoration: InputDecoration(
          hintText: _t(
            'colaboradores.searchNameEmailPhoneNickname',
            'Buscar nome, e-mail, celular ou apelido...',
          ),
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: tokens.inputBackground,
          suffixIcon:
              _search.text.isEmpty
                  ? null
                  : IconButton(
                    tooltip: _t('common.clear', 'Limpar'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _search.clear();
                      setState(() => _filter = '');
                    },
                  ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: tokens.cardBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  Widget _card(ColaboradorUsuarioResumo colaborador) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SixWebEntry(
        order: 6,
        child: _HoverableColaboradorCard(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool compact = constraints.maxWidth < 760;
              final Widget data = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: tokens.info.withValues(alpha: 0.10),
                    child: colaborador.foto.trim().isNotEmpty
                        ? UserProfileAvatarImage(
                            imageValue: colaborador.foto,
                            circle: true,
                            size: 48,
                            fallbackIcon: Icons.person_outline_rounded,
                            fallbackIconSize: 24,
                            fallbackColor: tokens.info,
                          )
                        : Text(
                            _initials(colaborador.nome),
                            style: TextStyle(color: tokens.info, fontWeight: FontWeight.w900),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                colaborador.nome.isEmpty
                                    ? _t(
                                      'colaboradores.unnamedCollaborator',
                                      'Colaborador sem nome',
                                    )
                                    : colaborador.nome,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: tokens.primaryText,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            _status(
                              colaborador.ativo
                                  ? _t('common.active', 'Ativo')
                                  : _colaboradorStatusLabel(colaborador.status),
                              colaborador.ativo
                                  ? tokens.success
                                  : tokens.statusNeutral,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          colaborador.nomeDeGuerra.isEmpty
                              ? _t(
                                'colaboradores.noNickname',
                                'Sem nome de guerra',
                              )
                              : colaborador.nomeDeGuerra,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            _info(
                              Icons.mail_outline,
                              colaborador.email.isEmpty
                                  ? _t('colaboradores.noEmail', 'Sem e-mail')
                                  : colaborador.email,
                            ),
                            _info(
                              Icons.phone_outlined,
                              colaborador.celularDeAcesso.isEmpty
                                  ? _t('colaboradores.noPhone', 'Sem celular')
                                  : colaborador.celularDeAcesso,
                            ),
                            _info(
                              Icons.badge_outlined,
                              colaborador.idUnicoPessoal,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _accessHint(colaborador),
                      ],
                    ),
                  ),
                ],
              );

              final Widget buttons =
                  compact
                      ? Row(
                        children: <Widget>[
                          Expanded(child: _detailButton(colaborador)),
                          const SizedBox(width: 10),
                          Expanded(child: _editButton(colaborador)),
                        ],
                      )
                      : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _detailButton(colaborador),
                          const SizedBox(height: 10),
                          _editButton(colaborador),
                        ],
                      );

              return compact
                  ? Column(
                    children: <Widget>[
                      data,
                      const SizedBox(height: 14),
                      buttons,
                    ],
                  )
                  : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: data),
                      const SizedBox(width: 16),
                      SizedBox(width: 210, child: buttons),
                    ],
                  );
            },
          ),
        ),
      ),
    );
  }

  Widget _detailButton(ColaboradorUsuarioResumo colaborador) {
    return OutlinedButton.icon(
      onPressed: () => _showDetails(colaborador),
      icon: const Icon(Icons.info_outline_rounded, size: 18),
      label: Text(_t('colaboradores.summary', 'Resumo')),
      style: _outlinedCtaStyle(),
    );
  }

  Widget _editButton(ColaboradorUsuarioResumo colaborador) {
    return FilledButton.icon(
      onPressed: () => _openEditar(colaborador),
      icon: const Icon(Icons.edit_outlined, size: 18),
      label: Text(_t('common.edit', 'Editar')),
      style: _filledCtaStyle(),
    );
  }

  Widget _accessHint(ColaboradorUsuarioResumo colaborador) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.admin_panel_settings_outlined,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              colaborador.email.isEmpty
                  ? _t(
                    'colaboradores.emailRequiredForSystemAccess',
                    'Informe um e-mail para permitir vínculo de acesso ao sistema.',
                  )
                  : _t(
                    'colaboradores.accessControlledByActiveCompany',
                    'Acesso controlado por convite e permissões da empresa ativa.',
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.primaryText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _status(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _info(IconData icon, String label) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Chip(
      avatar: Icon(icon, size: 14, color: tokens.secondaryText),
      label: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: tokens.secondaryText),
      ),
      visualDensity: VisualDensity.compact,
      backgroundColor: tokens.surfaceMuted,
      side: BorderSide(color: tokens.cardBorder),
    );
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

  Widget _emptySearchResult() {
    return SixWebSectionCard(
      title: _t(
        'colaboradores.noCollaboratorFound',
        'Nenhum colaborador encontrado',
      ),
      subtitle: _t(
        'colaboradores.noCollaboratorFoundSubtitle',
        'Tente buscar por outro nome, e-mail, celular ou apelido.',
      ),
      icon: Icons.group_add_outlined,
      child: const SizedBox.shrink(),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.cloud_off_rounded, size: 44),
            const SizedBox(height: 12),
            Text(
              _erro ??
                  _t(
                    'colaboradores.unableToLoadCollaborators',
                    'Não foi possível carregar os colaboradores.',
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(_t('common.tryAgain', 'Tentar novamente')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inlineError(String message) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: tokens.danger.withValues(alpha: 0.10),
        border: Border.all(color: tokens.danger.withValues(alpha: 0.24)),
      ),
      child: Text(message, style: TextStyle(color: tokens.primaryText)),
    );
  }

  void _showDetails(ColaboradorUsuarioResumo colaborador) {
    final WebThemeTokens pageTokens = WebThemeTokens.of(context);
    showSixWebDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: pageTokens.workspaceBackground.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? 0.70 : 0.42,
      ),
      builder: (BuildContext dialogContext) {
        final WebThemeTokens tokens = WebThemeTokens.of(dialogContext);
        return _EscCloseScope(
          child: AlertDialog(
            backgroundColor: tokens.surfaceElevated,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: tokens.cardBorder),
            ),
            title: SixWebAlertTitle(
              child: Text(
              colaborador.nome.isEmpty
                  ? _t('colaboradores.collaborator', 'Colaborador')
                  : colaborador.nome,
            ),
            ),
            content: Text(
              '${_t('colaboradores.nickname', 'Nome de guerra')}: ${colaborador.nomeDeGuerra.isEmpty ? '-' : colaborador.nomeDeGuerra}\n'
              '${_t('colaboradores.phone', 'Celular')}: ${colaborador.celularDeAcesso.isEmpty ? '-' : colaborador.celularDeAcesso}\n'
              '${_t('colaboradores.email', 'E-mail')}: ${colaborador.email.isEmpty ? '-' : colaborador.email}\n'
              '${_t('colaboradores.identifier', 'Identificador')}: ${colaborador.idUnicoPessoal}',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: _textCtaStyle(),
                child: Text(_t('common.close', 'Fechar')),
              ),
            ],
          ),
        );
      },
    );
  }

  String _initials(String name) {
    final List<String> parts =
        name.trim().split(' ').where((String item) => item.isNotEmpty).toList();
    if (parts.isEmpty) return 'CO';
    return parts.length == 1
        ? parts.first[0].toUpperCase()
        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _countChip(String label) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: tokens.primaryText,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  ButtonStyle _outlinedCtaStyle() => SixWebActionStyles.secondary(context);

  ButtonStyle _filledCtaStyle() => SixWebActionStyles.primary(context);

  ButtonStyle _textCtaStyle() => SixWebActionStyles.text(context);
}

class _HoverableColaboradorCard extends StatefulWidget {
  const _HoverableColaboradorCard({required this.child});

  final Widget child;

  @override
  State<_HoverableColaboradorCard> createState() =>
      _HoverableColaboradorCardState();
}

class _HoverableColaboradorCardState extends State<_HoverableColaboradorCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _hovered ? tokens.hoverBackground : tokens.cardBackground,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _hovered ? tokens.selectedBorder : tokens.cardBorder,
          ),
          boxShadow:
              _hovered
                  ? <BoxShadow>[
                    BoxShadow(
                      color: theme.colorScheme.shadow.withValues(alpha: 0.10),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                  : const <BoxShadow>[],
        ),
        child: widget.child,
      ),
    );
  }
}

class _CloseDialogIntent extends Intent {
  const _CloseDialogIntent();
}

class _EscCloseScope extends StatelessWidget {
  const _EscCloseScope({required this.child, this.onEscape});

  final Widget child;
  final VoidCallback? onEscape;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.escape): _CloseDialogIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _CloseDialogIntent: CallbackAction<_CloseDialogIntent>(
            onInvoke: (_) {
              final VoidCallback? handler = onEscape;
              if (handler != null) {
                handler();
              } else {
                Navigator.of(context).maybePop();
              }
              return null;
            },
          ),
        },
        child: Focus(autofocus: true, child: child),
      ),
    );
  }
}

class _EditarColaboradorDialog extends StatefulWidget {
  const _EditarColaboradorDialog({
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
  State<_EditarColaboradorDialog> createState() =>
      _EditarColaboradorDialogState();
}

class _EditarColaboradorDialogState extends State<_EditarColaboradorDialog> {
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
      final descartar = await showSixWebAnimatedDialog<bool>(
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
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _cancelar();
      },
      child: AbsorbPointer(
        absorbing: _salvando,
        child: AlertDialog(
      backgroundColor: tokens.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: tokens.cardBorder),
      ),
      title: SixWebAlertTitle(
        onClose: _cancelar,
        child: Text(_t('colaboradores.editCollaborator', 'Editar colaborador')),
      ),
      content: SizedBox(
        width: _larguraConteudoColaborador,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                PessoaFotoCampo(
                  foto: _novaFoto ?? widget.resumo.foto,
                  onChanged: (foto) => setState(() => _novaFoto = foto),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(builder: (context, bounds) {
                  final width = bounds.maxWidth;
                  final wide = width >= 1024;
                  final half = width < 560 ? width : (width - 12) / 2;
                  final unit = (width - 36) / 16;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      SizedBox(
                        width: wide ? unit * 4 : half,
                        child: TextFormField(
                          controller: _nome,
                          maxLength: CampoPessoa.nome.limite,
                          buildCounter: EntradaPessoa.contador,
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
                      ),
                      SizedBox(
                        width: wide ? unit * 3 : half,
                        child: TextFormField(
                          controller: _nomeDeGuerra,
                          maxLength: CampoPessoa.nomeDeGuerra.limite,
                          buildCounter: EntradaPessoa.contador,
                          decoration: _input(
                            _t('colaboradores.nickname', 'Nome de guerra'),
                            Icons.badge_outlined,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: wide ? unit * 6 : half,
                        child: TextFormField(
                          controller: _email,
                          readOnly: true,
                          decoration: _input(
                            _t('colaboradores.email', 'E-mail'),
                            Icons.lock_outline,
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ),
                      SizedBox(
                        width: wide ? unit * 3 : half,
                        child: TextFormField(
                          controller: _celular,
                          maxLength: CampoPessoa.celular.limite,
                          buildCounter: EntradaPessoa.contador,
                          inputFormatters: [_fone],
                          decoration: _input(
                            _t('colaboradores.phone', 'Celular'),
                            Icons.phone_outlined,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, bounds) {
                    final titulo = Text(
                      context.t('staff.permissions'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    );
                    final busca = TextField(
                      controller: _buscaPermissao,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: acessoColaboradorText(context, 'search'),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _buscaPermissao.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: MaterialLocalizations.of(context)
                                    .deleteButtonTooltip,
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(_buscaPermissao.clear),
                              ),
                      ),
                    );
                    if (bounds.maxWidth < 620) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [titulo, const SizedBox(height: 8), busca],
                      );
                    }
                    return Row(children: [
                      Expanded(child: titulo),
                      SizedBox(width: 320, child: busca),
                    ]);
                  },
                ),
                if (widget.resumo.possuiVinculo)
                  SwitchListTile.adaptive(
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: Text(acessoColaboradorText(context, 'access')),
                    subtitle: Text(acessoColaboradorText(context, 'hint')),
                    value: _ativo,
                    onChanged: (value) => setState(() => _ativo = value),
                  ),
                if (context.read<ColaboradorAutorizacoesProvider?>()?.ehSuperUsuario == true &&
                    (_buscaPermissao.text.trim().isEmpty || PermissaoColaborador.normalizarBusca(context.t('chatSupport.delegate.title')).contains(PermissaoColaborador.normalizarBusca(_buscaPermissao.text))))
                  DelegacaoSuporteSwitch(pessoa: widget.resumo.idUnicoPessoal),
                PermissoesColaboradorWeb(
                  filtro: _buscaPermissao.text,
                  marcadas: _permissoes.marcadas,
                  indisponiveis: _permissoes.indisponiveis,
                  onChanged:
                      (p, valor) => setState(() {
                        if (valor) {
                          _permissoes.marcadas.add(p);
                        } else {
                          _permissoes.marcadas.remove(p);
                        }
                      }),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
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
        ),
      ),
    );
  }

  InputDecoration _input(String label, IconData icon) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.primary),
      filled: true,
      fillColor: tokens.inputBackground,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  static Map<String, dynamic> _ensureMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return Map<String, dynamic>.from(value);
    }
    return <String, dynamic>{};
  }
}

class _LoadingColaboradores extends StatelessWidget {
  const _LoadingColaboradores();

  @override
  Widget build(BuildContext context) {
    return SixWebPageScrollArea(child: ListView(
      padding: SixWebPageShell.scrollPadding,
      children: const <Widget>[
        SixWebLoadingBlock(height: 118),
        SixWebPageShell.sectionGap,
        SixWebLoadingBlock(height: 124),
        SixWebPageShell.sectionGap,
        SixWebLoadingBlock(height: 172),
        SizedBox(height: 12),
        SixWebLoadingBlock(height: 172),
      ],
    ));
  }
}

class _Metric {
  const _Metric(this.icon, this.label, this.value, [this.highlight = false]);

  final IconData icon;
  final String label;
  final double value;
  final bool highlight;
}
