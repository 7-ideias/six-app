import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sixpos/presentation/components/web/agenda_financeira_lancamento_card_web.dart';

void main() {
  Map<String, dynamic> lancamento({
    String tipo = 'receber',
    String status = 'Vencido',
    double original = 150,
    double confirmado = 0,
    double restante = 150,
    String origem = 'VENDA',
    List<String> acoes = const [
      'Editar',
      'Liquidar',
      'Registrar parcial',
      'Detalhes',
    ],
  }) => {
    'id': 'exemplo-1',
    'tipo': tipo,
    'descricao': tipo == 'receber' ? 'Venda' : 'Aluguel',
    'codigoOperacao': '1791391599398',
    'contato': 'Não informado',
    'vencimento': '07/10/2026',
    'dataCompetencia': '2026-10-01',
    'formaPagamento': 'Bufunfa',
    'origem': origem,
    'status': status,
    'valorOriginal': original,
    'valorConfirmado': confirmado,
    'valorRestante': restante,
    'acoes': acoes,
  };

  Future<void> montar(
    WidgetTester tester, {
    required Map<String, dynamic> item,
    double width = 1350,
    bool exibirValorConfirmado = false,
    void Function(String acao)? onAcao,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        supportedLocales: const [Locale('pt')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AgendaFinanceiraLancamentoCardWeb(
              item: item,
              exibirValorConfirmado: exibirValorConfirmado,
              formatarMoeda: (n) => 'R\$ ${n.toStringAsFixed(2)}',
              onDuplicar: () => onAcao?.call('duplicar'),
              onDetalhes: () => onAcao?.call('detalhes'),
              onEditar: () => onAcao?.call('editar'),
              onLiquidar: () => onAcao?.call('liquidar'),
              onRegistrarParcial: () => onAcao?.call('parcial'),
              onCancelar: () => onAcao?.call('cancelar'),
              onExcluir: () => onAcao?.call('excluir'),
              onComprovante: () => onAcao?.call('comprovante'),
            ),
          ),
        ),
      ),
    );
  }

  for (final (origem, permitido, visivel) in [
    ('ATENDIMENTO_TECNICO', false, false),
    ('RECEITA_MANUAL', false, false),
    ('VENDA', true, false),
    ('DESPESA_MANUAL', true, true),
  ]) {
    testWidgets('menu de duplicação: $origem, elegível=$permitido', (tester) async {
      await montar(tester, item: {...lancamento(origem: origem), 'duplicacaoPermitida': permitido});
      await tester.tap(find.byKey(const Key('agenda-card-menu')));
      await tester.pumpAndSettle();
      expect(find.text('Duplicar lançamento'), visivel ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('Web vencido mostra valor e CTAs na mesma faixa horizontal', (
    tester,
  ) async {
    final eventos = <String>[];
    await montar(tester, item: lancamento(), onAcao: eventos.add);
    expect(find.text('Venda'), findsOneWidget);
    expect(find.text('Vencido'), findsOneWidget);
    expect(find.text('Original: R\$ 150.00'), findsOneWidget);
    expect(find.byKey(const Key('agenda-card-editar')), findsNothing);
    expect(find.byKey(const Key('agenda-card-liquidar')), findsOneWidget);
    expect(find.text('Receber'), findsOneWidget);
    expect(find.text('Não informado'), findsNothing);

    await tester.tap(find.text('Receber'));
    expect(eventos, ['liquidar']);
    await tester.tap(find.byKey(const Key('agenda-card-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('agenda-card-editar')), findsOneWidget);
    await tester.tap(find.text('Editar lançamento'));
    await tester.pumpAndSettle();
    expect(eventos, ['liquidar', 'editar']);

    final liquidarY = tester
        .getTopLeft(find.byKey(const Key('agenda-card-liquidar')))
        .dy;
    final originalY = tester.getTopLeft(find.text('Original: R\$ 150.00')).dy;
    expect((liquidarY - originalY).abs(), lessThan(48));
  });

  testWidgets(
    'CTA Receber e Comprovante possuem mesma largura, altura e alinhamento',
    (tester) async {
      await montar(tester, item: lancamento());
      final ctaReceber = find.byKey(const Key('agenda-card-liquidar'));
      final tamanhoReceber = tester.getSize(ctaReceber);
      final posicaoReceber = tester.getTopLeft(ctaReceber);
      expect(tamanhoReceber, const Size(152, 48));

      await montar(
        tester,
        item: lancamento(
          status: 'Recebido',
          original: 100,
          confirmado: 100,
          restante: 0,
          acoes: ['Detalhes'],
        ),
      );
      final ctaComprovante = find.byKey(const Key('agenda-card-comprovante'));
      expect(tester.getSize(ctaComprovante), tamanhoReceber);
      final posicaoComprovante = tester.getTopLeft(ctaComprovante);
      expect(posicaoComprovante.dx, closeTo(posicaoReceber.dx, 0.1));
      expect(posicaoComprovante.dy, closeTo(posicaoReceber.dy, 0.1));
    },
  );

  testWidgets('Sem recebimento nao mostra forma de pagamento prevista', (
    tester,
  ) async {
    await montar(
      tester,
      item: lancamento(original: 150, confirmado: 0, restante: 150),
    );
    expect(find.text('Bufunfa'), findsNothing);
    expect(find.textContaining('Vencimento: 07/10/2026'), findsOneWidget);
  });

  testWidgets('Web nunca exibe forma de pagamento nos cards, mesmo recebidos', (
    tester,
  ) async {
    for (final situacao
        in <({String status, double confirmado, double restante})>[
          (status: 'Vencido', confirmado: 0, restante: 150),
          (status: 'Parcial', confirmado: 50, restante: 100),
          (status: 'Recebido', confirmado: 150, restante: 0),
        ]) {
      await montar(
        tester,
        item: lancamento(
          status: situacao.status,
          original: 150,
          confirmado: situacao.confirmado,
          restante: situacao.restante,
        ),
      );
      expect(find.textContaining('Bufunfa', findRichText: true), findsNothing);
      expect(find.textContaining('Vencimento: 07/10/2026'), findsOneWidget);
    }
  });

  testWidgets('Despesa exibe Pagar e seta de saida', (tester) async {
    final eventos = <String>[];
    await montar(
      tester,
      item: lancamento(
        tipo: 'pagar',
        status: 'Pendente',
        original: 1000,
        restante: 1000,
        origem: 'DESPESA_MANUAL',
      ),
      onAcao: eventos.add,
    );
    expect(find.text('Pagar'), findsOneWidget);
    expect(find.text('Receber'), findsNothing);
    expect(find.byIcon(Icons.north_east_rounded), findsOneWidget);
    await tester.tap(find.text('Pagar'));
    expect(eventos, ['liquidar']);
  });

  testWidgets('Parcial prioriza saldo restante e parcial permanece no menu', (
    tester,
  ) async {
    final eventos = <String>[];
    await montar(
      tester,
      item: lancamento(
        status: 'Parcial',
        original: 300,
        confirmado: 100,
        restante: 200,
      ),
      onAcao: eventos.add,
    );
    expect(find.text('Receber'), findsOneWidget);
    expect(find.text('Receber restante'), findsNothing);
    expect(
      tester.getSize(find.byKey(const Key('agenda-card-liquidar'))),
      const Size(152, 48),
    );
    expect(find.text('R\$ 200.00'), findsOneWidget);
    expect(find.byKey(const Key('agenda-card-editar')), findsNothing);
    await tester.tap(find.byKey(const Key('agenda-card-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar parcial'));
    expect(eventos, ['parcial']);
  });

  testWidgets('indicadores Parcial e Recebido mantem mesmo tamanho e coluna', (
    tester,
  ) async {
    await montar(
      tester,
      item: lancamento(
        status: 'Parcial',
        original: 150,
        confirmado: 95,
        restante: 55,
      ),
    );
    final parcial = find.byKey(const Key('agenda-card-status'));
    final tamanhoParcial = tester.getSize(parcial);
    final posicaoParcial = tester.getTopLeft(parcial);
    expect(tamanhoParcial, const Size(120, 34));

    await montar(
      tester,
      item: lancamento(
        status: 'Recebido',
        original: 150,
        confirmado: 150,
        restante: 0,
        acoes: ['Detalhes'],
      ),
    );
    final recebido = find.byKey(const Key('agenda-card-status'));
    expect(tester.getSize(recebido), tamanhoParcial);
    final posicaoRecebido = tester.getTopLeft(recebido);
    expect(posicaoRecebido.dx, closeTo(posicaoParcial.dx, 0.1));
    expect(posicaoRecebido.dy, closeTo(posicaoParcial.dy, 0.1));
  });

  testWidgets('CTA parcial alinha com CTA de recebimento pendente', (
    tester,
  ) async {
    await montar(
      tester,
      item: lancamento(
        status: 'Vencido',
        original: 300,
        confirmado: 0,
        restante: 300,
      ),
    );
    final pendente = find.byKey(const Key('agenda-card-liquidar'));
    final tamanhoPendente = tester.getSize(pendente);
    final posicaoPendente = tester.getTopLeft(pendente);

    await montar(
      tester,
      item: lancamento(
        status: 'Parcial',
        original: 300,
        confirmado: 100,
        restante: 200,
      ),
    );
    final parcial = find.byKey(const Key('agenda-card-liquidar'));
    expect(find.text('Receber'), findsOneWidget);
    expect(tester.getSize(parcial), tamanhoPendente);
    expect(tester.getTopLeft(parcial).dx, closeTo(posicaoPendente.dx, 0.1));
    expect(tester.getTopLeft(parcial).dy, closeTo(posicaoPendente.dy, 0.1));
  });

  testWidgets('Despesa parcial utiliza CTA Pagar sem texto truncado', (
    tester,
  ) async {
    await montar(
      tester,
      item: lancamento(
        tipo: 'pagar',
        status: 'Parcial',
        original: 300,
        confirmado: 100,
        restante: 200,
      ),
    );
    expect(find.text('Pagar'), findsOneWidget);
    expect(find.text('Pagar restante'), findsNothing);
    expect(
      tester.getSize(find.byKey(const Key('agenda-card-liquidar'))),
      const Size(152, 48),
    );
  });

  for (final status in ['Pago', 'Recebido', 'Parcial']) {
    testWidgets('$status permite edição cadastral quando autorizada pela API', (
      tester,
    ) async {
      final eventos = <String>[];
      await montar(
        tester,
        item: lancamento(
          status: status,
          origem: 'DESPESA_MANUAL',
          confirmado: 100,
          restante: 0,
          acoes: ['Detalhes', 'Editar'],
        ),
        onAcao: eventos.add,
      );
      await tester.tap(find.byKey(const Key('agenda-card-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar lançamento'));
      expect(eventos, ['editar']);
      expect(find.byKey(const Key('agenda-card-liquidar')), findsNothing);
    });
  }

  testWidgets('Venda recebida exibe somente comprovante e detalhes', (
    tester,
  ) async {
    final eventos = <String>[];
    await montar(
      tester,
      item: lancamento(
        status: 'Recebido',
        original: 100,
        confirmado: 100,
        restante: 0,
        acoes: ['Detalhes'],
      ),
      onAcao: eventos.add,
    );
    expect(find.text('Recebido'), findsOneWidget);
    expect(find.byKey(const Key('agenda-card-liquidar')), findsNothing);
    expect(find.byKey(const Key('agenda-card-editar')), findsNothing);
    expect(find.byKey(const Key('agenda-card-comprovante')), findsOneWidget);
    await tester.tap(find.text('Comprovante'));
    expect(eventos, ['comprovante']);
  });

  testWidgets('Acoes respeitam a permissoes da API e cancelamento no menu', (
    tester,
  ) async {
    final eventos = <String>[];
    await montar(
      tester,
      item: lancamento(acoes: ['Detalhes', 'Cancelar']),
      onAcao: eventos.add,
    );
    expect(find.byKey(const Key('agenda-card-editar')), findsNothing);
    expect(find.byKey(const Key('agenda-card-liquidar')), findsNothing);
    await tester.tap(find.byKey(const Key('agenda-card-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar ocorrência'));
    expect(eventos, ['cancelar']);
  });

  testWidgets('Largura intermediaria reorganiza acoes sem overflow', (
    tester,
  ) async {
    await montar(tester, item: lancamento(), width: 830);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('agenda-card-liquidar')), findsOneWidget);
  });

  testWidgets('Largura estreita preserva botoes e descricao legivel', (
    tester,
  ) async {
    await montar(tester, item: lancamento(), width: 520);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('agenda-card-liquidar')), findsOneWidget);
    expect(find.text('Venda'), findsOneWidget);
  });
  testWidgets('Avulso permite excluir pelo menu da lista', (tester) async {
    final eventos = <String>[];
    await montar(
      tester,
      item: lancamento(origem: 'DESPESA_MANUAL'),
      onAcao: eventos.add,
    );
    await tester.tap(find.byKey(const Key('agenda-card-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir lançamento'));
    expect(eventos, ['excluir']);
  });

  testWidgets('Recorrente oferece cancelamento sem exclusão definitiva', (
    tester,
  ) async {
    final item = lancamento(acoes: ['Detalhes', 'Cancelar'])
      ..['serieRecorrenciaId'] = 'serie-1'
      ..['recorrente'] = true;
    await montar(tester, item: item);
    await tester.tap(find.byKey(const Key('agenda-card-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar ocorrência'), findsOneWidget);
    expect(find.text('Excluir lançamento'), findsNothing);
  });

  testWidgets(
    'Cancelado informa valor histórico e não oferece ações financeiras',
    (tester) async {
      await montar(
        tester,
        item: lancamento(status: 'Cancelado', acoes: ['Liquidar', 'Cancelar']),
      );
      expect(find.text('Valor original'), findsOneWidget);
      expect(find.text('Sem efeito no saldo'), findsOneWidget);
      expect(find.byIcon(Icons.block_outlined), findsWidgets);
      expect(find.byKey(const Key('agenda-card-liquidar')), findsNothing);
      await tester.tap(find.byKey(const Key('agenda-card-menu')));
      await tester.pumpAndSettle();
      expect(find.text('Excluir lançamento'), findsNothing);
      expect(find.text('Cancelar ocorrência'), findsNothing);
      expect(find.text('Detalhes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Quitado destaca dinheiro efetivo com desconto ou acréscimo', (
    tester,
  ) async {
    for (final tipo in ['pagar', 'receber']) {
      for (final valor in [1352.57, 1700.0]) {
        await montar(
          tester,
          item: lancamento(
            tipo: tipo,
            status: tipo == 'pagar' ? 'Pago' : 'Recebido',
            original: 1680,
            confirmado: valor,
            restante: 0,
          ),
        );
        expect(find.text('R\$ ${valor.toStringAsFixed(2)}'), findsOneWidget);
        expect(find.text('Original: R\$ 1680.00'), findsOneWidget);
        expect(find.byKey(const Key('agenda-card-liquidar')), findsNothing);
      }
    }
  });

  testWidgets('Confirmados destaca a baixa parcial, agenda destaca o saldo', (
    tester,
  ) async {
    final item = lancamento(
      status: 'Parcial',
      original: 1680,
      confirmado: 1000,
      restante: 352.57,
    );
    await montar(tester, item: item, exibirValorConfirmado: true);
    expect(find.text('R\$ 1000.00'), findsOneWidget);
    expect(find.text('Original: R\$ 1680.00'), findsOneWidget);
    await montar(tester, item: item);
    expect(find.text('R\$ 352.57'), findsOneWidget);
  });
}
