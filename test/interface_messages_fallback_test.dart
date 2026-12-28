import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/l10n/interface_messages.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/l10n/web_i18n_store.dart';

const keys = [
  'agenda.costCenter.none',
  'cards.catalogEmpty',
  'cards.catalogHint',
  'cards.catalogSearch',
  'cards.catalogSelect',
  'chatSupport.delegate.error',
  'chatSupport.delegate.hint',
  'chatSupport.delegate.title',
  'chatSupport.mobile.inboxTitle',
  'chatSupport.web.inboxTitle',
  'colaboradores.loadListError',
  'financialBrand.bank',
  'financialBrand.bankHint',
  'financialBrand.cash',
  'financialBrand.chooseBank',
  'financialBrand.chooseOperator',
  'financialBrand.emptyAccountsText',
  'financialBrand.emptyAccountsTitle',
  'financialBrand.emptyMachinesText',
  'financialBrand.emptyMachinesTitle',
  'financialBrand.firstAccount',
  'financialBrand.firstMachine',
  'financialBrand.manual',
  'financialBrand.noDestination',
  'financialBrand.operatorHint',
  'financialBrand.paymentDestination',
  'financialBrand.searchBank',
  'financialBrand.searchOperator',
  'financialBrand.terminal',
  'financialBrand.wallet',
  'machine.CANCELADO',
  'machine.PREVISTO',
  'machine.RECEBIDO',
  'machine.actualAmount',
  'machine.confirm',
  'machine.destinationHint',
  'machine.destinations',
  'machine.expectedDate',
  'machine.fee',
  'machine.future',
  'machine.gross',
  'machine.machine',
  'machine.net',
  'machine.operator',
  'machine.receivablesHint',
  'machine.reverse',
  'machine.reverseHint',
  'machine.review',
  'machine.split',
  'produto.fields.unitCategory',
  'space.MAQUININHAS',
  'web.navigation.people.suppliers',
  'web.navigation.visualAssets',
];

void main() {
  const labels = {
    'pt': [
      'Fornecedores',
      'Imagens',
      'Valor líquido',
      'Sem centro de custos',
      'Categoria da unidade',
    ],
    'en': [
      'Suppliers',
      'Images',
      'Net amount',
      'No cost center',
      'Unit category',
    ],
    'es': [
      'Proveedores',
      'Imágenes',
      'Importe neto',
      'Sin centro de costos',
      'Categoría de la unidad',
    ],
  };

  testWidgets(
    'Resolve o catálogo local ao trocar de idioma sem pacote remoto',
    (tester) async {
      for (final entry in labels.entries) {
        final code = entry.key;
        final catalog = interfaceMessages[code]!;
        final resolved = <String, String>{};
        await tester.pumpWidget(
          Localizations(
            locale: Locale(code),
            delegates: const [DefaultWidgetsLocalizations.delegate],
            child: Builder(
              builder: (context) {
                for (final key in keys) {
                  resolved[key] = context.t(key);
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final key in keys) {
          final message = catalog[key];
          expect(message?.trim(), isNotNull, reason: '$code / $key');
          expect(message!.trim(), isNotEmpty, reason: '$code / $key');
          expect(resolved[key], isNot(key), reason: '$code / $key');
          expect(
            resolved[key],
            normalizeSixoAppBranding(message),
            reason: '$code / $key',
          );
        }
        expect([
          resolved['web.navigation.people.suppliers'],
          resolved['web.navigation.visualAssets'],
          resolved['machine.net'],
          resolved['agenda.costCenter.none'],
          resolved['produto.fields.unitCategory'],
        ], entry.value);
      }
    },
  );

  testWidgets(
    'Pacote parcial mantém prioridade e completa as chaves ausentes',
    (tester) async {
      final store = SixI18nStore.instance;
      store.setMessages('es-ES', {'machine.net': 'Total depositado'});
      addTearDown(() => store.setMessages('es', {}));
      await tester.pumpWidget(
        Localizations(
          locale: const Locale('es', 'ES'),
          delegates: const [DefaultWidgetsLocalizations.delegate],
          child: Builder(
            builder:
                (context) => Text(
                  '${context.t("machine.net")} / ${context.t("machine.gross")}',
                ),
          ),
        ),
      );
      expect(find.text('Total depositado / Importe bruto'), findsOneWidget);
    },
  );
}
