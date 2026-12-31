import 'package:flutter/material.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';

import '../theme/web_theme_tokens.dart';
import 'web/six_web_animated_dialog.dart';

/// Retorna true apenas após descarte explícito ou confirmação da API.
Future<bool> confirmarSaidaProduto({
  required BuildContext context,
  required bool web,
  required String nome,
  required String etapa,
  required String rotuloNome,
  required bool direto,
  required Future<void> Function(String)? salvar,
  Future<void> Function()? descartar,
}) async {
  final painel = _SaidaProduto(
    web: web,
    nome: nome,
    etapa: etapa,
    rotuloNome: rotuloNome,
    direto: direto,
    salvar: salvar,
    descartar: descartar,
  );
  final resultado = web
      ? await showSixWebAnimatedDialog<bool>(
          context: context,
          barrierDismissible: false,
          barrierLabel: context.t('common.close'),
          padding: const EdgeInsets.all(16),
          builder: (_) => painel,
        )
      : await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          isDismissible: false,
          enableDrag: false,
          backgroundColor: Colors.transparent,
          builder: (_) => painel,
        );
  return resultado == true;
}

class _SaidaProduto extends StatefulWidget {
  const _SaidaProduto({
    required this.web,
    required this.nome,
    required this.etapa,
    required this.rotuloNome,
    required this.direto,
    required this.salvar,
    required this.descartar,
  });

  final bool web;
  final String nome;
  final String etapa;
  final String rotuloNome;
  final bool direto;
  final Future<void> Function(String)? salvar;
  final Future<void> Function()? descartar;

  @override
  State<_SaidaProduto> createState() => _SaidaProdutoState();
}

enum _Fase { revisao, salvando, salvo, falha, descartando }

class _SaidaProdutoState extends State<_SaidaProduto> {
  late String _nome = widget.nome.trim();
  late _Fase _fase = widget.direto && _nome.isNotEmpty
      ? _Fase.salvando
      : _Fase.revisao;

  bool get _bloqueado => _fase == _Fase.salvando || _fase == _Fase.salvo || _fase == _Fase.descartando;
  bool get _edicao => widget.salvar == null;
  bool get _pedirNome => !_edicao && widget.nome.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    if (_fase == _Fase.salvando) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _persistir();
      });
    }
  }

  Future<void> _persistir() async {
    try {
      await widget.salvar!(_nome);
    } catch (_) {
      if (mounted) setState(() => _fase = _Fase.falha);
      return;
    }
    if (!mounted) return;
    setState(() => _fase = _Fase.salvo);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _descartar() async {
    if (_bloqueado) return;
    setState(() => _fase = _Fase.descartando);
    try {
      await widget.descartar?.call();
    } catch (_) {
      if (mounted) setState(() => _fase = _Fase.falha);
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  void _confirmar() {
    if (_bloqueado || _nome.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _fase = _Fase.salvando);
    _persistir();
  }

  @override
  Widget build(BuildContext context) {
    final web = widget.web;
    final tema = Theme.of(context);
    final tokens = web ? WebThemeTokens.of(context) : null;
    final fundo = tokens?.surface ?? context.sixMobileColors.surface;
    final destaque = tokens?.info ?? context.sixMobileColors.primary;
    final perigo = tokens?.danger ?? context.sixMobileColors.error;
    final movimento = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    String t(String chave) => context.t('six.exit.$chave');
    final titulo = switch (_fase) {
      _Fase.salvando => t('saving'),
      _Fase.descartando => t('discard'),
      _Fase.salvo => t('saved'),
      _Fase.falha => t('failed'),
      _Fase.revisao => widget.direto
          ? context.t('six.draft')
          : _edicao ? t('edit') : context.t('six.leave'),
    };
    final continuar = Text(t('continue'));
    final voltar = _edicao
        ? FilledButton(onPressed: () => Navigator.pop(context, false), child: continuar)
        : OutlinedButton(onPressed: () => Navigator.pop(context, false), child: continuar);
    final descartar = TextButton(
      style: TextButton.styleFrom(foregroundColor: perigo),
      onPressed: _descartar,
      child: Text(t('discard')),
    );
    final salvar = FilledButton(
      onPressed: _nome.isEmpty ? null : _confirmar,
      child: Text(context.t('six.draft')),
    );
    final acoes = [
      if (!widget.direto) descartar,
      voltar,
      if (!_edicao) salvar,
    ];
    return PopScope<bool>(
      canPop: !_bloqueado,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Material(
            color: fundo,
            borderRadius: web
                ? BorderRadius.circular(24)
                : const BorderRadius.vertical(top: Radius.circular(26)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(web ? 24 : 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      TweenAnimationBuilder<double>(
                        duration: movimento ? Duration.zero : const Duration(milliseconds: 250),
                        tween: Tween(begin: 0.85, end: 1.0),
                        builder: (_, escala, child) => Transform.scale(scale: escala, child: child),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: destaque.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: _fase == _Fase.salvando || _fase == _Fase.descartando
                              ? const SizedBox.square(dimension: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : Icon(switch (_fase) {
                                  _Fase.salvo => Icons.check_circle_outline,
                                  _Fase.falha => Icons.error_outline,
                                  _ => Icons.description_outlined,
                                }, color: _fase == _Fase.falha ? perigo : destaque),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Semantics(
                        namesRoute: true,
                        header: true,
                        liveRegion: true,
                        child: Text(titulo, style: tema.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold, color: tokens?.primaryText)),
                      )),
                    ]),
                    if (!_bloqueado) ...[
                      const SizedBox(height: 14),
                      Text(_fase == _Fase.falha
                          ? t('recover')
                          : _edicao ? t('changes') : t('explain')),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: destaque.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _nome.isEmpty ? widget.etapa : '$_nome · ${widget.etapa}',
                        style: tema.textTheme.titleSmall?.copyWith(color: destaque),
                      ),
                    ),
                    if (_pedirNome)
                      Offstage(
                        offstage: _bloqueado,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: TextField(
                            enabled: !_bloqueado,
                            textCapitalization: TextCapitalization.sentences,
                            maxLength: EntradaProduto.nome.limite,
                            buildCounter: EntradaPessoa.contador,
                            decoration: InputDecoration(
                              labelText: widget.rotuloNome,
                              helperText: context.t('six.nameRequired'),
                              helperMaxLines: 2,
                              filled: true,
                              fillColor: tokens?.inputBackground,
                            ),
                            onChanged: (valor) => setState(() => _nome = valor.trim()),
                            onSubmitted: (_) => _confirmar(),
                          ),
                        ),
                      ),
                    if (!_bloqueado) ...[
                      const SizedBox(height: 20),
                      if (web)
                        Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8,
                            children: acoes)
                      else
                        for (final acao in acoes.reversed)
                          Padding(padding: const EdgeInsets.only(top: 6), child: acao),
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
}
