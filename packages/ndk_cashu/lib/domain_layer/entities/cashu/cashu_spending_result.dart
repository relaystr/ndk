import 'cashu_token.dart';
import 'cashu_wallet_transaction.dart';

class CashuSpendingResult {
  final CashuToken token;
  final CashuWalletTransaction transaction;

  CashuSpendingResult({required this.token, required this.transaction});
}
