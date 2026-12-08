import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/atendimento_tecnico_models.dart';
import '../../l10n/six_i18n.dart';

class AssistenciasResumo extends StatelessWidget {
  const AssistenciasResumo({super.key, required this.quantidade, required this.saldo});
  final int quantidade;
  final String saldo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: cores.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 16, runSpacing: 6, children: [
        Text('$quantidade ${context.t(quantidade == 1 ? 'assist.singular' : 'assist.plural')}'),
        Text('$saldo ${context.t('assist.receivable').toLowerCase()}',
            style: TextStyle(fontWeight: FontWeight.bold, color: cores.primary)),
      ]),
    );
  }
}

Widget _colunas(List<Widget> celulas) {
  const pesos = [24, 11, 19, 12, 14, 18];
  return Row(children: [
    for (int i = 0; i < celulas.length; i++)
      Expanded(flex: pesos[i], child: Padding(padding: const EdgeInsets.only(right: 8), child: celulas[i])),
    const SizedBox(width: 24),
  ]);
}

class AssistenciasCabecalhoTabela extends StatelessWidget {
  const AssistenciasCabecalhoTabela({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontWeight: FontWeight.w600),
        child: _colunas([
          for (final chave in ['clientDevice', 'number', 'status', 'technician', 'delivery', 'finance'])
            Text(context.t('assist.$chave')),
        ]),
      ),
    );
  }
}

class AssistenciaListaItem extends StatelessWidget {
  const AssistenciaListaItem({
    super.key, required this.ordem, required this.cliente, required this.tecnico,
    required this.status, required this.entrega, required this.total, required this.saldo,
    required this.compacto, required this.abrir,
  });
  final AtendimentoTecnicoModel ordem;
  final String cliente, tecnico, status, entrega, total, saldo;
  final bool compacto;
  final VoidCallback abrir;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final equipamento = ordem.equipamento;
    final marcaModelo = [equipamento?.marca, equipamento?.modelo]
        .whereType<String>().map((v) => v.trim()).where((v) => v.isNotEmpty).join(' ');
    final modelo = marcaModelo.isEmpty ? equipamento?.tipo?.trim() ?? '' : marcaModelo;
    final identidade = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        cliente,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      if (modelo.isNotEmpty)
        Text(
          modelo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: cores.onSurfaceVariant),
        ),
    ]);
    final criador = ordem.nomeCriador?.trim() ?? '';
    final autoria = Text("${context.t('assist.createdBy')}: $criador",
        style: TextStyle(color: cores.onSurfaceVariant));
    final codigo = ordem.numeroCurto;
    final numero = codigo.isEmpty ? const SizedBox.shrink() : Tooltip(
      message: context.t('assist.copy'),
      child: TextButton(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: codigo));
          if (context.mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text(context.t('assist.copied'))),
          );
        },
        child: Wrap(spacing: 5, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('#$codigo'), const Icon(Icons.copy_outlined, size: 15),
        ]),
      ),
    );
    final cor = ordem.statusCodigo == 'READY_FOR_PICKUP' ? cores.tertiaryContainer : cores.secondaryContainer;
    final situacao = Align(alignment: Alignment.centerLeft, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(8)),
      child: Text(status, style: TextStyle(fontWeight: FontWeight.w600, color:
          ordem.statusCodigo == 'READY_FOR_PICKUP' ? cores.onTertiaryContainer : cores.onSecondaryContainer)),
    ));
    final financeiro = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("${context.t('assist.receivable')} $saldo", style: const TextStyle(fontWeight: FontWeight.bold)),
      Text("${context.t('assist.total')} $total", style: TextStyle(color: cores.onSurfaceVariant)),
    ]);
    return Material(
      color: cores.surface,
      shape: compacto ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: cores.outlineVariant)) : Border(bottom: BorderSide(color: cores.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: abrir, child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: compacto ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 3, child: identidade), const SizedBox(width: 8),
            Flexible(flex: 2, child: situacao),
          ]),
          if (codigo.isNotEmpty) numero,
          Wrap(spacing: 14, runSpacing: 4, children: [
            Text("${context.t('assist.technician')}: $tecnico"),
            if (criador.isNotEmpty) autoria,
            Text("${context.t('assist.delivery')}: $entrega"),
          ]),
          const Divider(height: 20),
          Wrap(spacing: 20, runSpacing: 4, children: [
            Text("${context.t('assist.total')} $total"),
            Text("${context.t('assist.receivable')} $saldo",
                style: TextStyle(color: cores.primary, fontWeight: FontWeight.bold)),
          ]),
        ]) : Stack(alignment: Alignment.centerRight, children: [
          _colunas([identidade, numero, situacao, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tecnico), if (criador.isNotEmpty) autoria,
          ]), Text(entrega), financeiro]),
          const Icon(Icons.chevron_right, size: 20),
        ]),
      )),
    );
  }
}
