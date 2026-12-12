import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/fornecedor_cadastro_controller.dart';

class FornecedorCampo extends StatelessWidget {
  const FornecedorCampo(
    this.c,
    this.id, {
    super.key,
    required this.editavel,
    this.fundo,
    this.decoracao,
  });
  final FornecedorCadastroController c;
  final String id;
  final bool editavel;
  final Color? fundo;
  final InputDecoration? decoracao;

  @override
  Widget build(BuildContext context) {
    String t(String k) => context.t('supplier.$k');
    final pf = c.tipo == 'PF';
    final label = switch (id) {
      'nome' => "${t(pf ? 'personalName' : 'nome')} *",
      'documento' when c.brasil => pf ? 'CPF' : 'CNPJ',
      'cep' when c.brasil => 'CEP',
      _ => t(id),
    };
    final entrada = EntradaPessoa(
      CampoPessoa.values.byName(id),
      brasil: c.brasil,
      pj: !pf,
    );
    return TextFormField(
      key: Key('fornecedor-campo-$id'),
      controller: c.campos[id],
      enabled: editavel && !c.salvando,
      onChanged: (_) => c.digitou(id),
      keyboardType: switch (id) {
        'telefone' => TextInputType.phone,
        'email' => TextInputType.emailAddress,
        'cep' when c.brasil => TextInputType.number,
        _ => null,
      },
      maxLength: entrada.limite,
      inputFormatters: [entrada],
      buildCounter: EntradaPessoa.contador,
      autocorrect: id != 'email',
      enableSuggestions: id != 'email',
      maxLines: const {'condicoesPagamento': 2, 'observacoes': 3}[id] ?? 1,
      decoration: (decoracao ??
              InputDecoration(
                filled: true,
                fillColor: fundo,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ))
          .copyWith(
            labelText: label,
            errorMaxLines: 3,
            errorText: id == 'documento' && c.duplicado ? t('duplicate') : null,
            suffixIcon:
                id != 'cep' || !c.brasil || !editavel
                    ? null
                    : c.consultando
                    ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                    : IconButton(
                      tooltip: t('lookup'),
                      icon: const Icon(Icons.search_rounded),
                      onPressed: c.salvando ? null : c.preencherCep,
                    ),
            helperText: id == 'cep' && c.falhaCep ? t('manual') : null,
            helperMaxLines: 3,
          ),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) {
        if (id == 'nome' && !c.tem('nome')) return t('required');
        if (id == 'email' && c.emailInvalido) return t('invalid');
        return null;
      },
    );
  }
}
