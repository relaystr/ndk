import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_flutter/l10n/app_localizations.dart';
import 'package:ndk_flutter/ndk_flutter.dart';
import 'package:ndk_flutter/utils/nip_avatar.dart';

void main() {
  final pubkey = 'ab' * 32;

  test('takes a whole emoji as the initial', () {
    String initialOf(Metadata profile) => NipAvatar.getInitial(pubkey, profile);

    expect(initialOf(Metadata(displayName: ' 🦄 unicorn')), '🦄');
    expect(initialOf(Metadata(name: '👩‍🚀 space')), '👩‍🚀');
    expect(initialOf(Metadata(nip05: '_@🦄.test')), '🦄');
    expect(initialOf(Metadata(name: 'bob')), 'B');
  });

  testWidgets('keeps a long name within the profile', (tester) async {
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: Bip340EventVerifier(useIsolate: false),
        cache: MemCacheManager(),
        bootstrapRelays: const [],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: NUserProfile(
              ndkFlutter: NdkFlutter(ndk: ndk),
              metadata: Metadata(
                pubKey: pubkey,
                name: 'long ' * 40,
                nip05: 'a@b.test',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.verified), findsOneWidget);
    await tester.runAsync(ndk.destroy);
  });
}
