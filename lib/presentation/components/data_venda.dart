import 'dart:async';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import '../theme/web_theme_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/websocket_service.dart'
    show mudancasDataVenda;
import 'package:sixpos/data/services/vendas/data_venda_api.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'date_selector_mobile_bottom_sheet.dart';
import 'web/six_web_animated_dialog.dart';
import 'web/six_web_modal_route.dart';

String referenciaVenda(LocaleSettingsProvider reg, String tipo, String texto) {
  if (tipo != 'DATA_VENDA_ALTERADA') return texto;
  return texto.replaceFirstMapped(
    RegExp(r'^(\d{4}-\d{2}-\d{2}) → (\d{4}-\d{2}-\d{2})'),
    (m) {
      final anterior = DateTime.tryParse(m[1]!);
      final nova = DateTime.tryParse(m[2]!);
      if (anterior == null || nova == null) return m[0]!;
      return '${reg.formatDate(anterior)} → ${reg.formatDate(nova)}';
    },
  );
}

Future<bool?> _pergunta(BuildContext context, Widget dialog) =>
    kIsWeb
        ? showSixWebAnimatedDialog<bool>(
          context: context,
          barrierDismissible: false,
          barrierLabel: context.t('saleDate.label'),
          builder: (_) => dialog,
        )
        : showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => dialog,
        );

void _erro(BuildContext context) {
  ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(context.t('saleDate.error'))));
}

class PersonalizarFrenteCaixa extends StatelessWidget {
  const PersonalizarFrenteCaixa({super.key, this.api});
  final DataVendaApi? api;

  @override
  Widget build(BuildContext context) {
    final acesso = context.watch<ColaboradorAutorizacoesProvider?>();
    if (acesso?.ehAdministrador != true &&
        acesso?.autorizacoes.permissoesAdicionais.contains(
              'VENDAS_ALTERAR_DATA',
            ) !=
            true) {
      return const SizedBox.shrink();
    }
    return IconButton(
      key: const ValueKey('pos-customize'),
      tooltip: context.t('saleCard.customize'),
      icon: const Icon(Icons.settings_outlined),
      onPressed: () => _abrir(context),
    );
  }

  Future<void> _abrir(BuildContext context) async {
    final painel = SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.t('saleCard.customize'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                CloseButton(
                  onPressed:
                      () => Navigator.of(context, rootNavigator: true).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DataVenda(configuracao: true, somentePessoal: true, api: api),
          ],
        ),
      ),
    );
    if (kIsWeb) {
      await showSixWebAnimatedDialog<void>(
        context: context,
        barrierLabel: context.t('common.close'),
        builder:
            (_) => Dialog(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: painel,
              ),
            ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => painel,
      );
    }
  }
}

class OfertaDataNoRecebimento extends StatefulWidget {
  const OfertaDataNoRecebimento({
    super.key,
    this.inicial,
    this.api,
    required this.selecionar,
  });
  final String? inicial;
  final DataVendaApi? api;
  final ValueChanged<String?> selecionar;
  @override
  State<OfertaDataNoRecebimento> createState() =>
      _OfertaDataNoRecebimentoState();
}

class _OfertaDataNoRecebimentoState extends State<OfertaDataNoRecebimento> {
  late String? dia = widget.inicial;
  @override
  Widget build(BuildContext context) => DataVenda(
    api: widget.api,
    data: dia,
    selecionar: (nova) {
      setState(() => dia = nova);
      widget.selecionar(nova);
    },
  );
}

class DataVenda extends StatefulWidget {
  const DataVenda({
    super.key,
    this.configuracao = false,
    this.somentePessoal = false,
    this.api,
    this.data,
    this.id,
    this.selecionar,
    this.recarregar,
  });
  final bool configuracao;
  final bool somentePessoal;
  final DataVendaApi? api;
  final String? data;
  final String? id;
  final ValueChanged<String?>? selecionar;
  final Future<void> Function()? recarregar;
  @override
  State<DataVenda> createState() => _DataVendaState();
}

