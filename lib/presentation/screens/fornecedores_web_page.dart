import '../components/web/pessoas_tabela_web.dart';
import '../../l10n/pessoas_web.dart';
import '../components/web/six_web_cadastro_size.dart';
import '../../providers/fornecedor_cadastro_controller.dart';
import '../components/fornecedor_campo.dart';
import '../components/web/six_web_animated_dialog.dart';
import '../components/pessoa_foto_campo.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/empresa_model.dart';
import 'package:sixpos/data/models/fornecedor_usuario_model.dart';
import 'package:sixpos/data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/empresa_provider.dart';

import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import '../components/web_dashboard_widgets.dart';
import '../theme/web_theme_tokens.dart';
import 'fornecedores_permissoes_page.dart';

/// Listagem Web; integração de fornecedores compartilhada com o Mobile.
class FornecedoresWebPage extends StatefulWidget {
  const FornecedoresWebPage({
    super.key,
    this.embedded = false,
    this.onBack,
    this.apiClient,
    this.consulta,
  });
  final ConsultaPessoas? consulta;
  final bool embedded;
  final VoidCallback? onBack;
  final FornecedorUsuarioApiClient? apiClient;

  @override
  State<FornecedoresWebPage> createState() => _FornecedoresWebPageState();
}

class _FornecedoresWebPageState extends State<FornecedoresWebPage> {
  late final FornecedorUsuarioApiClient _api;
  late final EmpresaProvider _empresaProvider;
  EmpresaModel? _empresaAnterior;
  int _versaoConsulta = 0;
  final _table = GlobalKey<PessoasTabelaState>();
  Future<void> _reload() async {
    await _table.currentState?.reload();
  }

  List<FornecedorUsuario> _fornecedores = <FornecedorUsuario>[];
  FornecedorAcesso _acesso = FornecedorAcesso.negado;
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _api = widget.apiClient ?? HttpFornecedorUsuarioApiClient();
    _empresaProvider = EmpresaProvider();
    _empresaAnterior = _empresaProvider.empresa;
    _empresaProvider.addListener(_empresaMudou);

