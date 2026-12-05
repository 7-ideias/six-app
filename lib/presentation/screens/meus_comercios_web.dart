import 'package:flutter/material.dart';
import '../../data/models/colaborador_convite_model.dart';
import '../../l10n/comercios_conta_texts.dart';
import '../../l10n/login_company_texts.dart';
import '../controllers/comercios_conta_controller.dart';

class MeusComerciosWeb extends StatefulWidget {
  const MeusComerciosWeb({super.key});
  @override
  State<MeusComerciosWeb> createState() => _MeusComerciosWebState();
}

class _MeusComerciosWebState extends State<MeusComerciosWeb> {
  final state = ComerciosContaController();
  final nome = TextEditingController();
  @override
  void dispose() {
    nome.dispose();
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String text(String key) => comercioContaText(context, key);
    return ListenableBuilder(listenable: state, builder: (context, _) {
      final criado = state.comercioCriado;
      if (criado != null) {
        return AlertDialog(
          scrollable: true,
          icon: Icon(Icons.check_circle_rounded, size: 48, color: Theme.of(context).brightness == Brightness.dark
                ? Colors.greenAccent.shade100 : Colors.green.shade800),
          title: Text(text('created')),
          content: SizedBox(width: 400, child: Text(text('loginAgain').replaceAll('{nome}', criado))),
          actions: [FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(text('gotIt')),
            )],
        );
      }
      return PopScope(canPop: !state.enviando, child: AlertDialog(scrollable: true, title: Text(text('title')),
        content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FutureBuilder<List<EmpresaVinculoWebModel>>(
            future: state.comercios,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TextButton(onPressed: state.recarregar, child: Text(text('retry')));
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              return Column(children: [
                for (final item in snapshot.data!.where((v) => v.ativo))
                  ListTile(leading: const Icon(Icons.storefront_outlined),
                    title: Text(item.nomeFantasia), subtitle: Text(LoginCompanyTexts(context).role(item.papel))),
              ]);
            },
          ),
          const SizedBox(height: 16),
          TextField(controller: nome, enabled: !state.enviando, maxLength: 100,
              decoration: InputDecoration(labelText: text('name')),
              onChanged: state.atualizarNome),
          Text(text('trial')),
          if (state.mensagem != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Semantics(liveRegion: true, child: Text(text(state.mensagem!)))),
          const SizedBox(height: 12),
          FilledButton(onPressed: state.enviando || state.nome.isEmpty ? null : state.criar, child: Text(text('create'))),
        ])),
        actions: [TextButton(onPressed: state.enviando ? null : () => Navigator.pop(context), child: Text(text('close')))]));
    });
  }
}
