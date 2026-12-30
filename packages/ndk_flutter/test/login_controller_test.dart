import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_flutter/l10n/app_localizations.dart';
import 'package:ndk_flutter/ndk_flutter.dart';
import 'package:ndk_flutter/widgets/login/login_controller.dart';

class PendingAccounts extends Accounts {
  PendingAccounts() : super(Bip340EventSignerFactory());

  final answer = Completer<BunkerConnection?>();
  int logins = 0;
  bool isCancelled = false;

  Future<BunkerConnection?> _login(Future<void>? cancelSignal) {
    logins++;
    cancelSignal?.then((_) {
      if (answer.isCompleted) return;
      isCancelled = true;
      answer.completeError(SignerRequestCancelledException('login'));
    });
    return answer.future;
  }

  @override
  Future<BunkerConnection?> loginWithBunkerUrl({
    required String bunkerUrl,
    required Bunkers bunkers,
    Function(String)? authCallback,
    Nip46ClientMetadata? clientMetadata,
    Future<void>? cancelSignal,
  }) => _login(cancelSignal);

  @override
  Future<BunkerConnection?> loginWithNostrConnect({
    required NostrConnect nostrConnect,
    required Bunkers bunkers,
    Function(String)? authCallback,
    Future<void>? cancelSignal,
  }) => _login(cancelSignal);
}

class FakeBunkers implements Bunkers {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected bunkers access');
}

class FakeNdk implements Ndk {
  @override
  final PendingAccounts accounts = PendingAccounts();

  @override
  final Bunkers bunkers = FakeBunkers();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected NDK access');
}

void main() {
  late PendingAccounts accounts;
  late LoginController controller;

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    final ndk = FakeNdk();
    accounts = ndk.accounts;
    controller = LoginController(
      ndkFlutter: NdkFlutter(ndk: ndk),
      nostrConnect: NostrConnect(relays: ['wss://relay.example.com']),
    );

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SizedBox()),
      ),
    );
    return tester.element(find.byType(SizedBox).first);
  }

  testWidgets('stops loading when the bunker refuses', (tester) async {
    final context = await pumpHost(tester);

    final login = controller.loginWithBunkerUrl(context);
    expect(controller.isBunkerLoading, isTrue);

    accounts.answer.completeError(SignerRequestRejectedException());
    await login;

    expect(controller.isBunkerLoading, isFalse);
    controller.dispose();
  });

  testWidgets('disposing cancels the login', (tester) async {
    final context = await pumpHost(tester);

    final login = controller.loginWithBunkerUrl(context);
    controller.dispose();
    await login;

    expect(accounts.isCancelled, isTrue);
  });

  testWidgets('reopening the QR code keeps a single login', (tester) async {
    final context = await pumpHost(tester);

    controller.showNostrConnectQrcode(context);
    await tester.pumpAndSettle();
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    controller.showNostrConnectQrcode(context);
    await tester.pumpAndSettle();

    expect(accounts.logins, 1);
    expect(controller.isNostrConnectDialogOpen, isTrue);

    accounts.answer.complete(null);
    await tester.pumpAndSettle();

    expect(controller.isNostrConnectDialogOpen, isFalse);
    controller.dispose();
  });
}
