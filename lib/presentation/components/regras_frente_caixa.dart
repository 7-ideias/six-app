import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/websocket_service.dart' show mudancasDataVenda;
import '../../data/services/vendas/data_venda_api.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../../design_system/themes/six_mobile_palette.dart';
import 'mobile/six_mobile_page_shell.dart';

typedef RegrasPdv = ({bool data, bool depois, bool parcial});

RegrasPdv lerRegrasPdv(Map<String, dynamic> estado) => (
  data: estado['habilitada'] != false,
  depois: estado['receberDepois'] != false,
  parcial: estado['receberParcial'] != false,
);

mixin RegrasPdvAtivas<T extends StatefulWidget> on State<T> {
  RegrasPdv regrasPdv = lerRegrasPdv({});
  int _revisaoPdv = 0;
  StreamSubscription<String>? _eventosPdv;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final acesso = context.watch<ColaboradorAutorizacoesProvider>();
    final escopo = (
      acesso.empresaIdCarregada,
      acesso.idUnicoDoUsuarioCarregado,
    );
    if (escopo == _vinculoPdv) return;
    _vinculoPdv = escopo;
    regrasPdv = lerRegrasPdv({});
    _eventosPdv?.cancel();
    _eventosPdv = mudancasDataVenda.listen((empresa) {
      if (mounted && empresa == escopo.$1) _carregarRegras();
    });
    _carregarRegras();
  }

  (String?, String?)? _vinculoPdv;

  Future<void> _carregarRegras() async {
    final revisao = ++_revisaoPdv;
    try {
      final api = await DataVendaApi.atual();
      final regras = lerRegrasPdv(await api.estado());
      if (mounted && revisao == _revisaoPdv && regras != regrasPdv) {
        setState(() => regrasPdv = regras);
      }
    } catch (_) {
      // A última leitura continua válida para exibição. O servidor revalida antes de gravar.
    }
  }

  @override
  void dispose() {
    _eventosPdv?.cancel();
    super.dispose();
  }
}

class RegrasFrenteCaixa extends StatefulWidget {
  const RegrasFrenteCaixa({super.key, this.api});
  final DataVendaApi? api;
  @override
  State<RegrasFrenteCaixa> createState() => _RegrasFrenteCaixaState();
}

class _RegrasFrenteCaixaState extends State<RegrasFrenteCaixa> {
  DataVendaApi? api;
  RegrasPdv? salvo, atual;
  bool ocupado = true, aviso = false;
  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    try {
      final cliente = widget.api ?? await DataVendaApi.atual();
      final estado = await cliente.estado();
      if (!mounted || estado['admin'] != true) return;
      api = cliente;
      salvo = atual = lerRegrasPdv(estado);
    } catch (_) {
      api = null;
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> salvar() async {
    final r = atual!;
    setState(() => ocupado = true);
    try {
      await api!.salvarRegras(r.data, r.depois, r.parcial);
      if (!mounted) return;
      salvo = r;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(!r.depois && aviso ? 'pos.restore' : 'pos.saved'),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.t('saleDate.error'))));
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = atual;
    if (r == null) {
      return Center(
        child:
            ocupado
                ? const CircularProgressIndicator()
                : TextButton(
                  onPressed: () {
                    setState(() => ocupado = true);
                    carregar();
                  },
                  child: Text(context.t('saleDate.retry')),
                ),
      );
    }
    final theme = Theme.of(context);
    Widget titulo(IconData icon, String chave) => Row(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(context.t(chave), style: theme.textTheme.titleLarge),
        ),
      ],
    );
    Widget regra(String id, bool valor, ValueChanged<bool> mudar) =>
        SwitchListTile.adaptive(
          key: ValueKey('pos-$id'),
          contentPadding: EdgeInsets.zero,
          title: Text(context.t('pos.$id')),
          subtitle: Text(context.t('pos.$id.hint')),
          value: valor,
          onChanged: ocupado ? null : (v) => setState(() => mudar(v)),
        );
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t('pos.scope')),
            const SizedBox(height: 24),
            titulo(Icons.shopping_cart_outlined, 'pos.sales'),
            regra(
              'date',
              r.data,
              (v) => atual = (data: v, depois: r.depois, parcial: r.parcial),
            ),
            const Divider(height: 32),
            titulo(Icons.payments_outlined, 'pos.payments'),
            regra('later', r.depois, (v) {
              aviso = !v;
              atual = (data: r.data, depois: v, parcial: r.parcial);
            }),
            if (aviso && !r.depois)
              Text(
                context.t('pos.restore'),
                style: TextStyle(color: theme.colorScheme.primary),
              ),
            regra(
              'partial',
              r.parcial,
              (v) => atual = (data: r.data, depois: r.depois, parcial: v),
            ),
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(context.t('pos.notice')),
                textColor: theme.colorScheme.onSecondaryContainer,
                iconColor: theme.colorScheme.onSecondaryContainer,
              ),
            ),
            if (r != salvo) ...[
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed:
                        ocupado
                            ? null
                            : () => setState(() {
                              atual = salvo;
                              aviso = false;
                            }),
                    child: Text(context.t('settingsDirectory.discard')),
                  ),
                  FilledButton.icon(
                    key: const ValueKey('pos-save'),
                    onPressed: ocupado ? null : salvar,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(context.t('settingsDirectory.save')),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class RegrasFrenteCaixaMobile extends StatelessWidget {
  const RegrasFrenteCaixaMobile({super.key});
  @override
  Widget build(BuildContext context) => SixMobilePageShell(
    title: context.t('settingsDirectory.section.frenteCaixa'),
    backgroundColor: SixMobilePalette.background,
    primaryColor: SixMobilePalette.primary,
    secondaryColor: SixMobilePalette.secondary,
    accentColor: SixMobilePalette.accent,
    bodyBuilder:
        (context, controller, top) => SafeArea(
          child: SingleChildScrollView(
            controller: controller,
            padding: EdgeInsets.fromLTRB(18, top + 12, 18, 32),
            child: const RegrasFrenteCaixa(),
          ),
        ),
  );
}
