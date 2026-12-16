import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ndk/entities.dart' show NwcWallet;
import 'package:ndk_flutter/widgets/wallets/n_nwc_wallet_icon.dart';

NwcWallet _wallet(String? providerId) => NwcWallet(
  id: 'w',
  name: 'Wallet',
  supportedUnits: const {'sat'},
  nwcUrl:
      'nostr+walletconnect://${'a' * 64}?relay=wss://r.example&secret=${'b' * 64}',
  providerId: providerId,
);

String? _assetOf(WidgetTester tester) {
  final image = tester.widget<Image>(find.byType(Image)).image;
  return image is AssetImage ? image.assetName : null;
}

void main() {
  testWidgets('Allod wallets show the Allod logo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: NNwcWalletIcon(wallet: _wallet(kAllodProviderId))),
    );
    expect(_assetOf(tester), 'assets/images/allod.png');
    expect(find.byType(ClipRRect), findsOneWidget);
  });

  testWidgets('other NWC wallets keep the NWC icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: NNwcWalletIcon(wallet: _wallet(null))),
    );
    expect(_assetOf(tester), 'assets/images/nwc.png');
  });
}
