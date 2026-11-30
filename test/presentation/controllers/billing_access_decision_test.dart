import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/billing_access.dart';
import 'package:sixpos/data/services/billing_access_api.dart';
import 'package:sixpos/presentation/controllers/billing_access_controller.dart';

class _AccessApi extends Fake implements BillingAccessApi {
  var response = Completer<BillingAccess>();

  @override
  Future<BillingAccess> load(String company, {bool admin = false}) => response.future;

  @override
  void close() {}
}

void main() {
  test('only a confirmed payment block for the current company opens checkout', () async {
    final api = _AccessApi();
    final controller = BillingAccessController('shop', api: api);
    addTearDown(controller.dispose);
    for (final status in ['PAYMENT_REQUIRED', 'SUPER', 'PAID', 'TRIAL', 'MANUAL_RELEASE']) {
      api.response = Completer<BillingAccess>();
      final loading = controller.load();
      expect(controller.paymentRequired, isFalse);
      api.response.complete(BillingAccess(companyId: 'shop', status: status,
        allowed: status != 'PAYMENT_REQUIRED', manualRelease: status == 'MANUAL_RELEASE', version: 1));
      await loading;
      expect(controller.paymentRequired, status == 'PAYMENT_REQUIRED');
    }
    api.response = Completer<BillingAccess>();
    final loading = controller.load();
    api.response.completeError(const BillingAccessException('error'));
    await loading;
    expect(controller.paymentRequired, isFalse);
  });
}
