import 'package:sixpos/presentation/images/image_center.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/empresa_provider.dart';
import '../controllers/pdv_selecao_imagens_controller.dart';
import '../theme/web_theme_tokens.dart';
import 'six_cached_network_image.dart';

class EscolhaCadastroProduto extends StatefulWidget {
  const EscolhaCadastroProduto({
    super.key,
    required this.web,
    required this.selecionado,
    required this.escolher,
    required this.listar,
    required this.abrir,
    this.imagens,
    this.alturaDisponivelMobile,
  });

  final bool web;

  /// Somente na escolha inicial, já descontadas a barra e as margens.
  final double? alturaDisponivelMobile;
  final String? selecionado;
  final ValueChanged<String> escolher;
  final Future<List<dynamic>> Function() listar;
  final FutureOr<void> Function(List<dynamic>) abrir;
  final PdvSelecaoImagensController? imagens;

  @override
  State<EscolhaCadastroProduto> createState() => _EscolhaCadastroProdutoState();
}

class _EscolhaCadastroProdutoState extends State<EscolhaCadastroProduto> {
  late final _imagens = widget.imagens ??
      (PdvSelecaoImagensController(cadastroProduto: true)..initialize());
  Future<List<dynamic>>? _rascunhos;
  final _empresas = EmpresaProvider();
  late Object? _empresa;

  @override
  void initState() {
    super.initState();
    _empresa = _empresas.empresa;
    _empresas.addListener(_trocarEmpresa);
    if (widget.selecionado == null) _rascunhos = widget.listar();
  }

  void _trocarEmpresa() {
    if (identical(_empresa, _empresas.empresa)) return;
    _empresa = _empresas.empresa;
    if (widget.selecionado != null) return;
    setState(() => _rascunhos = _empresa == null ? null : widget.listar());
  }

  @override
  void dispose() {
    _empresas.removeListener(_trocarEmpresa);
    if (widget.imagens == null) _imagens.dispose();
    super.dispose();
  }

  Widget _arte(String modo, double tamanho) {
    final arquivo = modo == 'RESUMIDO' ? 'resumido' : 'completo';
    final local = Image.asset(
      'assets/images/cadastro-$arquivo.webp',
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    return SizedBox.square(
      dimension: tamanho,
      child: ListenableBuilder(
        listenable: _imagens,
        builder: (context, _) {
          final url = _imagens.url(modo);
          if (url == null || url.isEmpty) return local;
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SixCachedNetworkImage(
              key: ValueKey(url),
              imageUrl: url,
              fit: BoxFit.contain,
              placeholder: local,
              errorBuilder: (_, __, ___) => local,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final web = widget.web ? WebThemeTokens.of(context) : null;
    final mobile = SixMobileColorScheme.of(context);
    final titulo = web?.primaryText ?? mobile.titleText;
    final texto = web?.secondaryText ?? mobile.mutedText;
    final destaque = web?.info ?? mobile.accent;
    final fundo = web?.cardBackground ?? mobile.surface;
    final borda = web?.cardBorder ?? mobile.border;
    final suave = web?.selectedBackground ?? mobile.softAccentSurface;
    final fontes = Theme.of(context).textTheme;

    return LayoutBuilder(builder: (context, constraints) {
      final largo = widget.web && constraints.maxWidth >= 620;
      final estreito = constraints.maxWidth < 320;
      final altura = widget.alturaDisponivelMobile ?? 0.0;
      final expandir = !widget.web &&
          widget.selecionado == null &&
          widget.alturaDisponivelMobile != null;

      Widget opcao(String modo, String nome, String detalhe) {
        final ativo = widget.selecionado == modo;
        if (expandir) {
          final tamanho = (altura * (altura < 670 ? 0.17 : 0.20))
              .clamp(96.0, 172.0)
              .toDouble();
          return _AcaoCadastro(
            key: ValueKey('produto-$modo'),
            fundo: fundo,
            borda: borda,
            destaque: destaque,
            executar: () => widget.escolher(modo),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: estreito ? 12 : 20,
                    vertical: 14,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _arte(modo, tamanho),
                      const SizedBox(height: 6),
                      Text(
                        context.t('produto.journey.$nome'),
                        textAlign: TextAlign.center,
                        style: fontes.titleLarge?.copyWith(
                          fontSize: estreito ? 19 : 21,
                          fontWeight: FontWeight.w800,
                          color: titulo,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.t('produto.journey.$detalhe'),
                        textAlign: TextAlign.center,
                        style: fontes.bodyMedium?.copyWith(
                          color: texto,
                          fontSize: 15,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: 16,
                  end: 16,
                  child: Icon(Icons.arrow_forward_rounded, color: destaque),
                ),
              ],
            ),
          );
        }
        final arte = _arte(modo, largo ? 96 : estreito ? 52 : 76);
        final seta = Icon(
          ativo ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
          color: destaque,
          size: 22,
        );
        final legenda = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('produto.journey.$nome'),
                style: fontes.titleMedium?.copyWith(
                  fontSize: largo ? 20 : 16,
                  fontWeight: FontWeight.w800,
                  color: titulo,
                )),
            const SizedBox(height: 5),
            Text(context.t('produto.journey.$detalhe'),
                style: fontes.bodyMedium?.copyWith(color: texto, height: 1.35)),
          ],
        );
        return _AcaoCadastro(
          key: ValueKey('produto-$modo'),
          fundo: ativo ? suave : fundo,
          borda: ativo ? destaque : borda,
          destaque: destaque,
          selecionado: ativo,
          executar: () => widget.escolher(modo),
          child: Padding(
            padding: EdgeInsets.all(largo ? 20 : estreito ? 10 : 14),
            child: largo
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start,
                          children: [arte, const Spacer(), seta]),
                      const SizedBox(height: 10),
                      legenda,
                    ],
                  )
                : Row(children: [
                    arte,
                    const SizedBox(width: 10),
                    Expanded(child: legenda),
                    const SizedBox(width: 6),
                    seta,
                  ]),
          ),
        );
      }

      final resumido = opcao('RESUMIDO', 'summaryTitle', 'quickHint');
      final completo = opcao('COMPLETO', 'completeTitle', 'fullHint');
      final conteudo = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children:[Expanded(child:Semantics(
            header: true,
            child: Text(context.t('produto.journey.choose'),
                style: fontes.headlineSmall?.copyWith(
                  fontSize: largo ? 26 : 22,
                  color: titulo,
                  fontWeight: FontWeight.w800,
                )),
          )),const ImageSettings(compact:true,area:'ATENDIMENTO')]),
          const SizedBox(height: 20),
          if (expandir) ...[
            Expanded(child: resumido),
            const SizedBox(height: 14),
            Expanded(child: completo),
          ] else if (largo)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: resumido),
                  const SizedBox(width: 16),
                  Expanded(child: completo),
                ],
              ),
            )
          else ...[
            resumido,
            const SizedBox(height: 12),
            completo,
          ],
          if (widget.selecionado == null)
            FutureBuilder<List<dynamic>>(
              future: _rascunhos,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SizedBox.shrink();
                }
                if (snapshot.hasError) {
                  return TextButton.icon(
                    onPressed: () => setState(() => _rascunhos = widget.listar()),
                    icon: const Icon(Icons.refresh),
                    label: Text(context.t('produto.journey.retryDrafts')),
                  );
                }
                final itens = snapshot.data;
                if (itens == null || itens.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: _AcaoCadastro(
                    key: const ValueKey('produto-rascunhos'),
                    fundo: suave,
                    borda: suave,
                    destaque: destaque,
                    executar: () async {
                      final consulta = _rascunhos;
                      final copia = List<dynamic>.of(itens);
                      await widget.abrir(copia);
                      if (!mounted || widget.selecionado != null ||
                          !identical(consulta, _rascunhos)) return;
                      if (copia.length != itens.length) {
                        setState(() => _rascunhos = Future.value(copia));
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        Icon(Icons.folder_outlined, color: destaque, size: 28),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("${context.t('six.drafts')} (${itens.length})",
                                  style: fontes.titleMedium?.copyWith(
                                      color: titulo, fontWeight: FontWeight.w800)),
                              Text(context.t('produto.journey.resumeHint'),
                                  style: fontes.bodyMedium?.copyWith(color: texto)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: destaque),
                      ]),
                    ),
                  ),
                );
              },
            ),
        ],
      );
      if (!expandir) return conteudo;

      // Se a fonte ou o conteúdo exigir mais altura, os dois cards crescem
      // por igual e a tela permite rolar até os rascunhos.
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: altura),
        child: IntrinsicHeight(child: conteudo),
      );
    });
  }
}

