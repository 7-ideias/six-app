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
  String _filtro = 'Todos';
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
          _erro = 'Sem permissão para consultar fornecedores neste comércio.';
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
    } catch (error) {
      if (!mounted || versao != _versaoConsulta) return;
      setState(() {
        _erro = error.toString();
        _carregando = false;
      });
    }
  }

  List<FornecedorUsuario> get _filtrados {
    final query = _busca.text.trim().toLowerCase();
    return _fornecedores.where((f) {
      if (_filtro == 'Ativos' && !f.ativo) return false;
      if (_filtro == 'Inativos' && f.ativo) return false;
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
      return atual == null ? _api.cadastrar(draft) : _api.atualizar(atual.id, draft);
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
        builder: (_) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700, maxHeight: 650),
            child: editor,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(context, _acesso.consultar ? PermissaoColaborador.fornecedoresRead : null);
    final mobile = MediaQuery.sizeOf(context).width < 700;
    final theme = Theme.of(context);
    final filtrados = _filtrados;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            mobile ? 16 : 28,
            16,
            mobile ? 16 : 28,
            8,
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fornecedores',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Parceiros e contatos comerciais do seu comércio',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  if (Provider.of<ColaboradorAutorizacoesProvider?>(context)
                          ?.ehAdministrador ==
                      true)
                    OutlinedButton.icon(
                      onPressed: _carregando ? null : _gerenciarPermissoes,
                      icon: const Icon(Icons.admin_panel_settings_outlined),
                      label: const Text('Permissões'),
                    ),
                  IconButton(
                    tooltip: 'Atualizar',
                    onPressed: _carregando ? null : _recarregar,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  if (_acesso.cadastrar)
                    FilledButton.icon(
                      key: const Key('fornecedor-novo'),
                      onPressed: _carregando ? null : () => _editar(),
                      icon: const Icon(Icons.add_rounded),
                      label: NovoAcesso(PermissaoColaborador.fornecedoresCreate, child: Text(mobile ? 'Novo' : 'Novo fornecedor')),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: mobile ? 16 : 28,
            vertical: 10,
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ResumoFornecedor(
                label: 'Cadastrados',
                valor: _fornecedores.length,
              ),
              _ResumoFornecedor(
                label: 'Ativos',
                valor: _fornecedores.where((f) => f.ativo).length,
              ),
              _ResumoFornecedor(
                label: 'Inativos',
                valor: _fornecedores.where((f) => !f.ativo).length,
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: mobile ? 16 : 28),
          child: TextField(
            key: const Key('fornecedor-busca'),
            controller: _busca,
            decoration: InputDecoration(
              labelText: 'Buscar por nome, documento, telefone ou e-mail',
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            mobile ? 16 : 28,
            8,
            mobile ? 16 : 28,
            10,
          ),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final status in ['Todos', 'Ativos', 'Inativos'])
                ChoiceChip(
                  label: Text(status),
                  selected: _filtro == status,
                  onSelected: (_) => setState(() => _filtro = status),
                ),
              Text(
                '${filtrados.length} encontrado(s)',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: _carregando
              ? const Center(child: CircularProgressIndicator())
              : _erro != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded, size: 32),
                        const SizedBox(height: 8),
                        Text(_erro!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _recarregar,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _recarregar,
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      mobile ? 16 : 28,
                      0,
                      mobile ? 16 : 28,
                      24,
                    ),
                    itemCount: filtrados.isEmpty ? 1 : filtrados.length,
                    itemBuilder: (context, index) => filtrados.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(
                              child: Text('Nenhum fornecedor encontrado.'),
                            ),
                          )
                        : _card(filtrados[index], mobile),
                  ),
                ),
        ),
      ],
    );
    return Scaffold(
      appBar: mobile ? AppBar(title: const Text('Fornecedores')) : null,
      body: SafeArea(child: body),
    );
  }

  Widget _card(FornecedorUsuario f, bool mobile) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _acesso.consultar ? () => _editar(f) : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: UserProfileAvatarImage(
                  imageValue: f.foto,
                  size: 40,
                  circle: true,
                  fallbackIcon: Icons.storefront_outlined,
                  fallbackIconSize: 24,
                  fallbackColor: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      [
                        f.documento,
                        f.contatoResponsavel,
                      ].where((s) => s.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      [
                        f.telefone,
                        f.email,
                      ].where((s) => s.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (!mobile) const SizedBox(width: 12),
              Chip(label: Text(f.ativo ? 'Ativo' : 'Inativo')),
              NovoAcesso(_acesso.editar ? PermissaoColaborador.fornecedoresEdit : null, child: IconButton(
                tooltip: 'Consultar ou editar fornecedor',
                onPressed: () => _editar(f),
                icon: const Icon(Icons.chevron_right_rounded),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumoFornecedor extends StatelessWidget {
  const _ResumoFornecedor({required this.label, required this.valor});
  final String label;
  final int valor;
  @override
  Widget build(BuildContext context) => Chip(
    avatar: const Icon(Icons.business_outlined, size: 16),
    label: Text('$label: $valor'),
  );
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
  )..etapa = widget.atual == null ? 0 : -1;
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

  Widget campo(String id) => FornecedorCampo(
    c,
    id,
    editavel: widget.podeEditar,
    fundo: SixMobilePalette.surfaceElevated,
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

  Widget modalidade(bool completa) {
    final selecionada = c.completo == completa;
    final cor = SixMobilePalette.accent;
    return Expanded(
      child: Semantics(
        selected: selecionada,
        button: true,
        child: Material(
          color:
              selecionada
                  ? cor.withValues(alpha: .12)
                  : SixMobilePalette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selecionada ? cor : SixMobilePalette.border,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              if (!selecionada) {
                ir(0);
                c.mudar(() => c.completo = completa);
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        completa
                            ? Icons.fact_check_outlined
                            : Icons.bolt_rounded,
                        color: cor,
                      ),
                      const Spacer(),
                      if (selecionada)
                        Icon(Icons.check_circle_rounded, color: cor, size: 18),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t(completa ? 'full' : 'simple'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    t(completa ? 'fullHint' : 'simpleHint'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget secao(int i) {
    final aberta = i == c.etapa;
    return Material(
      color: SixMobilePalette.surface,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.atual != null)
            ListTile(
              onTap: () => ir(aberta ? -1 : i),
              leading: Icon(
                [
                  Icons.business_outlined,
                  Icons.location_on_outlined,
                  Icons.payments_outlined,
                ][i],
              ),
              title: Text(t(FornecedorCadastroController.etapas[i])),
              subtitle: Text(t(c.situacao(i))),
              trailing: Icon(aberta ? Icons.expand_less : Icons.expand_more),
            ),
          if (aberta)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  if (i == 0) ...[
                    pessoa,
                    foto,
                    campo('nome'),
                    campo('documento'),
                    Text(
                      t('contact'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (c.tipo == 'PJ' ||
                        widget.atual?.contatoResponsavel.isNotEmpty == true)
                      campo('contatoResponsavel'),
                    campo('telefone'),
                    campo('email'),
                  ] else if (i == 1) ...[
                    for (final id in [
                      'pais',
                      'cep',
                      'logradouro',
                      'numero',
                      'complemento',
                      'bairro',
                      'cidade',
                      'uf',
                    ])
                      campo(id),
                  ] else ...[
                    campo('condicoesPagamento'),
                    campo('observacoes'),
                    ativo,
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget conteudo() {
    final edicao = widget.atual != null;
    final total = c.completo ? 3 : 1;
    final voltar = !edicao && c.etapa > 0;
    return SixMobilePageShell(
      title: titulo,
      scrollController: scroll,
      leading: BackButton(onPressed: fechar),
      backgroundColor: SixMobilePalette.background,
      primaryColor: SixMobilePalette.primary,
      secondaryColor: SixMobilePalette.secondary,
      accentColor: SixMobilePalette.accent,
      bodyBuilder:
          (context, controller, top) => SafeArea(
            top: false,
            child: Form(
              key: form,
              child: SingleChildScrollView(
                controller: controller,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(14, top + 12, 14, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    if (edicao)
                      Text(
                        widget.atual!.nome,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    if (!edicao) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [modalidade(false), modalidade(true)],
                      ),
                      Text(
                        "${t('step').replaceAll('{n}', '${c.etapa + 1}').replaceAll('{total}', '$total')} · ${t(FornecedorCadastroController.etapas[c.etapa])}",
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Row(
                        spacing: 6,
                        children: [
                          for (int i = 0; i < total; i++)
                            Expanded(
                              child: LinearProgressIndicator(
                                value: i <= c.etapa ? 1 : 0,
                                borderRadius: BorderRadius.circular(6),
                                color: SixMobilePalette.accent,
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (c.erro != null && c.erro != 'duplicate')
                      Text(
                        t(c.erro!),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    if (edicao) ...[
                      for (int i = 0; i < 3; i++) secao(i),
                    ] else
                      secao(c.etapa),
                  ],
                ),
              ),
            ),
          ),
      bottomNavigationBar: Material(
        color: SixMobilePalette.surface,
        elevation: 6,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (MediaQuery.viewInsetsOf(context).bottom == 0)
                  Text(
                    [
                      t(c.qualidade),
                      if (c.sugestao != null) t(c.sugestao!),
                    ].join(' · '),
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TextButton(
                      onPressed: voltar ? () => ir(c.etapa - 1) : fechar,
                      child: Text(t(voltar ? 'back' : 'cancel')),
                    ),
                    if (widget.podeEditar)
                      Expanded(
                        child: FilledButton.icon(
                          key: Key(
                            c.ultimo
                                ? 'fornecedor-salvar'
                                : 'fornecedor-continuar',
                          ),
                          onPressed: c.salvando ? null : avancar,
                          icon:
                              c.salvando
                                  ? const SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : Icon(
                                    c.ultimo
                                        ? Icons.check_rounded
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
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
