import 'dart:convert';

import 'subscription_billing.dart';

class PublicCheckoutSelection {
  const PublicCheckoutSelection(this.plan, this.interval, this.currency, this.amountMinor);

  final String plan;
  final String interval;
  final String currency;
  final int amountMinor;

  static PublicCheckoutSelection? match(String? stored, Uri destination) {
    if (stored == null || destination.path != '/app/assinatura') return null;
    try {
      final data = jsonDecode(stored);
      final query = destination.queryParameters;
      if (data is! Map<String, dynamic> ||
          data['expires'] is! int ||
          data['expires'] <= DateTime.now().millisecondsSinceEpoch ||
          data['amountMinor'] is! int || data['amountMinor'] <= 0 ||
          data['plan'] is! String || data['plan'] != query['plan'] ||
          !const {'month', 'year'}.contains(data['interval']) ||
          data['interval'] != query['interval'] ||
          data['currency'] is! String || data['currency'] != query['currency']) {
        return null;
      }
      return PublicCheckoutSelection(data['plan'], data['interval'], data['currency'], data['amountMinor']);
    } on FormatException {
      return null;
    }
  }

  BillingOffer? findOffer(Iterable<BillingOffer> offers) {
    for (final offer in offers) {
      if (offer.planId == plan && offer.interval == interval && offer.currency == currency) {
        return offer;
      }
    }
    return null;
  }
}
