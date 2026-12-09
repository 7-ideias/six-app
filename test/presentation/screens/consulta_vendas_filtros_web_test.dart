import 'package:flutter/material.dart';
import 'package:sixpos/presentation/components/consulta_numero_venda.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/data/models/consulta_vendas_models.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/providers/usuario_provider.dart';
import 'package:sixpos/data/services/vendas/consulta_vendas_api_client.dart';
import 'package:sixpos/presentation/screens/consulta_vendas_web_page.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/presentation/screens/consulta_vendas_mobile_screen.dart';

class _Vendas implements ConsultaVendasApiClient {
  _Vendas([this.payload = const {}]);
  final Map<String, dynamic> payload;
  final consultas = <ConsultaVendasFiltro>[];

  @override
  Future<ConsultaVendasResponse> consultar(ConsultaVendasFiltro filtro) async {
    consultas.add(filtro);
    return ConsultaVendasResponse.fromJson(payload);
  }

  final detalhes = <String>[];

  @override
  Future<VendaDetalheResponse> detalhar(String identificador) async {
    detalhes.add(identificador);
    if (identificador == '1796672302913') {
      return VendaDetalheResponse.fromJson({
        'resumo': {'idOperacao': 'id-antigo', 'codigoOperacao': identificador, 'nomeCliente': 'Michelli'},
        'descricao': 'Venda fora do período',
      });
    }
    throw const ConsultaVendasApiException(codigo: '404', mensagem: 'Ausente', statusCode: 404);
  }
}

Finder _campo(String nome) => find.byKey(ValueKey('sales-filter-$nome'));

