import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/categoria_catalogo_model.dart';
import 'package:sixpos/data/services/categoria_catalogo/categoria_catalogo_api_client.dart';
import 'package:sixpos/presentation/components/web/six_web_empty_state_card.dart';
import 'package:sixpos/presentation/components/web_dashboard_widgets.dart';
import 'package:sixpos/presentation/screens/categorias_produtos_servicos_web_page.dart';

class _Api extends Fake implements CategoriaCatalogoApiClient {
  final response = Completer<CategoriaCatalogoListResponse>();

  @override
  Future<CategoriaCatalogoListResponse> listarCategorias() => response.future;
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'Categorias aguarda a resposta antes do primeiro cadastro em $brightness',
      (tester) async {
        final api = _Api();
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: CategoriasProdutosServicosWebPage(apiClient: api),
          ),
        );
        expect(find.byType(SixWebLoadingBlock), findsOneWidget);
        expect(find.byType(SixWebEmptyStateCard), findsNothing);
        expect(find.text('Busca e filtros'), findsNothing);
        expect(find.byType(FilledButton), findsNothing);

        api.response.complete(
          const CategoriaCatalogoListResponse(
            idUnicoDaEmpresa: 'empresa',
            total: 0,
            categorias: [],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SixWebEmptyStateCard), findsOneWidget);
        expect(find.byType(SixWebLoadingBlock), findsNothing);
        expect(find.text('Busca e filtros'), findsNothing);
        expect(find.byType(FilledButton), findsOneWidget);
      },
    );
  }
}