class _DataVendaState extends State<DataVenda> with WidgetsBindingObserver {
  DataVendaApi? _api;
  Map<String, dynamic>? _estado;
  bool _ocupado = false;
  bool _gravando = false;
  bool _falha = false;
  int _versao = 0;
  late final StreamSubscription<String> _eventos;
  Object? _vinculo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _eventos = mudancasDataVenda.listen((empresa) {
      if (empresa == _api?.empresa) _carregar();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Provider.of<ColaboradorAutorizacoesProvider?>(context);
    final vinculo = (
      p?.empresaIdCarregada,
      p?.ehAdministrador,
      p?.autorizacoes.permissoesAdicionais.contains('VENDAS_ALTERAR_DATA'),
    );
    if (_vinculo != vinculo) {
      _vinculo = vinculo;
      _estado = null;
      _carregar();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _carregar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _eventos.cancel();
    super.dispose();
  }

  Future<void> _carregar() async {
    final versao = ++_versao;
    try {
      final api = widget.api ?? await DataVendaApi.atual();
      final estado = await api.estado();
      if (!mounted || versao != _versao) return;
      setState(() {
        _api = api;
        _estado = estado;
        _falha = false;
      });
      if (widget.api == null &&
          estado['podeAlterar'] == true &&
          estado['exibirCardDataVenda'] is bool) {
        unawaited(
          UsuarioService().sincronizarCardDataVenda(
            estado['exibirCardDataVenda'] as bool,
          ),
        );
      }
      if (estado['podeAlterar'] != true && widget.data != null) {
        widget.selecionar?.call(null);
      }
    } catch (_) {
      if (mounted && versao == _versao) {
        setState(() {
          _falha = true;
        });
      }
    }
  }

  Future<void> _executar(Future<void> Function() acao) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await acao();
    } catch (_) {
      if (mounted) {
        _erro(context);
        await _carregar();
        if (mounted) await widget.recarregar?.call();
      }
    } finally {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _gravando = false;
        });
      }
    }
  }

  Future<DateTime?> _calendario(String titulo, DateTime inicio, DateTime hoje) {
    return kIsWeb
        ? showDatePicker(
          context: context,
          builder: sixWebModalBackdrop,
          initialDate: inicio,
          firstDate: DateTime(1),
          lastDate: hoje,
          currentDate: hoje,
          helpText: titulo,
        )
        : showModalBottomSheet<DateTime>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder:
              (_) => DateSelectorMobileBottomSheet(
                title: titulo,
                initialDate: inicio,
                firstDate: DateTime(1),
                lastDate: hoje,
              ),
        );
  }

  Future<void> _preferencia(bool exibir) async {
    final api = _api!;
    if (!exibir) {
      final confirmar = await _pergunta(
        context,
        AlertDialog(
          scrollable: true,
          icon: const Icon(Icons.event_outlined),
          title: Text(context.t('saleCard.hideTitle')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('saleCard.effect')),
              const SizedBox(height: 14),
              Text(
                context.t('saleCard.path'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              const Icon(Icons.auto_awesome_outlined, size: 20),
              const SizedBox(height: 4),
              Text(context.t('saleCard.example')),
            ],
          ),
          actions: [
            TextButton(
              onPressed:
                  () => Navigator.of(context, rootNavigator: true).pop(false),
              child: Text(context.t('saleDate.cancel')),
            ),
            FilledButton(
              onPressed:
                  () => Navigator.of(context, rootNavigator: true).pop(true),
              child: Text(context.t('saleCard.hide')),
            ),
          ],
        ),
      );
      if (!mounted || confirmar != true || api.empresa != _api?.empresa) return;
    }
    await api.exibirCard(exibir);
    if (!mounted) return;
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(context.t(exibir ? 'saleCard.shown' : 'saleCard.hidden')),
      ),
    );
  }

  Future<void> _escolher() async {
    final api = _api!;
    final estado = await api.estado();
    if (!mounted) return;
    if (estado['podeAlterar'] != true || api.empresa != _api?.empresa) {
      unawaited(_carregar());
      return;
    }
    final hoje = DateTime.parse(estado['hoje'] as String);
    final atual = DateTime.tryParse(widget.data ?? '') ?? hoje;
    final inicio = atual.isAfter(hoje) ? hoje : atual;
    final titulo = context.t('saleDate.label');
    final nova = await _calendario(titulo, inicio, hoje);
    if (!mounted ||
        nova == null ||
        api.empresa != _api?.empresa ||
        _estado?['podeAlterar'] != true) {
      return;
    }
    if (widget.id == null) {
      widget.selecionar?.call(
        DateUtils.isSameDay(nova, hoje) ? null : diaIso(nova),
      );
      return;
    }
    if (DateUtils.isSameDay(atual, nova)) return;
    final reg = context.read<LocaleSettingsProvider>();
    final ok = await _pergunta(
      context,
      AlertDialog(
        scrollable: true,
        icon: const Icon(Icons.edit_calendar_outlined),
        title: Text(titulo),
        content: Text(
          '${reg.formatDate(atual)} → ${reg.formatDate(nova)}\n\n${context.t('saleDate.unchanged')}',
        ),
        actions: [
          TextButton(
            onPressed:
                () => Navigator.of(context, rootNavigator: true).pop(false),
            child: Text(context.t('saleDate.cancel')),
          ),
          FilledButton(
            onPressed:
                () => Navigator.of(context, rootNavigator: true).pop(true),
            child: Text(context.t('saleDate.confirm')),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() => _gravando = true);
    await api.alterar(widget.id!, atual, nova);
    if (!mounted) return;
    setState(() => _gravando = false);
    if (mounted) await widget.recarregar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final estado = _estado;
    if (estado == null) {
      if (widget.configuracao &&
          !_falha &&
          (widget.somentePessoal || !kIsWeb)) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (_falha &&
          widget.configuracao &&
          (widget.somentePessoal ||
              context
                      .read<ColaboradorAutorizacoesProvider?>()
                      ?.ehAdministrador ==
                  true)) {
        return TextButton(
          onPressed: _carregar,
          child: Text(context.t('saleDate.retry')),
        );
      }
      return const SizedBox.shrink();
    }
    final exibir = estado['exibirCardDataVenda'] != false;
    if (widget.configuracao) {
      final geral = estado['admin'] == true && !widget.somentePessoal;
      final pessoal =
          widget.somentePessoal &&
          estado['habilitada'] == true &&
          estado['podeAlterar'] == true;
      if (widget.somentePessoal && !pessoal) {
        return Text(
          context.t(
            estado['habilitada'] == true
                ? 'saleCard.denied'
                : 'saleCard.disabled',
          ),
        );
      }
      if (!geral && !pessoal) return const SizedBox.shrink();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (geral)
            SwitchListTile(
              key: const ValueKey('sale-date-company'),
              title: Text(context.t('saleDate.settings')),
              subtitle: Text(context.t('saleDate.description')),
              value: estado['habilitada'] == true,
              onChanged:
                  _ocupado
                      ? null
                      : (v) => _executar(() async {
                        await _api!.configurar(v);
                        if (mounted) await _carregar();
                      }),
            ),
          if (pessoal) ...[
            Text(context.t('saleCard.intro')),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              key: const ValueKey('sale-date-personal'),
              title: Text(context.t('saleCard.personal')),
              subtitle: Text(context.t('saleCard.scope')),
              value: exibir,
              onChanged:
                  _ocupado ? null : (v) => _executar(() => _preferencia(v)),
            ),
            Row(
              children: [
                const Icon(Icons.lightbulb_outline_rounded, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(context.t('saleCard.cida'))),
              ],
            ),
          ],
        ],
      );
    }
    if (estado['podeAlterar'] != true) return const SizedBox.shrink();
    final reg = context.watch<LocaleSettingsProvider>();
    final dia = DateTime.parse(widget.data ?? estado['hoje'] as String);
    if (widget.id == null) {
      if (!exibir && widget.data == null) return const SizedBox.shrink();
      return _CardDataVenda(
        dia: reg.formatDate(dia),
        retroativa: widget.data != null,
        compacto: !exibir,
        alterar: _ocupado ? null : () => _executar(_escolher),
        ocultar: _ocupado ? null : () => _executar(() => _preferencia(false)),
      );
    }
    return TextButton.icon(
      onPressed: _ocupado ? null : () => _executar(_escolher),
      icon:
          _gravando
              ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : const Icon(Icons.edit_calendar_outlined),
      label: Text(context.t('saleDate.edit')),
    );
  }
}

