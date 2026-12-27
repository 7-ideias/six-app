import 'package:sixpos/core/utils/limite_entrada.dart';
import '../../providers/empresa_provider.dart';
import '../components/web/pessoas_tabela_web.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import '../components/pessoa_foto_campo.dart';
import 'package:sixpos/l10n/acesso_colaborador_text.dart';
import '../components/delegacao_suporte_switch.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../components/confirmar_exclusao_convite.dart';
import 'package:sixpos/domain/services/etiqueta/edicao_permissoes_colaborador.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/presentation/components/web/permissoes_colaborador_web.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/models/colaborador_usuario_model.dart';
import '../../data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import '../../domain/services/etiqueta/etiqueta_service.dart';
import '../../l10n/six_i18n.dart';
import '../components/web/six_web_animated_dialog.dart';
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
    this.apiClient,
    this.consulta,
    this.etiquetaService,
  });

  final ConsultaPessoas? consulta;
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
  var _table = GlobalKey<PessoasTabelaState>();
  final _empresa = EmpresaProvider();
  late Object? _anterior;
  void _troca() {
    if (identical(_anterior, _empresa.empresa)) return;
    _anterior = _empresa.empresa;
    setState(() => _table = GlobalKey<PessoasTabelaState>());
  }

  Future<void> _reload() async {
    await _table.currentState?.reload();
  }

  final Set<String> _excluindo = {};
  @override
  void initState() {
    super.initState();
    _anterior = _empresa.empresa;
    _empresa.addListener(_troca);
    _api = widget.apiClient ?? HttpColaboradorUsuarioApiClient();
    _etiquetaService = widget.etiquetaService ?? EtiquetaService();
  }

  @override
  void dispose() {
    _empresa.removeListener(_troca);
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
  Future<void> _openNovoColaborador() async {
    await showNovoColaboradorWebDialog(
      context,
      _t('colaboradores.newCollaborator', 'Novo colaborador'),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final table = PessoasTabelaWeb(
      key: _table,
      consulta: widget.consulta,
      lista: 'colaboradores',
      embedded: widget.embedded,
      onBack: widget.onBack,
      create: _openNovoColaborador,
      edit: (r) => _openEditar(ColaboradorUsuarioResumo.fromJson(r)),
      delete:
          (r) => _excluirConvite(
            ConviteColaboradorPendente(
              id: r['id'],
              nome: r['nome'] ?? '',
              email: r['email'] ?? '',
              foto: r['foto'],
            ),
          ),
      permissions: (id) async {
        final data = (await _api.buscarColaborador(id)).toJson();
        if (!mounted) return [];
        return PermissaoColaborador.ler(
          Map<String, dynamic>.from(data['objAutorizacoes'] ?? {}),
        ).map((p) => context.t(p.titulo)).toList();
      },
    );
    return widget.onBack == null
        ? table
        : _EscCloseScope(onEscape: widget.onBack, child: table);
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

  late bool _ativoSalvo;
  late (String, String, String, String?, bool, String) _salvo;
  bool _salvando = false;
  bool _confirmando = false;
  String? _aviso;
  bool _erroAoSalvar = false;

  (String, String, String, String?, bool, String) get _estado => (
    _nome.text.trim(),
    _nomeDeGuerra.text.trim(),
    _celular.text.trim(),
    _novaFoto,
    _ativo,
    PermissaoColaborador.values
        .where(
          (p) =>
              p != PermissaoColaborador.etiquetas &&
              _permissoes.marcadas.contains(p),
        )
        .map((p) => p.name)
        .join(','),
  );

  bool get _pendente =>
      _salvo != _estado || _permissoes.novoAcessoEtiquetas != null;
  bool get _podeSalvar => !_salvando && _pendente;

  void _alterouTexto() => setState(() => _aviso = null);

  Future<void> _cancelar() async {
    if (_salvando || _confirmando) return;
    if (_pendente) {
      _confirmando = true;
      final descartar = await showSixWebAnimatedDialog<bool>(
        context: context,
        builder:
            (dialog) => AlertDialog(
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
          _aviso =
              erro is PermissoesNaoConfirmadas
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
    if (_aviso == null || (!_erroAoSalvar && _pendente)) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: Text(
        context.t(_aviso!),
        style: TextStyle(
          color:
              _erroAoSalvar
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Map<String, dynamic> _payload() {
    final Map<String, dynamic> json = widget.detalhe.toJson();
    final Map<String, dynamic> info = _ensureMap(
      json['objInformacoesDoCadastro'],
    );
    info['idUnicoDoUsuario'] = widget.resumo.idUnicoPessoal;
    json['objInformacoesDoCadastro'] = info;
    json['celularDeAcesso'] = _fone.paraApi(
      _celular.text.trim(),
      original: _celularOriginal,
    );
    json['senhaParaPermitirOAcessoDoColaborador'] = null;

    final Map<String, dynamic> pessoa = _ensureMap(json['objPessoa']);
    pessoa['nome'] = _nome.text.trim();
    pessoa['nomeDeGuerra'] = _nomeDeGuerra.text.trim();
    pessoa.remove('email');
    json.remove('ativo');
    if (_ativo != _ativoSalvo) json['ativo'] = _ativo;
    pessoa['celular'] = _fone.paraApi(
      _celular.text.trim(),
      original: _celularOriginal,
    );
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
            child: Text(
              _t('colaboradores.editCollaborator', 'Editar colaborador'),
            ),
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
                          inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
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
