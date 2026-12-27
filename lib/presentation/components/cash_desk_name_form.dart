import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/caixa_models.dart';
import '../../domain/services/caixa/caixa_service.dart';
import '../../l10n/six_i18n.dart';

class CashDeskNameForm extends StatefulWidget {
  const CashDeskNameForm({super.key, required this.service, required this.existing, this.current});

  final CaixaOuGuiche? current;
  final CaixaService service;
  final List<CaixaOuGuiche> existing;

  @override
  State<CashDeskNameForm> createState() => _CashDeskNameFormState();
}

class _CashDeskNameFormState extends State<CashDeskNameForm> {
  static const _maxLength = LimiteEntrada.caixa;

  late String _name = widget.current?.nome ?? '';
  bool get _overLimit => _name.characters.length > _maxLength;
  bool get _canSave =>
      !_saving &&
      !_overLimit &&
      _name.trim().isNotEmpty &&
      _name.trim() != widget.current?.nome.trim();
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    final name = _name.trim();
    if (!_canSave) return;
    if (widget.existing.any((desk) => desk.id != widget.current?.id && desk.nome.trim().toLowerCase() == name.toLowerCase())) {
      setState(() => _error = 'cashDesk.create.duplicate');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final current = widget.current;
      final desk = current == null
          ? await widget.service.criarCaixaOuGuiche(name)
          : await widget.service.editarCaixaOuGuiche(id: current.id, nome: name);
      if (mounted) Navigator.of(context).pop(desk);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = widget.current == null ? 'cashDesk.create.failed' : 'cashDesk.rename.failed';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: widget.current?.nome,
            autofocus: true,
            maxLength: _maxLength,
            // Let users shorten legacy names without cutting off the suffix.
            maxLengthEnforcement: _overLimit
                ? MaxLengthEnforcement.none
                : MaxLengthEnforcement.enforced,
            inputFormatters: [
              if (_overLimit)
                TextInputFormatter.withFunction((oldValue, newValue) =>
                    newValue.text.characters.length < oldValue.text.characters.length
                        ? newValue
                        : oldValue),
            ],
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: context.t('cashDesk.create.name'),
              errorText: _error == null ? null : context.t(_error!),
            ),
            onChanged: (value) => setState(() {
              _name = value;
              _error = null;
            }),
            onFieldSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: Text(context.t('common.cancel')),
              ),
              FilledButton(
                onPressed: _canSave ? _save : null,
                child: _saving
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(context.t('common.save')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
