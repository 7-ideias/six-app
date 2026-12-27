import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/categoria_catalogo_model.dart';
import 'package:sixpos/data/services/categoria_catalogo/categoria_catalogo_api_client.dart';
import 'package:sixpos/l10n/six_i18n.dart';

class NovaCategoriaProdutoDialog extends StatefulWidget {
  const NovaCategoriaProdutoDialog({
    super.key,
    required this.api,
    required this.tipo,
    this.pai,
  });

  final CategoriaCatalogoApiClient api;
  final String tipo;
  final CategoriaCatalogoModel? pai;

  @override
  State<NovaCategoriaProdutoDialog> createState() =>
      _NovaCategoriaProdutoDialogState();
}

class _NovaCategoriaProdutoDialogState
    extends State<NovaCategoriaProdutoDialog> {
  final _nome = TextEditingController();
  bool _subcategoria = false;
  final _ficha = TextEditingController();
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _ficha.dispose();
    _nome.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    final nome = _nome.text.trim();
    if (nome.isEmpty) {
      setState(() => _erro = 'catalogCategories.form.nameRequired');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final categoria = await widget.api.cadastrarCategoria(
        CategoriaCatalogoRequest(
          nome: nome,
          descricao: '',
          tipo: widget.tipo,
          ativo: true,
          categoriaPaiId: _subcategoria ? widget.pai?.id : null,
          camposTecnicos:
              _ficha.text
                  .split('\n')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList(),
        ),
      );
      if (mounted) Navigator.of(context).pop(categoria);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erro =
            error is CategoriaCatalogoApiException
                ? switch (error.statusCode) {
                  409 => 'catalogCategories.errors.conflict',
                  403 => 'catalogCategories.errors.companyAccessDenied',
                  401 => 'catalogCategories.errors.sessionExpired',
                  _ => 'catalogCategories.errors.save',
                }
                : 'catalogCategories.errors.save';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: AlertDialog(
        scrollable: true,
        title: Text(context.t('catalogCategories.newCategory')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nome,
              maxLength: EntradaProduto.categoria.limite,
              buildCounter: EntradaPessoa.contador,
              autofocus: true,
              enabled: !_salvando,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _salvar(),
              decoration: InputDecoration(
                labelText: context.t('catalogCategories.form.name'),
                errorText: _erro == null ? null : context.t(_erro!),
                errorMaxLines: 3,
              ),
            ),
            if (widget.pai?.ativo == true)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${context.t("six.subcategoria")} ${widget.pai!.nome}',
                ),
                value: _subcategoria,
                onChanged:
                    _salvando
                        ? null
                        : (v) => setState(() => _subcategoria = v == true),
              ),
            if (widget.tipo == 'PRODUTO')
              TextField(
                controller: _ficha,
                enabled: !_salvando,
                maxLines: 4,
                minLines: 1,
                maxLength: 1200,
                decoration: InputDecoration(
                  labelText: context.t('six.camposTecnicos'),
                  helperText: context.t('six.linhas'),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _salvando ? null : () => Navigator.of(context).pop(),
            child: Text(context.t('common.cancel')),
          ),
          FilledButton(
            onPressed: _salvando ? null : _salvar,
            child:
                _salvando
                    ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : Text(context.t('common.save')),
          ),
        ],
      ),
    );
  }
}
