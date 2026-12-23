import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/today_query.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/providers/produtos_list_provider.dart';
import '../components/today_actions.dart';
import 'agenda_financeira_mobile_screen.dart';
import 'atendimentos_tecnicos_mobile_screen.dart';
import 'produto_list_mobile_screen_base.dart';
import 'today_reservations_mobile.dart';

class TodayMobileRoute extends StatefulWidget {
  const TodayMobileRoute({super.key, required this.query});
  final TodayQuery query;

  @override
  State<TodayMobileRoute> createState() => _TodayMobileRouteState();
}

class _TodayMobileRouteState extends State<TodayMobileRoute> {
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
      WorkspaceHomeSection.financial => AgendaFinanceiraMobileScreen(
        espacoInicial: 'EMPRESA',
        today: query,
      ),
      WorkspaceHomeSection.technicalServices =>
        AtendimentosTecnicosMobileScreen(today: query),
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
          child: ProdutolistMobileScreen(
            exibirInformacoesEstoque: true,
            today: query,
          ),
        ),
      WorkspaceHomeSection.reservations => TodayReservationsMobile(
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
