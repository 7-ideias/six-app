import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Configuracoes Dark Web', () {
    late String source;

    setUpAll(() {
      source =
          File(
            'lib/presentation/screens/configuracoes_six_web_page.dart',
          ).readAsStringSync();
    });

    test('usa WebThemeTokens nas superficies, controles e feedback', () {
      expect(source, contains('web_theme_tokens.dart'));
      expect(source, contains('color: tokens.surface'));
      expect(source, contains('tokens.surface'));
      expect(source, contains('tokens.cardBackground'));
      expect(source, contains('tokens.cardBorder'));
      expect(source, contains('tokens.inputBackground'));
      expect(source, contains('tokens.surfaceElevated'));
      expect(source, contains('tokens.selectedBackground'));
      expect(source, contains('tokens.selectedBorder'));
      expect(source, contains('tokens.disabledBackground'));
      expect(source, contains('tokens.disabledForeground'));
      expect(source, contains('backgroundColor: tokens.success'));
      expect(source, contains('backgroundColor: tokens.danger'));

      expect(source, isNot(contains('Colors.green')));
      expect(source, isNot(contains('Colors.red')));
      expect(source, isNot(contains('withOpacity')));
      expect(source, isNot(contains('surfaceContainer')));
      expect(source, isNot(contains('outlineVariant')));
    });

    test('a página abre a seção escolhida no espaço do diretório', () {
      expect(source, contains('onSelected: _selecionarSecao'));
      expect(source, contains('_diretorioAberto = false'));
      expect(source, contains('_secaoAtual = secao'));
      expect(source, contains('_buildCaminho()'));
      expect(source, contains('_buildConteudoSecao()'));
    });

    test(
      'troca de tema nao usa key por tema nem altera infraestrutura global',
      () {
        expect(source, contains('resolver.atualizarPaleta(_palette)'));
        expect(source, contains('resolver.atualizarDensidade('));
        expect(source, contains('_aplicarAparenciaPreview'));
        expect(source, isNot(contains('Key(_temaSelecionado)')));
        expect(source, isNot(contains('Key(themeMode)')));
        expect(source, isNot(contains('ThemeProvider')));
        expect(source, isNot(contains('SharedPreferences')));
      },
    );
  });
}
