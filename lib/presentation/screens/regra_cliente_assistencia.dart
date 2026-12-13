import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';

class RegraClienteAssistencia extends StatefulWidget {
  const RegraClienteAssistencia({super.key});

  @override
  State<RegraClienteAssistencia> createState() =>
      _RegraClienteAssistenciaState();
}

class _RegraClienteAssistenciaState extends State<RegraClienteAssistencia> {
  final _service = AtendimentoTecnicoService();
  bool? _valor;
  bool _ocupado = false;
  bool _erro = false;
  String? _empresa;
  int _versao = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final acesso = Provider.of<ColaboradorAutorizacoesProvider>(context);
    final empresa = acesso.ehAdministrador ? acesso.empresaIdCarregada : null;
    if (_empresa == empresa) return;
    _empresa = empresa;
    _versao++;
    _valor = null;
    if (empresa != null) _executar();
  }

  Future<void> _executar([bool? valor]) async {
    final versao = ++_versao;
    setState(() {
      _ocupado = true;
      _erro = false;
    });
    try {
      final salvo = await _service.regraCliente(exigirCliente: valor);
      if (mounted && versao == _versao) setState(() => _valor = salvo);
    } catch (_) {
      if (mounted && versao == _versao) setState(() => _erro = true);
    } finally {
      if (mounted && versao == _versao) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_empresa == null) return const SizedBox.shrink();
    if (_erro) {
      return ListTile(
        title: Text(context.t('os.rule.error')),
        trailing: TextButton(
          onPressed: () => _executar(),
          child: Text(context.t('os.rule.retry')),
        ),
      );
    }
    return Column(
      children: [
        if (_ocupado) const LinearProgressIndicator(),
        if (_valor != null)
          SwitchListTile(
            title: Text(context.t('os.rule.require')),
            value: _valor!,
            onChanged: _ocupado ? null : _executar,
          ),
      ],
    );
  }
}
