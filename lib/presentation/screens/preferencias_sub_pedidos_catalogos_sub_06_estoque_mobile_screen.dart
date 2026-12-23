import 'package:sixpos/l10n/six_i18n.dart';
import 'package:flutter/material.dart';

class EstoqueMobileScreen extends StatefulWidget {
  const EstoqueMobileScreen({Key? key}) : super(key: key);

  @override
  State<EstoqueMobileScreen> createState() => _EstoqueMobileScreenState();
}

class _EstoqueMobileScreenState extends State<EstoqueMobileScreen> {
  bool controleEstoque = true;
  String? statusSelecionado = 'Pendente';

  final Map<String, Color> statusColors = {
    'Pendente': Colors.orange,
    'Aguardando aprovação': Colors.orange,
    'Aprovado': Colors.blue,
    'Em andamento': Colors.blue,
    'Aguardando pagamento': Colors.blue,
    'Enviado': Colors.blue,
    'Concluído': Colors.green,
    'Garantia': Colors.green,
    'Cancelado': Colors.red,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('interface.estoqueDePecas', fallback: 'Estoque de Peças')),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text(context.t('interface.controleDeEstoque', fallback: 'Controle de estoque')),
            value: controleEstoque,
            activeColor: Theme.of(context).colorScheme.primary,
            onChanged: (value) {
              setState(() {
                controleEstoque = value;
              });
            },
          ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  "Escolha qual status do pedido vai indicar que suas peças não estão mais no estoque.",
                  style: TextStyle(fontSize: 14),
                ),
              ),
              Icon(
                Icons.info_outline,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...statusColors.entries.map((entry) {
            return RadioListTile<String>(
              title: Row(
                children: [
                  Icon(Icons.circle, size: 12, color: entry.value),
                  const SizedBox(width: 8),
                  Text(entry.key),
                ],
              ),
              value: entry.key,
              groupValue: statusSelecionado,
              activeColor: Theme.of(context).colorScheme.primary,
              onChanged: (value) {
                setState(() {
                  statusSelecionado = value;
                });
              },
            );
          }).toList(),
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              foregroundColor:
                  Theme.of(context).colorScheme.onPrimaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              // salvar configuração de estoque
            },
            child: const Text("salvar"),
          ),
        ),
      ),
    );
  }
}
