import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/screens/cliente_usuario_cadastro_web_dialog.dart';
import 'package:sixpos/presentation/screens/cliente_usuario_cadastro_mobile_screen.dart';
import 'package:sixpos/presentation/screens/colaborador_cadastro_mobile_screen.dart';
import 'package:sixpos/presentation/screens/colaborador_convite_web_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/data/models/fornecedor_usuario_model.dart';
import 'package:sixpos/providers/fornecedor_cadastro_controller.dart';

void main() {
  test('e-mail preserva aliases e rejeita endereços malformados', () {
    final regra = EntradaPessoa(CampoPessoa.email, brasil: true);
    expect(
      regra.formatar(' Joana+loja@example.com '),
      'Joana+loja@example.com',
    );
    expect(emailCadastroValido('joana+loja@sub.example.com'), isTrue);
    for (final email in [
      '',
      'a@',
      'nome@loja',
      'a@@loja.com',
      'a@.com',
      'a@loja..com',
      'a b@loja.com',
      'a@-b.com',
    ]) {
      expect(emailCadastroValido(email), isFalse, reason: email);
    }
  });
  test('máscaras nacionais e entradas internacionais', () {
    expect(
      EntradaPessoa(
        CampoPessoa.documento,
        brasil: true,
      ).formatar('12345678900'),
      '123.456.789-00',
    );
    expect(
      EntradaPessoa(
        CampoPessoa.documento,
        brasil: true,
        pj: true,
      ).formatar('12ABC345000190'),
      '12.ABC.345/0001-90',
    );
    expect(
      EntradaPessoa(CampoPessoa.cep, brasil: true).formatar('88300123'),
      '88300-123',
    );
    expect(
      EntradaPessoa(CampoPessoa.cep, brasil: false).formatar('SW1A 1AA'),
      'SW1A 1AA',
    );
    expect(
      EntradaPessoa(
        CampoPessoa.telefone,
        brasil: true,
      ).formatar('+5547999887766'),
      '+55 (47) 99988-7766',
    );
    expect(
      EntradaPessoa(
        CampoPessoa.telefone,
        brasil: true,
      ).formatar('+48 123 456 789'),
      '+48 123 456 789',
    );
    expect(
      EntradaPessoa(CampoPessoa.dataInicio, brasil: true).formatar('20261211'),
      '2026-12-11',
    );
  });
  test(
    'edição usa máscara sem alterar o documento, telefone ou CEP originais',
    () {
      final f = FornecedorUsuario.fromJson({
        'id': '1',
        'tipoPessoa': 'PJ',
        'documento': '31664477600015',
        'telefone': '35992736863',
        'cep': '88300123',
      });
      final c = FornecedorCadastroController(f, [f], 'BR');
      addTearDown(c.dispose);
      expect(c.valor('documento'), '31.664.477/6000-15');
      expect(c.valor('telefone'), '(35) 99273-6863');
      expect(c.alterado, isFalse);
      expect(c.duplicado, isFalse);
      expect(c.draft.documento, f.documento);
      expect(c.draft.telefone, f.telefone);
      expect(c.draft.cep, f.cep);
    },
  );
  testWidgets('limita colagem e conta grafemas, incluindo emoji', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final entrada = EntradaPessoa(CampoPessoa.numero, brasil: true);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextFormField(
            controller: controller,
            maxLength: entrada.limite,
            buildCounter: EntradaPessoa.contador,
            inputFormatters: [entrada],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField), '👩🏽‍🔧');
    await tester.pump();
    expect(find.text('1/20 · 19 left'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'a' * 30);
    await tester.pump();
    expect(controller.text, 'a' * 20);
    expect(find.text('20/20 · 0 left'), findsOneWidget);
  });
  for (final mobile in [true, false]) {
    for (final cliente in [true, false]) {
      testWidgets('limite e e-mail em cliente=$cliente mobile=$mobile', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize =
            mobile ? const Size(390, 850) : const Size(1500, 1030);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create:
                (_) => LocaleSettingsProvider(regionalizacaoService: _Regiao()),
            child: MaterialApp(
              locale: const Locale('pt', 'BR'),
              supportedLocales: const [Locale('pt', 'BR')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Scaffold(
                body:
                    cliente
                        ? (mobile
                            ? const ClienteUsuarioCadastroMobileScreen()
                            : Builder(
                              builder:
                                  (ctx) => TextButton(
                                    onPressed:
                                        () =>
                                            showClienteUsuarioCadastroWebDialog(
                                              ctx,
                                            ),
                                    child: const Text('Abrir'),
                                  ),
                            ))
                        : (mobile
                            ? const ColaboradorCadastroMobileScreen()
                            : const ColaboradorConviteWebBody()),
              ),
            ),
          ),
        );
        if (cliente && !mobile) await tester.tap(find.text('Abrir'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 1));
        if (cliente && !mobile) {
          final modal = find.byKey(const Key('cliente-modal'));
          expect(tester.getSize(modal).width, 1368);
          expect(tester.getSize(modal).height, closeTo(1030 * .84, .01));
          tester.view.physicalSize = const Size(1280, 800);
          await tester.pumpAndSettle();
          expect(tester.getSize(modal), const Size(1232, 672));
          expect(tester.takeException(), isNull);
        }
        if (mobile) {
          if (!cliente) {
            await tester.tap(find.text('Continuar'));
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
          }
          await tester.scrollUntilVisible(
            find.byWidgetPredicate(
              (w) =>
                  w is TextField &&
                  w.keyboardType == TextInputType.emailAddress,
            ),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump(const Duration(seconds: 1));
        }
        final fields = find.byType(TextField);
        final email = fields
            .evaluate()
            .map((el) => el.widget as TextField)
            .firstWhere(
              (field) => field.keyboardType == TextInputType.emailAddress,
            );
        expect(email.maxLength, 254);
        expect(find.text('0/200 · restam 200'), findsWidgets);
        await tester.enterText(find.byWidget(email), 'exemplo@');
        await tester.pump();
        expect(find.textContaining('e-mail válido'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

class _Regiao extends Fake implements RegionalizacaoService {}
