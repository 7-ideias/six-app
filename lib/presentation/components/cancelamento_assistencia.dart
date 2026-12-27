import 'package:flutter/foundation.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/atendimento_tecnico_models.dart';
import '../../data/services/atendimento_tecnico/atendimento_tecnico_api_client.dart';
import '../../data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import '../../domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import 'web/six_web_animated_dialog.dart';

bool osEmAndamento(AtendimentoTecnicoModel os) => const {
  'OPEN', 'UNDER_DIAGNOSIS', 'QUOTE_SENT', 'WAITING_CUSTOMER_APROVAL',
  'WAITING_CUSTOMER_APPROVAL', 'WAITING_PART', 'IN_PROGRESS', 'READY_FOR_PICKUP',
}.contains(os.statusCodigo.toUpperCase());

class AcaoCancelarAssistencia extends StatefulWidget {
  const AcaoCancelarAssistencia({super.key, required this.ordem, required this.service, required this.onPressed});
  final AtendimentoTecnicoModel ordem;
  final AtendimentoTecnicoService service;
  final VoidCallback onPressed;
  @override
  State<AcaoCancelarAssistencia> createState() => _AcaoCancelarState();
}

class _AcaoCancelarState extends State<AcaoCancelarAssistencia> {
  late Future<bool> verificacao;
  @override
  void initState() {
    super.initState();
    verificacao = widget.service.permiteCancelar(widget.ordem.id);
  }

  @override
  void didUpdateWidget(AcaoCancelarAssistencia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.ordem, widget.ordem)) {
      verificacao = widget.service.permiteCancelar(widget.ordem.id);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: verificacao, builder: (context, snapshot) {
      final pronto = snapshot.connectionState == ConnectionState.done;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        TextButton.icon(onPressed: pronto && snapshot.data == true ? widget.onPressed : null,
          icon: const Icon(Icons.cancel_outlined), label: Text(context.t('staff.os.cancelarOs'))),
        if (pronto && snapshot.hasError)
          TextButton(onPressed: () => setState(() => verificacao = widget.service.permiteCancelar(widget.ordem.id)),
              child: Text(context.t('space.retry')))
        else if (pronto && snapshot.data == false) Text(context.t('staff.os.possuiRecebimento')),
      ]);
    },
  );
}

Future<bool> confirmarAcaoAssistencia(BuildContext context, AtendimentoTecnicoModel os,
    AtendimentoTecnicoService service, {bool restaurar = false}) async {
  Widget builder(BuildContext _) => _Confirmacao(ordem: os, service: service, restaurar: restaurar);
  final resultado = kIsWeb
      ? await showSixWebAnimatedDialog<bool>(context: context, builder: builder, barrierDismissible: false,
          barrierLabel: context.t('common.close'))
      : await showDialog<bool>(context: context, builder: builder, barrierDismissible: false);
  return resultado == true;
}

class _Confirmacao extends StatefulWidget {
  const _Confirmacao({required this.ordem, required this.service, required this.restaurar});
  final AtendimentoTecnicoModel ordem;
  final AtendimentoTecnicoService service;
  final bool restaurar;

  @override
  State<_Confirmacao> createState() => _ConfirmacaoState();
}

