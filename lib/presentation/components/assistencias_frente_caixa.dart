import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/atendimento_tecnico_models.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';

abstract class ServicosAReceber extends StatefulWidget {
  const ServicosAReceber({
    super.key,
    required this.ordens,
    required this.carregando,
    required this.erro,
    required this.atualizar,
    required this.cliente,
    required this.equipamento,
    required this.situacao,
    required this.tecnico,
    required this.receber,
    required this.entregar,
  });
  final List<AtendimentoTecnicoModel> ordens;
  final bool carregando, erro;
  final VoidCallback atualizar;
  final String Function(AtendimentoTecnicoModel) cliente,
      equipamento,
      situacao,
      tecnico;
  final FutureOr<void> Function(AtendimentoTecnicoModel)? receber;
  final ValueChanged<AtendimentoTecnicoModel>? entregar;
}

abstract class EstadoServicosAReceber<T extends ServicosAReceber>
    extends State<T> {
  bool retirada = false;
  String periodo = 'all';
  DateTimeRange? intervalo;

  bool pronta(AtendimentoTecnicoModel ordem) => const {
    'READY_FOR_PICKUP',
    'PRONTO_PARA_RETIRADA',
  }.contains(ordem.statusCodigo.toUpperCase());

  List<AtendimentoTecnicoModel> filtradas(LocaleSettingsProvider locale) =>
      widget.ordens
          .where((ordem) {
            if (retirada) return pronta(ordem);
            if (!ordem.temSaldoAReceber) return false;
            if (periodo == 'all') return true;
            final data = ordem.dataVencimentoEm;
            if (data == null) return false;
            final dia = DateUtils.dateOnly(locale.dateTimeForDisplay(data));
            if (periodo == 'today') {
              return DateUtils.isSameDay(dia, locale.calendarNow);
            }
            return !dia.isBefore(intervalo!.start) &&
                !dia.isAfter(intervalo!.end);
          })
          .toList(growable: false);

  Future<DateTimeRange?> escolherIntervalo(LocaleSettingsProvider locale);

  Future<void> selecionar(String valor, LocaleSettingsProvider locale) async {
    if (valor == 'custom') {
      final datas = await escolherIntervalo(locale);
      if (datas == null || !mounted) return;
      intervalo = datas;
    }
    setState(() => periodo = valor);
  }

  String periodoLabel(LocaleSettingsProvider locale) =>
      periodo == 'custom'
          ? '${locale.formatDate(intervalo!.start)} – ${locale.formatDate(intervalo!.end)}'
          : context.t('receivables.$periodo');

  Widget numero(AtendimentoTecnicoModel ordem) {
    final codigo = ordem.numeroCurto;
    if (codigo.isEmpty) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: codigo));
        if (mounted) {
          ScaffoldMessenger.maybeOf(
            context,
          )?.showSnackBar(SnackBar(content: Text(context.t('assist.copied'))));
        }
      },
      icon: const Icon(Icons.copy_outlined, size: 15),
      label: Text('#$codigo'),
    );
  }

  String? verificando;
  bool recebendo=false;
  Future<void> receber(AtendimentoTecnicoModel ordem) async {
    if(recebendo)return;
    recebendo=true;
    final timer=Timer(const Duration(milliseconds:300),(){
      if(mounted && ModalRoute.of(context)?.isCurrent!=false)setState(()=>verificando=ordem.id);
    });
    try{await widget.receber!(ordem);}
    finally{
      timer.cancel();
      recebendo=false;
      if(mounted && verificando!=null)setState(()=>verificando=null);
    }
  }
  Widget acoes(AtendimentoTecnicoModel ordem) => Wrap(
    spacing: 4,
    children: [
      if (widget.receber != null && ordem.temSaldoAReceber)
        TextButton.icon(
          onPressed: recebendo ? null : () => receber(ordem),
          icon: verificando==ordem.id?Tooltip(message:context.t('receiptFlow.wait'),child:const SizedBox.square(dimension:18,child:CircularProgressIndicator(strokeWidth:2))):const Icon(Icons.payments_outlined),
          label: Text(context.t('pos.services.receive')),
        ),
      if (widget.entregar != null && pronta(ordem))
        TextButton.icon(
          onPressed: () => widget.entregar!(ordem),
          icon: const Icon(Icons.handshake_outlined),
          label: Text(context.t('pos.services.deliver')),
        ),
    ],
  );
}
