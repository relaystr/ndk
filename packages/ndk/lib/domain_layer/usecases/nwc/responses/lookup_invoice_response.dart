// ignore_for_file: camel_case_types

import 'nwc_response.dart';

/// Represents the result of a 'lookup_invoice' response.
class LookupInvoiceResponse extends NwcResponse {
  /// The type of the invoice "incoming" for invoices, "outgoing" for payments.
  final String type;

  /// The bolt11 invoice, optional.
  final String? invoice;

  /// The state of the payment, can be "pending", "settled", "expired" (for invoices) or "failed" (for payments), optional
  final String? state;

  /// The description of the invoice, optional.
  final String? description;

  /// The hash of the invoice description, optional.
  final String? descriptionHash;

  /// The preimage of the invoice. Optional: wallets leave it out until the
  /// payment has settled (e.g. for a failed or pending outgoing payment).
  final String? preimage;

  /// The payment hash of the invoice.
  final String paymentHash;

  /// The amount of the invoice (in MSATs)
  final int amount;

  /// The fees paid for the invoice (in MSATs).
  final int feesPaid;

  /// The timestamp when the invoice/payment was created.
  final int createdAt;

  /// The timestamp when the invoice/payment expires, optional.
  final int? expiresAt;

  /// The timestamp when the invoice was settled (optional).
  final int? settledAt;

  /// Deadline for settling an accepted hold invoice (optional).
  final int? settleDeadline;

  LookupInvoiceResponse({
    required this.type,
    this.invoice,
    this.description,
    this.descriptionHash,
    this.preimage,
    required this.paymentHash,
    required this.amount,
    required this.feesPaid,
    required this.createdAt,
    this.expiresAt,
    this.state,
    this.settledAt,
    this.settleDeadline,
    required super.resultType,
  });

  factory LookupInvoiceResponse.deserialize(Map<String, dynamic> input) {
    if (!input.containsKey('result')) {
      throw Exception('Invalid input');
    }

    Map<String, dynamic> result = input['result'] as Map<String, dynamic>;

    return LookupInvoiceResponse(
      type: result['type'] as String,
      invoice: result['invoice'] as String?,
      description: result['description'] as String?,
      descriptionHash: result['description_hash'] as String?,
      preimage: result['preimage'] as String?,
      paymentHash: result['payment_hash'] as String,
      amount: result['amount'] as int,
      feesPaid: (result['fees_paid'] as int?) ?? 0,
      createdAt: result['created_at'] as int,
      expiresAt: result['expires_at'] as int?,
      settledAt: result['settled_at'] as int?, // optional
      settleDeadline: result['settle_deadline'] as int?, // optional
      state: result['state'] as String?, // optional
      resultType: input['result_type'] as String,
    );
  }
  @override
  String toString() {
    return 'LookupInvoiceResponse(type: $type, state: $state invoice: $invoice, description: $description, descriptionHash: $descriptionHash, preimage: $preimage, paymentHash: $paymentHash, amount: $amount, feesPaid: $feesPaid, createdAt: $createdAt, expiresAt: $expiresAt, settledAt: $settledAt, settleDeadline: $settleDeadline, resultType: $resultType)';
  }
}