class _AcaoCadastro extends StatefulWidget {
  const _AcaoCadastro({
    super.key,
    required this.fundo,
    required this.borda,
    required this.destaque,
    required this.executar,
    required this.child,
    this.selecionado,
  });

  final Color fundo;
  final Color borda;
  final Color destaque;
  final VoidCallback executar;
  final Widget child;
  final bool? selecionado;

  @override
  State<_AcaoCadastro> createState() => _AcaoCadastroState();
}

class _AcaoCadastroState extends State<_AcaoCadastro> {
  bool _hover = false;
  bool _pressionado = false;
  bool _foco = false;

  @override
  Widget build(BuildContext context) {
    final reduzir = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final duracao = reduzir ? Duration.zero : const Duration(milliseconds: 150);
    final realce = _hover || _foco || _pressionado;
    return Semantics(
      button: true,
      selected: widget.selecionado,
      child: AnimatedScale(
        scale: reduzir ? 1 : _pressionado ? 0.98 : _hover ? 1.01 : 1,
        duration: duracao,
        curve: Curves.easeOutCubic,
        child: Material(
          color: widget.fundo,
          animationDuration: duracao,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: realce ? widget.destaque : widget.borda),
          ),
          child: InkWell(
            onHover: (v) => setState(() => _hover = v),
            onHighlightChanged: (v) => setState(() => _pressionado = v),
            onFocusChange: (v) => setState(() => _foco = v),
            onTap: widget.executar,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class ConsultaNomesCatalogo extends StatelessWidget {
  const ConsultaNomesCatalogo({super.key, required this.itens});
  final List<dynamic> itens;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(context.t('six.similar')),
    subtitle: Text(context.t('six.view')),
    children: [
      for (final p in itens)
        ListTile(
          title: Text(p['nomeProduto']?.toString() ?? ''),
          subtitle: Text([
            context.t(p['ativo'] == false ? 'common.inactive' : 'common.active'),
            p['modeloProduto'], p['detalhes']?['codigoInterno'], p['codigoDeBarras'],
          ].where((v) => v != null && v != '').join(' · ')),
        ),
    ],
  );
}
