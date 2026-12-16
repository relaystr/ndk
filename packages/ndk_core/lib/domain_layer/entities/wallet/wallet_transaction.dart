import 'wallet_type.dart';

abstract class WalletTransaction {
  final String id;
  final String walletId;

  /// positive for incoming, negative for outgoing
  final int changeAmount;
  final String unit;
  final WalletType walletType;
  final WalletTransactionState state;
  final String? completionMsg;

  /// Date in milliseconds since epoch
  int? transactionDate;

  /// Date in milliseconds since epoch
  int? initiatedDate;

  /// metadata to store additional information for the specific transaction type
  final Map<String, dynamic> metadata;

  WalletTransaction({
    required this.id,
    required this.walletId,
    required this.changeAmount,
    required this.unit,
    required this.walletType,
    required this.state,
    required this.metadata,
    this.completionMsg,
    this.transactionDate,
    this.initiatedDate,
  });
}

class NwcWalletTransaction extends WalletTransaction {
  NwcWalletTransaction({
    required super.id,
    required super.walletId,
    required super.changeAmount,
    required super.unit,
    required super.walletType,
    required super.state,
    required super.metadata,
    super.completionMsg,
    super.transactionDate,
    super.initiatedDate,
  });
}

class LnurlWalletTransaction extends WalletTransaction {
  LnurlWalletTransaction({
    required super.id,
    required super.walletId,
    required super.changeAmount,
    required super.unit,
    required super.walletType,
    required super.state,
    required super.metadata,
    super.completionMsg,
    super.transactionDate,
    super.initiatedDate,
  });
}

enum WalletTransactionState {
  /// pending states

  /// draft requires user confirmation
  draft('DRAFT'),

  /// payment is in flight
  pending('PENDING'),

  /// done states
  /// transaction went through
  completed('SUCCESS'),

  /// canceld by user - usually a canceld draft, or not sufficient funds
  canceled('CANCELED'),

  /// transaction failed
  failed('FAILED');

  bool get isPending => this == draft || this == pending;

  bool get isDone => this == completed || this == canceled || this == failed;

  final String value;

  const WalletTransactionState(this.value);

  factory WalletTransactionState.fromValue(String value) {
    return WalletTransactionState.values.firstWhere(
      (state) => state.value == value,
      orElse: () =>
          throw ArgumentError('Invalid pending transaction state: $value'),
    );
  }

  @override
  String toString() {
    return value;
  }
}
