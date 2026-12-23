import 'package:sixpos/l10n/six_i18n.dart';
import 'package:flutter/material.dart';

class CatalogosMobileScreen extends StatefulWidget {
  const CatalogosMobileScreen({Key? key}) : super(key: key);

  @override
  State<CatalogosMobileScreen> createState() => _CatalogosMobileScreenState();
}

class _CatalogosMobileScreenState extends State<CatalogosMobileScreen> {
  bool selecionarServicos = false;
  bool selecionarPecas = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('interface.catalogos', fallback: 'Catálogos')),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              context.t('interface.aoCriarUmPedidoVoceSempreSelecionaraDoSeu', fallback: 'Ao criar um pedido, você sempre selecionará do seu catálogo.'),
              style: TextStyle(fontSize: 14),
            ),
          ),
          SwitchListTile(
            title: Text(context.t('interface.sempreSelecionarServicosDoCatalogo', fallback: 'Sempre selecionar serviços do catálogo')),
            value: selecionarServicos,
            activeColor: Theme.of(context).colorScheme.primary,
            onChanged: (value) {
              setState(() {
                selecionarServicos = value;
              });
            },
          ),
          SwitchListTile(
            title: Text(context.t('interface.sempreSelecionarPecasDoCatalogo', fallback: 'Sempre selecionar peças do catálogo')),
            value: selecionarPecas,
            activeColor: Theme.of(context).colorScheme.primary,
            onChanged: (value) {
              setState(() {
                selecionarPecas = value;
              });
            },
          ),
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
              // salvar preferências de catálogo
            },
            child: const Text("salvar"),
          ),
        ),
      ),
    );
  }
}
