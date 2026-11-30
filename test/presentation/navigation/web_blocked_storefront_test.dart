import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/navigation/web_billing_routes.dart';

void main() {
  test('ordinary blocked entry opens the public storefront', () {
    for (final path in ['/app', '/app/pdv', '/app/assinatura']) {
      expect(shouldOpenBlockedStorefront(Uri.parse(path)), isTrue);
    }
  });

  test('checkout, payment return and account management can finish inside the app', () {
    for (final path in [
      '/app/assinatura?plan=starter&interval=month',
      '/app/assinatura?acao=conta',
      '/app/assinatura?retorno=sucesso',
      '/app/assinatura?campaignId=example',
      '/checkout/flutter',
    ]) {
      expect(shouldOpenBlockedStorefront(Uri.parse(path)), isFalse);
    }
  });
}