void main() {
  for (final mobile in [false, true]) {
    testWidgets('Busca exata funciona fora da lista e preserva filtros (mobile=$mobile)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final api = _Vendas({
        'vendas': [{'idOperacao': 'anterior', 'codigoOperacao': '1796672302900', 'nomeCliente': 'Cliente anterior'}],
        'totalElementos': 1, 'totalPaginas': 1,
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(mobile ? 420 : 1400, 2200);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => LocaleSettingsProvider(regionalizacaoService: RegionalizacaoService(apiClient: HttpRegionalizacaoApiClient())),
        child: MaterialApp(theme: mobile ? ThemeData.dark() : ThemeData.light(), home: Scaffold(body: mobile
            ? ConsultaVendasMobileScreen(apiClient: api, vendedoresLoader: () async => [])
            : ConsultaVendasWebPage(apiClient: api, vendedoresLoader: () async => []))),
      ));
      final campo = find.descendant(of: find.byType(ConsultaNumeroVenda), matching: find.byType(TextField));
      for (var frame = 0; frame < 30 && campo.evaluate().isEmpty; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.ensureVisible(campo);
      final filtro = mobile
          ? find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText != null)
          : _campo('search');
      for (var frame = 0; frame < 40 && filtro.evaluate().isEmpty; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.enterText(filtro, 'Cabo USB');
      await tester.pump();
      await tester.tap(campo);
      await tester.pump();
      expect(filtro, findsOneWidget);
      final filtrosAntes = api.consultas.length;
      await tester.enterText(campo, '1');
      await tester.pump();
      expect(filtro, findsNothing);
      expect(find.text('Cliente anterior'), findsNothing);
      final lupa = find.descendant(of: campo, matching: find.widgetWithIcon(IconButton, Icons.search));
      expect(tester.widget<IconButton>(lupa).onPressed, isNull);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      expect(api.detalhes, isEmpty);
      await tester.enterText(campo, '1796672302912');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(api.detalhes, ['1796672302912']);
      expect(api.consultas.length, filtrosAntes);
      final limpar = find.descendant(of: campo, matching: find.byIcon(Icons.clear));
      await tester.tap(limpar);
      await tester.pump();
      expect(tester.widget<TextField>(campo).controller!.text, isEmpty);
      expect(limpar, findsNothing);
      expect(tester.widget<TextField>(filtro).controller!.text, 'Cabo USB');
      expect(find.text('Cliente anterior'), findsWidgets);
      await tester.enterText(campo, '1796672302913');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(api.detalhes, ['1796672302912', '1796672302913']);
      expect(find.text('Michelli'), findsWidgets);
      expect(find.text('Cliente anterior'), findsNothing);
      await tester.enterText(campo, '');
      await tester.pump();
      expect(find.text('Michelli'), findsNothing);
      expect(tester.widget<TextField>(filtro).controller!.text, 'Cabo USB');
      expect(find.text('Cliente anterior'), findsWidgets);
      expect(api.consultas.length, filtrosAntes);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
    testWidgets('Fatura em moeda própria abre detalhe de licença (mobile=$mobile)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final api = _Vendas({
        'vendas': [
          {'idOperacao': 'stripe:in_1', 'codigoOperacao': 'in_1', 'nomeCliente': 'Michelli',
           'statusFinanceiro': 'QUITADA', 'valorTotal': 99.50, 'valorRecebido': 99.50}
        ],
        'licencas': {
          'stripe:in_1': {'plan': 'Professional', 'interval': 'year', 'currency': 'USD',
            'reason': 'subscription_cycle', 'periodStart': '2026-12-01T00:00:00Z', 'periodEnd': '2027-12-01T00:00:00Z'}
        },
        'consultaLicencasDisponivel': true,
        'totalLicencasPorMoeda': {'USD': 99.50}, 'totalElementos': 1, 'totalPaginas': 1
      });
      UsuarioProvider().setUsuario(UsuarioModel.fromJson({'nome': 'Teste'}));
      addTearDown(UsuarioProvider().clear);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(mobile ? 420 : 1400, 2200);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => LocaleSettingsProvider(regionalizacaoService: RegionalizacaoService(apiClient: HttpRegionalizacaoApiClient())),
        child: MaterialApp(home: Scaffold(body: mobile
            ? ConsultaVendasMobileScreen(apiClient: api, vendedoresLoader: () async => [])
            : ConsultaVendasWebPage(apiClient: api, vendedoresLoader: () async => []))),
      ));
      // The mobile shell animates continuously. Wait for the sale itself.
      final row = find.text('Sixo · Professional');
      for (var frame = 0; frame < 30 && row.evaluate().isEmpty; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 500));
      expect(api.consultas.last.toQueryParameters()['incluirLicencas'], ['true']);
      expect(row, findsOneWidget);
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Stripe · in_1'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }

  for (final (width, columns, dark, locale, scale) in [
    (1600.0, 4, false, 'pt', 1.0),
    (1280.0, 4, true, 'en', 1.0),
    (960.0, 2, false, 'es', 1.25),
    (420.0, 1, true, 'pt', 1.0),
  ]) {
    testWidgets('Filtros de vendas em $columns colunas • $width • $locale', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final api = _Vendas();
      UsuarioProvider().setUsuario(UsuarioModel.fromJson({'nome': 'Teste'}));
      addTearDown(UsuarioProvider().clear);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: RegionalizacaoService(
                  apiClient: HttpRegionalizacaoApiClient(),
                ),
              ),
          child: MaterialApp(
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            locale: Locale(locale),
            supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder:
                (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
            home: Scaffold(
              body: ConsultaVendasWebPage(
                apiClient: api,
                vendedoresLoader: () async => [],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final cells = [
        'search',
        'period',
        'sellers',
        'order',
        'finances',
        'returns',
        'min',
        'max',
      ];
      final first = tester.getRect(_campo('search'));
      for (final (i, name) in cells.indexed) {
        final rect = tester.getRect(_campo(name));
        expect(rect.width, closeTo(first.width, 0.01));
        expect(rect.height, closeTo(first.height, 0.01));
        expect(
          rect.left,
          closeTo(first.left + (i % columns) * (first.width + 12), 0.01),
        );
        expect(
          rect.top,
          closeTo(first.top + (i ~/ columns) * (first.height + 12), 0.01),
        );
      }
      for (final name in ['search', 'min', 'max']) {
        final editable = find.descendant(
          of: _campo(name),
          matching: find.byType(EditableText),
        );
        final border = InputDecorator.containerOf(tester.element(editable))!;
        expect(border.size, first.size, reason: 'Borda visível do campo $name');
      }
      if (width == 1600) {
        await tester.enterText(_campo('search'), 'Cabo USB');
        await tester.enterText(_campo('min'), '10');
        await tester.enterText(_campo('max'), '25');
        await tester.ensureVisible(_campo('period'));
        await tester.tap(_campo('period'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Intervalo personalizado').last);
        await tester.pumpAndSettle();
        expect(tester.getSize(_campo('from')), first.size);
        expect(tester.getSize(_campo('to')), first.size);
        final aplicar = find.text('Aplicar filtros');
        await tester.ensureVisible(aplicar);
        await tester.tap(aplicar);
        await tester.pumpAndSettle();
        expect(api.consultas.last.busca, 'Cabo USB');
        expect(api.consultas.last.valorMinimo, 10);
        expect(api.consultas.last.valorMaximo, 25);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