class _ConfirmacaoState extends State<_Confirmacao> with NomesAtuais<_Confirmacao> {
  String? _nomeCliente;

  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (processando || concluido) return;
    if (tipo != CadastroAlterado.colaborador && widget.ordem.idCliente != null) {
      final atual = await widget.service.buscarPorId(widget.ordem.id);
      if (!mounted || processando || concluido) return;
      if (atual.idCliente == widget.ordem.idCliente &&
          atual.nomeClienteSnapshot?.trim().isNotEmpty == true) {
        setState(() => _nomeCliente = atual.nomeClienteSnapshot);
      }
    }
    if (tipo != CadastroAlterado.cliente && tecnicos != null &&
        context.read<ColaboradorAutorizacoesProvider>().temAcaoOs('ATRIBUIR')) {
      final lista = await HttpColaboradorUsuarioApiClient().listarTecnicosAssistenciaTecnica();
      if (!mounted || processando || concluido) return;
      setState(() {
        for (final c in lista) {
          if (tecnicos!.containsKey(c.idUnicoPessoal)) {
            tecnicos![c.idUnicoPessoal] = c.nomeDeGuerra.isEmpty ? c.nome : c.nomeDeGuerra;
          }
        }
      });
    }
  }

  bool processando = false;
  bool concluido = false;
  String motivo = '';
  String? erro;
  Map<String, String>? tecnicos;
  String? escolhido;

  Future<void> confirmar() async {
    if (processando || concluido) return;
    setState(() { processando = true; erro = null; });
    try {
      if (widget.restaurar) {
        await widget.service.restaurar(widget.ordem.id, tecnico: escolhido, nome: tecnicos?[escolhido]);
      } else {
        await widget.service.cancelar(id: widget.ordem.id, observacao: motivo.trim());
      }
      if (!mounted) return;
      setState(() => concluido = true);
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (mounted) Navigator.of(context).pop(true);
    } on AtendimentoTecnicoApiException catch (e) {
      if (!mounted) return;
      if (e.body.contains('TECNICO_INDISPONIVEL')) {
        erro = 'staff.os.tecnicoInvalido';
        if (context.read<ColaboradorAutorizacoesProvider>().temAcaoOs('ATRIBUIR')) {
          try {
            final lista = await HttpColaboradorUsuarioApiClient().listarTecnicosAssistenciaTecnica();
            tecnicos = {for (final c in lista) c.idUnicoPessoal: c.nomeDeGuerra.isEmpty ? c.nome : c.nomeDeGuerra};
            escolhido = null;
          } catch (_) { erro = 'staff.os.falhaAtribuir'; }
        }
      } else {
        erro = e.body.contains('RECEBIMENTO') ? 'staff.os.possuiRecebimento' : 'staff.os.falhaOperacao';
      }
    } catch (_) {
      erro = 'staff.os.falhaOperacao';
    } finally {
      if (mounted) setState(() => processando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titulo = context.t(widget.restaurar ? 'staff.os.restaurar' : 'staff.os.cancelarOs');
    return PopScope(
      canPop: !processando && !concluido,
      child: AlertDialog(
        icon: Icon(concluido ? Icons.check_circle_outline : widget.restaurar ? Icons.restore : Icons.cancel_outlined),
        title: Text(titulo),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text([widget.ordem.numero, _nomeCliente ?? widget.ordem.nomeClienteSnapshot].whereType<String>().join(' · ')),
          const SizedBox(height: 12),
          Text(context.t(concluido ? 'staff.os.sucesso' : widget.restaurar ? 'staff.os.confirmarRestauracao' : 'staff.os.confirmarCancelamento')),
          if (!widget.restaurar && !concluido)
            TextField(enabled: !processando, maxLength: 500, onChanged: (v) => motivo = v,
                decoration: InputDecoration(labelText: context.t('staff.os.motivo'))),
          if (erro != null) Text(context.t(erro!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (tecnicos != null && !concluido)
            DropdownButton<String>(
              isExpanded: true, value: escolhido, hint: Text(context.t('staff.os.atribuirOs')),
              items: [for (final e in tecnicos!.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: processando ? null : (v) => setState(() => escolhido = v),
            ),
          if (processando) const LinearProgressIndicator(),
        ]),
        actions: [
          TextButton(onPressed: processando || concluido ? null : () => Navigator.of(context).pop(false),
              child: Text(context.t('common.back'))),
          FilledButton(onPressed: processando || concluido || (tecnicos != null && escolhido == null) ? null : confirmar,
              child: Text(titulo)),
        ],
      ),
    );
  }
}

Future<void> abrirAssistenciasCanceladas(BuildContext context, AtendimentoTecnicoService service) async {
  await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => _Canceladas(service: service)));
}

class _Canceladas extends StatefulWidget {
  const _Canceladas({required this.service});
  final AtendimentoTecnicoService service;
  @override
  State<_Canceladas> createState() => _CanceladasState();
}

mixin ConsultaAssistenciasCanceladas<T extends StatefulWidget> on State<T> {
  AtendimentoTecnicoService get service;
  Future<List<AtendimentoTecnicoModel>>? ordens;
  (String?, String?, bool, bool)? escopo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final acesso = Provider.of<ColaboradorAutorizacoesProvider>(context);
    final atual = (acesso.empresaIdCarregada, acesso.idUnicoDoUsuarioCarregado,
        acesso.temAcaoOs('RESTAURAR'), acesso.temAcaoOs('CONSULTAR_TODAS'));
    if (escopo == atual) return;
    escopo = atual;
    ordens = atual.$3 ? service.listar(status: 'CANCELED') : null;
  }

  void recarregar() {
    if (escopo?.$3 != true) return;
    setState(() {
      ordens = service.listar(status: 'CANCELED');
    });
  }

}

class _CanceladasState extends State<_Canceladas> with ConsultaAssistenciasCanceladas<_Canceladas>, NomesAtuais<_Canceladas> {
  @override
  void atualizarNomes(CadastroAlterado tipo) => recarregar();

  @override
  AtendimentoTecnicoService get service => widget.service;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('staff.os.canceladas'))),
      body: ordens == null
          ? Center(child: context.watch<ColaboradorAutorizacoesProvider>().loading
              ? const CircularProgressIndicator() : Text(context.t('staff.os.nenhuma')))
          : FutureBuilder<List<AtendimentoTecnicoModel>>(
              future: ordens, builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return Center(child: TextButton(onPressed: recarregar, child: Text(context.t('space.retry'))));
                final lista = snapshot.data ?? [];
                if (lista.isEmpty) return Center(child: Text(context.t('staff.os.semCanceladas')));
                return ListView.builder(itemCount: lista.length, itemBuilder: (context, index) {
                  final os = lista[index];
                  return ListTile(title: Text(os.numero), subtitle: Text(os.nomeClienteSnapshot ?? ''),
                    trailing: IconButton(icon: const Icon(Icons.restore), tooltip: context.t('staff.os.restaurar'),
                      onPressed: () async {
                        if (await confirmarAcaoAssistencia(context, os, widget.service, restaurar: true) && mounted) recarregar();
                      }),
                  );
                });
              }),
    );
  }
}
