export 'package:ndk_cashu/domain_layer/entities/wallet/providers/cashu/cashu_wallet.dart';
export 'package:ndk_cashu/domain_layer/entities/wallet/providers/cashu/cashu_wallet_provider.dart';
export 'package:ndk_core/domain_layer/entities/wallet/bip321.dart';
export 'package:ndk_core/domain_layer/entities/wallet/wallet.dart';
export 'package:ndk_core/domain_layer/entities/wallet/wallet_balance.dart';
export 'package:ndk_core/domain_layer/entities/wallet/wallet_provider.dart';
export 'package:ndk_core/domain_layer/entities/wallet/wallet_transaction.dart';
export 'package:ndk_core/domain_layer/entities/wallet/wallet_type.dart';

export 'providers/bolt12/bolt12_wallet.dart';
export 'providers/bolt12/bolt12_wallet_provider.dart';
export 'providers/lnbits/lnbits_wallet.dart';
export 'providers/lnbits/lnbits_wallet_provider.dart';
export 'providers/lnurl/lnurl_wallet.dart';
export 'providers/lnurl/lnurl_wallet_provider.dart';
export 'providers/nwc/nwc_wallet.dart';
export 'providers/nwc/nwc_wallet_provider.dart';
export 'wallet_transaction_factory.dart';

import 'package:ndk_cashu/domain_layer/entities/wallet/providers/cashu/cashu_wallet.dart';
import 'package:ndk_core/domain_layer/entities/wallet/wallet.dart';
import 'package:ndk_core/domain_layer/entities/wallet/wallet_type.dart';

import 'providers/bolt12/bolt12_wallet.dart';
import 'providers/lnbits/lnbits_wallet.dart';
import 'providers/lnurl/lnurl_wallet.dart';
import 'providers/nwc/nwc_wallet.dart';

/// Factory for deserializing wallets from storage
/// Storage packages use this to convert stored data back to Wallet objects
/// Each wallet type implements a static fromStorage method that handles its specific deserialization
class WalletFactory {
  /// Creates a wallet instance from storage data
  /// Delegates to subclass static fromStorage methods based on wallet type
  static Wallet fromStorage({
    required String id,
    required String name,
    required WalletType type,
    required Set<String> supportedUnits,
    required Map<String, dynamic> metadata,
  }) {
    switch (type) {
      case WalletType.CASHU:
        return CashuWallet.fromStorage(
          id: id,
          name: name,
          supportedUnits: supportedUnits,
          metadata: metadata,
        );
      case WalletType.NWC:
        return NwcWallet.fromStorage(
          id: id,
          name: name,
          supportedUnits: supportedUnits,
          metadata: metadata,
        );
      case WalletType.LNURL:
        return LnurlWallet.fromStorage(
          id: id,
          name: name,
          supportedUnits: supportedUnits,
          metadata: metadata,
        );
      case WalletType.BOLT12:
        return Bolt12Wallet.fromStorage(
          id: id,
          name: name,
          supportedUnits: supportedUnits,
          metadata: metadata,
        );
      case WalletType.LNBITS:
        return LnBitsWallet.fromStorage(
          id: id,
          name: name,
          supportedUnits: supportedUnits,
          metadata: metadata,
        );
    }
  }
}
