import 'package:ndk/domain_layer/usecases/nwc/consts/nwc_method.dart';

import 'make_invoice.dart';

class MakeHoldInvoiceRequest extends MakeInvoiceRequest {
  final String paymentHash;

  /// Least final CLTV delta (in blocks) the invoice should ask for, sent as
  /// `min_cltv_expiry_delta`. It bounds how long the wallet can hold the
  /// payment. Null leaves the choice to the wallet.
  final int? minCltvExpiryDelta;

  const MakeHoldInvoiceRequest({
    required super.amountMsat,
    super.description,
    super.descriptionHash,
    super.expiry,
    required this.paymentHash,
    this.minCltvExpiryDelta,
  }) : super(method: NwcMethod.MAKE_HOLD_INVOICE);

  @override
  Map<String, dynamic> toMap() {
    final map = super.toMap();
    final params = map['params'] as Map<String, dynamic>;
    params['payment_hash'] = paymentHash;
    if (minCltvExpiryDelta != null) {
      params['min_cltv_expiry_delta'] = minCltvExpiryDelta;
    }
    return map;
  }
}