class _CardDataVenda extends StatelessWidget {
  const _CardDataVenda({
    required this.dia,
    required this.retroativa,
    required this.compacto,
    required this.alterar,
    required this.ocultar,
  });
  final String dia;
  final bool retroativa;
  final bool compacto;
  final VoidCallback? alterar;
  final VoidCallback? ocultar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final web = kIsWeb ? WebThemeTokens.of(context) : null;
    final fundo = web?.surfaceElevated ?? SixMobilePalette.surfaceElevated;
    final texto = web?.primaryText ?? SixMobilePalette.titleText;
    final destaque =
        retroativa
            ? (tema.brightness == Brightness.dark
                ? SixMobilePalette.warningDark
                : SixMobilePalette.warningLight)
            : web?.info ?? SixMobilePalette.primary;
    final reduzir = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduzir ? 1.0 : 0.0, end: 1.0),
      duration: reduzir ? Duration.zero : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder:
          (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 8 * (1 - t)),
              child: child,
            ),
          ),
      child: Card(
        key: const ValueKey('sale-date-card'),
        margin: const EdgeInsets.fromLTRB(2, 4, 2, 14),
        color: Color.alphaBlend(
          destaque.withValues(alpha: retroativa ? .10 : .045),
          fundo,
        ),
        elevation: 4,
        shadowColor: tema.shadowColor.withValues(alpha: .22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: destaque.withValues(alpha: .34)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!compacto)
                Text(
                  context.t('saleCard.personal'),
                  style: tema.textTheme.titleSmall?.copyWith(
                    color: texto,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Semantics(
                liveRegion: true,
                child: TextButton.icon(
                  onPressed: alterar,
                  style: TextButton.styleFrom(
                    foregroundColor: destaque,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.edit_calendar_outlined, size: 21),
                  label: Text(
                    "${context.t(retroativa ? 'saleCard.past' : 'saleCard.today')} · $dia   ${context.t('saleCard.change')}",
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (!compacto) ...[
                if (retroativa)
                  Text(
                    context.t('saleCard.hint'),
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: web?.secondaryText ?? SixMobilePalette.mutedText,
                    ),
                  ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    context.t('saleCard.always'),
                    style: tema.textTheme.bodyMedium?.copyWith(color: texto),
                  ),
                  value: true,
                  onChanged: ocultar == null ? null : (_) => ocultar!(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
