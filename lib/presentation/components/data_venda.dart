import 'dart:async';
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

Future<void> oferecerDataVenda(
  BuildContext context,
  String id,
  String? data, {
  DataVendaApi? origem,
}) async {
  if (data == null || id.isEmpty) return;
  // Uma falha do aviso nunca deve transformar uma venda concluída em erro.
  try {
    final api = origem ?? await DataVendaApi.atual();
    if (!context.mounted || !await api.aviso(id) || !context.mounted) return;
    final desativar = await _pergunta(
      context,
      PopScope(
        canPop: false,
        child: AlertDialog(
          scrollable: true,
          icon: const Icon(Icons.edit_calendar_outlined),
          title: Text(context.t('saleDate.keepTitle')),
          content: Text(context.t('saleDate.path')),
          actions: [
            TextButton(
              onPressed:
                  () => Navigator.of(context, rootNavigator: true).pop(true),
              child: Text(context.t('saleDate.disable')),
            ),
            FilledButton(
              onPressed:
                  () => Navigator.of(context, rootNavigator: true).pop(false),
              child: Text(context.t('saleDate.keep')),
            ),
          ],
        ),
      ),
    );
    if (desativar == true) await api.configurar(false);
  } catch (_) {
    if (context.mounted) _erro(context);
  }
}

void _erro(BuildContext context) {
  ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(context.t('saleDate.error'))));
}

class DataVenda extends StatefulWidget {
  const DataVenda({
    super.key,
    this.configuracao = false,
    this.api,
    this.data,
    this.id,
    this.selecionar,
    this.recarregar,
  });
  final bool configuracao;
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
    await oferecerDataVenda(context, widget.id!, diaIso(nova), origem: api);
    if (mounted) await widget.recarregar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final estado = _estado;
    if (estado == null) {
      if (widget.configuracao && !_falha && !kIsWeb) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (_falha &&
          widget.configuracao &&
          context.read<ColaboradorAutorizacoesProvider?>()?.ehAdministrador ==
              true) {
        return TextButton(
          onPressed: _carregar,
          child: Text(context.t('saleDate.retry')),
        );
      }
      return const SizedBox.shrink();
    }
    if (widget.configuracao) {
      if (estado['admin'] != true) return const SizedBox.shrink();
      return SwitchListTile(
        title: Text(context.t('saleDate.settings')),
        subtitle: Text(context.t('saleDate.description')),
        value: estado['habilitada'] == true,
        onChanged:
            _ocupado
                ? null
                : (v) => _executar(() async {
                  await _api!.configurar(v);
                  await _carregar();
                }),
      );
    }
    if (estado['podeAlterar'] != true) return const SizedBox.shrink();
    final reg = context.watch<LocaleSettingsProvider>();
    final dia = DateTime.parse(widget.data ?? estado['hoje'] as String);
    return TextButton.icon(
      onPressed: _ocupado ? null : () => _executar(_escolher),
      icon:
          _gravando
              ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : const Icon(Icons.edit_calendar_outlined),
      label: Text(
        widget.id == null
            ? '${context.t('saleDate.label')} · ${reg.formatDate(dia)}'
            : context.t('saleDate.edit'),
      ),
    );
  }
}
