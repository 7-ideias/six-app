import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/l10n/interface_messages.dart';

void main() {
  test('sete seções e seletor estão traduzidos nos três idiomas', () {
    const keys = ['title', 'identification', 'commercial', 'photos',
      'stock', 'details', 'fiscal', 'settings', 'stockDisabled', 'nameEntered', 'priceMissing', 'photoCount',
      'inherited', 'custom', 'dataEntered', 'draftSaving', 'draftSaved', 'draftFailed',
      'history', 'historyEmpty', 'fiscalNotApplicable', 'duplicate', 'duplicateHelp', 'draftConflict'];
    for (final idioma in ['pt', 'en', 'es']) {
      for (final chave in keys) {
        expect(interfaceMessages[idioma]?['produto.sections.$chave'],
            isNotEmpty, reason: '$idioma: $chave');
      }
    }
  });
}