    _recarregar();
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
          _erro = 'Sem permissão para consultar fornecedores neste comércio.';
        });
        return;
      }
      setState(() {
        _acesso = acesso;
        _carregando = false;
      });
    } catch (error) {
      if (!mounted || versao != _versaoConsulta) return;
      setState(() {
        _erro = error.toString();
        _carregando = false;
      });
    }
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
    final salvo = await showSixWebAnimatedDialog<FornecedorUsuario>(
      context: context,
      barrierDismissible: false,
      overlayColor: const Color(0xC20B1324),
      padding: const EdgeInsets.all(24),
      builder: (ctx) {
        final tokens = WebThemeTokens.of(ctx);
        return Dialog(
          backgroundColor: tokens.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          insetPadding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: tokens.cardBorder),
          ),
          child: SixWebCadastroSize(
            key: const Key('fornecedor-modal'),
            child: form,
          ),
        );
      },
    );
    if (salvo != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(atual == null ? 'supplier.created' : 'supplier.updated'),
          ),
        ),
      );
      await _reload();
    }
  }

  Future<void> _gerenciarPermissoes() async {
    final mobile = MediaQuery.sizeOf(context).width < 700;
    final editor = FornecedoresPermissoesPage(api: _api);
    if (mobile) {
      await showSixWebModalSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => FractionallySizedBox(heightFactor: .90, child: editor),
      );
    } else {
      await showSixWebDialog<void>(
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

  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(
      context,
      _acesso.consultar ? PermissaoColaborador.fornecedoresRead : null,
    );
    if (_carregando) return const Center(child: CircularProgressIndicator());
    if (_erro != null) {
      return Material(
        child: Center(
          child: TextButton(
            onPressed: () => _recarregar(),
            child: Text(
              '${context.pessoas('error')} ${context.pessoas('retry')}',
            ),
          ),
        ),
      );
    }
    return PessoasTabelaWeb(
      key: _table,
      consulta: widget.consulta,
      lista: 'fornecedores',
      embedded: widget.embedded,
      onBack: widget.onBack,
      manage:
          context.watch<ColaboradorAutorizacoesProvider?>()?.ehAdministrador ==
                  true
              ? _gerenciarPermissoes
              : null,
      create: _acesso.cadastrar ? () => _editar() : null,
      edit:
          _acesso.editar ? (r) => _editar(FornecedorUsuario.fromJson(r)) : null,
      onRows:
          (rows) =>
              _fornecedores = rows.map(FornecedorUsuario.fromJson).toList(),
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
    if (scroll.hasClients) scroll.jumpTo(0);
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
      scroll.jumpTo(0);
    }
  }

  Future<void> fechar() async {
    if (c.salvando) return;
    if (c.alterado) {
      final descartar = await showSixWebAnimatedDialog<bool>(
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

  Widget campo(String id) => FornecedorCampo(
    c,
    id,
    editavel: widget.podeEditar,
    decoracao: _decoracao(id),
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
  Widget get pessoa => SegmentedButton<String>(
    segments: [
      ButtonSegment(value: 'PJ', label: Text(t('company'))),
      ButtonSegment(value: 'PF', label: Text(t('person'))),
    ],
    selected: {c.tipo},
    onSelectionChanged:
        widget.podeEditar && !c.salvando
            ? (v) => c.mudar(() => c.tipo = v.first)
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

  InputDecoration _decoracao(String id) {
    final icon = switch (id) {
      'nome' => c.tipo == 'PJ' ? Icons.business_outlined : Icons.person_outline,
      'documento' => Icons.badge_outlined,
      'contatoResponsavel' => Icons.person_outline,
      'telefone' => Icons.phone_outlined,
      'email' => Icons.mail_outline,
      'pais' => Icons.public,
      'cep' => Icons.pin_drop_outlined,
      'logradouro' => Icons.signpost_outlined,
      'numero' => Icons.tag,
      'complemento' => Icons.apartment_outlined,
      'bairro' => Icons.holiday_village_outlined,
      'cidade' => Icons.location_city_outlined,
      'uf' => Icons.map_outlined,
      'condicoesPagamento' => Icons.payments_outlined,
      _ => Icons.notes_rounded,
    };
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return InputDecoration(
      prefixIcon: Icon(icon, color: tokens.info),
      filled: true,
      fillColor: tokens.inputBackground,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
      ),
    );
  }

  Widget _modeSelector(bool compact) {
    return SixWebSectionCard(
      title: t('choose'),
      subtitle: t('switchHint'),
      icon: Icons.route_outlined,
      child: LayoutBuilder(
        builder:
            (_, box) => Wrap(
              spacing: 14,
              runSpacing: 12,
              children: [
                for (final full in [false, true])
                  SizedBox(
                    width: compact ? box.maxWidth : (box.maxWidth - 14) / 2,
                    child: Semantics(
                      button: true,
                      selected: c.completo == full,
                      child: _modeCard(
                        full: full,
                        icon:
                            full
                                ? Icons.assignment_ind_outlined
                                : Icons.bolt_rounded,
                        title: t(full ? 'full' : 'simple'),
                        subtitle: t(
                          full ? 'fullDescription' : 'simpleDescription',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      ),
    );
  }

  Widget _modeCard({
    required bool full,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool selected = c.completo == full;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        if (selected) return;
        ir(0);
        c.mudar(() => c.completo = full);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? tokens.selectedBackground : tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? tokens.selectedBorder : tokens.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tokens.info.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: tokens.info),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      color: tokens.primaryText,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tokens.secondaryText,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? tokens.info : tokens.statusNeutral,
            ),
          ],
        ),
      ),
    );
  }

  Widget _qualityAndSteps(bool compact) {
    final tokens = WebThemeTokens.of(context);
    final locale = context.watch<LocaleSettingsProvider?>();
    String percent(num n) => locale?.formatPercent(n) ?? '${n.round()}%';
    final etapas =
        FornecedorCadastroController.etapas.take(c.completo ? 3 : 1).toList();
    final pontos = <String, int>{
      if (!c.tem('nome')) 'addName': c.completo ? 30 : 40,
      if (!c.contato || c.emailInvalido) 'addContact': c.completo ? 20 : 30,
      if (!c.tem('documento') || c.duplicado)
        'addDocument': c.completo ? 20 : 30,
      if (c.completo && !c.endereco) 'addAddress': 30,
    };
    final percentual = 100 - pontos.values.fold<int>(0, (a, b) => a + b);
    final melhorias = pontos.entries.take(2);
    final Widget quality = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: percentual / 100),
          duration: const Duration(milliseconds: 320),
          builder:
              (_, double value, __) => SizedBox(
                width: 58,
                height: 58,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        color: tokens.info,
                        backgroundColor: tokens.cardBorder,
                      ),
                    ),
                    Text(
                      percent(value * 100),
                      style: TextStyle(
                        color: tokens.primaryText,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                t('quality'),
                style: TextStyle(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t(
                  percentual == 100
                      ? 'done'
                      : percentual >= 50
                      ? 'partial'
                      : 'essentialLevel',
                ),
                style: TextStyle(
                  color: tokens.info,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final Widget suggestions =
        melhorias.isEmpty
            ? Text(
              t('qualityDone'),
              style: TextStyle(color: tokens.secondaryText),
            )
            : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: melhorias
                  .map(
                    (MapEntry<String, int> melhoria) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceMuted,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: tokens.cardBorder),
                      ),
                      child: Text(
                        '${t(melhoria.key)} +${percent(melhoria.value)}',
                        style: TextStyle(
                          color: tokens.primaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (compact) ...<Widget>[
            quality,
            const SizedBox(height: 12),
            suggestions,
          ] else
            Row(
              children: <Widget>[
                SizedBox(width: 290, child: quality),
                const SizedBox(width: 20),
                Expanded(child: suggestions),
              ],
            ),
          const SizedBox(height: 14),
          Divider(height: 1, color: tokens.cardBorder),
          const SizedBox(height: 14),
          Text(
            "${t('step').replaceAll('{n}', '${c.etapa + 1}').replaceAll('{total}', '${etapas.length}')} · ${t(etapas[c.etapa])}",
            style: TextStyle(
              color: tokens.primaryText,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: List<Widget>.generate(etapas.length, (int index) {
              final bool active = index <= c.etapa;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 6,
                  margin: EdgeInsets.only(
                    right: index == etapas.length - 1 ? 0 : 7,
                  ),
                  decoration: BoxDecoration(
                    color: active ? tokens.info : tokens.cardBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _section(bool compact) {
    final ids = switch (c.etapa) {
      0 => [
        'nome',
        'documento',
        if (c.tipo == 'PJ' ||
            widget.atual?.contatoResponsavel.isNotEmpty == true)
          'contatoResponsavel',
        'telefone',
        'email',
      ],
      1 => [
        'pais',
        'cep',
        'logradouro',
        'numero',
        'complemento',
        'bairro',
        'cidade',
        'uf',
      ],
      _ => ['condicoesPagamento', 'observacoes'],
    };
    return SixWebSectionCard(
      title: t(FornecedorCadastroController.etapas[c.etapa]),
      subtitle: t(['essentialHint', 'locationHint', 'termsHint'][c.etapa]),
      icon:
          [
            Icons.contact_mail_outlined,
            Icons.location_on_outlined,
            Icons.payments_outlined,
          ][c.etapa],
      child: LayoutBuilder(
        builder: (_, box) {
          final cols = switch (c.etapa) {
            _ when compact => 1,
            0
                when box.maxWidth >= 1200 &&
                    MediaQuery.textScalerOf(context).scale(16) <= 16 =>
              ids.length,
            0 when box.maxWidth >= 960 => 3,
            1 when box.maxWidth >= 1080 => 4,
            _ => 2,
          };
          final width = (box.maxWidth - 14 * (cols - 1)) / cols;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              if (c.etapa == 0)
                Wrap(
                  spacing: 18,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: compact ? box.maxWidth : 368,
                      child: pessoa,
                    ),
                    SizedBox(width: compact ? box.maxWidth : 284, child: foto),
                  ],
                ),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final id in ids)
                    SizedBox(width: width, child: campo(id)),
                ],
              ),
              if (c.etapa == 2) ativo,
            ],
          );
        },
      ),
    );
  }

  Widget _actionsBar(bool compact) {
    final tokens = WebThemeTokens.of(context);
    final back = c.etapa > 0;
    final cancel = OutlinedButton.icon(
      onPressed:
          c.salvando
              ? null
              : back
              ? () => ir(c.etapa - 1)
              : fechar,
      icon: const Icon(Icons.arrow_back_rounded),
      label: Text(t(back ? 'back' : 'cancel')),
    );
    final next = FilledButton.icon(
      key: Key(c.ultimo ? 'fornecedor-salvar' : 'fornecedor-continuar'),
      onPressed: c.salvando ? null : avancar,
      icon:
          c.salvando
              ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : Icon(
                c.ultimo ? Icons.check_rounded : Icons.arrow_forward_rounded,
              ),
      label: Text(
        t(
          c.salvando
              ? 'saving'
              : c.ultimo
              ? 'save'
              : 'next',
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        border: Border(top: BorderSide(color: tokens.cardBorder)),
      ),
      child:
          compact
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [cancel, if (widget.podeEditar) next],
              )
              : Row(
                children: [cancel, const Spacer(), if (widget.podeEditar) next],
              ),
    );
  }

  Widget conteudo() {
    final tokens = WebThemeTokens.of(context);
    final edit = widget.atual != null;
    return Material(
      color: tokens.surfaceElevated,
      child: Column(
        children: [
          SixWebDashboardHeader(
            icon: Icons.storefront_outlined,
            title: edit ? titulo : t('new'),
            subtitle: edit ? widget.atual!.nome : t('subtitle'),
            onBack: fechar,
            actions: const [],
          ),
          Expanded(
            child: Form(
              key: form,
              child: LayoutBuilder(
                builder: (_, bounds) {
                  final compact = bounds.maxWidth < 760;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scroll,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SixWebEntry(
                                order: 0,
                                child:
                                    edit
                                        ? Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            for (int i = 0; i < 3; i++)
                                              ChoiceChip(
                                                label: Text(
                                                  '${t(FornecedorCadastroController.etapas[i])} · ${t(c.situacao(i))}',
                                                ),
                                                selected: c.etapa == i,
                                                onSelected: (_) => ir(i),
                                              ),
                                          ],
                                        )
                                        : _modeSelector(compact),
                              ),
                              const SizedBox(height: 16),
                              SixWebEntry(
                                order: 1,
                                child: _qualityAndSteps(compact),
                              ),
                              const SizedBox(height: 18),
                              if (c.erro != null && c.erro != 'duplicate')
                                Text(
                                  t(c.erro!),
                                  style: TextStyle(color: tokens.danger),
                                ),
                              SixWebEntry(
                                key: ValueKey(c.etapa),
                                order: 2,
                                child: _section(compact),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _actionsBar(compact),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
