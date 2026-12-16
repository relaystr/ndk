import 'package:ndk_cashu/domain_layer/entities/cashu/cashu_keyset.dart';
import 'package:ndk_cashu/domain_layer/entities/cashu/cashu_quote.dart';
import 'package:ndk_cashu/domain_layer/entities/cashu/cashu_quote_melt.dart';
import 'package:ndk_cashu/domain_layer/entities/cashu/cashu_wallet_transaction.dart';
import 'package:ndk_core/domain_layer/entities/wallet/wallet_transaction.dart';
import 'package:ndk_core/domain_layer/entities/wallet/wallet_type.dart';

class WalletTransactionFactory {
  static WalletTransaction toTransactionType({
    required String id,
    required String walletId,
    required int changeAmount,
    required String unit,
    required WalletType walletType,
    required WalletTransactionState state,
    required Map<String, dynamic> metadata,
    String? completionMsg,
    int? transactionDate,
    int? initiatedDate,
    String? token,
    List<String>? proofPubKeys,
  }) {
    switch (walletType) {
      case WalletType.CASHU:
        return CashuWalletTransaction(
          id: id,
          walletId: walletId,
          changeAmount: changeAmount,
          unit: unit,
          walletType: walletType,
          state: state,
          mintUrl: metadata['mintUrl'] as String,
          completionMsg: completionMsg,
          transactionDate: transactionDate,
          initiatedDate: initiatedDate,
          note: metadata['note'] as String?,
          method: metadata['method'] as String?,
          qoute: metadata['qoute'] != null
              ? CashuQuote.fromJson(metadata['qoute'] as Map<String, dynamic>)
              : null,
          qouteMelt: metadata['qouteMelt'] != null
              ? CashuQuoteMelt.fromJson(
                  metadata['qouteMelt'] as Map<String, dynamic>,
                )
              : null,
          usedKeysets: metadata['usedKeyset'] != null
              ? (metadata['usedKeyset'] as List<dynamic>)
                    .map((k) => CahsuKeyset.fromJson(k as Map<String, dynamic>))
                    .toList()
              : null,
          token: metadata['token'] as String? ?? token,
          proofPubKeys: metadata['proofPubKeys'] != null
              ? (metadata['proofPubKeys'] as List<dynamic>)
                    .map((p) => p.toString())
                    .toList()
              : proofPubKeys,
        );
      case WalletType.NWC:
        return NwcWalletTransaction(
          id: id,
          walletId: walletId,
          changeAmount: changeAmount,
          unit: unit,
          walletType: walletType,
          state: state,
          metadata: metadata,
          completionMsg: completionMsg,
          transactionDate: transactionDate,
          initiatedDate: initiatedDate,
        );
      case WalletType.LNURL:
      case WalletType.BOLT12:
      case WalletType.LNBITS:
        return LnurlWalletTransaction(
          id: id,
          walletId: walletId,
          changeAmount: changeAmount,
          unit: unit,
          walletType: walletType,
          state: state,
          metadata: metadata,
          completionMsg: completionMsg,
          transactionDate: transactionDate,
          initiatedDate: initiatedDate,
        );
    }
  }
}
