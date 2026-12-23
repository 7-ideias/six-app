import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/today_query.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/providers/produtos_list_provider.dart';
import '../components/today_actions.dart';
import 'agenda_financeira_web.dart';
import 'atendimentos_tecnicos_lista_web_page.dart';
import 'produto_lista_sub_painel_web.dart';
import 'catalogo_reservas_web.dart';

class TodayWebRoute extends StatefulWidget {
  const TodayWebRoute({super.key, required this.query});
  final TodayQuery query;

  @override
  State<TodayWebRoute> createState() => _TodayWebRouteState();
}

class _TodayWebRouteState extends State<TodayWebRoute> {
  int generation = 0;
  late TodayQuery query = widget.query;

  void clear() {
    query.dispose();
    setState(() {
      query = TodayQuery(widget.query.section, null);
      generation++;
    });
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = switch (query.section) {
      WorkspaceHomeSection.financial => AgendaFinanceiraWeb(
        espacoInicial: 'EMPRESA',
        today: query,
      ),
      WorkspaceHomeSection.technicalServices =>
        AtendimentosTecnicosListaWebPage(today: query),
      WorkspaceHomeSection.stock =>
        ChangeNotifierProvider<ProdutosListProvider<ProdutoModel>>(
          create:
              (_) => ProdutosListProvider<ProdutoModel>(
                fetchFunction:
                    (headers) => ProdutoService().produtosListDoDia(
                      headers,
                      query.indicator,
                    ),
              ),
          child: ProdutoListaBody(exibirInformacoesEstoque: true, today: query),
        ),
      WorkspaceHomeSection.reservations => CatalogoReservasWebPage(
        today: query,
      ),
      WorkspaceHomeSection.cash => throw StateError('cash'),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TodayFilterBar(query: query, clear: clear),
            Expanded(
              child: KeyedSubtree(key: ValueKey(generation), child: content),
            ),
          ],
        ),
      ),
    );
  }
}
