import '../../domain/services/atendimento_tecnico/ordenacao_assistencia.dart';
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
  const pesos = [21, 15, 15, 12, 11, 11, 15];
  return Row(children: [
    for (int i = 0; i < celulas.length; i++)
      Expanded(flex: pesos[i], child: Padding(padding: const EdgeInsets.only(right: 8), child: celulas[i])),
    const SizedBox(width: 24),
  ]);
}

class OrdemAssistenciaBotao extends StatelessWidget {
  const OrdemAssistenciaBotao({super.key, required this.campo, required this.ordem,
    required this.alterar, this.somenteIcone = false});
  final CampoAssistencia campo;
  final OrdenacaoAssistencia ordem;
  final ValueChanged<CampoAssistencia> alterar;
  final bool somenteIcone;

  @override
  Widget build(BuildContext context) {
    final ativo = campo == ordem.campo;
    final cores = Theme.of(context).colorScheme;
    final titulo = context.t(campo.chave);
    final proxima = context.t(ativo && ordem.crescente ? 'assist.desc' : 'assist.asc');
    final icone = Icon(!ativo ? Icons.unfold_more_rounded :
      ordem.crescente ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
      color: ativo ? cores.primary : cores.onSurfaceVariant, size: 18);
    if (somenteIcone) {
      return IconButton(tooltip: '$titulo · $proxima', onPressed: () => alterar(campo), icon: icone);
    }
    return Semantics(button: true, selected: ativo,
      value: ativo ? context.t(ordem.crescente ? 'assist.asc' : 'assist.desc') : null,
      child: Tooltip(message: '$titulo · $proxima', child: InkWell(
        onTap: () => alterar(campo),
        child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: Text(titulo, style: TextStyle(fontWeight: FontWeight.w600,
              color: ativo ? cores.primary : cores.onSurface))),
            const SizedBox(width: 4), icone,
          ])),
      )));
  }
}

class AssistenciasCabecalhoTabela extends StatelessWidget {
  const AssistenciasCabecalhoTabela({super.key, required this.ordem,
    required this.alterar, this.compacto = false});
  final OrdenacaoAssistencia ordem;
  final ValueChanged<CampoAssistencia> alterar;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final botoes = [
      for (final campo in CampoAssistencia.values)
        if (compacto || (campo != CampoAssistencia.pagamento && campo != CampoAssistencia.data))
          OrdemAssistenciaBotao(campo: campo, ordem: ordem, alterar: alterar),
    ];
    if (compacto) {
      return SingleChildScrollView(scrollDirection: Axis.horizontal,
        child: Row(children: [for (final botao in botoes)
          Padding(padding: const EdgeInsets.only(right: 18), child: botao)]));
    }
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _colunas(botoes)),
    );
  }
}

class AssistenciaListaItem extends StatelessWidget {
  final String? avisoAssinatura;
  const AssistenciaListaItem({
    this.avisoAssinatura,
    super.key,
    required this.ordem,
    required this.cliente,
    required this.tecnico,
    required this.status,
    required this.criacao,
    required this.entrega,
    required this.total,
    required this.saldo,
    required this.compacto,
    required this.abrir,
  });
  final AtendimentoTecnicoModel ordem;
  final String cliente, tecnico, status, criacao, entrega, total, saldo;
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
          if (avisoAssinatura != null)
            Row(children: [
              Icon(Icons.assignment_late_outlined, color: cores.error, size: 16),
              const SizedBox(width: 6),
              Expanded(child: Text(avisoAssinatura!, style: TextStyle(color: cores.error))),
            ]),
          if (codigo.isNotEmpty) numero,
          Wrap(spacing: 14, runSpacing: 4, children: [
            Text("${context.t('assist.technician')}: $tecnico"),
            if (criador.isNotEmpty) autoria,
            Text("${context.t('assist.created')}: $criacao"),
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
          ]), Text(criacao), Text(entrega), financeiro]),
          const Icon(Icons.chevron_right, size: 20),
        ]),
      )),
    );
  }
}
