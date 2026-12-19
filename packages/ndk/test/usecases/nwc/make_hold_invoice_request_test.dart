import 'package:ndk/domain_layer/usecases/nwc/requests/make_hold_invoice.dart';
import 'package:test/test.dart';

void main() {
  Map<String, dynamic> params({int? minCltvExpiryDelta}) =>
      MakeHoldInvoiceRequest(
            amountMsat: 21000,
            description: 'hold',
            expiry: 3600,
            paymentHash: 'ab' * 32,
            minCltvExpiryDelta: minCltvExpiryDelta,
          ).toMap()['params']
          as Map<String, dynamic>;

  test('sends min_cltv_expiry_delta next to the payment hash', () {
    expect(params(minCltvExpiryDelta: 144), {
      'amount': 21000,
      'description': 'hold',
      'expiry': 3600,
      'payment_hash': 'ab' * 32,
      'min_cltv_expiry_delta': 144,
    });
  });

  test('omits min_cltv_expiry_delta when not asked for', () {
    expect(params().containsKey('min_cltv_expiry_delta'), isFalse);
  });
}
