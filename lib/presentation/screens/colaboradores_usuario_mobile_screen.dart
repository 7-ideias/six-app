import '../components/colaborador_saude_cadastro.dart';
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
    extends State<ColaboradoresUsuarioMobileScreen> {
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

  late final ColaboradorUsuarioApiClient _api;
  late final EtiquetaService _etiquetaService =
      widget.etiquetaService ?? EtiquetaService();
  final TextEditingController _search = TextEditingController();

  bool _loading = false;
  String? _erro;
  final Set<String> _excluindo = {};
  String _filter = '';
  bool _convites = false;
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
        if (_colaboradores.isEmpty && data.isEmpty && pendentes.isNotEmpty) {
          _convites = true;
        }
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

      final edicao = await Navigator.of(context).push<_EdicaoColaborador>(
        MaterialPageRoute(
          builder:
              (_) => _PerfilColaboradorMobile(
                resumo: resumo,
                detalhe: detalhe,
                etiquetaService: _etiquetaService,
              ),
        ),
      );

      if (edicao == null) {
        return;
      }

      await _api.editarColaborador({
        ...edicao.payload,
        if (edicao.novoAcessoEtiquetas != null)
          'etiquetasPermitidas': edicao.novoAcessoEtiquetas,
      });
      if (!mounted) {
        return;
      }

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
    final itens = _pendentes;
    if (itens.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(context.t('colaborador.invite.nonePending')),
        ),
      ];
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
            leading: const Icon(Icons.mark_email_unread_outlined),
            title: Text(convite.nome.isEmpty ? convite.email : convite.nome),
            subtitle: convite.nome.isEmpty ? null : Text(convite.email),
            trailing:
                convite.id.isEmpty
                    ? null
                    : IconButton(
                      tooltip: context.t('colaborador.invite.delete'),
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => _excluirConvite(convite),
                    ),
          ),
        ),
    ];
  }

  Widget _body(ScrollController scrollController, double topInset) {
    final bool exibirAtalhoDesempenho =
        !context.watch<ColaboradorAutorizacoesProvider>().ehColaborador;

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
              child: Card(
                color: _surfaceColor,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ColaboradorSaudeCadastro(
                    equipe: _colaboradores,
                    cor: _accentColor,
                  ),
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
                  '${context.t('staff.directory.invites')} (${_falhaConvites ? '—' : _formatCount(_pendentes.length)})',
                ),
              ),
            ],
            selected: {_convites},
            onSelectionChanged:
                (value) => setState(() => _convites = value.single),
          ),
          if (!_convites && _showSearch) ...[
            const SizedBox(height: 14),
            _entry(order: 1, child: _searchBox()),
          ],
          if (_convites) ..._convitesPendentes(),
          if (_erro != null) ...<Widget>[
            SizedBox(height: 12),
            _inlineError(_erro!),
          ],
          if (!_convites && _colaboradores.isNotEmpty) ...[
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
            if (exibirAtalhoDesempenho)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey<String>('colaboradores-performance-card'),
                  onPressed: _openDesempenhoColaborador,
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
    final aviso =
        Theme.of(context).brightness == Brightness.dark
            ? SixMobilePalette.warningDark
            : SixMobilePalette.warningLight;
    final String nome =
        colaborador.nomeExibicao.isEmpty
            ? _t('colaboradores.unnamedCollaborator', 'Colaborador sem nome')
            : colaborador.nomeExibicao;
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
                      if (!colaborador.cadastroCompleto)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: aviso.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            context.t('staff.directory.partial'),
                            style: TextStyle(color: aviso, fontSize: 12),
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

typedef _EdicaoColaborador =
    ({Map<String, dynamic> payload, bool? novoAcessoEtiquetas});

class _PerfilColaboradorMobile extends StatefulWidget {
  const _PerfilColaboradorMobile({
    required this.resumo,
    required this.detalhe,
    required this.etiquetaService,
  });

  final EtiquetaService etiquetaService;
  final ColaboradorUsuarioResumo resumo;
  final ColaboradorUsuarioDetalhe detalhe;

  @override
  State<_PerfilColaboradorMobile> createState() =>
      _PerfilColaboradorMobileState();
}

class _PerfilColaboradorMobileState extends State<_PerfilColaboradorMobile> {
  SixMobileColorScheme get _colors => context.sixMobileColors;
  Color get _accentColor => _colors.accent;
  Color get _surfaceColor => _colors.surface;
  Color get _softSurfaceColor => _colors.softSurface;
  Color get _softAccentColor => _colors.softAccentSurface;
  Color get _mutedTextColor => _colors.mutedText;
  Color get _titleTextColor => _colors.titleText;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _nomeDeGuerra;
  late final TextEditingController _email;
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

    final Map<String, dynamic> json = widget.detalhe.toJson();
    final Map<String, dynamic> autorizacoes = _ensureMap(
      json['objAutorizacoes'],
    );
    _ativo = widget.resumo.ativo;
    _permissoes = EdicaoPermissoesColaborador(autorizacoes);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surfaceColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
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
                            !_editando
                                ? _t(
                                  'colaboradores.collaborator',
                                  'Colaborador',
                                )
                                : _t(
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
                    if (!_editando &&
                        context
                                .watch<ColaboradorAutorizacoesProvider>()
                                .ehColaborador ==
                            false)
                      TextButton.icon(
                        onPressed: () => setState(() => _editando = true),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(_t('common.edit', 'Editar')),
                      ),
                    IconButton(
                      tooltip: _t('common.close', 'Fechar'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                SizedBox(height: 18),
                if (!_editando) ...[
                  Text(
                    widget.resumo.nomeExibicao,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  for (final field in [
                    (_t('colaboradores.name', 'Nome'), _nome.text),
                    (_t('colaboradores.email', 'E-mail'), _email.text),
                    (
                      _t('colaboradores.phone', 'Celular'),
                      widget.resumo.celularInformado ? _celular.text : '',
                    ),
                  ])
                    ListTile(
                      title: Text(field.$1),
                      subtitle: Text(
                        field.$2.trim().isEmpty
                            ? context.t('staff.directory.missing')
                            : field.$2,
                      ),
                    ),
                  ListTile(
                    title: Text(acessoColaboradorText(context, 'access')),
                    subtitle: Text(
                      widget.resumo.ativo
                          ? context.t('common.active')
                          : context.t('common.inactive', fallback: 'Inativo'),
                    ),
                  ),
                  Text(
                    context.t('staff.permissions'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final p in _permissoes.marcadas)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.check),
                      title: Text(context.t(p.titulo)),
                    ),
                  for (final reason in _permissoes.indisponiveis.values)
                    Text(context.t(reason)),
                ] else ...[
                  TextFormField(
                    controller: _nome,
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 10),
                  if (widget.resumo.possuiVinculo)
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(acessoColaboradorText(context, 'access')),
                      subtitle: Text(acessoColaboradorText(context, 'hint')),
                      value: _ativo,
                      onChanged:
                          !_editando
                              ? null
                              : (value) => setState(() => _ativo = value),
                    ),
                  TextField(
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
                    AbsorbPointer(
                      absorbing: !_editando,
                      child: ExcludeFocus(
                        excluding: !_editando,
                        child: DelegacaoSuporteSwitch(
                          pessoa: widget.resumo.idUnicoPessoal,
                        ),
                      ),
                    ),
                  PermissoesColaboradorMobile(
                    filtro: _buscaPermissao.text,
                    marcadas: _permissoes.marcadas,
                    indisponiveis: _permissoes.indisponiveis,
                    onChanged:
                        !_editando
                            ? null
                            : (p, valor) => setState(() {
                              if (valor) {
                                _permissoes.marcadas.add(p);
                              } else {
                                _permissoes.marcadas.remove(p);
                              }
                            }),
                  ),
                  SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(_t('common.cancel', 'Cancelar')),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            if (!_formKey.currentState!.validate()) {
                              return;
                            }
                            Navigator.of(context).pop<_EdicaoColaborador>((
                              payload: _payload(),
                              novoAcessoEtiquetas:
                                  _permissoes.novoAcessoEtiquetas,
                            ));
                          },
                          icon: Icon(Icons.save_outlined, size: 18),
                          label: Text(_t('common.save', 'Salvar')),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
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
          const _LoadingBlock(height: 90),
          const SizedBox(height: 12),
          const _LoadingBlock(height: 44),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: 10),
            const _LoadingBlock(height: 66),
          ],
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
        color: context.sixMobileColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.sixMobileColors.border),
      ),
    );
  }
}
