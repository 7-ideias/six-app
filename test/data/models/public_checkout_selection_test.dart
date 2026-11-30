import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/public_checkout_selection.dart';
import 'package:sixpos/data/models/subscription_billing.dart';

void main() {
  final route = Uri.parse('/app/assinatura?plan=starter&interval=month&currency=BRL');
  String selection({int? expiry}) => jsonEncode({
    'plan': 'starter',
    'interval': 'month',
    'currency': 'BRL',
    'amountMinor': 100,
    'expires': expiry ?? DateTime.now().add(const Duration(minutes: 10)).millisecondsSinceEpoch,
  });

  test('a copied URL, an expired selection or a different interval requires another click', () {
    expect(PublicCheckoutSelection.match(null, route), isNull);
    expect(PublicCheckoutSelection.match(selection(expiry: 0), route), isNull);
    final annual = route.replace(queryParameters: {...route.queryParameters, 'interval': 'year'});
    expect(PublicCheckoutSelection.match(selection(), annual), isNull);
  });

  test('matches the exact offer and retains the price shown at the time of the click', () {
    final intent = PublicCheckoutSelection.match(selection(), route)!;
    const annual = BillingOffer(planId: 'starter', name: 'Starter', interval: 'year', currency: 'BRL', amountMinor: 100);
    const updated = BillingOffer(planId: 'starter', name: 'Starter', interval: 'month', currency: 'BRL', amountMinor: 200);
    expect(intent.findOffer([annual]), isNull);
    expect(intent.findOffer([annual, updated]), same(updated));
    expect(intent.amountMinor, 100);
    expect(intent.amountMinor, isNot(updated.amountMinor));
  });
}
