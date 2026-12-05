import 'package:flutter/material.dart';

import '../../data/services/chat_suporte/chat_suporte_api_client.dart';
import '../../l10n/six_i18n.dart';

class DelegacaoSuporteSwitch extends StatefulWidget {
  const DelegacaoSuporteSwitch({super.key, required this.pessoa});
  final String pessoa;

  @override
  State<DelegacaoSuporteSwitch> createState() => _DelegacaoSuporteSwitchState();
}

class _DelegacaoSuporteSwitchState extends State<DelegacaoSuporteSwitch> {
  final _api = ChatSuporteApiClient();
  bool? _habilitado;
  bool _ocupado = true;
  bool _visivel = true;
  bool _erro = false;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar([bool? valor]) async {
    setState(() => _ocupado = true);
    try {
      final atual = await _api.delegacao(widget.pessoa, habilitar: valor);
      if (mounted) setState(() { _habilitado = atual; _erro = false; });
    } on ChatSuporteApiException catch (e) {
      if (mounted) setState(() {
        _visivel = e.statusCode != 403 && e.statusCode != 404;
        _erro = true;
      });
    } catch (_) {
      if (mounted) setState(() => _erro = true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visivel) return const SizedBox.shrink();
    final titulo = Text(context.t('chatSupport.delegate.title'));
    if (_erro) {
      return ListTile(title: titulo, subtitle: Text(context.t('chatSupport.delegate.error')),
          trailing: IconButton(icon: const Icon(Icons.refresh), onPressed: _ocupado ? null : () => _atualizar()));
    }
    return SwitchListTile.adaptive(
      title: titulo,
      subtitle: Text(context.t('chatSupport.delegate.hint')),
      value: _habilitado ?? false,
      onChanged: _ocupado ? null : (valor) => _atualizar(valor),
    );
  }
}
