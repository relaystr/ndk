import 'package:ndk/domain_layer/usecases/nwc/responses/lookup_invoice_response.dart';
import 'package:test/test.dart';

void main() {
  test('deserializes hold invoice settlement deadline', () {
    final response = LookupInvoiceResponse.deserialize({
      'result_type': 'lookup_invoice',
      'result': {
        'type': 'incoming',
        'invoice': 'lnbc1test',
        'state': 'pending',
        'description': 'hold invoice',
        'description_hash': '',
        'preimage': '',
        'payment_hash': 'hash',
        'amount': 1000,
        'fees_paid': 0,
        'created_at': 1700000000,
        'expires_at': 1700086400,
        'settled_at': null,
        'settle_deadline': 1700000060,
      },
    });

    expect(response.settleDeadline, 1700000060);
  });

  test('allows missing hold invoice settlement deadline', () {
    final response = LookupInvoiceResponse.deserialize({
      'result_type': 'lookup_invoice',
      'result': {
        'type': 'incoming',
        'invoice': 'lnbc1test',
        'state': 'pending',
        'description': 'unpaid invoice',
        'description_hash': '',
        'preimage': '',
        'payment_hash': 'hash',
        'amount': 1000,
        'fees_paid': 0,
        'created_at': 1700000000,
        'expires_at': 1700086400,
        'settled_at': null,
      },
    });

    expect(response.settleDeadline, isNull);
  });

  test('accepts a failed outgoing payment that omits the optional fields', () {
    // NIP-47 only requires type, payment_hash, amount and created_at here.
    // Wallets leave the preimage out until settlement and may omit the rest.
    final response = LookupInvoiceResponse.deserialize({
      'result_type': 'lookup_invoice',
      'result': {
        'type': 'outgoing',
        'state': 'failed',
        'payment_hash': 'hash',
        'amount': 1000,
        'fees_paid': 0,
        'created_at': 1700000000,
      },
    });

    expect(response.type, 'outgoing');
    expect(response.state, 'failed');
    expect(response.invoice, isNull);
    expect(response.description, isNull);
    expect(response.descriptionHash, isNull);
    expect(response.preimage, isNull);
    expect(response.expiresAt, isNull);
    expect(response.settledAt, isNull);
    expect(response.feesPaid, 0);
  });

  test('treats a missing fees_paid as zero', () {
    final response = LookupInvoiceResponse.deserialize({
      'result_type': 'lookup_invoice',
      'result': {
        'type': 'outgoing',
        'state': 'failed',
        'payment_hash': 'hash',
        'amount': 1000,
        'created_at': 1700000000,
      },
    });

    expect(response.feesPaid, 0);
  });
}
