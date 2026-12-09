import 'dart:convert';
import 'package:sixpos/l10n/acesso_colaborador_text.dart';
import '../components/delegacao_suporte_switch.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../components/confirmar_exclusao_convite.dart';
import '../components/web/six_web_empty_state_card.dart';
import 'package:sixpos/domain/services/etiqueta/edicao_permissoes_colaborador.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/presentation/components/web/permissoes_colaborador_web.dart';
import 'package:flutter/material.dart';
import '../theme/six_web_action_styles.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/models/colaborador_usuario_model.dart';
import '../components/colaborador_saude_cadastro.dart';
import '../../data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import '../../domain/services/etiqueta/etiqueta_service.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import '../components/web/six_web_animated_dialog.dart';

import '../components/web_dashboard_widgets.dart';
import '../components/user_profile_avatar_image.dart';
import '../layouts/six_web_page_shell.dart';
import '../theme/web_theme_tokens.dart';
import 'colaborador_convite_web_body.dart';

const double _larguraConteudoColaborador = 1320;

Future<void> showNovoColaboradorWebDialog(
  BuildContext context,
  String title,
) async {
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
    this.onDesempenho,
    this.apiClient,
    this.etiquetaService,
  });

  final bool embedded;
  final VoidCallback? onBack;
  final VoidCallback? onDesempenho;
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
  bool _convites = false;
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
        erroConvitesKey =
            error.statusCode == 403
                ? 'colaborador.invite.pendingForbidden'
                : 'colaborador.invite.pendingLoadError';
      } catch (_) {
        erroConvitesKey = 'colaborador.invite.pendingLoadError';
      }
      if (!mounted) return;
      setState(() {
        if (_colaboradores.isEmpty && data.isEmpty && pendentes.isNotEmpty) {
          _convites = true;
        }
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
      context,
      _t('colaboradores.newCollaborator', 'Novo colaborador'),
    );

    if (mounted) {
      _reload();
    }
  }

  String? _perfilAberto;

  Future<void> _openPerfil(ColaboradorUsuarioResumo resumo) async {
    if (_perfilAberto != null) return;
    setState(() => _perfilAberto = resumo.idUnicoPessoal);
    try {
      final ColaboradorUsuarioDetalhe detalhe = await _api.buscarColaborador(
        resumo.idUnicoPessoal,
      );
      if (!mounted) return;

      final permissoes = EdicaoPermissoesColaborador(
        Map<String, dynamic>.from(
          detalhe.toJson()['objAutorizacoes'] as Map? ?? {},
        ),
      );
      await permissoes.carregarEtiquetas(
        _etiquetaService,
        resumo.idUnicoPessoal,
      );
      if (!mounted) return;
      final editar = await showDialog<bool>(
        context: context,
        barrierColor: Colors.black26,
        builder:
            (ctx) => Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Material(
                color: WebThemeTokens.of(ctx).surface,
                child: SafeArea(
                  child: SizedBox(
                    width: 380,
                    height: double.infinity,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _t('colaboradores.collaborator', 'Colaborador'),
                                style: Theme.of(ctx).textTheme.titleLarge,
                              ),
                            ),
                            _FecharPerfil(onPressed: () => Navigator.pop(ctx)),
                          ],
                        ),
                        const Divider(),
                        Text(
                          resumo.nomeExibicao,
                          style: Theme.of(ctx).textTheme.headlineSmall,
                        ),
                        ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: Text(_t('colaboradores.name', 'Nome')),
                          subtitle: Text(
                            resumo.nome.trim().isEmpty
                                ? ctx.t('staff.directory.missing')
                                : resumo.nome,
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.mail_outline),
                          title: Text(_t('colaboradores.email', 'E-mail')),
                          subtitle: Text(
                            resumo.email.trim().isEmpty
                                ? ctx.t('staff.directory.missing')
                                : resumo.email,
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.phone_outlined),
                          title: Text(_t('colaboradores.phone', 'Celular')),
                          subtitle: Text(
                            resumo.celularInformado
                                ? resumo.celularDeAcesso
                                : ctx.t('staff.directory.missing'),
                          ),
                        ),
                        ListTile(
                          title: Text(acessoColaboradorText(ctx, 'access')),
                          subtitle: Text(
                            resumo.ativo
                                ? _t('common.active', 'Ativo')
                                : _colaboradorStatusLabel(resumo.status),
                          ),
                        ),
                        Text(
                          ctx.t('staff.permissions'),
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        for (final p in permissoes.marcadas)
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.check),
                            title: Text(ctx.t(p.titulo)),
                          ),
                        for (final reason in permissoes.indisponiveis.values)
                          Text(ctx.t(reason)),
                        if (context
                                .read<ColaboradorAutorizacoesProvider?>()
                                ?.ehColaborador !=
                            true)
                          FilledButton.icon(
                            onPressed: () => Navigator.pop(ctx, true),
                            icon: const Icon(Icons.edit_outlined),
                            label: Text(
                              _t(
                                'colaboradores.editCollaborator',
                                'Editar colaborador',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      );
      if (!mounted || editar != true) return;
      final WebThemeTokens pageTokens = WebThemeTokens.of(context);
      final edicao = await showSixWebDialog<_EdicaoColaborador>(
        context: context,
        barrierDismissible: false,
        barrierColor: pageTokens.workspaceBackground.withValues(
          alpha: Theme.of(context).brightness == Brightness.dark ? 0.70 : 0.42,
        ),
        builder: (BuildContext dialogContext) {
          return _EscCloseScope(
            child: _EditarColaboradorDialog(
              resumo: resumo,
              detalhe: detalhe,
              etiquetaService: _etiquetaService,
            ),
          );
        },
      );

      if (edicao == null) {
        return;
      }

      await _api.editarColaborador({
        ...edicao.payload,
        if (edicao.novoAcessoEtiquetas != null)
          'etiquetasPermitidas': edicao.novoAcessoEtiquetas,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            edicao.payload['ativo'] is bool
                ? acessoColaboradorText(
                  context,
                  edicao.payload['ativo'] == true ? 'enabled' : 'disabled',
                )
                : _t(
                  'colaboradores.updatedSuccessfully',
                  'Colaborador atualizado com sucesso.',
                ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _reload();
    } on PermissoesNaoConfirmadas {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('staff.permissionsNotSaved')),
          behavior: SnackBarBehavior.floating,
        ),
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
    } finally {
      if (mounted) setState(() => _perfilAberto = null);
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
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (widget.onBack != null) BackButton(onPressed: widget.onBack),
        Text(
          _t('colaboradores.title', 'Colaboradores'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        IconButton(
          tooltip: _t('common.refresh', 'Atualizar'),
          onPressed: _loading ? null : _reload,
          icon: const Icon(Icons.refresh),
        ),
        if (!_semColaboradoresOuConvites)
          FilledButton.icon(
            onPressed: _loading ? null : _openNovoColaborador,
            icon: const Icon(Icons.person_add_alt),
            label: Text(
              _t('colaboradores.newCollaborator', 'Novo colaborador'),
            ),
            style: _filledCtaStyle(),
          ),
      ],
    );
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
      return SixWebPageInset(
        child: SixWebEmptyStateCard(
          icon: Icons.group_add_outlined,
          title: context.t('colaboradores.firstCollaboratorTitle'),
          description: context.t('colaboradores.firstCollaboratorSubtitle'),
          action: FilledButton.icon(
            onPressed: _openNovoColaborador,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.t('colaboradores.newCollaborator')),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return SixWebPageScrollArea(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: SixWebPageShell.scrollPadding,
              children: <Widget>[
                if (_colaboradores.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: ColaboradorSaudeCadastro(
                        equipe: _colaboradores,
                        cor: tokens.success,
                      ),
                    ),
                  ),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(context.t('staff.directory.team')),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(
                        '${context.t('staff.directory.invites')} (${_erroConvitesKey == null ? _formatCount(_pendentes.length) : '—'})',
                      ),
                    ),
                  ],
                  selected: {_convites},
                  onSelectionChanged:
                      (value) => setState(() => _convites = value.single),
                ),
                if (_convites) ...[
                  if (_erroConvitesKey != null || _pendentes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        context.t(
                          _erroConvitesKey ?? 'colaborador.invite.nonePending',
                        ),
                      ),
                    ),
                  for (final convite in _pendentes)
                    ListTile(
                      leading: const Icon(Icons.mail_outline),
                      title: Text(
                        convite.nome.isEmpty ? convite.email : convite.nome,
                      ),
                      subtitle:
                          convite.nome.isEmpty ? null : Text(convite.email),
                      trailing:
                          convite.id.isEmpty
                              ? null
                              : IconButton(
                                tooltip: context.t('colaborador.invite.delete'),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _excluirConvite(convite),
                              ),
                    ),
                ],
                if (!_convites && _showSearch) ...[
                  SixWebPageShell.sectionGap,
                  SixWebEntry(order: 4, child: _searchSection()),
                ],
                if (_erro != null) ...<Widget>[
                  SixWebPageShell.sectionGap,
                  _inlineError(_erro!),
                ],
                if (!_convites && _colaboradores.isNotEmpty) ...[
                  SixWebPageShell.sectionGap,
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _t(
                            'colaboradores.foundCollaborators',
                            'Colaboradores encontrados',
                          ),
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(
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
                  if (widget.onDesempenho != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: widget.onDesempenho,
                        icon: const Icon(Icons.trending_up),
                        label: Text(
                          _t(
                            'gestao.people.performance',
                            'Desempenho do colaborador',
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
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

  Widget _card(ColaboradorUsuarioResumo pessoa) {
    final tokens = WebThemeTokens.of(context);
    final nome =
        pessoa.nomeExibicao.isEmpty
            ? _t('colaboradores.unnamedCollaborator', 'Colaborador sem nome')
            : pessoa.nomeExibicao;
    final selecionado = _perfilAberto == pessoa.idUnicoPessoal;
    return Card(
      color: selecionado ? tokens.selectedBackground : tokens.cardBackground,
      child: ListTile(
        onTap: () => _openPerfil(pessoa),
        leading: CircleAvatar(
          child:
              pessoa.foto.trim().isEmpty
                  ? Text(_initials(nome))
                  : UserProfileAvatarImage(
                    imageValue: pessoa.foto,
                    circle: true,
                    size: 40,
                    fallbackIcon: Icons.person_outline,
                    fallbackColor: tokens.info,
                  ),
        ),
        title: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(nome),
            if (!pessoa.cadastroCompleto)
              _status(context.t('staff.directory.partial'), tokens.warning),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _status(
              pessoa.ativo
                  ? _t('common.active', 'Ativo')
                  : _colaboradorStatusLabel(pessoa.status),
              pessoa.ativo ? tokens.success : tokens.statusNeutral,
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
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

  ButtonStyle _filledCtaStyle() => SixWebActionStyles.primary(context);
}

class _FecharPerfil extends StatelessWidget {
  const _FecharPerfil({required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: SixWebActionStyles.secondary(context),
    onPressed: onPressed,
    icon: const Icon(Icons.close),
    label: Text(
      context.t(
        'common.close',
        fallback: MaterialLocalizations.of(context).closeButtonTooltip,
      ),
    ),
  );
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

typedef _EdicaoColaborador =
    ({Map<String, dynamic> payload, bool? novoAcessoEtiquetas});

class _EditarColaboradorDialog extends StatefulWidget {
  const _EditarColaboradorDialog({
    required this.resumo,
    required this.detalhe,
    required this.etiquetaService,
  });

  final EtiquetaService etiquetaService;

  final ColaboradorUsuarioResumo resumo;
  final ColaboradorUsuarioDetalhe detalhe;

  @override
  State<_EditarColaboradorDialog> createState() =>
      _EditarColaboradorDialogState();
}

class _EditarColaboradorDialogState extends State<_EditarColaboradorDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _nomeDeGuerra;
  late final TextEditingController _email;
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

    final Map<String, dynamic> json = widget.detalhe.toJson();
    final Map<String, dynamic> autorizacoes = _ensureMap(
      json['objAutorizacoes'],
    );
    _ativo = widget.resumo.ativo;
    _permissoes = EdicaoPermissoesColaborador(autorizacoes);
    _inicial = jsonEncode(_payload());
    _permissoes
        .carregarEtiquetas(widget.etiquetaService, widget.resumo.idUnicoPessoal)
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

  Map<String, dynamic> _payload() {
    final Map<String, dynamic> json = widget.detalhe.toJson();
    final Map<String, dynamic> info = _ensureMap(
      json['objInformacoesDoCadastro'],
    );
    info['idUnicoDoUsuario'] = widget.resumo.idUnicoPessoal;
    json['objInformacoesDoCadastro'] = info;
    json['celularDeAcesso'] = _celular.text.trim();
    json['senhaParaPermitirOAcessoDoColaborador'] = null;

    final Map<String, dynamic> pessoa = _ensureMap(json['objPessoa']);
    pessoa['nome'] = _nome.text.trim();
    pessoa['nomeDeGuerra'] = _nomeDeGuerra.text.trim();
    pessoa.remove('email');
    if (_ativo != widget.resumo.ativo) json['ativo'] = _ativo;
    pessoa['celular'] = _celular.text.trim();
    pessoa['senha'] = null;
    json['objPessoa'] = pessoa;

    final Map<String, dynamic> autorizacoes = _ensureMap(
      json['objAutorizacoes'],
    );
    PermissaoColaborador.aplicar(autorizacoes, _permissoes.marcadas);
    json['objAutorizacoes'] = autorizacoes;
    return json;
  }

  String _t(String key, String fallback) => context.t(key, fallback: fallback);

  late String _inicial;
  Future<void> _fechar() async {
    if (jsonEncode(_payload()) != _inicial ||
        _permissoes.novoAcessoEtiquetas != null) {
      final descartar = await showSixWebDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(ctx.t('staff.directory.discardTitle')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(ctx.t('staff.directory.keep')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(ctx.t('staff.directory.discard')),
                ),
              ],
            ),
      );
      if (!mounted || descartar != true) return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return _EscCloseScope(
      onEscape: _fechar,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _fechar();
        },
        child: AlertDialog(
          backgroundColor: tokens.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: tokens.cardBorder),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  _t('colaboradores.editCollaborator', 'Editar colaborador'),
                ),
              ),
              _FecharPerfil(onPressed: _fechar),
            ],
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
                    LayoutBuilder(
                      builder: (context, bounds) {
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
                                decoration: _input(
                                  _t(
                                    'colaboradores.nickname',
                                    'Nome de guerra',
                                  ),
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
                                decoration: _input(
                                  _t('colaboradores.phone', 'Celular'),
                                  Icons.phone_outlined,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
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
                            suffixIcon:
                                _buscaPermissao.text.isEmpty
                                    ? null
                                    : IconButton(
                                      tooltip:
                                          MaterialLocalizations.of(
                                            context,
                                          ).deleteButtonTooltip,
                                      icon: const Icon(Icons.close),
                                      onPressed:
                                          () => setState(_buscaPermissao.clear),
                                    ),
                          ),
                        );
                        if (bounds.maxWidth < 620) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              titulo,
                              const SizedBox(height: 8),
                              busca,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: titulo),
                            SizedBox(width: 320, child: busca),
                          ],
                        );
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
                    if (context
                                .read<ColaboradorAutorizacoesProvider?>()
                                ?.ehSuperUsuario ==
                            true &&
                        (_buscaPermissao.text.trim().isEmpty ||
                            PermissaoColaborador.normalizarBusca(
                              context.t('chatSupport.delegate.title'),
                            ).contains(
                              PermissaoColaborador.normalizarBusca(
                                _buscaPermissao.text,
                              ),
                            )))
                      DelegacaoSuporteSwitch(
                        pessoa: widget.resumo.idUnicoPessoal,
                      ),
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
            FilledButton.icon(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.of(context).pop<_EdicaoColaborador>((
                  payload: _payload(),
                  novoAcessoEtiquetas: _permissoes.novoAcessoEtiquetas,
                ));
              },
              icon: const Icon(Icons.save_outlined),
              label: Text(_t('common.saveChanges', 'Salvar alterações')),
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
    return SixWebPageScrollArea(
      child: ListView(
        padding: SixWebPageShell.scrollPadding,
        children: const <Widget>[
          SixWebLoadingBlock(height: 90),
          SixWebPageShell.sectionGap,
          SixWebLoadingBlock(height: 44),
          SixWebPageShell.sectionGap,
          SixWebLoadingBlock(height: 68),
          SizedBox(height: 12),
          SixWebLoadingBlock(height: 68),
        ],
      ),
    );
  }
}
